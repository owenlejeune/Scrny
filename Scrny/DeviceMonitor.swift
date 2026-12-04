import SwiftUI
import Combine

class DeviceMonitor: ObservableObject {
    @Published var adbPath: String? = nil
    @Published var scrcpyPath: String? = nil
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
    @Published var lastRecordingURL: URL? = nil
    var deviceOptions: [String: DeviceOptions] = [:]
    private var runningProcesses: [UUID: Process] = [:]
    
    private static let profilesDefaultsKey = "scrny_launch_profiles"
    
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
    private var isCurrentlyFetching = false
    
    init() {
        loadProfiles()
        refresh()
        setupTimer()
    }
    
    func sessions(for deviceID: String) -> [ScrcpySession] {
        activeSessions.filter { $0.deviceID == deviceID }
    }
    
    private func setupTimer() {
        timer = Timer.publish(every: 5.0, on: .main, in: .common)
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
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            let adb = self.findADBPath()
            let scrcpy = self.findScrcpyPath()
            
            DispatchQueue.main.async {
                if self.adbPath != adb {
                    self.adbPath = adb
                }
                if self.scrcpyPath != scrcpy {
                    self.scrcpyPath = scrcpy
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
        let recordingURL = config.recordSession ? makeRecordingURL(for: device, format: config.recordFormat) : nil
        
        let process = Process()
        process.executableURL = URL(fileURLWithPath: scrcpyPath)
        
        var args = ["-s", device.serial]
        args.append(contentsOf: config.scrcpyArguments(recordingPath: recordingURL?.path))
        
        let windowTitle: String
        if let label {
            windowTitle = existingCount > 0
                ? String(format: NSLocalizedString("window_title_labeled_numbered", comment: ""), device.shortName, label, existingCount + 1)
                : String(format: NSLocalizedString("window_title_labeled", comment: ""), device.shortName, label)
        } else if config.isCameraMode || config.newDisplay || config.resolvedStartAppPackage != nil || config.displayId != "default" {
            windowTitle = existingCount > 0
                ? String(format: NSLocalizedString("window_title_labeled_numbered", comment: ""), device.shortName, sessionLabel, existingCount + 1)
                : String(format: NSLocalizedString("window_title_labeled", comment: ""), device.shortName, sessionLabel)
        } else if existingCount > 0 {
            windowTitle = String(format: NSLocalizedString("window_title_numbered", comment: ""), device.shortName, existingCount + 1)
        } else {
            windowTitle = device.shortName
        }
        args.append(contentsOf: ["--window-title", windowTitle])
        
        process.arguments = args
        process.environment = scrcpyEnvironment()
        
        let session = ScrcpySession(
            deviceID: device.id,
            deviceName: device.shortName,
            label: sessionLabel,
            recordingURL: recordingURL
        )
        let sessionID = session.id
        
        process.terminationHandler = { [weak self] _ in
            DispatchQueue.main.async {
                self?.runningProcesses.removeValue(forKey: sessionID)
                self?.activeSessions.removeAll { $0.id == sessionID }
                if let recordingURL, FileManager.default.fileExists(atPath: recordingURL.path) {
                    self?.lastRecordingURL = recordingURL
                }
            }
        }
        
        do {
            try process.run()
            runningProcesses[sessionID] = process
            activeSessions.append(session)
        } catch {
            print("Failed to launch scrcpy: \(error)")
        }
    }
    
    func launchProfile(_ profile: LaunchProfile, for device: Device) {
        launchScrcpy(for: device, configuration: profile.configuration, label: profile.name)
    }
    
    func stopSession(_ sessionID: UUID) {
        if let process = runningProcesses[sessionID] {
            process.terminate()
        }
    }
    
    func stopScrcpy(for device: Device) {
        stopAllSessions(for: device.id)
    }
    
    func stopAllSessions(for deviceID: String) {
        let matchingIDs = activeSessions.filter { $0.deviceID == deviceID }.map(\.id)
        for id in matchingIDs {
            runningProcesses[id]?.terminate()
        }
    }
    
    func stopAllSessions() {
        for process in runningProcesses.values {
            process.terminate()
        }
    }
    
    func dismissLastRecording() {
        lastRecordingURL = nil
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
    
    private func makeRecordingURL(for device: Device, format: String) -> URL? {
        let moviesDir = FileManager.default.urls(for: .moviesDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Movies")
        let scrnyDir = moviesDir.appendingPathComponent("Scrny", isDirectory: true)
        
        do {
            try FileManager.default.createDirectory(at: scrnyDir, withIntermediateDirectories: true)
        } catch {
            return nil
        }
        
        let sanitized = device.shortName
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "_")
        let baseName = sanitized.isEmpty ? "Device" : sanitized
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let timestamp = formatter.string(from: Date())
        let ext = format == "mkv" ? "mkv" : "mp4"
        
        return scrnyDir.appendingPathComponent("\(baseName)_\(timestamp).\(ext)")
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
    
    func updateProfile(_ profileID: UUID, configuration: LaunchConfiguration) {
        guard let index = profiles.firstIndex(where: { $0.id == profileID }) else { return }
        profiles[index].configuration = configuration
        persistProfiles()
    }
    
    func deleteProfile(_ profileID: UUID) {
        profiles.removeAll { $0.id == profileID }
        persistProfiles()
    }
    
    private func persistProfiles() {
        guard let data = try? JSONEncoder().encode(profiles) else { return }
        UserDefaults.standard.set(data, forKey: Self.profilesDefaultsKey)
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
    
    private func findADBPath() -> String? {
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
    
    private func findScrcpyPath() -> String? {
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
        let process = Process()
        let pipe = Pipe()
        
        process.standardOutput = pipe
        process.standardError = pipe
        process.executableURL = URL(fileURLWithPath: adbPath)
        process.arguments = arguments
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)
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
