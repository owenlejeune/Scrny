import SwiftUI
import AppIntents

@main
struct ScrnyApp: App {
    @StateObject private var settings: AppSettings
    @StateObject private var monitor: DeviceMonitor
    
    init() {
        let appSettings = AppSettings()
        _settings = StateObject(wrappedValue: appSettings)
        _monitor = StateObject(wrappedValue: DeviceMonitor(settings: appSettings))
        ScrnyAppShortcuts.updateAppShortcutParameters()
    }
    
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
                    Text(
                        monitor.activeSessions.count == 1
                            ? NSLocalizedString("a11y_menubar_active_one", comment: "")
                            : String(format: NSLocalizedString("a11y_menubar_active", comment: ""), monitor.activeSessions.count)
                    )
                )
            }
        }
        .menuBarExtraStyle(.window)
        
        Settings {
            SettingsView(settings: settings, monitor: monitor)
        }
    }
}
