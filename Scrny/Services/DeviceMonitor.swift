import Foundation
import Observation

@Observable
final class DeviceMonitor {
    let settings: AppSettings
    let profileStore: ProfileStore
    
    private let adbService = ADBService()
    private let scrcpyService = ScrcpyService()
    private let deviceTracker = ADBDeviceTracker()
    
    private static let wirelessEndpointsDefaultsKey = "scrny_recent_wireless_endpoints"
    
    var adbPath: String? = nil
    var scrcpyPath: String? = nil
    var adbVersion: String? = nil
    var scrcpyVersion: String? = nil
    var devices: [Device] = []
    var isChecking: Bool = false
    var errorMessage: String? = nil
    
    var selectedDeviceID: String? = nil
    var activeSessions: [ScrcpySession] = []
    var installedAppsByDevice: [String: [InstalledApp]] = [:]
    var loadingAppsForDevice: Set<String> = []
    var displaysByDevice: [String: [DeviceDisplay]] = [:]
    var loadingDisplaysForDevice: Set<String> = []
    var recentWirelessEndpoints: [WirelessEndpoint] = []
    var switchingToWirelessDeviceIDs: Set<String> = []
    var busyUtilityDeviceIDs: Set<String> = []
    var isWirelessActionInProgress: Bool = false
    var actionBanner: ActionBanner? = nil
    
    private var deviceOptionsCache: [String: DeviceOptions] = [:]
    private var pollingTask: Task<Void, Never>?
    private var binaryDebounceTask: Task<Void, Never>?
    private var isCurrentlyFetching = false
    private var hasProbedBinaries = false
    private var hasCompletedInitialDeviceScan = false
    private var previouslyConnectedDeviceIDs: Set<String> = []
    
    var profiles: [LaunchProfile] {
        profileStore.profiles
    }
    
    var emulators: [Device] {
        devices.filter { $0.isEmulator }
    }
    
    var physicalDevices: [Device] {
        devices.filter { !$0.isEmulator }
    }
    
    var availableDevices: [Device] {
        devices.filter { $0.isAvailable }
    }
    
    init(settings: AppSettings = AppSettings(), profileStore: ProfileStore = ProfileStore()) {
        self.settings = settings
        self.profileStore = profileStore
        loadRecentWirelessEndpoints()
        
        profileStore.configureHotkeyHandler { [weak self] profileID in
            self?.launchProfileOnPreferredDevice(profileID)
        }
        
        settings.onPollingIntervalChanged = { [weak self] interval in
            self?.startPolling(interval: interval)
        }
        settings.onBinaryPathsChanged = { [weak self] in
            self?.scheduleBinaryRescan()
        }
        
        refresh(isManual: true)
        startPolling(interval: settings.pollingInterval)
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
    
    func preferredDevice(matching deviceID: String? = nil) -> Device? {
        if let deviceID, let match = availableDevices.first(where: { $0.id == deviceID }) {
            return match
        }
        if let selectedID = selectedDeviceID,
           let selected = availableDevices.first(where: { $0.id == selectedID }) {
            return selected
        }
        return availableDevices.first
    }
    
    func options(for deviceID: String) -> DeviceOptions {
        if let existing = deviceOptionsCache[deviceID] {
            return existing
        }
        let created = DeviceOptions(deviceId: deviceID)
        deviceOptionsCache[deviceID] = created
        return created
    }
    
    func dismissActionBanner() {
        actionBanner = nil
    }
    
    func refresh(isManual: Bool = false) {
        guard !isCurrentlyFetching else { return }
        isCurrentlyFetching = true
        if isManual {
            isChecking = true
        }
        
        let shouldProbeBinaries = isManual || !hasProbedBinaries
        let customADB = settings.customADBPath
        let customScrcpy = settings.customScrcpyPath
        
        Task { [weak self] in
            guard let self else { return }
            defer {
                self.isCurrentlyFetching = false
                if self.isChecking { self.isChecking = false }
            }
            
            if shouldProbeBinaries {
                async let foundADB = adbService.findExecutable(customPath: customADB)
                async let foundScrcpy = scrcpyService.findExecutable(customPath: customScrcpy)
                let (adb, scrcpy) = await (foundADB, foundScrcpy)
                
                hasProbedBinaries = true
                let adbChanged = adbPath != adb
                let scrcpyChanged = scrcpyPath != scrcpy
                if adbChanged { adbPath = adb }
                if scrcpyChanged { scrcpyPath = scrcpy }
                
                if let adb {
                    if isManual || adbChanged || adbVersion == nil {
                        adbVersion = await adbService.detectVersion(adbPath: adb)
                    }
                    deviceTracker.start(adbPath: adb) { [weak self] in
                        Task { @MainActor [weak self] in
                            self?.refresh(isManual: false)
                        }
                    }
                } else {
                    adbVersion = nil
                    deviceTracker.stop()
                }
                
                if let scrcpy {
                    if isManual || scrcpyChanged || scrcpyVersion == nil {
                        scrcpyVersion = await scrcpyService.detectVersion(scrcpyPath: scrcpy)
                    }
                } else {
                    scrcpyVersion = nil
                }
            }
            
            guard let currentADB = adbPath else {
                if !devices.isEmpty { devices = [] }
                return
            }
            
            if let parsed = await adbService.fetchDevices(adbPath: currentADB) {
                applyParsedDevices(parsed)
                if errorMessage != nil { errorMessage = nil }
            } else {
                let newError = NSLocalizedString("err_failed_to_run_adb", comment: "")
                if errorMessage != newError { errorMessage = newError }
            }
        }
    }
    
    func launchScrcpy(
        for device: Device,
        configuration: LaunchConfiguration? = nil,
        label: String? = nil
    ) {
        guard let scrcpyPath, device.isAvailable else { return }
        
        let config = configuration ?? options(for: device.id).config
        let resolvedName = displayName(for: device)
        let recordingURL = config.recordSession
            ? OutputFileNaming.makeURL(
                directory: settings.resolvedRecordingsDirectory,
                deviceName: resolvedName,
                extension: config.recordFormat.rawValue
            )
            : nil
        
        let result = scrcpyService.launchSession(
            scrcpyPath: scrcpyPath,
            adbPath: adbPath,
            device: device,
            deviceName: resolvedName,
            config: config,
            label: label,
            existingCount: sessions(for: device.id).count,
            recordingURL: recordingURL
        ) { [weak self] info in
            self?.handleSessionTerminated(info, deviceName: resolvedName)
        }
        
        switch result {
        case .success(let session):
            activeSessions.append(session)
        case .failure(let failure):
            let fullLog = ScrcpyParser.buildDiagnosticLog(
                command: failure.commandSummary,
                exitCode: -1,
                output: failure.error.localizedDescription
            )
            actionBanner = ActionBanner(
                icon: "exclamationmark.triangle.fill",
                title: String(format: NSLocalizedString("err_session_failed_title", comment: ""), resolvedName),
                subtitle: failure.error.localizedDescription,
                isError: true,
                copyLogText: fullLog
            )
        }
    }
    
    func launchProfile(_ profile: LaunchProfile, for device: Device) {
        launchScrcpy(for: device, configuration: profile.configuration, label: profile.name)
    }
    
    func launchProfileOnPreferredDevice(_ profileID: UUID) {
        guard let profile = profiles.first(where: { $0.id == profileID }),
              let target = preferredDevice() else { return }
        launchProfile(profile, for: target)
    }
    
    func stopSession(_ sessionID: UUID) {
        scrcpyService.stopSession(sessionID)
    }
    
    func stopAllSessions(for deviceID: String) {
        let matchingIDs = activeSessions.filter { $0.deviceID == deviceID }.map(\.id)
        scrcpyService.stopSessions(matchingIDs)
    }
    
    func stopAllSessions() {
        scrcpyService.stopAll()
    }
    
    func prepareForTermination() {
        pollingTask?.cancel()
        binaryDebounceTask?.cancel()
        deviceTracker.stop()
        for options in deviceOptionsCache.values {
            options.flushPendingSave()
        }
        if !settings.keepSessionsOnQuit {
            scrcpyService.stopAll()
        }
    }
    
    func saveProfile(name: String, configuration: LaunchConfiguration) {
        profileStore.save(name: name, configuration: configuration)
    }
    
    @discardableResult
    func createProfile(
        name: String,
        iconName: String = "bookmark.fill",
        configuration: LaunchConfiguration = LaunchConfiguration()
    ) -> LaunchProfile {
        profileStore.create(name: name, iconName: iconName, configuration: configuration)
    }
    
    func updateProfile(_ profile: LaunchProfile) {
        profileStore.update(profile)
    }
    
    func updateProfile(_ profileID: UUID, configuration: LaunchConfiguration) {
        profileStore.update(profileID, configuration: configuration)
    }
    
    @discardableResult
    func duplicateProfile(_ profileID: UUID) -> LaunchProfile? {
        profileStore.duplicate(profileID)
    }
    
    func moveProfile(_ profileID: UUID, offset: Int) {
        profileStore.move(profileID, offset: offset)
    }
    
    func deleteProfile(_ profileID: UUID) {
        profileStore.delete(profileID)
        settings.clearAutoLaunchReferences(to: profileID)
    }
    
    func fetchInstalledApps(for device: Device, force: Bool = false) {
        guard device.isAvailable else { return }
        if !force, let cached = installedAppsByDevice[device.id], !cached.isEmpty { return }
        guard !loadingAppsForDevice.contains(device.id) else { return }
        
        loadingAppsForDevice.insert(device.id)
        let currentScrcpy = scrcpyPath
        let currentADB = adbPath
        let serial = device.serial
        let deviceID = device.id
        
        Task { [weak self] in
            guard let self else { return }
            let apps = await scrcpyService.fetchInstalledApps(
                scrcpyPath: currentScrcpy,
                adbPath: currentADB,
                serial: serial,
                adbService: adbService
            )
            loadingAppsForDevice.remove(deviceID)
            installedAppsByDevice[deviceID] = apps
        }
    }
    
    func fetchDisplays(for device: Device, force: Bool = false) {
        guard device.isAvailable, let currentScrcpy = scrcpyPath else { return }
        if !force, let cached = displaysByDevice[device.id], !cached.isEmpty { return }
        guard !loadingDisplaysForDevice.contains(device.id) else { return }
        
        loadingDisplaysForDevice.insert(device.id)
        let currentADB = adbPath
        let serial = device.serial
        let deviceID = device.id
        
        Task { [weak self] in
            guard let self else { return }
            let displays = await scrcpyService.fetchDisplays(
                scrcpyPath: currentScrcpy,
                adbPath: currentADB,
                serial: serial
            )
            loadingDisplaysForDevice.remove(deviceID)
            displaysByDevice[deviceID] = displays
        }
    }
    
    func captureScreenshot(for device: Device, saveToDisk: Bool) {
        guard let adbPath, device.isAvailable else { return }
        guard !busyUtilityDeviceIDs.contains(device.id) else { return }
        
        busyUtilityDeviceIDs.insert(device.id)
        let serial = device.serial
        let deviceID = device.id
        let resolvedName = displayName(for: device)
        let destinationURL = saveToDisk
            ? OutputFileNaming.makeURL(directory: settings.resolvedRecordingsDirectory, deviceName: resolvedName, extension: "png")
            : nil
        
        Task { [weak self] in
            guard let self else { return }
            let pngData = await adbService.captureScreenshotPNG(adbPath: adbPath, serial: serial)
            busyUtilityDeviceIDs.remove(deviceID)
            
            guard let data = pngData, ClipboardService.copyPNGImage(data) else {
                actionBanner = ActionBanner(
                    icon: "exclamationmark.triangle.fill",
                    title: NSLocalizedString("err_screenshot_failed", comment: ""),
                    subtitle: resolvedName,
                    isError: true
                )
                return
            }
            
            if let destinationURL {
                do {
                    try data.write(to: destinationURL, options: .atomic)
                    actionBanner = ActionBanner(
                        icon: "photo.fill",
                        title: NSLocalizedString("status_screenshot_saved", comment: ""),
                        subtitle: destinationURL.lastPathComponent,
                        revealURL: destinationURL
                    )
                } catch {
                    actionBanner = ActionBanner(
                        icon: "exclamationmark.triangle.fill",
                        title: NSLocalizedString("err_screenshot_failed", comment: ""),
                        subtitle: error.localizedDescription,
                        isError: true
                    )
                }
            } else {
                actionBanner = ActionBanner(
                    icon: "camera.viewfinder",
                    title: NSLocalizedString("status_screenshot_copied", comment: ""),
                    subtitle: resolvedName
                )
            }
        }
    }
    
    func handleFiles(_ urls: [URL], for device: Device) {
        guard let adbPath, device.isAvailable else { return }
        let fileURLs = urls.filter(\.isFileURL)
        guard !fileURLs.isEmpty, !busyUtilityDeviceIDs.contains(device.id) else { return }
        
        busyUtilityDeviceIDs.insert(device.id)
        let serial = device.serial
        let deviceID = device.id
        let resolvedName = displayName(for: device)
        
        Task { [weak self] in
            guard let self else { return }
            var installedCount = 0
            var pushedCount = 0
            var lastName = ""
            var firstError: String? = nil
            
            for url in fileURLs {
                lastName = url.lastPathComponent
                if url.pathExtension.lowercased() == "apk" {
                    let result = await adbService.installAPK(adbPath: adbPath, serial: serial, path: url.path)
                    if result.succeeded {
                        installedCount += 1
                    } else if firstError == nil {
                        firstError = result.output.isEmpty ? NSLocalizedString("err_apk_install_failed", comment: "") : result.output
                    }
                } else {
                    let result = await adbService.pushFile(adbPath: adbPath, serial: serial, path: url.path)
                    if result.succeeded {
                        pushedCount += 1
                    } else if firstError == nil {
                        firstError = result.output.isEmpty ? NSLocalizedString("err_file_push_failed", comment: "") : result.output
                    }
                }
            }
            
            busyUtilityDeviceIDs.remove(deviceID)
            if let firstError {
                actionBanner = ActionBanner(
                    icon: "exclamationmark.triangle.fill",
                    title: NSLocalizedString("err_file_transfer_failed", comment: ""),
                    subtitle: firstError,
                    isError: true
                )
            } else if installedCount == 1 && pushedCount == 0 {
                actionBanner = ActionBanner(
                    icon: "shippingbox.fill",
                    title: String(format: NSLocalizedString("status_apk_installed_one", comment: ""), lastName),
                    subtitle: resolvedName
                )
            } else if installedCount > 1 && pushedCount == 0 {
                actionBanner = ActionBanner(
                    icon: "shippingbox.fill",
                    title: String(format: NSLocalizedString("status_apk_installed_many", comment: ""), installedCount),
                    subtitle: resolvedName
                )
            } else if pushedCount == 1 && installedCount == 0 {
                actionBanner = ActionBanner(
                    icon: "arrow.up.doc.fill",
                    title: String(format: NSLocalizedString("status_file_pushed_one", comment: ""), lastName),
                    subtitle: "/sdcard/Download/"
                )
            } else {
                actionBanner = ActionBanner(
                    icon: "checkmark.circle.fill",
                    title: String(format: NSLocalizedString("status_files_transferred_many", comment: ""), installedCount + pushedCount),
                    subtitle: resolvedName
                )
            }
        }
    }
    
    func toggleDevicePower(for device: Device) {
        guard let adbPath, device.isAvailable else { return }
        let serial = device.serial
        Task { [adbService] in
            await adbService.togglePower(adbPath: adbPath, serial: serial)
        }
    }
    
    func openDeveloperSettings(for device: Device) {
        guard let adbPath, device.isAvailable else { return }
        let serial = device.serial
        Task { [adbService] in
            await adbService.openDeveloperSettings(adbPath: adbPath, serial: serial)
        }
    }
    
    func rebootDevice(for device: Device) {
        guard let adbPath, device.isAvailable else { return }
        stopAllSessions(for: device.id)
        let serial = device.serial
        let resolvedName = displayName(for: device)
        Task { [weak self] in
            guard let self else { return }
            await adbService.reboot(adbPath: adbPath, serial: serial)
            actionBanner = ActionBanner(
                icon: "arrow.clockwise",
                title: String(format: NSLocalizedString("status_device_rebooting", comment: ""), resolvedName)
            )
            refresh(isManual: true)
        }
    }
    
    func switchToWireless(device: Device) {
        guard let adbPath, device.isUSB, device.isAvailable else { return }
        guard !switchingToWirelessDeviceIDs.contains(device.id) else { return }
        
        switchingToWirelessDeviceIDs.insert(device.id)
        actionBanner = nil
        let serial = device.serial
        let deviceID = device.id
        let deviceName = displayName(for: device)
        
        Task { [weak self] in
            guard let self else { return }
            let result = await adbService.switchToWireless(adbPath: adbPath, serial: serial)
            switchingToWirelessDeviceIDs.remove(deviceID)
            
            switch result {
            case .connected(let address):
                recordRecentWirelessEndpoint(address: address, name: deviceName)
                actionBanner = ActionBanner(
                    icon: "wifi",
                    title: NSLocalizedString("status_wireless_switched_title", comment: ""),
                    subtitle: String(format: NSLocalizedString("status_wireless_switched", comment: ""), address)
                )
                refresh(isManual: true)
            case .noIP:
                actionBanner = ActionBanner(
                    icon: "exclamationmark.triangle.fill",
                    title: NSLocalizedString("err_wireless_no_ip", comment: ""),
                    isError: true
                )
            case .failed(let output):
                actionBanner = ActionBanner(
                    icon: "exclamationmark.triangle.fill",
                    title: NSLocalizedString("err_wireless_connect_failed", comment: ""),
                    subtitle: output.isEmpty ? nil : output,
                    isError: true
                )
            }
        }
    }
    
    func connectWireless(address rawAddress: String, name: String? = nil, completion: ((Bool, String) -> Void)? = nil) {
        guard let adbPath else {
            completion?(false, NSLocalizedString("err_adb_not_found", comment: ""))
            return
        }
        let normalized = ADBParser.normalizeWirelessAddress(rawAddress)
        guard !normalized.isEmpty else {
            completion?(false, NSLocalizedString("err_wireless_invalid_address", comment: ""))
            return
        }
        guard !isWirelessActionInProgress else { return }
        
        isWirelessActionInProgress = true
        Task { [weak self] in
            guard let self else { return }
            let result = await adbService.connectWireless(adbPath: adbPath, address: normalized)
            isWirelessActionInProgress = false
            if result.succeeded {
                recordRecentWirelessEndpoint(address: normalized, name: name)
                refresh(isManual: true)
                completion?(true, String(format: NSLocalizedString("status_wireless_connected", comment: ""), normalized))
            } else {
                completion?(false, result.output.isEmpty ? NSLocalizedString("err_wireless_connect_failed", comment: "") : result.output)
            }
        }
    }
    
    func pairWireless(address rawAddress: String, code rawCode: String, completion: ((Bool, String) -> Void)? = nil) {
        guard let adbPath else {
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
        Task { [weak self] in
            guard let self else { return }
            let result = await adbService.pairWireless(adbPath: adbPath, address: address, code: code)
            isWirelessActionInProgress = false
            if result.succeeded {
                refresh(isManual: true)
                completion?(true, NSLocalizedString("status_wireless_paired", comment: ""))
            } else {
                completion?(false, result.output.isEmpty ? NSLocalizedString("err_wireless_pair_failed", comment: "") : result.output)
            }
        }
    }
    
    func disconnectWireless(device: Device) {
        guard let adbPath, device.isWireless else { return }
        stopAllSessions(for: device.id)
        let serial = device.serial
        Task { [weak self] in
            guard let self else { return }
            await adbService.disconnectWireless(adbPath: adbPath, serial: serial)
            refresh(isManual: true)
        }
    }
    
    func removeRecentWirelessEndpoint(_ address: String) {
        recentWirelessEndpoints.removeAll { $0.address == address }
        persistRecentWirelessEndpoints()
    }
    
    private func handleSessionTerminated(_ info: SessionTerminationInfo, deviceName: String) {
        activeSessions.removeAll { $0.id == info.sessionID }
        
        if !info.wasUserStopped && info.exitCode != 0 {
            let reason = ScrcpyParser.extractErrorSummary(from: info.rawLog, exitCode: info.exitCode)
            let fullLog = ScrcpyParser.buildDiagnosticLog(command: info.commandSummary, exitCode: info.exitCode, output: info.rawLog)
            let title = info.exitCode == 2
                ? String(format: NSLocalizedString("err_session_disconnected_title", comment: ""), deviceName)
                : String(format: NSLocalizedString("err_session_failed_title", comment: ""), deviceName)
            actionBanner = ActionBanner(
                icon: "exclamationmark.triangle.fill",
                title: title,
                subtitle: reason,
                isError: true,
                copyLogText: fullLog
            )
        } else if let recordingURL = info.recordingURL, FileManager.default.fileExists(atPath: recordingURL.path) {
            actionBanner = ActionBanner(
                icon: "film.fill",
                title: NSLocalizedString("status_recording_saved", comment: ""),
                subtitle: recordingURL.lastPathComponent,
                revealURL: recordingURL
            )
        }
    }
    
    private func applyParsedDevices(_ parsed: [Device]) {
        for device in parsed {
            settings.rememberDevice(device)
        }
        
        let currentAvailableIDs = Set(parsed.filter(\.isAvailable).map(\.id))
        if hasCompletedInitialDeviceScan {
            let newlyConnectedIDs = currentAvailableIDs.subtracting(previouslyConnectedDeviceIDs)
            for device in parsed where newlyConnectedIDs.contains(device.id) {
                if let profileID = settings.autoLaunchProfilesByDevice[device.id],
                   let profile = profiles.first(where: { $0.id == profileID }),
                   sessions(for: device.id).isEmpty {
                    launchProfile(profile, for: device)
                }
            }
        } else {
            hasCompletedInitialDeviceScan = true
        }
        previouslyConnectedDeviceIDs = currentAvailableIDs
        
        let connectedIDs = Set(parsed.map(\.id))
        for cachedID in installedAppsByDevice.keys where !connectedIDs.contains(cachedID) {
            installedAppsByDevice.removeValue(forKey: cachedID)
        }
        for cachedID in displaysByDevice.keys where !connectedIDs.contains(cachedID) {
            displaysByDevice.removeValue(forKey: cachedID)
        }
        
        if devices != parsed {
            devices = parsed
            if let selected = selectedDeviceID, !connectedIDs.contains(selected) {
                selectedDeviceID = nil
            }
            if selectedDeviceID == nil, let first = parsed.first {
                selectedDeviceID = first.id
            }
        }
    }
    
    private func startPolling(interval: Double) {
        pollingTask?.cancel()
        let seconds = max(1.0, interval)
        pollingTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(seconds))
                guard !Task.isCancelled else { break }
                self?.refresh(isManual: false)
            }
        }
    }
    
    private func scheduleBinaryRescan() {
        binaryDebounceTask?.cancel()
        binaryDebounceTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            self?.refresh(isManual: true)
        }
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
}
