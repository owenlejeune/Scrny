import Foundation
import Combine
import ServiceManagement

class AppSettings: ObservableObject {
    private static let customADBPathKey = "scrny_custom_adb_path"
    private static let customScrcpyPathKey = "scrny_custom_scrcpy_path"
    private static let recordingsDirKey = "scrny_recordings_directory"
    private static let pollingIntervalKey = "scrny_polling_interval"
    private static let autoLaunchMapKey = "scrny_auto_launch_profiles"
    private static let knownDevicesKey = "scrny_known_devices"
    private static let deviceNicknamesKey = "scrny_device_nicknames"
    
    @Published var customADBPath: String {
        didSet {
            UserDefaults.standard.set(customADBPath, forKey: Self.customADBPathKey)
        }
    }
    
    @Published var customScrcpyPath: String {
        didSet {
            UserDefaults.standard.set(customScrcpyPath, forKey: Self.customScrcpyPathKey)
        }
    }
    
    @Published var recordingsDirectoryPath: String {
        didSet {
            UserDefaults.standard.set(recordingsDirectoryPath, forKey: Self.recordingsDirKey)
        }
    }
    
    @Published var pollingInterval: Double {
        didSet {
            UserDefaults.standard.set(pollingInterval, forKey: Self.pollingIntervalKey)
        }
    }
    
    @Published var autoLaunchProfilesByDevice: [String: UUID] {
        didSet {
            let encoded = autoLaunchProfilesByDevice.mapValues { $0.uuidString }
            UserDefaults.standard.set(encoded, forKey: Self.autoLaunchMapKey)
        }
    }
    
    @Published var knownDevices: [String: String] {
        didSet {
            UserDefaults.standard.set(knownDevices, forKey: Self.knownDevicesKey)
        }
    }
    
    @Published var deviceNicknames: [String: String] {
        didSet {
            UserDefaults.standard.set(deviceNicknames, forKey: Self.deviceNicknamesKey)
        }
    }
    
    @Published var launchAtLogin: Bool = false
    @Published var launchAtLoginError: String? = nil
    
    init() {
        let defaults = UserDefaults.standard
        customADBPath = defaults.string(forKey: Self.customADBPathKey) ?? ""
        customScrcpyPath = defaults.string(forKey: Self.customScrcpyPathKey) ?? ""
        recordingsDirectoryPath = defaults.string(forKey: Self.recordingsDirKey) ?? ""
        let savedInterval = defaults.double(forKey: Self.pollingIntervalKey)
        pollingInterval = savedInterval > 0 ? savedInterval : 5.0
        
        if let rawMap = defaults.dictionary(forKey: Self.autoLaunchMapKey) as? [String: String] {
            var parsed: [String: UUID] = [:]
            for (deviceID, uuidString) in rawMap {
                if let uuid = UUID(uuidString: uuidString) {
                    parsed[deviceID] = uuid
                }
            }
            autoLaunchProfilesByDevice = parsed
        } else {
            autoLaunchProfilesByDevice = [:]
        }
        
        knownDevices = (defaults.dictionary(forKey: Self.knownDevicesKey) as? [String: String]) ?? [:]
        deviceNicknames = (defaults.dictionary(forKey: Self.deviceNicknamesKey) as? [String: String]) ?? [:]
        refreshLaunchAtLoginStatus()
    }
    
    var defaultRecordingsDirectory: URL {
        let moviesDir = FileManager.default.urls(for: .moviesDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Movies")
        return moviesDir.appendingPathComponent("Scrny", isDirectory: true)
    }
    
    var resolvedRecordingsDirectory: URL {
        let trimmed = recordingsDirectoryPath.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return defaultRecordingsDirectory
        }
        return URL(fileURLWithPath: (trimmed as NSString).expandingTildeInPath, isDirectory: true)
    }
    
    var displayRecordingsDirectory: String {
        let path = resolvedRecordingsDirectory.path
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }
    
    func refreshLaunchAtLoginStatus() {
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }
    
    func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = SMAppService.mainApp.status == .enabled
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            launchAtLoginError = error.localizedDescription
        }
    }
    
    func rememberDevice(_ device: Device) {
        if knownDevices[device.id] != device.shortName {
            knownDevices[device.id] = device.shortName
        }
    }
    
    func displayName(for device: Device) -> String {
        displayName(forDeviceID: device.id, fallback: device.shortName)
    }
    
    func displayName(forDeviceID deviceID: String, fallback: String) -> String {
        if let nickname = deviceNicknames[deviceID]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !nickname.isEmpty {
            return nickname
        }
        return fallback
    }
    
    func setNickname(_ nickname: String, for deviceID: String) {
        let trimmed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            deviceNicknames.removeValue(forKey: deviceID)
        } else {
            deviceNicknames[deviceID] = trimmed
        }
    }
    
    func setAutoLaunchProfile(_ profileID: UUID?, for deviceID: String) {
        if let profileID {
            autoLaunchProfilesByDevice[deviceID] = profileID
        } else {
            autoLaunchProfilesByDevice.removeValue(forKey: deviceID)
        }
    }
    
    func clearAutoLaunchReferences(to profileID: UUID) {
        let keysToRemove = autoLaunchProfilesByDevice.filter { $0.value == profileID }.map(\.key)
        for key in keysToRemove {
            autoLaunchProfilesByDevice.removeValue(forKey: key)
        }
    }
}
