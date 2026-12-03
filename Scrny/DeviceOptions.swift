import SwiftUI
import Combine

class DeviceOptions: ObservableObject {
    private var deviceId: String?
    private var cancellables = Set<AnyCancellable>()
    
    @Published var alwaysOnTop: Bool = false
    @Published var fullscreen: Bool = false
    @Published var noControl: Bool = false
    @Published var stayAwake: Bool = false
    @Published var noAudio: Bool = false
    @Published var turnScreenOff: Bool = false
    @Published var newDisplay: Bool = false
    @Published var newDisplayResolutionType: String = "default"
    @Published var newDisplayCustomWidth: String = "1920"
    @Published var newDisplayCustomHeight: String = "1080"
    @Published var newDisplayDpiType: String = "default"
    @Published var newDisplayCustomDpi: String = "240"
    @Published var flexDisplay: Bool = false
    @Published var noVDSystemDecorations: Bool = false
    @Published var noVDDestroyContent: Bool = false
    @Published var displayIMEPolicy: String = "default"
    @Published var startApp: Bool = false
    @Published var startAppPackage: String = ""
    @Published var startAppName: String = ""
    @Published var startAppForceStop: Bool = false
    
    var activeOptionsCount: Int {
        configuration.activeOptionsCount
    }
    
    var hasCustomOptions: Bool {
        configuration.hasCustomOptions
    }
    
    var configuration: LaunchConfiguration {
        LaunchConfiguration(
            alwaysOnTop: alwaysOnTop,
            fullscreen: fullscreen,
            noControl: noControl,
            stayAwake: stayAwake,
            noAudio: noAudio,
            turnScreenOff: turnScreenOff,
            newDisplay: newDisplay,
            newDisplayResolutionType: newDisplayResolutionType,
            newDisplayCustomWidth: newDisplayCustomWidth,
            newDisplayCustomHeight: newDisplayCustomHeight,
            newDisplayDpiType: newDisplayDpiType,
            newDisplayCustomDpi: newDisplayCustomDpi,
            flexDisplay: flexDisplay,
            noVDSystemDecorations: noVDSystemDecorations,
            noVDDestroyContent: noVDDestroyContent,
            displayIMEPolicy: displayIMEPolicy,
            startApp: startApp,
            startAppPackage: startAppPackage,
            startAppName: startAppName,
            startAppForceStop: startAppForceStop
        )
    }
    
    func apply(_ config: LaunchConfiguration) {
        alwaysOnTop = config.alwaysOnTop
        fullscreen = config.fullscreen
        noControl = config.noControl
        stayAwake = config.stayAwake
        noAudio = config.noAudio
        turnScreenOff = config.turnScreenOff
        newDisplay = config.newDisplay
        newDisplayResolutionType = config.newDisplayResolutionType
        newDisplayCustomWidth = config.newDisplayCustomWidth
        newDisplayCustomHeight = config.newDisplayCustomHeight
        newDisplayDpiType = config.newDisplayDpiType
        newDisplayCustomDpi = config.newDisplayCustomDpi
        flexDisplay = config.flexDisplay
        noVDSystemDecorations = config.noVDSystemDecorations
        noVDDestroyContent = config.noVDDestroyContent
        displayIMEPolicy = config.displayIMEPolicy
        startApp = config.startApp
        startAppPackage = config.startAppPackage
        startAppName = config.startAppName
        startAppForceStop = config.startAppForceStop
    }
    
    func resetToDefaults() {
        apply(LaunchConfiguration())
    }
    
    init(deviceId: String? = nil) {
        self.deviceId = deviceId
        if let deviceId = deviceId {
            load(for: deviceId)
        }
        setupPersistence()
    }
    
    private func setupPersistence() {
        guard deviceId != nil else { return }
        
        objectWillChange
            .sink { [weak self] _ in
                DispatchQueue.main.async {
                    self?.save()
                }
            }
            .store(in: &cancellables)
    }
    
    private func save() {
        guard let deviceId = deviceId else { return }
        let defaults = UserDefaults.standard
        let prefix = "device_options_\(deviceId)_"
        
        defaults.set(alwaysOnTop, forKey: prefix + "alwaysOnTop")
        defaults.set(fullscreen, forKey: prefix + "fullscreen")
        defaults.set(noControl, forKey: prefix + "noControl")
        defaults.set(stayAwake, forKey: prefix + "stayAwake")
        defaults.set(noAudio, forKey: prefix + "noAudio")
        defaults.set(turnScreenOff, forKey: prefix + "turnScreenOff")
        defaults.set(newDisplay, forKey: prefix + "newDisplay")
        defaults.set(newDisplayResolutionType, forKey: prefix + "newDisplayResolutionType")
        defaults.set(newDisplayCustomWidth, forKey: prefix + "newDisplayCustomWidth")
        defaults.set(newDisplayCustomHeight, forKey: prefix + "newDisplayCustomHeight")
        defaults.set(newDisplayDpiType, forKey: prefix + "newDisplayDpiType")
        defaults.set(newDisplayCustomDpi, forKey: prefix + "newDisplayCustomDpi")
        defaults.set(flexDisplay, forKey: prefix + "flexDisplay")
        defaults.set(noVDSystemDecorations, forKey: prefix + "noVDSystemDecorations")
        defaults.set(noVDDestroyContent, forKey: prefix + "noVDDestroyContent")
        defaults.set(displayIMEPolicy, forKey: prefix + "displayIMEPolicy")
        defaults.set(startApp, forKey: prefix + "startApp")
        defaults.set(startAppPackage, forKey: prefix + "startAppPackage")
        defaults.set(startAppName, forKey: prefix + "startAppName")
        defaults.set(startAppForceStop, forKey: prefix + "startAppForceStop")
    }
    
    private func load(for deviceId: String) {
        let defaults = UserDefaults.standard
        let prefix = "device_options_\(deviceId)_"
        
        if defaults.object(forKey: prefix + "alwaysOnTop") != nil {
            alwaysOnTop = defaults.bool(forKey: prefix + "alwaysOnTop")
        }
        if defaults.object(forKey: prefix + "fullscreen") != nil {
            fullscreen = defaults.bool(forKey: prefix + "fullscreen")
        }
        if defaults.object(forKey: prefix + "noControl") != nil {
            noControl = defaults.bool(forKey: prefix + "noControl")
        }
        if defaults.object(forKey: prefix + "stayAwake") != nil {
            stayAwake = defaults.bool(forKey: prefix + "stayAwake")
        }
        if defaults.object(forKey: prefix + "noAudio") != nil {
            noAudio = defaults.bool(forKey: prefix + "noAudio")
        }
        if defaults.object(forKey: prefix + "turnScreenOff") != nil {
            turnScreenOff = defaults.bool(forKey: prefix + "turnScreenOff")
        }
        if defaults.object(forKey: prefix + "newDisplay") != nil {
            newDisplay = defaults.bool(forKey: prefix + "newDisplay")
        }
        if let resType = defaults.string(forKey: prefix + "newDisplayResolutionType") {
            newDisplayResolutionType = resType
        }
        if let customWidth = defaults.string(forKey: prefix + "newDisplayCustomWidth") {
            newDisplayCustomWidth = customWidth
        }
        if let customHeight = defaults.string(forKey: prefix + "newDisplayCustomHeight") {
            newDisplayCustomHeight = customHeight
        }
        if let dpiType = defaults.string(forKey: prefix + "newDisplayDpiType") {
            newDisplayDpiType = dpiType
        }
        if let customDpi = defaults.string(forKey: prefix + "newDisplayCustomDpi") {
            newDisplayCustomDpi = customDpi
        }
        if defaults.object(forKey: prefix + "flexDisplay") != nil {
            flexDisplay = defaults.bool(forKey: prefix + "flexDisplay")
        }
        if defaults.object(forKey: prefix + "noVDSystemDecorations") != nil {
            noVDSystemDecorations = defaults.bool(forKey: prefix + "noVDSystemDecorations")
        }
        if defaults.object(forKey: prefix + "noVDDestroyContent") != nil {
            noVDDestroyContent = defaults.bool(forKey: prefix + "noVDDestroyContent")
        }
        if let imePolicy = defaults.string(forKey: prefix + "displayIMEPolicy") {
            displayIMEPolicy = imePolicy
        }
        if defaults.object(forKey: prefix + "startApp") != nil {
            startApp = defaults.bool(forKey: prefix + "startApp")
        }
        if let pkg = defaults.string(forKey: prefix + "startAppPackage") {
            startAppPackage = pkg
        }
        if let name = defaults.string(forKey: prefix + "startAppName") {
            startAppName = name
        }
        if defaults.object(forKey: prefix + "startAppForceStop") != nil {
            startAppForceStop = defaults.bool(forKey: prefix + "startAppForceStop")
        }
    }
}
