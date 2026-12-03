import SwiftUI
import Combine

class DeviceOptions: ObservableObject {
    private var deviceId: String?
    private var cancellables = Set<AnyCancellable>()
    
    @Published var alwaysOnTop: Bool = false
    @Published var fullscreen: Bool = false
    @Published var windowBorderless: Bool = false
    @Published var noControl: Bool = false
    @Published var stayAwake: Bool = false
    @Published var audioMode: String = "forward"
    @Published var turnScreenOff: Bool = false
    @Published var powerOffOnClose: Bool = false
    @Published var noPowerOn: Bool = false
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
    @Published var showTouches: Bool = false
    @Published var noClipboardAutosync: Bool = false
    @Published var maxFps: String = "auto"
    @Published var maxSize: String = "unlimited"
    @Published var videoBitRate: String = "default"
    @Published var videoCodec: String = "default"
    @Published var extraArgs: String = ""
    
    var activeOptionsCount: Int {
        configuration.activeOptionsCount
    }
    
    var advancedOptionsCount: Int {
        configuration.advancedOptionsCount
    }
    
    var hasCustomOptions: Bool {
        configuration.hasCustomOptions
    }
    
    var configuration: LaunchConfiguration {
        LaunchConfiguration(
            alwaysOnTop: alwaysOnTop,
            fullscreen: fullscreen,
            windowBorderless: windowBorderless,
            noControl: noControl,
            stayAwake: stayAwake,
            audioMode: audioMode,
            turnScreenOff: turnScreenOff,
            powerOffOnClose: powerOffOnClose,
            noPowerOn: noPowerOn,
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
            startAppForceStop: startAppForceStop,
            showTouches: showTouches,
            noClipboardAutosync: noClipboardAutosync,
            maxFps: maxFps,
            maxSize: maxSize,
            videoBitRate: videoBitRate,
            videoCodec: videoCodec,
            extraArgs: extraArgs
        )
    }
    
    func apply(_ config: LaunchConfiguration) {
        alwaysOnTop = config.alwaysOnTop
        fullscreen = config.fullscreen
        windowBorderless = config.windowBorderless
        noControl = config.noControl
        stayAwake = config.stayAwake
        audioMode = config.audioMode
        turnScreenOff = config.turnScreenOff
        powerOffOnClose = config.powerOffOnClose
        noPowerOn = config.noPowerOn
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
        showTouches = config.showTouches
        noClipboardAutosync = config.noClipboardAutosync
        maxFps = config.maxFps
        maxSize = config.maxSize
        videoBitRate = config.videoBitRate
        videoCodec = config.videoCodec
        extraArgs = config.extraArgs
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
        defaults.set(windowBorderless, forKey: prefix + "windowBorderless")
        defaults.set(noControl, forKey: prefix + "noControl")
        defaults.set(stayAwake, forKey: prefix + "stayAwake")
        defaults.set(audioMode, forKey: prefix + "audioMode")
        defaults.set(turnScreenOff, forKey: prefix + "turnScreenOff")
        defaults.set(powerOffOnClose, forKey: prefix + "powerOffOnClose")
        defaults.set(noPowerOn, forKey: prefix + "noPowerOn")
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
        defaults.set(showTouches, forKey: prefix + "showTouches")
        defaults.set(noClipboardAutosync, forKey: prefix + "noClipboardAutosync")
        defaults.set(maxFps, forKey: prefix + "maxFps")
        defaults.set(maxSize, forKey: prefix + "maxSize")
        defaults.set(videoBitRate, forKey: prefix + "videoBitRate")
        defaults.set(videoCodec, forKey: prefix + "videoCodec")
        defaults.set(extraArgs, forKey: prefix + "extraArgs")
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
        if defaults.object(forKey: prefix + "windowBorderless") != nil {
            windowBorderless = defaults.bool(forKey: prefix + "windowBorderless")
        }
        if defaults.object(forKey: prefix + "noControl") != nil {
            noControl = defaults.bool(forKey: prefix + "noControl")
        }
        if defaults.object(forKey: prefix + "stayAwake") != nil {
            stayAwake = defaults.bool(forKey: prefix + "stayAwake")
        }
        if let savedAudioMode = defaults.string(forKey: prefix + "audioMode") {
            audioMode = savedAudioMode
        } else if defaults.object(forKey: prefix + "noAudio") != nil {
            audioMode = defaults.bool(forKey: prefix + "noAudio") ? "device" : "forward"
        }
        if defaults.object(forKey: prefix + "turnScreenOff") != nil {
            turnScreenOff = defaults.bool(forKey: prefix + "turnScreenOff")
        }
        if defaults.object(forKey: prefix + "powerOffOnClose") != nil {
            powerOffOnClose = defaults.bool(forKey: prefix + "powerOffOnClose")
        }
        if defaults.object(forKey: prefix + "noPowerOn") != nil {
            noPowerOn = defaults.bool(forKey: prefix + "noPowerOn")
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
        if defaults.object(forKey: prefix + "showTouches") != nil {
            showTouches = defaults.bool(forKey: prefix + "showTouches")
        }
        if defaults.object(forKey: prefix + "noClipboardAutosync") != nil {
            noClipboardAutosync = defaults.bool(forKey: prefix + "noClipboardAutosync")
        }
        if let savedFps = defaults.string(forKey: prefix + "maxFps") {
            maxFps = savedFps
        }
        if let savedSize = defaults.string(forKey: prefix + "maxSize") {
            maxSize = savedSize
        }
        if let savedBitRate = defaults.string(forKey: prefix + "videoBitRate") {
            videoBitRate = savedBitRate
        }
        if let savedCodec = defaults.string(forKey: prefix + "videoCodec") {
            videoCodec = savedCodec
        }
        if let savedExtra = defaults.string(forKey: prefix + "extraArgs") {
            extraArgs = savedExtra
        }
    }
}
