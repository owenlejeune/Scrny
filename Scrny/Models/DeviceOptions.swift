import Foundation
import Observation

@Observable
final class DeviceOptions {
    private let deviceId: String?
    private let defaults: UserDefaults
    private var saveWorkItem: DispatchWorkItem?
    private var isLoading = false
    
    var config: LaunchConfiguration {
        didSet {
            guard !isLoading, config != oldValue else { return }
            scheduleSave()
        }
    }
    
    var activeOptionsCount: Int {
        config.activeOptionsCount
    }
    
    var advancedOptionsCount: Int {
        config.advancedOptionsCount
    }
    
    var hasCustomOptions: Bool {
        config.hasCustomOptions
    }
    
    init(deviceId: String? = nil, defaults: UserDefaults = .standard) {
        self.deviceId = deviceId
        self.defaults = defaults
        self.config = LaunchConfiguration()
        if let deviceId {
            load(for: deviceId)
        }
    }
    
    func apply(_ newConfig: LaunchConfiguration) {
        config = newConfig
    }
    
    func resetToDefaults() {
        config = LaunchConfiguration()
    }
    
    func flushPendingSave() {
        guard let item = saveWorkItem else { return }
        item.cancel()
        saveWorkItem = nil
        saveNow()
    }
    
    private func scheduleSave() {
        guard deviceId != nil else { return }
        saveWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.saveNow()
        }
        saveWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: item)
    }
    
    private func saveNow() {
        guard let deviceId, let data = try? JSONEncoder().encode(config) else { return }
        defaults.set(data, forKey: Self.storageKey(for: deviceId))
    }
    
    private func load(for deviceId: String) {
        isLoading = true
        defer { isLoading = false }
        
        let jsonKey = Self.storageKey(for: deviceId)
        if let data = defaults.data(forKey: jsonKey),
           let decoded = try? JSONDecoder().decode(LaunchConfiguration.self, from: data) {
            config = decoded
            return
        }
        
        if let migrated = Self.migrateLegacyOptions(for: deviceId, defaults: defaults) {
            config = migrated
            saveNow()
        }
    }
    
    private static func storageKey(for deviceId: String) -> String {
        "device_config_v2_\(deviceId)"
    }
    
    private static func migrateLegacyOptions(for deviceId: String, defaults: UserDefaults) -> LaunchConfiguration? {
        let prefix = "device_options_\(deviceId)_"
        let legacyKeys = [
            "videoSource", "cameraFacing", "cameraTorch", "displayId",
            "alwaysOnTop", "fullscreen", "windowBorderless", "noControl",
            "stayAwake", "audioMode", "noAudio", "turnScreenOff",
            "powerOffOnClose", "noPowerOn", "newDisplay",
            "newDisplayResolutionType", "newDisplayCustomWidth", "newDisplayCustomHeight",
            "newDisplayDpiType", "newDisplayCustomDpi", "flexDisplay",
            "noVDSystemDecorations", "noVDDestroyContent", "displayIMEPolicy",
            "startApp", "startAppPackage", "startAppName", "startAppForceStop",
            "recordSession", "recordFormat", "captureOrientation",
            "hidKeyboard", "hidMouse", "hidGamepad", "showTouches",
            "noClipboardAutosync", "maxFps", "maxSize", "videoBitRate",
            "videoCodec", "extraArgs"
        ]
        guard legacyKeys.contains(where: { defaults.object(forKey: prefix + $0) != nil }) else {
            return nil
        }
        
        var migrated = LaunchConfiguration()
        if let raw = defaults.string(forKey: prefix + "videoSource"), let v = VideoSource(rawValue: raw) { migrated.videoSource = v }
        if let raw = defaults.string(forKey: prefix + "cameraFacing"), let v = CameraFacing(rawValue: raw) { migrated.cameraFacing = v }
        migrated.cameraTorch = defaults.bool(forKey: prefix + "cameraTorch")
        if let raw = defaults.string(forKey: prefix + "displayId") { migrated.displayId = raw }
        migrated.alwaysOnTop = defaults.bool(forKey: prefix + "alwaysOnTop")
        migrated.fullscreen = defaults.bool(forKey: prefix + "fullscreen")
        migrated.windowBorderless = defaults.bool(forKey: prefix + "windowBorderless")
        migrated.noControl = defaults.bool(forKey: prefix + "noControl")
        migrated.stayAwake = defaults.bool(forKey: prefix + "stayAwake")
        if let raw = defaults.string(forKey: prefix + "audioMode"), let v = AudioMode(rawValue: raw) {
            migrated.audioMode = v
        } else if defaults.bool(forKey: prefix + "noAudio") {
            migrated.audioMode = .device
        }
        migrated.turnScreenOff = defaults.bool(forKey: prefix + "turnScreenOff")
        migrated.powerOffOnClose = defaults.bool(forKey: prefix + "powerOffOnClose")
        migrated.noPowerOn = defaults.bool(forKey: prefix + "noPowerOn")
        migrated.newDisplay = defaults.bool(forKey: prefix + "newDisplay")
        if let raw = defaults.string(forKey: prefix + "newDisplayResolutionType"), let v = ResolutionPreset(rawValue: raw) { migrated.newDisplayResolutionType = v }
        if let raw = defaults.string(forKey: prefix + "newDisplayCustomWidth") { migrated.newDisplayCustomWidth = raw }
        if let raw = defaults.string(forKey: prefix + "newDisplayCustomHeight") { migrated.newDisplayCustomHeight = raw }
        if let raw = defaults.string(forKey: prefix + "newDisplayDpiType"), let v = DpiPreset(rawValue: raw) { migrated.newDisplayDpiType = v }
        if let raw = defaults.string(forKey: prefix + "newDisplayCustomDpi") { migrated.newDisplayCustomDpi = raw }
        migrated.flexDisplay = defaults.bool(forKey: prefix + "flexDisplay")
        migrated.noVDSystemDecorations = defaults.bool(forKey: prefix + "noVDSystemDecorations")
        migrated.noVDDestroyContent = defaults.bool(forKey: prefix + "noVDDestroyContent")
        if let raw = defaults.string(forKey: prefix + "displayIMEPolicy"), let v = DisplayIMEPolicy(rawValue: raw) { migrated.displayIMEPolicy = v }
        migrated.startApp = defaults.bool(forKey: prefix + "startApp")
        if let raw = defaults.string(forKey: prefix + "startAppPackage") { migrated.startAppPackage = raw }
        if let raw = defaults.string(forKey: prefix + "startAppName") { migrated.startAppName = raw }
        migrated.startAppForceStop = defaults.bool(forKey: prefix + "startAppForceStop")
        migrated.recordSession = defaults.bool(forKey: prefix + "recordSession")
        if let raw = defaults.string(forKey: prefix + "recordFormat"), let v = RecordFormat(rawValue: raw) { migrated.recordFormat = v }
        if let raw = defaults.string(forKey: prefix + "captureOrientation"), let v = CaptureOrientation(rawValue: raw) { migrated.captureOrientation = v }
        migrated.hidKeyboard = defaults.bool(forKey: prefix + "hidKeyboard")
        migrated.hidMouse = defaults.bool(forKey: prefix + "hidMouse")
        migrated.hidGamepad = defaults.bool(forKey: prefix + "hidGamepad")
        migrated.showTouches = defaults.bool(forKey: prefix + "showTouches")
        migrated.noClipboardAutosync = defaults.bool(forKey: prefix + "noClipboardAutosync")
        if let raw = defaults.string(forKey: prefix + "maxFps"), let v = MaxFpsPreset(rawValue: raw) { migrated.maxFps = v }
        if let raw = defaults.string(forKey: prefix + "maxSize"), let v = MaxSizePreset(rawValue: raw) { migrated.maxSize = v }
        if let raw = defaults.string(forKey: prefix + "videoBitRate"), let v = VideoBitRatePreset(rawValue: raw) { migrated.videoBitRate = v }
        if let raw = defaults.string(forKey: prefix + "videoCodec"), let v = VideoCodecPreset(rawValue: raw) { migrated.videoCodec = v }
        if let raw = defaults.string(forKey: prefix + "extraArgs") { migrated.extraArgs = raw }
        return migrated
    }
}
