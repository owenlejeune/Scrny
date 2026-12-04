import SwiftUI
import Combine
import AppKit

struct ActionBanner: Equatable {
    let icon: String
    let title: String
    let subtitle: String?
    let isError: Bool
    let revealURL: URL?
    let copyLogText: String?
    
    init(
        icon: String,
        title: String,
        subtitle: String? = nil,
        isError: Bool = false,
        revealURL: URL? = nil,
        copyLogText: String? = nil
    ) {
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
        self.isError = isError
        self.revealURL = revealURL
        self.copyLogText = copyLogText
    }
}

private final class SessionLogBuffer: @unchecked Sendable {
    private let lock = NSLock()
    private var data = Data()
    private let maxBytes = 16_384
    
    func append(_ chunk: Data) {
        guard !chunk.isEmpty else { return }
        lock.lock()
        data.append(chunk)
        if data.count > maxBytes {
            data.removeFirst(data.count - maxBytes)
        }
        lock.unlock()
    }
    
    func text() -> String {
        lock.lock()
        let snapshot = data
        lock.unlock()
        return String(data: snapshot, encoding: .utf8) ?? ""
    }
}

class DeviceMonitor: ObservableObject {
    static weak var shared: DeviceMonitor?
    
    let settings: AppSettings
    
    @Published var adbPath: String? = nil
    @Published var scrcpyPath: String? = nil
    @Published var adbVersion: String? = nil
    @Published var scrcpyVersion: String? = nil
    @Published var devices: [Device] = []
    @Published var isChecking: Bool = false
    @Published var errorMessage: String? = nil
    
    @Published var selectedDeviceID: String? = nil
    @Published var activeSessions: [ScrcpySession] = []
    @Published var profiles: [LaunchProfile] = []
    @Published var installedAppsByDevice: [String: [InstalledApp]] = [:]
    @Published var loadingAppsForDevice: Set<String> = []
    @Published var displaysByDevice: [String: [DeviceDisplay]] = [:]
    @Published var loadingDisplaysForDevice: Set<String> = []
    @Published var recentWirelessEndpoints: [WirelessEndpoint] = []
    @Published var switchingToWirelessDeviceIDs: Set<String> = []
    @Published var busyUtilityDeviceIDs: Set<String> = []
    @Published var isWirelessActionInProgress: Bool = false
    @Published var actionBanner: ActionBanner? = nil
    var deviceOptions: [String: DeviceOptions] = [:]
    private var runningProcesses: [UUID: Process] = [:]
    private var userStoppedSessionIDs: Set<UUID> = []
    
    private static let profilesDefaultsKey = "scrny_launch_profiles"
    private static let wirelessEndpointsDefaultsKey = "scrny_recent_wireless_endpoints"
    
    var emulators: [Device] {
        devices.filter { $0.isEmulator }
    }
    
    var physicalDevices: [Device] {
        devices.filter { !$0.isEmulator }
    }
    
    var availableDevices: [Device] {
        devices.filter { $0.isAvailable }
    }
    
    private var timer: AnyCancellable?
    private var settingsCancellables = Set<AnyCancellable>()
    private let hotkeyManager = GlobalHotkeyManager()
    private var isCurrentlyFetching = false
    private var hasCompletedInitialDeviceScan = false
    private var previouslyConnectedDeviceIDs: Set<String> = []
    
    init(settings: AppSettings = AppSettings()) {
        self.settings = settings
        DeviceMonitor.shared = self
        loadProfiles()
        loadRecentWirelessEndpoints()
        syncHotkeys()
        setupSettingsObservers()
        refresh(isManual: true)
        setupTimer(interval: settings.pollingInterval)
    }
    
    func sessions(for deviceID: String) -> [ScrcpySession] {
        activeSessions.filter { $0.deviceID == deviceID }
    }
    
    func displayName(for device: Device) -> String {
        settings.displayName(for: device)
    }
    
    func isDeviceBusy(_ deviceID: String) -> Bool {
        switchingToWirelessDeviceIDs.contains(deviceID) || busyUtilityDeviceIDs.contains(deviceID)
    }
    
    private func setupSettingsObservers() {
        settings.$deviceNicknames
            .dropFirst()
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &settingsCancellables)
        
        settings.$pollingInterval
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] interval in
                self?.setupTimer(interval: interval)
            }
            .store(in: &settingsCancellables)
        
        Publishers.Merge(
            settings.$customADBPath.dropFirst(),
            settings.$customScrcpyPath.dropFirst()
        )
        .debounce(for: .milliseconds(350), scheduler: DispatchQueue.main)
        .sink { [weak self] _ in
            self?.refresh(isManual: true)
        }
        .store(in: &settingsCancellables)
    }
    
    private func setupTimer(interval: Double) {
        timer?.cancel()
        timer = Timer.publish(every: max(1.0, interval), on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.refresh()
            }
    }
    
    func refresh(isManual: Bool = false) {
        guard !isCurrentlyFetching else { return }
        isCurrentlyFetching = true
        
        if isManual {
            isChecking = true
        }
        
        let customADB = settings.customADBPath
        let customScrcpy = settings.customScrcpyPath
        let shouldDetectVersions = isManual || (adbPath != nil && adbVersion == nil) || (scrcpyPath != nil && scrcpyVersion == nil)
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            let adb = self.findADBPath(customPath: customADB)
            let scrcpy = self.findScrcpyPath(customPath: customScrcpy)
            let detectedADBVersion: String? = shouldDetectVersions ? adb.flatMap { self.detectADBVersion(adbPath: $0) } : nil
            let detectedScrcpyVersion: String? = shouldDetectVersions ? scrcpy.flatMap { self.detectScrcpyVersion(scrcpyPath: $0) } : nil
            
            DispatchQueue.main.async {
                let adbChanged = self.adbPath != adb
                let scrcpyChanged = self.scrcpyPath != scrcpy
                
                if adbChanged {
                    self.adbPath = adb
                }
                if scrcpyChanged {
                    self.scrcpyPath = scrcpy
                }
                if adb == nil {
                    self.adbVersion = nil
                } else if shouldDetectVersions || adbChanged {
                    self.adbVersion = detectedADBVersion ?? self.adbVersion
                }
                if scrcpy == nil {
                    self.scrcpyVersion = nil
                } else if shouldDetectVersions || scrcpyChanged {
                    self.scrcpyVersion = detectedScrcpyVersion ?? self.scrcpyVersion
                }
                
                if let adbPath = adb {
                    self.fetchDevices(adbPath: adbPath, isManual: isManual)
                } else {
                    if !self.devices.isEmpty {
                        self.devices = []
                    }
                    self.isChecking = false
                    self.isCurrentlyFetching = false
                }
            }
        }
    }
    
    func options(for deviceID: String) -> DeviceOptions {
        if let existing = deviceOptions[deviceID] {
            return existing
        }
        let newOptions = DeviceOptions(deviceId: deviceID)
        deviceOptions[deviceID] = newOptions
        return newOptions
    }
    
    func launchScrcpy(
        for device: Device,
        configuration: LaunchConfiguration? = nil,
        label: String? = nil
    ) {
        guard let scrcpyPath = scrcpyPath else { return }
        guard device.isAvailable else { return }
        
        let config = configuration ?? options(for: device.id).configuration
        let sessionLabel = label ?? config.defaultSessionLabel
        let existingCount = sessions(for: device.id).count
        let resolvedName = displayName(for: device)
        let recordingURL = config.recordSession ? makeOutputURL(for: device, extension: config.recordFormat == "mkv" ? "mkv" : "mp4") : nil
        
        let process = Process()
        process.executableURL = URL(fileURLWithPath: scrcpyPath)
        
        var args = ["-s", device.serial]
        args.append(contentsOf: config.scrcpyArguments(recordingPath: recordingURL?.path))
        
        let windowTitle: String
        if let label {
            windowTitle = existingCount > 0
                ? String(format: NSLocalizedString("window_title_labeled_numbered", comment: ""), resolvedName, label, existingCount + 1)
                : String(format: NSLocalizedString("window_title_labeled", comment: ""), resolvedName, label)
        } else if config.isCameraMode || config.newDisplay || config.resolvedStartAppPackage != nil || config.displayId != "default" {
            windowTitle = existingCount > 0
                ? String(format: NSLocalizedString("window_title_labeled_numbered", comment: ""), resolvedName, sessionLabel, existingCount + 1)
                : String(format: NSLocalizedString("window_title_labeled", comment: ""), resolvedName, sessionLabel)
        } else if existingCount > 0 {
            windowTitle = String(format: NSLocalizedString("window_title_numbered", comment: ""), resolvedName, existingCount + 1)
        } else {
            windowTitle = resolvedName
        }
        args.append(contentsOf: ["--window-title", windowTitle])
        
        process.arguments = args
        process.environment = scrcpyEnvironment()
        
        let outputPipe = Pipe()
        let logBuffer = SessionLogBuffer()
        process.standardOutput = outputPipe
        process.standardError = outputPipe
        
        let readHandle = outputPipe.fileHandleForReading
        readHandle.readabilityHandler = { handle in
            let chunk = handle.availableData
            if chunk.isEmpty {
                handle.readabilityHandler = nil
            } else {
                logBuffer.append(chunk)
            }
        }
        
        let commandSummary = ([scrcpyPath] + args).joined(separator: " ")
        
        let session = ScrcpySession(
            deviceID: device.id,
            deviceName: resolvedName,
            label: sessionLabel,
            recordingURL: recordingURL
        )
        let sessionID = session.id
        
        process.terminationHandler = { [weak self] terminatedProcess in
            readHandle.readabilityHandler = nil
            let trailing = readHandle.readDataToEndOfFile()
            logBuffer.append(trailing)
            try? readHandle.close()
            
            let exitCode = terminatedProcess.terminationStatus
            let rawLog = logBuffer.text().trimmingCharacters(in: .whitespacesAndNewlines)
            
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.runningProcesses.removeValue(forKey: sessionID)
                self.activeSessions.removeAll { $0.id == sessionID }
                let wasUserStopped = self.userStoppedSessionIDs.remove(sessionID) != nil
                
                if !wasUserStopped && exitCode != 0 {
                    let reason = self.extractScrcpyErrorSummary(from: rawLog, exitCode: exitCode)
                    let fullLog = self.buildDiagnosticLog(command: commandSummary, exitCode: exitCode, output: rawLog)
                    let title = exitCode == 2
                        ? String(format: NSLocalizedString("err_session_disconnected_title", comment: ""), resolvedName)
                        : String(format: NSLocalizedString("err_session_failed_title", comment: ""), resolvedName)
                    self.actionBanner = ActionBanner(
                        icon: "exclamationmark.triangle.fill",
                        title: title,
                        subtitle: reason,
                        isError: true,
                        copyLogText: fullLog
                    )
                } else if let recordingURL, FileManager.default.fileExists(atPath: recordingURL.path) {
                    self.actionBanner = ActionBanner(
                        icon: "film.fill",
                        title: NSLocalizedString("status_recording_saved", comment: ""),
                        subtitle: recordingURL.lastPathComponent,
                        isError: false,
                        revealURL: recordingURL
                    )
                }
            }
        }
        
        do {
            try process.run()
            runningProcesses[sessionID] = process
            activeSessions.append(session)
        } catch {
            readHandle.readabilityHandler = nil
            try? readHandle.close()
            let fullLog = buildDiagnosticLog(command: commandSummary, exitCode: -1, output: error.localizedDescription)
            actionBanner = ActionBanner(
                icon: "exclamationmark.triangle.fill",
                title: String(format: NSLocalizedString("err_session_failed_title", comment: ""), resolvedName),
                subtitle: error.localizedDescription,
                isError: true,
                copyLogText: fullLog
            )
        }
    }
    
    func launchProfile(_ profile: LaunchProfile, for device: Device) {
        launchScrcpy(for: device, configuration: profile.configuration, label: profile.name)
    }
    
    func stopSession(_ sessionID: UUID) {
        if let process = runningProcesses[sessionID] {
            userStoppedSessionIDs.insert(sessionID)
            process.terminate()
        }
    }
    
    func stopScrcpy(for device: Device) {
        stopAllSessions(for: device.id)
    }
    
    func stopAllSessions(for deviceID: String) {
        let matchingIDs = activeSessions.filter { $0.deviceID == deviceID }.map(\.id)
        for id in matchingIDs {
            if let process = runningProcesses[id] {
                userStoppedSessionIDs.insert(id)
                process.terminate()
            }
        }
    }
    
    func stopAllSessions() {
        for (id, process) in runningProcesses {
            userStoppedSessionIDs.insert(id)
            process.terminate()
        }
    }
    
    private func extractScrcpyErrorSummary(from output: String, exitCode: Int32) -> String {
        let lines = output
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        
        if let errorLine = lines.last(where: { $0.contains("ERROR:") }) {
            if let range = errorLine.range(of: "ERROR:") {
                let message = String(errorLine[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                if !message.isEmpty {
                    return message
                }
            }
            return errorLine
        }
        
        if let lastLine = lines.last {
            return lastLine
        }
        
        if exitCode == 2 {
            return NSLocalizedString("err_session_disconnected_detail", comment: "")
        }
        return String(format: NSLocalizedString("err_session_exit_code", comment: ""), exitCode)
    }
    
    private func buildDiagnosticLog(command: String, exitCode: Int32, output: String) -> String {
        var sections = [
            "Command: \(command)",
            "Exit code: \(exitCode)"
        ]
        if !output.isEmpty {
            sections.append("\n\(output)")
        }
        return sections.joined(separator: "\n")
    }
    
    func dismissActionBanner() {
        actionBanner = nil
    }
    
    func captureScreenshot(for device: Device, saveToDisk: Bool) {
        guard let adbPath = adbPath, device.isAvailable else { return }
        guard !busyUtilityDeviceIDs.contains(device.id) else { return }
        
        busyUtilityDeviceIDs.insert(device.id)
        let serial = device.serial
        let deviceID = device.id
        let resolvedName = displayName(for: device)
        let destinationURL = saveToDisk ? makeOutputURL(for: device, extension: "png") : nil
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let pngData = self.runADBCommandData(adbPath: adbPath, arguments: ["-s", serial, "exec-out", "screencap", "-p"])
            let pngHeader = Data([0x89, 0x50, 0x4E, 0x47])
            
            guard let data = pngData, data.starts(with: pngHeader), let image = NSImage(data: data) else {
                DispatchQueue.main.async {
                    self.busyUtilityDeviceIDs.remove(deviceID)
                    self.actionBanner = ActionBanner(
                        icon: "exclamationmark.triangle.fill",
                        title: NSLocalizedString("err_screenshot_failed", comment: ""),
                        subtitle: resolvedName,
                        isError: true
                    )
                }
                return
            }
            
            var savedURL: URL? = nil
            var writeError: String? = nil
            if let destinationURL {
                do {
                    try data.write(to: destinationURL, options: .atomic)
                    savedURL = destinationURL
                } catch {
                    writeError = error.localizedDescription
                }
            }
            
            DispatchQueue.main.async {
                self.busyUtilityDeviceIDs.remove(deviceID)
                if let writeError {
                    self.actionBanner = ActionBanner(
                        icon: "exclamationmark.triangle.fill",
                        title: NSLocalizedString("err_screenshot_failed", comment: ""),
                        subtitle: writeError,
                        isError: true
                    )
                    return
                }
                
                let pasteboard = NSPasteboard.general
                pasteboard.clearContents()
                pasteboard.setData(data, forType: .png)
                pasteboard.writeObjects([image])
                
                if let savedURL {
                    self.actionBanner = ActionBanner(
                        icon: "photo.fill",
                        title: NSLocalizedString("status_screenshot_saved", comment: ""),
                        subtitle: savedURL.lastPathComponent,
                        isError: false,
                        revealURL: savedURL
                    )
                } else {
                    self.actionBanner = ActionBanner(
                        icon: "camera.viewfinder",
                        title: NSLocalizedString("status_screenshot_copied", comment: ""),
                        subtitle: resolvedName,
                        isError: false
                    )
                }
            }
        }
    }
    
    func handleFiles(_ urls: [URL], for device: Device) {
        guard let adbPath = adbPath, device.isAvailable, !urls.isEmpty else { return }
        guard !busyUtilityDeviceIDs.contains(device.id) else { return }
        
        let fileURLs = urls.filter { $0.isFileURL }
        guard !fileURLs.isEmpty else { return }
        
        busyUtilityDeviceIDs.insert(device.id)
        let serial = device.serial
        let deviceID = device.id
        let resolvedName = displayName(for: device)
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            var installedCount = 0
            var pushedCount = 0
            var lastName = ""
            var firstError: String? = nil
            
            for url in fileURLs {
                lastName = url.lastPathComponent
                if url.pathExtension.lowercased() == "apk" {
                    let result = self.runADBCommandResult(adbPath: adbPath, arguments: ["-s", serial, "install", "-r", url.path])
                    if result.exitCode == 0 && result.output.lowercased().contains("success") {
                        installedCount += 1
                    } else if firstError == nil {
                        let cleaned = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
                        firstError = cleaned.isEmpty ? NSLocalizedString("err_apk_install_failed", comment: "") : cleaned
                    }
                } else {
                    let result = self.runADBCommandResult(adbPath: adbPath, arguments: ["-s", serial, "push", url.path, "/sdcard/Download/"])
                    if result.exitCode == 0 {
                        pushedCount += 1
                    } else if firstError == nil {
                        let cleaned = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
                        firstError = cleaned.isEmpty ? NSLocalizedString("err_file_push_failed", comment: "") : cleaned
                    }
                }
            }
            
            DispatchQueue.main.async {
                self.busyUtilityDeviceIDs.remove(deviceID)
                if let firstError {
                    self.actionBanner = ActionBanner(
                        icon: "exclamationmark.triangle.fill",
                        title: NSLocalizedString("err_file_transfer_failed", comment: ""),
                        subtitle: firstError,
                        isError: true
                    )
                } else if installedCount == 1 && pushedCount == 0 {
                    self.actionBanner = ActionBanner(
                        icon: "shippingbox.fill",
                        title: String(format: NSLocalizedString("status_apk_installed_one", comment: ""), lastName),
                        subtitle: resolvedName
                    )
                } else if installedCount > 1 && pushedCount == 0 {
                    self.actionBanner = ActionBanner(
                        icon: "shippingbox.fill",
                        title: String(format: NSLocalizedString("status_apk_installed_many", comment: ""), installedCount),
                        subtitle: resolvedName
                    )
                } else if pushedCount == 1 && installedCount == 0 {
                    self.actionBanner = ActionBanner(
                        icon: "arrow.up.doc.fill",
                        title: String(format: NSLocalizedString("status_file_pushed_one", comment: ""), lastName),
                        subtitle: "/sdcard/Download/"
                    )
                } else {
                    let total = installedCount + pushedCount
                    self.actionBanner = ActionBanner(
                        icon: "checkmark.circle.fill",
                        title: String(format: NSLocalizedString("status_files_transferred_many", comment: ""), total),
                        subtitle: resolvedName
                    )
                }
            }
        }
    }
    
    func toggleDevicePower(for device: Device) {
        guard let adbPath = adbPath, device.isAvailable else { return }
        let serial = device.serial
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            _ = self?.runADBCommand(adbPath: adbPath, arguments: ["-s", serial, "shell", "input", "keyevent", "KEYCODE_POWER"])
        }
    }
    
    func openDeveloperSettings(for device: Device) {
        guard let adbPath = adbPath, device.isAvailable else { return }
        let serial = device.serial
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            _ = self?.runADBCommand(
                adbPath: adbPath,
                arguments: ["-s", serial, "shell", "am", "start", "-a", "android.settings.APPLICATION_DEVELOPMENT_SETTINGS"]
            )
        }
    }
    
    func rebootDevice(for device: Device) {
        guard let adbPath = adbPath, device.isAvailable else { return }
        stopAllSessions(for: device.id)
        let serial = device.serial
        let resolvedName = displayName(for: device)
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            _ = self?.runADBCommand(adbPath: adbPath, arguments: ["-s", serial, "reboot"])
            DispatchQueue.main.async {
                self?.actionBanner = ActionBanner(
                    icon: "arrow.clockwise",
                    title: String(format: NSLocalizedString("status_device_rebooting", comment: ""), resolvedName)
                )
                self?.refresh(isManual: true)
            }
        }
    }
    
    func switchToWireless(device: Device) {
        guard let adbPath = adbPath, device.isUSB, device.isAvailable else { return }
        guard !switchingToWirelessDeviceIDs.contains(device.id) else { return }
        
        switchingToWirelessDeviceIDs.insert(device.id)
        actionBanner = nil
        let serial = device.serial
        let deviceID = device.id
        let deviceName = displayName(for: device)
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            guard let ip = self.detectDeviceIPAddress(adbPath: adbPath, serial: serial) else {
                DispatchQueue.main.async {
                    self.switchingToWirelessDeviceIDs.remove(deviceID)
                    self.actionBanner = ActionBanner(
                        icon: "exclamationmark.triangle.fill",
                        title: NSLocalizedString("err_wireless_no_ip", comment: ""),
                        isError: true
                    )
                }
                return
            }
            
            _ = self.runADBCommand(adbPath: adbPath, arguments: ["-s", serial, "tcpip", "5555"])
            Thread.sleep(forTimeInterval: 1.0)
            
            let address = "\(ip):5555"
            var output = self.runADBCommand(adbPath: adbPath, arguments: ["connect", address]) ?? ""
            if !self.isADBConnectSuccess(output) {
                Thread.sleep(forTimeInterval: 1.0)
                output = self.runADBCommand(adbPath: adbPath, arguments: ["connect", address]) ?? ""
            }
            
            let succeeded = self.isADBConnectSuccess(output)
            let cleanedOutput = output.trimmingCharacters(in: .whitespacesAndNewlines)
            
            DispatchQueue.main.async {
                self.switchingToWirelessDeviceIDs.remove(deviceID)
                if succeeded {
                    self.recordRecentWirelessEndpoint(address: address, name: deviceName)
                    self.actionBanner = ActionBanner(
                        icon: "wifi",
                        title: NSLocalizedString("status_wireless_switched_title", comment: ""),
                        subtitle: String(format: NSLocalizedString("status_wireless_switched", comment: ""), address),
                        isError: false
                    )
                    self.refresh(isManual: true)
                } else {
                    self.actionBanner = ActionBanner(
                        icon: "exclamationmark.triangle.fill",
                        title: NSLocalizedString("err_wireless_connect_failed", comment: ""),
                        subtitle: cleanedOutput.isEmpty ? nil : cleanedOutput,
                        isError: true
                    )
                }
            }
        }
    }
    
    func connectWireless(address rawAddress: String, name: String? = nil, completion: ((Bool, String) -> Void)? = nil) {
        guard let adbPath = adbPath else {
            completion?(false, NSLocalizedString("err_adb_not_found", comment: ""))
            return
        }
        let normalized = normalizeWirelessAddress(rawAddress)
        guard !normalized.isEmpty else {
            completion?(false, NSLocalizedString("err_wireless_invalid_address", comment: ""))
            return
        }
        guard !isWirelessActionInProgress else { return }
        
        isWirelessActionInProgress = true
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let output = self.runADBCommand(adbPath: adbPath, arguments: ["connect", normalized]) ?? ""
            let succeeded = self.isADBConnectSuccess(output)
            let cleaned = output.trimmingCharacters(in: .whitespacesAndNewlines)
            
            DispatchQueue.main.async {
                self.isWirelessActionInProgress = false
                if succeeded {
                    self.recordRecentWirelessEndpoint(address: normalized, name: name)
                    self.refresh(isManual: true)
                    let message = String(format: NSLocalizedString("status_wireless_connected", comment: ""), normalized)
                    completion?(true, message)
                } else {
                    let message = cleaned.isEmpty
                        ? NSLocalizedString("err_wireless_connect_failed", comment: "")
                        : cleaned
                    completion?(false, message)
                }
            }
        }
    }
    
    func pairWireless(address rawAddress: String, code rawCode: String, completion: ((Bool, String) -> Void)? = nil) {
        guard let adbPath = adbPath else {
            completion?(false, NSLocalizedString("err_adb_not_found", comment: ""))
            return
        }
        let address = rawAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        let code = rawCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !address.isEmpty, address.contains(":"), !code.isEmpty else {
            completion?(false, NSLocalizedString("err_wireless_invalid_pair", comment: ""))
            return
        }
        guard !isWirelessActionInProgress else { return }
        
        isWirelessActionInProgress = true
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let output = self.runADBCommand(adbPath: adbPath, arguments: ["pair", address, code]) ?? ""
            let lower = output.lowercased()
            let succeeded = lower.contains("successfully paired")
            let cleaned = output.trimmingCharacters(in: .whitespacesAndNewlines)
            
            DispatchQueue.main.async {
                self.isWirelessActionInProgress = false
                if succeeded {
                    self.refresh(isManual: true)
                    completion?(true, NSLocalizedString("status_wireless_paired", comment: ""))
                } else {
                    let message = cleaned.isEmpty
                        ? NSLocalizedString("err_wireless_pair_failed", comment: "")
                        : cleaned
                    completion?(false, message)
                }
            }
        }
    }
    
    func disconnectWireless(device: Device) {
        guard let adbPath = adbPath, device.isWireless else { return }
        stopAllSessions(for: device.id)
        let serial = device.serial
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            _ = self.runADBCommand(adbPath: adbPath, arguments: ["disconnect", serial])
            DispatchQueue.main.async {
                self.refresh(isManual: true)
            }
        }
    }
    
    func removeRecentWirelessEndpoint(_ address: String) {
        recentWirelessEndpoints.removeAll { $0.address == address }
        persistRecentWirelessEndpoints()
    }
    
    private func recordRecentWirelessEndpoint(address: String, name: String?) {
        let existingName = recentWirelessEndpoints.first(where: { $0.address == address })?.name
        recentWirelessEndpoints.removeAll { $0.address == address }
        recentWirelessEndpoints.insert(WirelessEndpoint(address: address, name: name ?? existingName), at: 0)
        if recentWirelessEndpoints.count > 5 {
            recentWirelessEndpoints = Array(recentWirelessEndpoints.prefix(5))
        }
        persistRecentWirelessEndpoints()
    }
    
    private func persistRecentWirelessEndpoints() {
        guard let data = try? JSONEncoder().encode(recentWirelessEndpoints) else { return }
        UserDefaults.standard.set(data, forKey: Self.wirelessEndpointsDefaultsKey)
    }
    
    private func loadRecentWirelessEndpoints() {
        guard let data = UserDefaults.standard.data(forKey: Self.wirelessEndpointsDefaultsKey),
              let decoded = try? JSONDecoder().decode([WirelessEndpoint].self, from: data) else {
            return
        }
        recentWirelessEndpoints = decoded
    }
    
    private func normalizeWirelessAddress(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains(" ") else { return "" }
        if trimmed.contains(":") {
            return trimmed
        }
        return "\(trimmed):5555"
    }
    
    private func isADBConnectSuccess(_ output: String) -> Bool {
        let lower = output.lowercased()
        return lower.contains("connected to") && !lower.contains("cannot connect") && !lower.contains("failed to connect")
    }
    
    private func detectDeviceIPAddress(adbPath: String, serial: String) -> String? {
        if let routeOutput = runADBCommand(adbPath: adbPath, arguments: ["-s", serial, "shell", "ip", "route"]) {
            for line in routeOutput.components(separatedBy: .newlines) {
                let tokens = line.components(separatedBy: .whitespacesAndTabs).filter { !$0.isEmpty }
                if let srcIndex = tokens.firstIndex(of: "src"), srcIndex + 1 < tokens.count {
                    let ip = tokens[srcIndex + 1]
                    if isUsableLANIPv4(ip) {
                        return ip
                    }
                }
            }
        }
        
        if let addrOutput = runADBCommand(adbPath: adbPath, arguments: ["-s", serial, "shell", "ip", "-f", "inet", "addr", "show", "wlan0"]) {
            for line in addrOutput.components(separatedBy: .newlines) {
                let tokens = line.components(separatedBy: .whitespacesAndTabs).filter { !$0.isEmpty }
                if let inetIndex = tokens.firstIndex(of: "inet"), inetIndex + 1 < tokens.count {
                    let ip = tokens[inetIndex + 1].components(separatedBy: "/").first ?? ""
                    if isUsableLANIPv4(ip) {
                        return ip
                    }
                }
            }
        }
        
        return nil
    }
    
    private func isUsableLANIPv4(_ candidate: String) -> Bool {
        let octets = candidate.split(separator: ".")
        guard octets.count == 4, octets.allSatisfy({ UInt8($0) != nil }) else { return false }
        return !candidate.hasPrefix("127.") && !candidate.hasPrefix("169.254.")
    }
    
    func fetchDisplays(for device: Device, force: Bool = false) {
        guard device.isAvailable else { return }
        if !force, let cached = displaysByDevice[device.id], !cached.isEmpty {
            return
        }
        guard !loadingDisplaysForDevice.contains(device.id) else { return }
        guard let scrcpy = scrcpyPath else { return }
        
        loadingDisplaysForDevice.insert(device.id)
        let env = scrcpyEnvironment()
        let serial = device.serial
        let deviceID = device.id
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let output = self.runCommandOutput(executablePath: scrcpy, arguments: ["-s", serial, "--list-displays"], environment: env) ?? ""
            let displays = self.parseScrcpyDisplays(output)
            
            DispatchQueue.main.async {
                self.loadingDisplaysForDevice.remove(deviceID)
                self.displaysByDevice[deviceID] = displays
            }
        }
    }
    
    private func makeOutputURL(for device: Device, extension fileExtension: String) -> URL? {
        let scrnyDir = settings.resolvedRecordingsDirectory
        
        do {
            try FileManager.default.createDirectory(at: scrnyDir, withIntermediateDirectories: true)
        } catch {
            return nil
        }
        
        let sanitized = displayName(for: device)
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "_")
        let baseName = sanitized.isEmpty ? "Device" : sanitized
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let timestamp = formatter.string(from: Date())
        
        return scrnyDir.appendingPathComponent("\(baseName)_\(timestamp).\(fileExtension)")
    }
    
    private func parseScrcpyDisplays(_ output: String) -> [DeviceDisplay] {
        var displays: [DeviceDisplay] = []
        let prefix = "--display-id="
        
        for line in output.components(separatedBy: .newlines) {
            guard let range = line.range(of: prefix) else { continue }
            let remainder = String(line[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            let parts = remainder.components(separatedBy: .whitespacesAndTabs).filter { !$0.isEmpty }
            guard let id = parts.first, !id.isEmpty else { continue }
            let details = parts.dropFirst().joined(separator: " ")
            if !displays.contains(where: { $0.id == id }) {
                displays.append(DeviceDisplay(id: id, details: details))
            }
        }
        return displays
    }
    
    func fetchInstalledApps(for device: Device, force: Bool = false) {
        guard device.isAvailable else { return }
        if !force, let cached = installedAppsByDevice[device.id], !cached.isEmpty {
            return
        }
        guard !loadingAppsForDevice.contains(device.id) else { return }
        
        loadingAppsForDevice.insert(device.id)
        let scrcpy = scrcpyPath
        let adb = adbPath
        let env = scrcpyEnvironment()
        let serial = device.serial
        let deviceID = device.id
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            var apps: [InstalledApp] = []
            if let scrcpy {
                if let output = self.runCommandOutput(executablePath: scrcpy, arguments: ["-s", serial, "--list-apps"], environment: env) {
                    apps = self.parseScrcpyApps(output)
                }
            }
            
            if apps.isEmpty, let adb {
                let userOutput = self.runADBCommand(adbPath: adb, arguments: ["-s", serial, "shell", "pm", "list", "packages", "-3"]) ?? ""
                let systemOutput = self.runADBCommand(adbPath: adb, arguments: ["-s", serial, "shell", "pm", "list", "packages", "-s"]) ?? ""
                apps = self.parseADBPackages(userOutput: userOutput, systemOutput: systemOutput)
            }
            
            DispatchQueue.main.async {
                self.loadingAppsForDevice.remove(deviceID)
                self.installedAppsByDevice[deviceID] = apps
            }
        }
    }
    
    private func scrcpyEnvironment() -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        var pathEnv = env["PATH"] ?? ""
        let additionalPaths = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin"]
        if let adbPath = adbPath {
            let adbDir = URL(fileURLWithPath: adbPath).deletingLastPathComponent().path
            pathEnv = "\(adbDir):\(pathEnv)"
            env["ADB"] = adbPath
        }
        for path in additionalPaths {
            if !pathEnv.contains(path) {
                pathEnv = "\(path):\(pathEnv)"
            }
        }
        env["PATH"] = pathEnv
        return env
    }
    
    private func runCommandOutput(executablePath: String, arguments: [String], environment: [String: String]? = nil) -> String? {
        let process = Process()
        let pipe = Pipe()
        
        process.standardOutput = pipe
        process.standardError = pipe
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments
        if let environment {
            process.environment = environment
        }
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)
        } catch {
            return nil
        }
    }
    
    private func parseScrcpyApps(_ output: String) -> [InstalledApp] {
        var appsByPackage: [String: InstalledApp] = [:]
        for line in output.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            let isSystem: Bool
            if trimmed.hasPrefix("* ") {
                isSystem = true
            } else if trimmed.hasPrefix("- ") {
                isSystem = false
            } else {
                continue
            }
            
            let remainder = String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespacesAndNewlines)
            guard let lastSpaceRange = remainder.rangeOfCharacter(from: .whitespacesAndTabs, options: .backwards) else {
                continue
            }
            
            let packageName = String(remainder[lastSpaceRange.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            let rawName = String(remainder[..<lastSpaceRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !packageName.isEmpty, packageName.contains(".") else { continue }
            
            let displayName = rawName.isEmpty ? packageName : rawName
            appsByPackage[packageName] = InstalledApp(name: displayName, packageName: packageName, isSystem: isSystem)
        }
        
        return appsByPackage.values.sorted { lhs, rhs in
            if lhs.isSystem != rhs.isSystem {
                return !lhs.isSystem
            }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }
    
    private func parseADBPackages(userOutput: String, systemOutput: String) -> [InstalledApp] {
        var appsByPackage: [String: InstalledApp] = [:]
        
        func ingest(_ output: String, isSystem: Bool) {
            for line in output.components(separatedBy: .newlines) {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                guard trimmed.hasPrefix("package:") else { continue }
                let pkg = String(trimmed.dropFirst("package:".count)).trimmingCharacters(in: .whitespacesAndNewlines)
                guard !pkg.isEmpty else { continue }
                appsByPackage[pkg] = InstalledApp(name: pkg, packageName: pkg, isSystem: isSystem)
            }
        }
        
        ingest(systemOutput, isSystem: true)
        ingest(userOutput, isSystem: false)
        
        return appsByPackage.values.sorted { lhs, rhs in
            if lhs.isSystem != rhs.isSystem {
                return !lhs.isSystem
            }
            return lhs.packageName.localizedCaseInsensitiveCompare(rhs.packageName) == .orderedAscending
        }
    }
    
    func saveProfile(name: String, configuration: LaunchConfiguration) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        if let existingIndex = profiles.firstIndex(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            profiles[existingIndex].name = trimmed
            profiles[existingIndex].configuration = configuration
        } else {
            profiles.append(LaunchProfile(name: trimmed, configuration: configuration))
        }
        persistProfiles()
    }
    
    @discardableResult
    func createProfile(
        name: String,
        iconName: String = "bookmark.fill",
        configuration: LaunchConfiguration = LaunchConfiguration()
    ) -> LaunchProfile {
        let profile = LaunchProfile(name: name, iconName: iconName, configuration: configuration)
        profiles.append(profile)
        persistProfiles()
        return profile
    }
    
    func updateProfile(_ profile: LaunchProfile) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        if let assignedHotkey = profile.hotkey {
            for otherIndex in profiles.indices where profiles[otherIndex].id != profile.id {
                if profiles[otherIndex].hotkey == assignedHotkey {
                    profiles[otherIndex].hotkey = nil
                }
            }
        }
        profiles[index] = profile
        persistProfiles()
    }
    
    func updateProfile(_ profileID: UUID, configuration: LaunchConfiguration) {
        guard let index = profiles.firstIndex(where: { $0.id == profileID }) else { return }
        profiles[index].configuration = configuration
        persistProfiles()
    }
    
    @discardableResult
    func duplicateProfile(_ profileID: UUID) -> LaunchProfile? {
        guard let index = profiles.firstIndex(where: { $0.id == profileID }) else { return nil }
        let source = profiles[index]
        let copyName = String(format: NSLocalizedString("profile_copy_name_format", comment: ""), source.name)
        let duplicate = LaunchProfile(name: copyName, iconName: source.iconName, hotkey: nil, configuration: source.configuration)
        profiles.insert(duplicate, at: index + 1)
        persistProfiles()
        return duplicate
    }
    
    func moveProfile(_ profileID: UUID, offset: Int) {
        guard let index = profiles.firstIndex(where: { $0.id == profileID }) else { return }
        let target = index + offset
        guard target >= 0 && target < profiles.count else { return }
        let item = profiles.remove(at: index)
        profiles.insert(item, at: target)
        persistProfiles()
    }
    
    func deleteProfile(_ profileID: UUID) {
        profiles.removeAll { $0.id == profileID }
        settings.clearAutoLaunchReferences(to: profileID)
        persistProfiles()
    }
    
    func launchProfileOnPreferredDevice(_ profileID: UUID) {
        guard let profile = profiles.first(where: { $0.id == profileID }) else { return }
        if let selectedID = selectedDeviceID,
           let selected = availableDevices.first(where: { $0.id == selectedID }) {
            launchProfile(profile, for: selected)
        } else if let first = availableDevices.first {
            launchProfile(profile, for: first)
        }
    }
    
    private func syncHotkeys() {
        hotkeyManager.sync(profiles: profiles) { [weak self] profileID in
            self?.launchProfileOnPreferredDevice(profileID)
        }
    }
    
    private func persistProfiles() {
        guard let data = try? JSONEncoder().encode(profiles) else { return }
        UserDefaults.standard.set(data, forKey: Self.profilesDefaultsKey)
        syncHotkeys()
    }
    
    private func loadProfiles() {
        guard let data = UserDefaults.standard.data(forKey: Self.profilesDefaultsKey),
              let decoded = try? JSONDecoder().decode([LaunchProfile].self, from: data) else {
            return
        }
        profiles = decoded
    }
    
    func launchSelectedDevice() {
        guard let selectedID = selectedDeviceID,
              let device = devices.first(where: { $0.id == selectedID }) else {
            if let firstDevice = devices.first {
                launchScrcpy(for: firstDevice)
            }
            return
        }
        launchScrcpy(for: device)
    }
    
    func stopSelectedDevice() {
        guard let selectedID = selectedDeviceID,
              let device = devices.first(where: { $0.id == selectedID }) else {
            return
        }
        stopScrcpy(for: device)
    }
    
    private func findADBPath(customPath: String) -> String? {
        let trimmedCustom = (customPath.trimmingCharacters(in: .whitespacesAndNewlines) as NSString).expandingTildeInPath
        if !trimmedCustom.isEmpty, FileManager.default.isExecutableFile(atPath: trimmedCustom) {
            return trimmedCustom
        }
        
        let standardPaths = [
            "/opt/homebrew/bin/adb",
            "/usr/local/bin/adb",
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Android/sdk/platform-tools/adb").path
        ]
        
        for path in standardPaths {
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }
        
        if let pathFromWhich = self.runShellCommand("which adb")?.trimmingCharacters(in: .whitespacesAndNewlines),
           !pathFromWhich.isEmpty,
           pathFromWhich.starts(with: "/") {
            return pathFromWhich
        }
        
        return nil
    }
    
    private func findScrcpyPath(customPath: String) -> String? {
        let trimmedCustom = (customPath.trimmingCharacters(in: .whitespacesAndNewlines) as NSString).expandingTildeInPath
        if !trimmedCustom.isEmpty, FileManager.default.isExecutableFile(atPath: trimmedCustom) {
            return trimmedCustom
        }
        
        let standardPaths = [
            "/opt/homebrew/bin/scrcpy",
            "/usr/local/bin/scrcpy"
        ]
        
        for path in standardPaths {
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }
        
        if let pathFromWhich = self.runShellCommand("which scrcpy")?.trimmingCharacters(in: .whitespacesAndNewlines),
           !pathFromWhich.isEmpty,
           pathFromWhich.starts(with: "/") {
            return pathFromWhich
        }
        
        return nil
    }
    
    private func detectADBVersion(adbPath: String) -> String? {
        guard let output = runADBCommand(adbPath: adbPath, arguments: ["version"]) else { return nil }
        for line in output.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.lowercased().hasPrefix("version ") {
                return String(trimmed.dropFirst("version ".count))
            }
        }
        return output.components(separatedBy: .newlines).first?.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func detectScrcpyVersion(scrcpyPath: String) -> String? {
        guard let output = runCommandOutput(executablePath: scrcpyPath, arguments: ["--version"]) else { return nil }
        guard let firstLine = output.components(separatedBy: .newlines).first?.trimmingCharacters(in: .whitespacesAndNewlines) else {
            return nil
        }
        let tokens = firstLine.components(separatedBy: .whitespacesAndTabs).filter { !$0.isEmpty }
        if tokens.count >= 2, tokens[0].lowercased() == "scrcpy" {
            return tokens[1]
        }
        return firstLine
    }
    
    private func fetchDevices(adbPath: String, isManual: Bool) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let output = self.runADBCommand(adbPath: adbPath, arguments: ["devices", "-l"])
            
            DispatchQueue.main.async {
                self.isCurrentlyFetching = false
                if self.isChecking {
                    self.isChecking = false
                }
                
                if let output = output {
                    let parsed = self.parseDevices(output)
                    
                    for device in parsed {
                        self.settings.rememberDevice(device)
                    }
                    
                    let currentAvailableIDs = Set(parsed.filter(\.isAvailable).map(\.id))
                    if self.hasCompletedInitialDeviceScan {
                        let newlyConnectedIDs = currentAvailableIDs.subtracting(self.previouslyConnectedDeviceIDs)
                        for device in parsed where newlyConnectedIDs.contains(device.id) {
                            if let profileID = self.settings.autoLaunchProfilesByDevice[device.id],
                               let profile = self.profiles.first(where: { $0.id == profileID }),
                               self.sessions(for: device.id).isEmpty {
                                self.launchProfile(profile, for: device)
                            }
                        }
                    } else {
                        self.hasCompletedInitialDeviceScan = true
                    }
                    self.previouslyConnectedDeviceIDs = currentAvailableIDs
                    
                    if self.devices != parsed {
                        self.devices = parsed
                        
                        if let selected = self.selectedDeviceID, !parsed.contains(where: { $0.id == selected }) {
                            self.selectedDeviceID = nil
                        }
                        
                        if self.selectedDeviceID == nil, let firstDevice = parsed.first {
                            self.selectedDeviceID = firstDevice.id
                        }
                    }
                    
                    if self.errorMessage != nil {
                        self.errorMessage = nil
                    }
                } else {
                    let newError = NSLocalizedString("err_failed_to_run_adb", comment: "")
                    if self.errorMessage != newError {
                        self.errorMessage = newError
                    }
                }
            }
        }
    }
    
    private func runADBCommand(adbPath: String, arguments: [String]) -> String? {
        let result = runADBCommandResult(adbPath: adbPath, arguments: arguments)
        return result.exitCode >= 0 ? result.output : nil
    }
    
    private func runADBCommandResult(adbPath: String, arguments: [String]) -> (exitCode: Int32, output: String) {
        let process = Process()
        let pipe = Pipe()
        
        process.standardOutput = pipe
        process.standardError = pipe
        process.executableURL = URL(fileURLWithPath: adbPath)
        process.arguments = arguments
        
        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return (process.terminationStatus, String(data: data, encoding: .utf8) ?? "")
        } catch {
            return (-1, "")
        }
    }
    
    private func runADBCommandData(adbPath: String, arguments: [String]) -> Data? {
        let process = Process()
        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe
        process.executableURL = URL(fileURLWithPath: adbPath)
        process.arguments = arguments
        
        do {
            try process.run()
            let data = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return process.terminationStatus == 0 ? data : nil
        } catch {
            return nil
        }
    }
    
    private func runShellCommand(_ command: String) -> String? {
        let process = Process()
        let pipe = Pipe()
        
        process.standardOutput = pipe
        process.standardError = pipe
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-l", "-c", command]
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)
        } catch {
            return nil
        }
    }
    
    private func parseDevices(_ output: String) -> [Device] {
        var newDevices: [Device] = []
        let lines = output.components(separatedBy: .newlines)
        
        for line in lines.dropFirst() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }
            
            let parts = trimmed.components(separatedBy: .whitespacesAndTabs).filter { !$0.isEmpty }
            if parts.count >= 1 {
                let serial = parts[0]
                let status = parts.count > 1 ? parts[1] : "unknown"
                
                var model: String? = nil
                for part in parts {
                    if part.hasPrefix("model:") {
                        model = part.replacingOccurrences(of: "model:", with: "")
                        break
                    }
                }
                
                newDevices.append(Device(id: serial, serial: serial, status: status, model: model))
            }
        }
        
        return newDevices
    }
}

extension CharacterSet {
    static var whitespacesAndTabs: CharacterSet {
        return CharacterSet(charactersIn: " \t")
    }
}
