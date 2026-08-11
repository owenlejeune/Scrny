import SwiftUI
import Combine

class DeviceOptions: ObservableObject {
    @Published var alwaysOnTop: Bool = false
    @Published var fullscreen: Bool = false
    @Published var noControl: Bool = false
    @Published var stayAwake: Bool = false
    @Published var noAudio: Bool = false
    @Published var turnScreenOff: Bool = false
}
