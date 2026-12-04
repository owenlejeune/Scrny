import SwiftUI
import AppKit

struct DeviceRowView: View {
    @ObservedObject var monitor: DeviceMonitor
    let device: Device
    let systemImage: String
    let onInspectOptions: () -> Void
    
    @ObservedObject var options: DeviceOptions
    @State private var isHoveringRow = false
    @State private var isHoveringProfilesMenu = false
    
    init(
        monitor: DeviceMonitor,
        device: Device,
        systemImage: String,
        onInspectOptions: @escaping () -> Void
    ) {
        self.monitor = monitor
        self.device = device
        self.systemImage = systemImage
        self.onInspectOptions = onInspectOptions
        self.options = monitor.options(for: device.id)
    }
    
    private var deviceSessions: [ScrcpySession] {
        monitor.sessions(for: device.id)
    }
    
    private var activeCount: Int {
        deviceSessions.count
    }
    
    private var isSwitchingToWireless: Bool {
        monitor.switchingToWirelessDeviceIDs.contains(device.id)
    }
    
    private var canInteract: Bool {
        device.isAvailable && monitor.scrcpyPath != nil
    }
    
    var body: some View {
        HStack(spacing: 6) {
            Button(action: {
                monitor.selectedDeviceID = device.id
                monitor.launchScrcpy(for: device)
            }) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(badgeBackground)
                            .frame(width: 28, height: 28)
                        
                        Image(systemName: systemImage)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(badgeForeground)
                    }
                    
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 4) {
                            Text(device.shortName)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(device.isAvailable ? .primary : .secondary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                            
                            if device.isWireless {
                                Image(systemName: "wifi")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        subtitleView
                    }
                    
                    Spacer(minLength: 4)
                    
                    if isSwitchingToWireless {
                        ProgressView()
                            .controlSize(.mini)
                            .frame(width: 18, height: 18)
                    } else if canInteract && isHoveringRow {
                        Image(systemName: activeCount > 0 ? "plus" : "play.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 18, height: 18)
                            .transition(.opacity)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!canInteract)
            .help(rowHelpText)
            
            if !monitor.profiles.isEmpty && canInteract {
                Menu {
                    ForEach(monitor.profiles) { profile in
                        Button(action: {
                            monitor.selectedDeviceID = device.id
                            monitor.launchProfile(profile, for: device)
                        }) {
                            Label(profile.name, systemImage: profile.iconName)
                        }
                    }
                } label: {
                    Image(systemName: "bookmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isHoveringProfilesMenu ? .primary : .secondary)
                        .frame(width: 24, height: 24)
                        .background(
                            Circle()
                                .fill(isHoveringProfilesMenu ? Color.primary.opacity(0.1) : Color.clear)
                        )
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .onHover { hovering in
                    isHoveringProfilesMenu = hovering
                }
                .help(Text("help_launch_profile"))
            }
            
            CircularIconButton(
                systemImage: "slider.horizontal.3",
                size: 26,
                iconSize: 11.5,
                tint: .secondary,
                isHighlighted: options.hasCustomOptions,
                action: {
                    monitor.selectedDeviceID = device.id
                    onInspectOptions()
                }
            )
            .help(Text("help_launch_options"))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isHoveringRow ? Color.primary.opacity(0.08) : Color.clear)
        )
        .padding(.horizontal, 6)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                isHoveringRow = hovering
            }
        }
        .contextMenu {
            if canInteract {
                Button(action: {
                    monitor.launchScrcpy(for: device)
                }) {
                    Label(
                        activeCount > 0 ? LocalizedStringKey("ctx_launch_another") : LocalizedStringKey("ctx_mirror_device"),
                        systemImage: activeCount > 0 ? "plus" : "play.fill"
                    )
                }
                
                Button(action: {
                    var config = options.configuration
                    config.recordSession = true
                    monitor.launchScrcpy(for: device, configuration: config)
                }) {
                    Label("ctx_record_session", systemImage: "record.circle")
                }
                
                if !monitor.profiles.isEmpty {
                    Menu("ctx_launch_profile") {
                        ForEach(monitor.profiles) { profile in
                            Button(profile.name) {
                                monitor.launchProfile(profile, for: device)
                            }
                        }
                    }
                }
            }
            
            Button(action: {
                monitor.selectedDeviceID = device.id
                onInspectOptions()
            }) {
                Label("ctx_launch_options", systemImage: "slider.horizontal.3")
            }
            
            if device.isUSB && device.isAvailable && monitor.adbPath != nil {
                Button(action: {
                    monitor.switchToWireless(device: device)
                }) {
                    Label("ctx_switch_to_wireless", systemImage: "wifi")
                }
                .disabled(isSwitchingToWireless)
            }
            
            if device.isWireless && monitor.adbPath != nil {
                Button(role: .destructive, action: {
                    monitor.disconnectWireless(device: device)
                }) {
                    Label("ctx_disconnect_wireless", systemImage: "wifi.slash")
                }
            }
            
            if activeCount > 0 {
                Divider()
                
                Button(role: .destructive, action: {
                    monitor.stopAllSessions(for: device.id)
                }) {
                    Label(
                        activeCount == 1 ? LocalizedStringKey("ctx_stop_mirroring") : LocalizedStringKey("ctx_stop_device_sessions"),
                        systemImage: "stop.fill"
                    )
                }
            }
            
            Divider()
            
            Button(action: {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(device.serial, forType: .string)
            }) {
                Label("ctx_copy_serial", systemImage: "doc.on.doc")
            }
            
            if options.hasCustomOptions {
                Button(action: {
                    options.resetToDefaults()
                }) {
                    Label("ctx_reset_options", systemImage: "arrow.counterclockwise")
                }
            }
        }
    }
    
    @ViewBuilder
    private var subtitleView: some View {
        if activeCount > 0 {
            HStack(spacing: 4) {
                Circle()
                    .fill(Color.green)
                    .frame(width: 6, height: 6)
                Text(
                    activeCount == 1
                        ? NSLocalizedString("status_one_session", comment: "")
                        : String(format: NSLocalizedString("status_many_sessions", comment: ""), activeCount)
                )
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
            }
        } else if let statusLabel = device.statusLabel {
            Text(statusLabel)
                .font(.system(size: 11))
                .foregroundStyle(.orange)
                .lineLimit(1)
        } else {
            HStack(spacing: 4) {
                Text(device.serial)
                    .lineLimit(1)
                    .truncationMode(.middle)
                
                if options.hasCustomOptions {
                    Text(verbatim: "·")
                    Text(
                        options.activeOptionsCount == 1
                            ? NSLocalizedString("status_one_option", comment: "")
                            : String(format: NSLocalizedString("status_many_options", comment: ""), options.activeOptionsCount)
                    )
                }
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
        }
    }
    
    private var badgeBackground: Color {
        if activeCount > 0 {
            return .accentColor
        }
        if !device.isAvailable {
            return Color.primary.opacity(0.05)
        }
        return Color.primary.opacity(isHoveringRow ? 0.14 : 0.09)
    }
    
    private var badgeForeground: Color {
        if activeCount > 0 {
            return .white
        }
        return device.isAvailable ? .primary : .secondary
    }
    
    private var rowHelpText: Text {
        if !device.isAvailable {
            return Text(device.statusLabel ?? device.status)
        }
        if monitor.scrcpyPath == nil {
            return Text("err_scrcpy_not_found")
        }
        if activeCount > 0 {
            return Text(String(format: NSLocalizedString("help_launch_another", comment: ""), device.shortName))
        }
        return Text(String(format: NSLocalizedString("help_mirror_device", comment: ""), device.shortName))
    }
}
