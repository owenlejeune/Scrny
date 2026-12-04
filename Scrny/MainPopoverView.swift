import SwiftUI
import AppKit

struct MainPopoverView: View {
    private enum Destination: Equatable {
        case root
        case deviceOptions(String)
        case wireless
    }
    
    @ObservedObject var monitor: DeviceMonitor
    @Environment(\.openSettings) private var openSettings
    @State private var destination: Destination = .root
    
    private var inspectedDevice: Device? {
        guard case let .deviceOptions(deviceID) = destination else { return nil }
        return monitor.devices.first(where: { $0.id == deviceID })
    }
    
    private var totalContentRows: Int {
        monitor.activeSessions.count + monitor.devices.count + monitor.profiles.count
    }
    
    var body: some View {
        Group {
            if let device = inspectedDevice {
                DeviceOptionsView(
                    monitor: monitor,
                    device: device,
                    onBack: {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            destination = .root
                        }
                    }
                )
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .trailing).combined(with: .opacity)
                ))
            } else if destination == .wireless {
                WirelessADBView(
                    monitor: monitor,
                    onBack: {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            destination = .root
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
            if case let .deviceOptions(id) = destination, !devices.contains(where: { $0.id == id }) {
                withAnimation(.easeInOut(duration: 0.18)) {
                    destination = .root
                }
            }
        }
    }
    
    private var rootMenuView: some View {
        VStack(spacing: 0) {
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
            
            if let notice = monitor.wirelessNotice {
                WirelessNoticeBanner(notice: notice) {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        monitor.dismissWirelessNotice()
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                
                PopoverDivider()
            }
            
            if let recordingURL = monitor.lastRecordingURL {
                RecordingSavedBanner(
                    url: recordingURL,
                    onReveal: {
                        NSWorkspace.shared.activateFileViewerSelecting([recordingURL])
                        monitor.dismissLastRecording()
                    },
                    onDismiss: {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            monitor.dismissLastRecording()
                        }
                    }
                )
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                
                PopoverDivider()
            }
            
            if totalContentRows > 7 {
                ScrollView(.vertical) {
                    mainSectionsContent
                }
                .frame(height: 360)
            } else {
                mainSectionsContent
            }
            
            PopoverDivider()
            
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
                    title: "btn_connect_wireless",
                    systemImage: "wifi",
                    isDisabled: monitor.adbPath == nil,
                    action: {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            destination = .wireless
                        }
                    }
                )
                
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
                    title: "btn_settings",
                    shortcutHint: "⌘,",
                    action: {
                        NSApp.activate()
                        openSettings()
                    }
                )
                .keyboardShortcut(",", modifiers: .command)
                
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
    
    private var mainSectionsContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !monitor.activeSessions.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    SectionHeader(title: "section_active_sessions")
                    
                    ForEach(monitor.activeSessions) { session in
                        ActiveSessionRow(session: session) {
                            monitor.stopSession(session.id)
                        }
                    }
                }
                .padding(.bottom, 6)
                
                PopoverDivider()
            }
            
            if monitor.devices.isEmpty {
                emptyStateView
            } else {
                deviceSectionsView
            }
            
            if !monitor.profiles.isEmpty {
                PopoverDivider()
                
                VStack(alignment: .leading, spacing: 2) {
                    SectionHeader(title: "section_profiles")
                    
                    ForEach(monitor.profiles) { profile in
                        ProfileMenuRow(monitor: monitor, profile: profile)
                    }
                }
                .padding(.bottom, 6)
            }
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
                                destination = .deviceOptions(device.id)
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
                                destination = .deviceOptions(device.id)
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
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity)
    }
}

private struct WirelessNoticeBanner: View {
    let notice: WirelessNotice
    let onDismiss: () -> Void
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: notice.isError ? "exclamationmark.triangle.fill" : "wifi")
                .font(.system(size: 13))
                .foregroundStyle(notice.isError ? Color.orange : Color.green)
                .frame(width: 22, height: 22)
            
            Text(notice.message)
                .font(.system(size: 11.5))
                .foregroundStyle(.primary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
            
            Spacer(minLength: 4)
            
            CircularIconButton(
                systemImage: "xmark",
                size: 20,
                iconSize: 9.5,
                tint: .secondary,
                action: onDismiss
            )
            .help(Text("btn_dismiss"))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill((notice.isError ? Color.orange : Color.green).opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder((notice.isError ? Color.orange : Color.green).opacity(0.2), lineWidth: 0.5)
        )
    }
}

private struct RecordingSavedBanner: View {
    let url: URL
    let onReveal: () -> Void
    let onDismiss: () -> Void
    
    @State private var isHoveringReveal = false
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "film.fill")
                .font(.system(size: 13))
                .foregroundStyle(Color.accentColor)
                .frame(width: 22, height: 22)
            
            VStack(alignment: .leading, spacing: 1) {
                Text("status_recording_saved")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.primary)
                
                Text(url.lastPathComponent)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            
            Spacer(minLength: 4)
            
            Button(action: onReveal) {
                Text("btn_reveal_in_finder")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(Color.primary.opacity(isHoveringReveal ? 0.14 : 0.08))
                    )
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                isHoveringReveal = hovering
            }
            
            CircularIconButton(
                systemImage: "xmark",
                size: 20,
                iconSize: 9.5,
                tint: .secondary,
                action: onDismiss
            )
            .help(Text("btn_dismiss"))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.accentColor.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.accentColor.opacity(0.18), lineWidth: 0.5)
        )
    }
}

private struct ActiveSessionRow: View {
    let session: ScrcpySession
    let onStop: () -> Void
    
    @State private var isHoveringRow = false
    @State private var isHoveringStop = false
    
    var body: some View {
        HStack(spacing: 8) {
            if session.recordingURL != nil {
                Image(systemName: "record.circle.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(.red)
                    .padding(.leading, 2)
            } else {
                Circle()
                    .fill(Color.green)
                    .frame(width: 7, height: 7)
                    .padding(.leading, 4)
            }
            
            VStack(alignment: .leading, spacing: 1) {
                Text(session.deviceName)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                
                Text(session.label)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            
            Spacer(minLength: 4)
            
            Button(action: onStop) {
                Image(systemName: "stop.fill")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(isHoveringStop ? .white : .secondary)
                    .frame(width: 22, height: 22)
                    .background(
                        Circle()
                            .fill(isHoveringStop ? Color.red : Color.primary.opacity(isHoveringRow ? 0.1 : 0.06))
                    )
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.12)) {
                    isHoveringStop = hovering
                }
            }
            .help(Text("help_stop_session"))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(isHoveringRow ? Color.primary.opacity(0.06) : Color.clear)
        )
        .padding(.horizontal, 6)
        .onHover { hovering in
            isHoveringRow = hovering
        }
    }
}

private struct ProfileMenuRow: View {
    @ObservedObject var monitor: DeviceMonitor
    let profile: LaunchProfile
    
    @State private var isHovering = false
    
    private var availableDevices: [Device] {
        monitor.availableDevices
    }
    
    private var canLaunch: Bool {
        !availableDevices.isEmpty && monitor.scrcpyPath != nil
    }
    
    var body: some View {
        Group {
            if availableDevices.count > 1 && monitor.scrcpyPath != nil {
                Menu {
                    ForEach(availableDevices) { device in
                        Button(action: {
                            monitor.launchProfile(profile, for: device)
                        }) {
                            Label(device.shortName, systemImage: device.isEmulator ? "display" : "smartphone")
                        }
                    }
                } label: {
                    rowContent(trailingIcon: "chevron.up.chevron.down")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
            } else {
                Button(action: {
                    if let device = availableDevices.first {
                        monitor.launchProfile(profile, for: device)
                    }
                }) {
                    rowContent(trailingIcon: canLaunch && isHovering ? "play.fill" : nil)
                }
                .buttonStyle(.plain)
                .disabled(!canLaunch)
            }
        }
        .padding(.horizontal, 6)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                isHovering = hovering
            }
        }
        .help(profileHelpText)
        .contextMenu {
            if canLaunch {
                if availableDevices.count == 1, let device = availableDevices.first {
                    Button(action: {
                        monitor.launchProfile(profile, for: device)
                    }) {
                        Label(
                            String(format: NSLocalizedString("ctx_launch_on_device", comment: ""), device.shortName),
                            systemImage: "play.fill"
                        )
                    }
                } else {
                    Menu("ctx_launch_on") {
                        ForEach(availableDevices) { device in
                            Button(device.shortName) {
                                monitor.launchProfile(profile, for: device)
                            }
                        }
                    }
                }
                Divider()
            }
            
            Button(role: .destructive, action: {
                monitor.deleteProfile(profile.id)
            }) {
                Label("ctx_delete_profile", systemImage: "trash")
            }
        }
    }
    
    private func rowContent(trailingIcon: String?) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.primary.opacity(isHovering && canLaunch ? 0.14 : 0.08))
                    .frame(width: 26, height: 26)
                
                Image(systemName: profile.iconName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(canLaunch ? .primary : .secondary)
            }
            
            VStack(alignment: .leading, spacing: 1) {
                Text(profile.name)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(canLaunch ? .primary : .secondary)
                    .lineLimit(1)
                
                Text(profile.configuration.summary)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            
            Spacer(minLength: 4)
            
            if let trailingIcon {
                Image(systemName: trailingIcon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 18, height: 18)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isHovering && canLaunch ? Color.primary.opacity(0.08) : Color.clear)
        )
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
    
    private var profileHelpText: Text {
        if let device = availableDevices.first, availableDevices.count == 1, monitor.scrcpyPath != nil {
            return Text(String(format: NSLocalizedString("help_launch_profile_on", comment: ""), profile.name, device.shortName))
        }
        if availableDevices.count > 1, monitor.scrcpyPath != nil {
            return Text("help_choose_device_profile")
        }
        return Text("help_profile_no_device")
    }
}
