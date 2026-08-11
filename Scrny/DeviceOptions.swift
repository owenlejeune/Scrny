import SwiftUI
import Combine

class DeviceOptions: ObservableObject {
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
}
