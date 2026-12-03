import SwiftUI
import AppKit

struct MainPopoverView: View {
    @ObservedObject var monitor: DeviceMonitor
    @State private var inspectedDeviceID: String? = nil
    
    private var inspectedDevice: Device? {
        guard let inspectedDeviceID else { return nil }
        return monitor.devices.first(where: { $0.id == inspectedDeviceID })
    }
    
    var body: some View {
        Group {
            if let device = inspectedDevice {
                DeviceOptionsView(
                    monitor: monitor,
                    device: device,
                    onBack: {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            inspectedDeviceID = nil
                        }
                    }
                )
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .trailing).combined(with: .opacity)
                ))
            } else {
                rootMenuView
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
            }
        }
        .clipped()
        .onChange(of: monitor.devices) { _, devices in
            if let id = inspectedDeviceID, !devices.contains(where: { $0.id == id }) {
                withAnimation(.easeInOut(duration: 0.18)) {
                    inspectedDeviceID = nil
                }
            }
        }
    }
    
    private var rootMenuView: some View {
        VStack(spacing: 0) {
            // Compact Control Center-style header
            HStack(spacing: 8) {
                Text("app_title")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
                
                Spacer()
                
                if !monitor.activeSessions.isEmpty {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 6, height: 6)
                        Text(
                            monitor.activeSessions.count == 1
                                ? NSLocalizedString("status_one_active", comment: "")
                                : String(format: NSLocalizedString("status_many_active", comment: ""), monitor.activeSessions.count)
                        )
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(
                        Capsule()
                            .fill(Color.primary.opacity(0.06))
                    )
                }
                
                if monitor.isChecking {
                    ProgressView()
                        .controlSize(.mini)
                        .frame(width: 24, height: 24)
                } else {
                    CircularIconButton(
                        systemImage: "arrow.clockwise",
                        size: 24,
                        iconSize: 11.5,
                        tint: .secondary,
                        action: {
                            monitor.refresh(isManual: true)
                        }
                    )
                    .help(Text("help_refresh"))
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 11)
            .padding(.bottom, 8)
            
            PopoverDivider()
            
            // Dependency warnings & ADB errors
            if monitor.adbPath == nil || monitor.scrcpyPath == nil || monitor.errorMessage != nil {
                VStack(spacing: 6) {
                    if monitor.adbPath == nil {
                        WarningCard(
                            title: "err_adb_not_found",
                            subtitle: "err_adb_hint",
                            actionUrl: "https://developer.android.com/tools/adb",
                            actionText: "btn_setup"
                        )
                    }
                    if monitor.scrcpyPath == nil {
                        WarningCard(
                            title: "err_scrcpy_not_found",
                            subtitle: "err_scrcpy_hint",
                            actionUrl: "https://github.com/Genymobile/scrcpy",
                            actionText: "btn_install"
                        )
                    }
                    if let errorMessage = monitor.errorMessage {
                        WarningCard(
                            title: LocalizedStringKey(errorMessage)
                        )
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                
                PopoverDivider()
            }
            
            // Device list or compact empty state
            if monitor.devices.isEmpty {
                emptyStateView
            } else if monitor.devices.count > 6 {
                ScrollView(.vertical) {
                    deviceSectionsView
                }
                .frame(height: 320)
            } else {
                deviceSectionsView
            }
            
            PopoverDivider()
            
            // Native macOS menu bar footer rows
            VStack(spacing: 1) {
                if monitor.activeSessions.count > 1 {
                    MenuActionRow(
                        title: "btn_stop_all_sessions",
                        role: .destructive,
                        action: {
                            monitor.stopAllSessions()
                        }
                    )
                }
                
                MenuActionRow(
                    title: monitor.isChecking ? "btn_refreshing" : "btn_refresh_devices",
                    shortcutHint: "⌘R",
                    isDisabled: monitor.isChecking,
                    action: {
                        monitor.refresh(isManual: true)
                    }
                )
                .keyboardShortcut("r", modifiers: .command)
                
                MenuActionRow(
                    title: "btn_quit",
                    shortcutHint: "⌘Q",
                    action: {
                        NSApplication.shared.terminate(nil)
                    }
                )
                .keyboardShortcut("q", modifiers: .command)
            }
            .padding(.vertical, 6)
        }
    }
    
    private var deviceSectionsView: some View {
        VStack(alignment: .leading, spacing: 2) {
            if !monitor.physicalDevices.isEmpty {
                SectionHeader(title: "section_physical")
                
                ForEach(monitor.physicalDevices) { device in
                    DeviceRowView(
                        monitor: monitor,
                        device: device,
                        systemImage: "smartphone",
                        onInspectOptions: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                inspectedDeviceID = device.id
                            }
                        }
                    )
                }
            }
            
            if !monitor.emulators.isEmpty {
                if !monitor.physicalDevices.isEmpty {
                    PopoverDivider()
                        .padding(.top, 6)
                }
                
                SectionHeader(title: "section_emulators")
                
                ForEach(monitor.emulators) { device in
                    DeviceRowView(
                        monitor: monitor,
                        device: device,
                        systemImage: "display",
                        onInspectOptions: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                inspectedDeviceID = device.id
                            }
                        }
                    )
                }
            }
        }
        .padding(.bottom, 6)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 6) {
            Image(systemName: "smartphone")
                .font(.system(size: 24, weight: .light))
                .foregroundStyle(.tertiary)
            
            Text("status_no_devices")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.secondary)
            
            Text("status_no_devices_hint")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity)
    }
}
