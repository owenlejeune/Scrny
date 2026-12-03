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
    
    var activeOptionsCount: Int {
        [
            alwaysOnTop,
            fullscreen,
            noControl,
            stayAwake,
            noAudio,
            turnScreenOff,
            newDisplay
        ].filter { $0 }.count
    }
    
    var hasCustomOptions: Bool {
        activeOptionsCount > 0
    }
    
    func resetToDefaults() {
        alwaysOnTop = false
        fullscreen = false
        noControl = false
        stayAwake = false
        noAudio = false
        turnScreenOff = false
        newDisplay = false
        newDisplayResolutionType = "default"
        newDisplayCustomWidth = "1920"
        newDisplayCustomHeight = "1080"
    }
    
    init(deviceId: String? = nil) {
        self.deviceId = deviceId
        if let deviceId = deviceId {
            load(for: deviceId)
        }
        setupPersistence()
    }
    
    private func setupPersistence() {
        guard let deviceId = deviceId else { return }
        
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
    }
}
