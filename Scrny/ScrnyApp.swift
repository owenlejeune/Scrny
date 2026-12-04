import SwiftUI
import AppKit
import AppIntents

final class ScrnyAppDelegate: NSObject, NSApplicationDelegate {
    static var onWillTerminate: (() -> Void)?
    
    func applicationWillTerminate(_ notification: Notification) {
        Self.onWillTerminate?()
    }
}

@main
struct ScrnyApp: App {
    @NSApplicationDelegateAdaptor(ScrnyAppDelegate.self) private var appDelegate
    @State private var settings: AppSettings
    @State private var monitor: DeviceMonitor
    
    init() {
        let appSettings = AppSettings()
        let deviceMonitor = DeviceMonitor(settings: appSettings)
        _settings = State(initialValue: appSettings)
        _monitor = State(initialValue: deviceMonitor)
        ScrnyAppDelegate.onWillTerminate = { [weak deviceMonitor] in
            deviceMonitor?.prepareForTermination()
        }
        AppDependencyManager.shared.add(dependency: deviceMonitor)
        ScrnyAppShortcuts.updateAppShortcutParameters()
    }
    
    var body: some Scene {
        MenuBarExtra {
            MainPopoverView(monitor: monitor)
                .frame(width: 304)
        } label: {
            if monitor.activeSessions.isEmpty {
                Image(systemName: "smartphone")
                    .symbolRenderingMode(.monochrome)
                    .accessibilityLabel(Text("app_title"))
            } else {
                HStack(spacing: 3) {
                    Image(systemName: "smartphone")
                        .symbolRenderingMode(.monochrome)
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
