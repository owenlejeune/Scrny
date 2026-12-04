import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct DeviceRowView: View {
    @ObservedObject var monitor: DeviceMonitor
    let device: Device
    let systemImage: String
    let onInspectOptions: () -> Void
    let onRenameDevice: () -> Void
    
    @ObservedObject var options: DeviceOptions
    @State private var isHoveringRow = false
    @State private var isHoveringProfilesMenu = false
    @State private var isDropTargeted = false
    
    init(
        monitor: DeviceMonitor,
        device: Device,
        systemImage: String,
        onInspectOptions: @escaping () -> Void,
        onRenameDevice: @escaping () -> Void
    ) {
        self.monitor = monitor
        self.device = device
        self.systemImage = systemImage
        self.onInspectOptions = onInspectOptions
        self.onRenameDevice = onRenameDevice
        self.options = monitor.options(for: device.id)
    }
    
    private var deviceName: String {
        monitor.displayName(for: device)
    }
    
    private var deviceSessions: [ScrcpySession] {
        monitor.sessions(for: device.id)
    }
    
    private var activeCount: Int {
        deviceSessions.count
    }
    
    private var isBusy: Bool {
        monitor.isDeviceBusy(device.id)
    }
    
    private var canInteract: Bool {
        device.isAvailable && monitor.scrcpyPath != nil
    }
    
    private var canUseADB: Bool {
        device.isAvailable && monitor.adbPath != nil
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
                        
                        Image(systemName: isDropTargeted ? "arrow.down.doc.fill" : systemImage)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(badgeForeground)
                    }
                    
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 4) {
                            Text(deviceName)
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
                    
                    if isBusy {
                        ProgressView()
                            .controlSize(.mini)
                            .frame(width: 18, height: 18)
                    } else if canInteract && isHoveringRow && !isDropTargeted {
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
                .fill(rowBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(isDropTargeted ? Color.accentColor : Color.clear, lineWidth: 1.5)
        )
        .padding(.horizontal, 6)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                isHoveringRow = hovering
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            guard canUseADB else { return false }
            return handleDrop(providers: providers)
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
            
            if canUseADB {
                Button(action: {
                    monitor.captureScreenshot(for: device, saveToDisk: false)
                }) {
                    Label("ctx_copy_screenshot", systemImage: "camera.viewfinder")
                }
                .disabled(isBusy)
                
                Menu("ctx_utilities") {
                    Button(action: {
                        monitor.captureScreenshot(for: device, saveToDisk: true)
                    }) {
                        Label("ctx_save_screenshot", systemImage: "photo")
                    }
                    
                    Divider()
                    
                    Button(action: pickAndInstallAPK) {
                        Label("ctx_install_apk", systemImage: "shippingbox")
                    }
                    
                    Button(action: pickAndSendFiles) {
                        Label("ctx_send_file", systemImage: "arrow.up.doc")
                    }
                    
                    Divider()
                    
                    Button(action: {
                        monitor.toggleDevicePower(for: device)
                    }) {
                        Label("ctx_toggle_screen", systemImage: "power")
                    }
                    
                    Button(action: {
                        monitor.openDeveloperSettings(for: device)
                    }) {
                        Label("ctx_open_dev_settings", systemImage: "wrench.and.screwdriver")
                    }
                    
                    Button(role: .destructive, action: {
                        monitor.rebootDevice(for: device)
                    }) {
                        Label("ctx_reboot_device", systemImage: "arrow.clockwise")
                    }
                }
                .disabled(isBusy)
            }
            
            Button(action: {
                monitor.selectedDeviceID = device.id
                onInspectOptions()
            }) {
                Label("ctx_launch_options", systemImage: "slider.horizontal.3")
            }
            
            if device.isUSB && canUseADB {
                Button(action: {
                    monitor.switchToWireless(device: device)
                }) {
                    Label("ctx_switch_to_wireless", systemImage: "wifi")
                }
                .disabled(isBusy)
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
                monitor.selectedDeviceID = device.id
                onRenameDevice()
            }) {
                Label("ctx_rename_device", systemImage: "pencil")
            }
            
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
        if isDropTargeted {
            Text("status_drop_to_send")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.accentColor)
                .lineLimit(1)
        } else if activeCount > 0 {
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
    
    private var rowBackground: Color {
        if isDropTargeted {
            return Color.accentColor.opacity(0.12)
        }
        return isHoveringRow ? Color.primary.opacity(0.08) : Color.clear
    }
    
    private var badgeBackground: Color {
        if isDropTargeted || activeCount > 0 {
            return .accentColor
        }
        if !device.isAvailable {
            return Color.primary.opacity(0.05)
        }
        return Color.primary.opacity(isHoveringRow ? 0.14 : 0.09)
    }
    
    private var badgeForeground: Color {
        if isDropTargeted || activeCount > 0 {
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
            return Text(String(format: NSLocalizedString("help_launch_another", comment: ""), deviceName))
        }
        return Text(String(format: NSLocalizedString("help_mirror_device", comment: ""), deviceName))
    }
    
    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        let matching = providers.filter { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }
        guard !matching.isEmpty else { return false }
        
        let group = DispatchGroup()
        var urls: [URL] = []
        let lock = NSLock()
        
        for provider in matching {
            group.enter()
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                defer { group.leave() }
                if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                    lock.lock()
                    urls.append(url)
                    lock.unlock()
                } else if let url = item as? URL {
                    lock.lock()
                    urls.append(url)
                    lock.unlock()
                }
            }
        }
        
        group.notify(queue: .main) {
            if !urls.isEmpty {
                monitor.handleFiles(urls, for: device)
            }
        }
        return true
    }
    
    private func pickAndInstallAPK() {
        NSApp.activate()
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        if let apkType = UTType(filenameExtension: "apk") {
            panel.allowedContentTypes = [apkType]
        }
        if panel.runModal() == .OK, !panel.urls.isEmpty {
            monitor.handleFiles(panel.urls, for: device)
        }
    }
    
    private func pickAndSendFiles() {
        NSApp.activate()
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        if panel.runModal() == .OK, !panel.urls.isEmpty {
            monitor.handleFiles(panel.urls, for: device)
        }
    }
}
