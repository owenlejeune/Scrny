import SwiftUI

@main
struct ScrnyApp: App {
    @StateObject private var monitor = DeviceMonitor()
    
    var body: some Scene {
        MenuBarExtra {
            MainPopoverView(monitor: monitor)
                .frame(width: 304)
        } label: {
            if monitor.activeSessions.isEmpty {
                Image(systemName: "smartphone")
                    .accessibilityLabel(Text("app_title"))
            } else {
                HStack(spacing: 3) {
                    Image(systemName: "smartphone")
                    Text("\(monitor.activeSessions.count)")
                        .monospacedDigit()
                }
                .accessibilityLabel(
                    Text(String(format: NSLocalizedString("a11y_menubar_active", comment: ""), monitor.activeSessions.count))
                )
            }
        }
        .menuBarExtraStyle(.window)
    }
}
