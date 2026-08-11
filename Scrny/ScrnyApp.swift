import SwiftUI

@main
struct ScrnyApp: App {
    @StateObject private var monitor = DeviceMonitor()
    
    var body: some Scene {
        MenuBarExtra {
            MainPopoverView(monitor: monitor)
                .frame(width: 340, height: 460)
        } label: {
            Image(systemName: "smartphone")
        }
        .menuBarExtraStyle(.window)
    }
}
