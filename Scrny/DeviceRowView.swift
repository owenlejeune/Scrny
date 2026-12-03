import SwiftUI
import AppKit

struct DeviceRowView: View {
    @ObservedObject var monitor: DeviceMonitor
    let device: Device
    let systemImage: String
    let onInspectOptions: () -> Void
    
    @ObservedObject var options: DeviceOptions
    @State private var isHoveringRow = false
    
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
    
    private var isSessionActive: Bool {
        monitor.activeSessions.contains(device.id)
    }
    
    private var canInteract: Bool {
        device.isAvailable && monitor.scrcpyPath != nil
    }
    
    var body: some View {
        HStack(spacing: 8) {
            // Primary click target: launches or stops scrcpy directly (Control Center Bluetooth/Display pattern)
            Button(action: {
                monitor.selectedDeviceID = device.id
                monitor.toggleSession(for: device)
            }) {
                HStack(spacing: 10) {
                    // 28x28 circular Control Center status badge
                    ZStack {
                        Circle()
                            .fill(badgeBackground)
                            .frame(width: 28, height: 28)
                        
                        Image(systemName: systemImage)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(badgeForeground)
                    }
                    
                    // Device title & compact status subtitle
                    VStack(alignment: .leading, spacing: 1) {
                        Text(device.shortName)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(device.isAvailable ? .primary : .secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        
                        subtitleView
                    }
                    
                    Spacer(minLength: 4)
                    
                    // Subtle action state cue on hover or when active
                    if canInteract {
                        actionStateIndicator
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!canInteract)
            .help(rowHelpText)
            
            // Trailing options button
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
                .fill(rowBackground)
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
                    monitor.toggleSession(for: device)
                }) {
                    Label(
                        isSessionActive ? LocalizedStringKey("ctx_stop_mirroring") : LocalizedStringKey("ctx_mirror_device"),
                        systemImage: isSessionActive ? "stop.fill" : "play.fill"
                    )
                }
            }
            
            Button(action: {
                monitor.selectedDeviceID = device.id
                onInspectOptions()
            }) {
                Label("ctx_launch_options", systemImage: "slider.horizontal.3")
            }
            
            Divider()
            
            Button(action: {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(device.serial, forType: .string)
            }) {
                Label("ctx_copy_serial", systemImage: "doc.on.doc")
            }
            
            if options.hasCustomOptions && !isSessionActive {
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
        if isSessionActive {
            HStack(spacing: 4) {
                Circle()
                    .fill(Color.green)
                    .frame(width: 6, height: 6)
                Text("status_mirroring")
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
                    Text("·")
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
    
    @ViewBuilder
    private var actionStateIndicator: some View {
        if isSessionActive {
            Image(systemName: isHoveringRow ? "stop.fill" : "waveform")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(isHoveringRow ? Color.red : Color.accentColor)
                .frame(width: 20, height: 20)
                .transition(.opacity)
        } else if isHoveringRow {
            Image(systemName: "play.fill")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 20, height: 20)
                .transition(.opacity)
        }
    }
    
    private var badgeBackground: Color {
        if isSessionActive {
            return .accentColor
        }
        if !device.isAvailable {
            return Color.primary.opacity(0.05)
        }
        return Color.primary.opacity(isHoveringRow ? 0.14 : 0.09)
    }
    
    private var badgeForeground: Color {
        if isSessionActive {
            return .white
        }
        return device.isAvailable ? .primary : .secondary
    }
    
    private var rowBackground: Color {
        if isHoveringRow {
            return Color.primary.opacity(0.08)
        }
        return Color.clear
    }
    
    private var rowHelpText: Text {
        if !device.isAvailable {
            return Text(device.statusLabel ?? device.status)
        }
        if monitor.scrcpyPath == nil {
            return Text("err_scrcpy_not_found")
        }
        if isSessionActive {
            return Text(String(format: NSLocalizedString("help_stop_device", comment: ""), device.shortName))
        }
        return Text(String(format: NSLocalizedString("help_mirror_device", comment: ""), device.shortName))
    }
}
