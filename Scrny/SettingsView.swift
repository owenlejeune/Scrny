import SwiftUI
import AppKit
import Carbon.HIToolbox

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var monitor: DeviceMonitor
    
    var body: some View {
        TabView {
            GeneralSettingsTab(settings: settings, monitor: monitor)
                .tabItem {
                    Label("settings_tab_general", systemImage: "gearshape")
                }
            
            ProfilesSettingsTab(monitor: monitor)
                .tabItem {
                    Label("settings_tab_profiles", systemImage: "bookmark.fill")
                }
            
            ToolsSettingsTab(settings: settings, monitor: monitor)
                .tabItem {
                    Label("settings_tab_tools", systemImage: "wrench.and.screwdriver")
                }
        }
        .frame(width: 600, height: 460)
    }
}

private struct GeneralSettingsTab: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var monitor: DeviceMonitor
    
    private var sortedKnownDevices: [(id: String, name: String)] {
        var combined = settings.knownDevices
        for device in monitor.devices {
            combined[device.id] = device.shortName
        }
        return combined
            .map { (id: $0.key, name: $0.value) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
    
    var body: some View {
        Form {
            Section("settings_section_startup") {
                Toggle(
                    "settings_launch_at_login",
                    isOn: Binding(
                        get: { settings.launchAtLogin },
                        set: { settings.setLaunchAtLogin($0) }
                    )
                )
                
                if let error = settings.launchAtLoginError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                
                Picker("settings_polling_interval", selection: $settings.pollingInterval) {
                    Text("interval_2s").tag(2.0)
                    Text("interval_5s").tag(5.0)
                    Text("interval_10s").tag(10.0)
                    Text("interval_30s").tag(30.0)
                }
            }
            
            Section("settings_section_recordings") {
                LabeledContent("settings_recordings_folder") {
                    HStack(spacing: 6) {
                        Text(settings.displayRecordingsDirectory)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        
                        Button("btn_choose_folder") {
                            chooseRecordingsFolder()
                        }
                        .controlSize(.small)
                        
                        Button("btn_reveal_in_finder") {
                            let dir = settings.resolvedRecordingsDirectory
                            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                            NSWorkspace.shared.open(dir)
                        }
                        .controlSize(.small)
                        
                        if !settings.recordingsDirectoryPath.isEmpty {
                            Button("btn_reset") {
                                settings.recordingsDirectoryPath = ""
                            }
                            .controlSize(.small)
                        }
                    }
                }
            }
            
            Section {
                if sortedKnownDevices.isEmpty {
                    Text("settings_autolaunch_no_devices")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(sortedKnownDevices, id: \.id) { entry in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                TextField(
                                    entry.name,
                                    text: Binding(
                                        get: { settings.deviceNicknames[entry.id] ?? "" },
                                        set: { settings.setNickname($0, for: entry.id) }
                                    )
                                )
                                .textFieldStyle(.roundedBorder)
                                .controlSize(.small)
                                .frame(width: 170)
                                
                                Text(entry.id)
                                    .font(.system(size: 10.5, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            if !monitor.profiles.isEmpty {
                                Picker(
                                    "",
                                    selection: Binding<UUID?>(
                                        get: { settings.autoLaunchProfilesByDevice[entry.id] },
                                        set: { settings.setAutoLaunchProfile($0, for: entry.id) }
                                    )
                                ) {
                                    Text("settings_autolaunch_off").tag(UUID?.none)
                                    ForEach(monitor.profiles) { profile in
                                        Text(profile.name).tag(Optional(profile.id))
                                    }
                                }
                                .labelsHidden()
                                .frame(width: 160)
                            }
                        }
                    }
                }
            } header: {
                Text("settings_section_devices")
            } footer: {
                Text(
                    monitor.profiles.isEmpty
                        ? LocalizedStringKey("settings_autolaunch_no_profiles")
                        : LocalizedStringKey("settings_autolaunch_footer")
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Section {
                LabeledContent("settings_shortcuts_app_label") {
                    Button("btn_open_shortcuts") {
                        if let url = URL(string: "shortcuts://") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .controlSize(.small)
                }
            } header: {
                Text("settings_section_shortcuts")
            } footer: {
                Text("settings_shortcuts_footer")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onAppear {
            settings.refreshLaunchAtLoginStatus()
        }
    }
    
    private func chooseRecordingsFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = settings.resolvedRecordingsDirectory
        if panel.runModal() == .OK, let url = panel.url {
            settings.recordingsDirectoryPath = url.path
        }
    }
}

private struct ProfilesSettingsTab: View {
    @ObservedObject var monitor: DeviceMonitor
    @State private var selectedProfileID: UUID? = nil
    
    private var selectedIndex: Int? {
        guard let selectedProfileID else { return nil }
        return monitor.profiles.firstIndex(where: { $0.id == selectedProfileID })
    }
    
    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                if monitor.profiles.isEmpty {
                    VStack(spacing: 6) {
                        Image(systemName: "bookmark")
                            .font(.system(size: 22, weight: .light))
                            .foregroundStyle(.tertiary)
                        Text("settings_profiles_empty")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(selection: $selectedProfileID) {
                        ForEach(monitor.profiles) { profile in
                            HStack(spacing: 8) {
                                Image(systemName: profile.iconName)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 18)
                                
                                VStack(alignment: .leading, spacing: 1) {
                                    HStack(spacing: 4) {
                                        Text(profile.name)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .lineLimit(1)
                                        
                                        Spacer(minLength: 2)
                                        
                                        if let hotkey = profile.hotkey {
                                            Text(verbatim: hotkey.displayString)
                                                .font(.system(size: 10.5))
                                                .foregroundStyle(.tertiary)
                                        }
                                    }
                                    Text(profile.configuration.summary)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            .padding(.vertical, 2)
                            .tag(profile.id)
                        }
                    }
                    .listStyle(.sidebar)
                }
                
                Divider()
                
                HStack(spacing: 4) {
                    Button(action: addNewProfile) {
                        Image(systemName: "plus")
                            .frame(width: 22, height: 20)
                    }
                    .buttonStyle(.borderless)
                    .help(Text("help_new_profile"))
                    
                    Button(action: duplicateSelected) {
                        Image(systemName: "doc.on.doc")
                            .frame(width: 22, height: 20)
                    }
                    .buttonStyle(.borderless)
                    .disabled(selectedProfileID == nil)
                    .help(Text("help_duplicate_profile"))
                    
                    Button(action: deleteSelected) {
                        Image(systemName: "minus")
                            .frame(width: 22, height: 20)
                    }
                    .buttonStyle(.borderless)
                    .disabled(selectedProfileID == nil)
                    .help(Text("ctx_delete_profile"))
                    
                    Spacer()
                    
                    Button(action: { moveSelected(offset: -1) }) {
                        Image(systemName: "chevron.up")
                            .frame(width: 20, height: 20)
                    }
                    .buttonStyle(.borderless)
                    .disabled(selectedIndex == nil || selectedIndex == 0)
                    .help(Text("help_move_up"))
                    
                    Button(action: { moveSelected(offset: 1) }) {
                        Image(systemName: "chevron.down")
                            .frame(width: 20, height: 20)
                    }
                    .buttonStyle(.borderless)
                    .disabled(selectedIndex == nil || selectedIndex == monitor.profiles.count - 1)
                    .help(Text("help_move_down"))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
            }
            .frame(width: 200)
            
            Divider()
            
            if let id = selectedProfileID,
               let profile = monitor.profiles.first(where: { $0.id == id }) {
                ProfileDetailEditor(
                    profile: Binding(
                        get: {
                            monitor.profiles.first(where: { $0.id == id }) ?? profile
                        },
                        set: { updated in
                            monitor.updateProfile(updated)
                        }
                    )
                )
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 26, weight: .light))
                        .foregroundStyle(.tertiary)
                    Text("settings_profiles_select_hint")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Button("btn_create_profile") {
                        addNewProfile()
                    }
                    .buttonStyle(.bordered)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear {
            if selectedProfileID == nil {
                selectedProfileID = monitor.profiles.first?.id
            }
        }
    }
    
    private func addNewProfile() {
        let created = monitor.createProfile(name: NSLocalizedString("profile_new_default_name", comment: ""))
        selectedProfileID = created.id
    }
    
    private func duplicateSelected() {
        guard let selectedProfileID,
              let duplicated = monitor.duplicateProfile(selectedProfileID) else { return }
        self.selectedProfileID = duplicated.id
    }
    
    private func deleteSelected() {
        guard let selectedProfileID else { return }
        let previousIndex = selectedIndex ?? 0
        monitor.deleteProfile(selectedProfileID)
        if monitor.profiles.isEmpty {
            self.selectedProfileID = nil
        } else {
            let nextIndex = min(previousIndex, monitor.profiles.count - 1)
            self.selectedProfileID = monitor.profiles[nextIndex].id
        }
    }
    
    private func moveSelected(offset: Int) {
        guard let selectedProfileID else { return }
        monitor.moveProfile(selectedProfileID, offset: offset)
    }
}

private struct ProfileDetailEditor: View {
    @Binding var profile: LaunchProfile
    
    private var cliPreview: String {
        let recordingPlaceholder = profile.configuration.recordSession
            ? "~/Movies/Scrny/recording.\(profile.configuration.recordFormat)"
            : nil
        let args = profile.configuration.scrcpyArguments(recordingPath: recordingPlaceholder)
        return args.isEmpty ? "scrcpy" : "scrcpy " + args.joined(separator: " ")
    }
    
    var body: some View {
        Form {
            Section("settings_profile_identity") {
                TextField("profile_name_placeholder", text: $profile.name)
                
                LabeledContent("settings_profile_icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(26), spacing: 6), count: 6), spacing: 6) {
                        ForEach(LaunchProfile.availableIcons, id: \.self) { icon in
                            Button(action: {
                                profile.iconName = icon
                            }) {
                                Image(systemName: icon)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(profile.iconName == icon ? .white : .primary)
                                    .frame(width: 26, height: 24)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(profile.iconName == icon ? Color.accentColor : Color.primary.opacity(0.07))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                
                LabeledContent("settings_profile_hotkey") {
                    HotkeyRecorderControl(hotkey: $profile.hotkey)
                }
            }
            
            Section("section_display_window") {
                Picker("settings_video_source", selection: $profile.configuration.videoSource) {
                    Text("video_source_display").tag("display")
                    Text("video_source_camera").tag("camera")
                }
                .pickerStyle(.segmented)
                
                if profile.configuration.isCameraMode {
                    Picker("label_camera_facing", selection: $profile.configuration.cameraFacing) {
                        Text("camera_facing_back").tag("back")
                        Text("camera_facing_front").tag("front")
                        Text("camera_facing_external").tag("external")
                    }
                    Toggle("opt_camera_torch", isOn: $profile.configuration.cameraTorch)
                }
                
                Toggle("opt_always_on_top", isOn: $profile.configuration.alwaysOnTop)
                Toggle("opt_fullscreen", isOn: $profile.configuration.fullscreen)
                Toggle("opt_window_borderless", isOn: $profile.configuration.windowBorderless)
                Toggle("opt_record_session", isOn: $profile.configuration.recordSession)
                
                if profile.configuration.recordSession {
                    Picker("label_record_format", selection: $profile.configuration.recordFormat) {
                        Text(verbatim: "MP4").tag("mp4")
                        Text(verbatim: "MKV").tag("mkv")
                    }
                }
                
                if !profile.configuration.isCameraMode {
                    Toggle("opt_new_display", isOn: $profile.configuration.newDisplay)
                    
                    if profile.configuration.newDisplay {
                        Picker("label_resolution", selection: $profile.configuration.newDisplayResolutionType) {
                            Text("res_default").tag("default")
                            Text(verbatim: "2560 × 1440").tag("2560x1440")
                            Text(verbatim: "1920 × 1080").tag("1920x1080")
                            Text(verbatim: "1080 × 1920").tag("1080x1920")
                            Text(verbatim: "1280 × 720").tag("1280x720")
                            Text(verbatim: "720 × 1280").tag("720x1280")
                            Text("res_custom").tag("custom")
                        }
                        
                        if profile.configuration.newDisplayResolutionType == "custom" {
                            HStack {
                                TextField("lbl_width", text: $profile.configuration.newDisplayCustomWidth)
                                    .frame(width: 72)
                                Text(verbatim: "×")
                                    .foregroundStyle(.secondary)
                                TextField("lbl_height", text: $profile.configuration.newDisplayCustomHeight)
                                    .frame(width: 72)
                            }
                        }
                        
                        Picker("label_dpi", selection: $profile.configuration.newDisplayDpiType) {
                            Text("res_default").tag("default")
                            Text(verbatim: "160 dpi").tag("160")
                            Text(verbatim: "240 dpi").tag("240")
                            Text(verbatim: "320 dpi").tag("320")
                            Text(verbatim: "420 dpi").tag("420")
                            Text("res_custom").tag("custom")
                        }
                        
                        if profile.configuration.newDisplayDpiType == "custom" {
                            TextField("lbl_dpi", text: $profile.configuration.newDisplayCustomDpi)
                        }
                        
                        Picker("label_ime_policy", selection: $profile.configuration.displayIMEPolicy) {
                            Text("res_default").tag("default")
                            Text("ime_policy_hide").tag("hide")
                            Text("ime_policy_local").tag("local")
                            Text("ime_policy_fallback").tag("fallback")
                        }
                        
                        Toggle("opt_flex_display", isOn: $profile.configuration.flexDisplay)
                        Toggle("opt_no_vd_system_decorations", isOn: $profile.configuration.noVDSystemDecorations)
                        Toggle("opt_no_vd_destroy_content", isOn: $profile.configuration.noVDDestroyContent)
                    }
                    
                    Toggle("opt_start_app", isOn: $profile.configuration.startApp)
                    
                    if profile.configuration.startApp {
                        TextField("settings_start_app_package", text: $profile.configuration.startAppPackage)
                            .font(.system(size: 12, design: .monospaced))
                            .onChange(of: profile.configuration.startAppPackage) { _, newValue in
                                profile.configuration.startAppName = newValue
                            }
                        Toggle("opt_start_app_force_stop", isOn: $profile.configuration.startAppForceStop)
                    }
                }
            }
            
            Section("section_device_audio") {
                Picker("label_audio_mode", selection: $profile.configuration.audioMode) {
                    Text("audio_mode_forward").tag("forward")
                    Text("audio_mode_duplicate").tag("duplicate")
                    Text("audio_mode_device").tag("device")
                    Text("audio_mode_mic").tag("mic")
                }
                
                if !profile.configuration.isCameraMode {
                    Toggle("opt_stay_awake", isOn: $profile.configuration.stayAwake)
                    Toggle("opt_turn_screen_off", isOn: $profile.configuration.turnScreenOff)
                    Toggle("opt_power_off_on_close", isOn: $profile.configuration.powerOffOnClose)
                    Toggle("opt_no_power_on", isOn: $profile.configuration.noPowerOn)
                    Toggle("opt_read_only", isOn: $profile.configuration.noControl)
                }
            }
            
            Section("section_advanced") {
                Picker("label_orientation", selection: $profile.configuration.captureOrientation) {
                    Text("res_default").tag("default")
                    Text("orientation_lock_current").tag("@")
                    Text("orientation_lock_0").tag("@0")
                    Text("orientation_lock_90").tag("@90")
                    Text("orientation_lock_180").tag("@180")
                    Text("orientation_lock_270").tag("@270")
                    Text("orientation_flip_horizontal").tag("flip0")
                }
                
                Picker("label_max_fps", selection: $profile.configuration.maxFps) {
                    Text("opt_auto").tag("auto")
                    Text(verbatim: "30 fps").tag("30")
                    Text(verbatim: "60 fps").tag("60")
                    Text(verbatim: "120 fps").tag("120")
                }
                
                Picker("label_max_size", selection: $profile.configuration.maxSize) {
                    Text("opt_unlimited").tag("unlimited")
                    Text(verbatim: "1024 px").tag("1024")
                    Text(verbatim: "1440 px").tag("1440")
                    Text(verbatim: "1920 px").tag("1920")
                }
                
                Picker("label_video_bitrate", selection: $profile.configuration.videoBitRate) {
                    Text("res_default").tag("default")
                    Text(verbatim: "4 Mbps").tag("4M")
                    Text(verbatim: "8 Mbps").tag("8M")
                    Text(verbatim: "16 Mbps").tag("16M")
                    Text(verbatim: "24 Mbps").tag("24M")
                }
                
                Picker("label_video_codec", selection: $profile.configuration.videoCodec) {
                    Text("res_default").tag("default")
                    Text(verbatim: "H.264").tag("h264")
                    Text(verbatim: "H.265").tag("h265")
                    Text(verbatim: "AV1").tag("av1")
                }
                
                if !profile.configuration.isCameraMode {
                    Toggle("opt_hid_keyboard", isOn: $profile.configuration.hidKeyboard)
                        .disabled(profile.configuration.noControl)
                    Toggle("opt_hid_mouse", isOn: $profile.configuration.hidMouse)
                        .disabled(profile.configuration.noControl)
                    Toggle("opt_hid_gamepad", isOn: $profile.configuration.hidGamepad)
                        .disabled(profile.configuration.noControl)
                    Toggle("opt_show_touches", isOn: $profile.configuration.showTouches)
                    Toggle("opt_no_clipboard_autosync", isOn: $profile.configuration.noClipboardAutosync)
                }
                
                TextField("label_extra_flags", text: $profile.configuration.extraArgs, prompt: Text("placeholder_extra_flags"))
                    .font(.system(size: 12, design: .monospaced))
            }
            
            Section("settings_cli_preview") {
                HStack(alignment: .top, spacing: 8) {
                    Text(cliPreview)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    Button(action: {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(cliPreview, forType: .string)
                    }) {
                        Image(systemName: "doc.on.doc")
                    }
                    .buttonStyle(.borderless)
                    .help(Text("help_copy_command"))
                }
            }
        }
        .formStyle(.grouped)
    }
}

private struct HotkeyRecorderControl: View {
    @Binding var hotkey: ProfileHotkey?
    @State private var isRecording = false
    @State private var monitorToken: Any? = nil
    
    var body: some View {
        HStack(spacing: 6) {
            Button(action: {
                if isRecording {
                    stopRecording()
                } else {
                    startRecording()
                }
            }) {
                Group {
                    if isRecording {
                        Text("settings_hotkey_recording")
                            .foregroundStyle(Color.accentColor)
                    } else if let hotkey {
                        Text(verbatim: hotkey.displayString)
                            .foregroundStyle(.primary)
                    } else {
                        Text("settings_hotkey_record")
                            .foregroundStyle(.secondary)
                    }
                }
                .font(.system(size: 12, weight: .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isRecording ? Color.accentColor.opacity(0.12) : Color.primary.opacity(0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(isRecording ? Color.accentColor : Color.primary.opacity(0.12), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .help(Text("help_profile_hotkey"))
            
            if hotkey != nil && !isRecording {
                Button(action: {
                    hotkey = nil
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(Text("help_clear_hotkey"))
            }
        }
        .onDisappear {
            stopRecording()
        }
    }
    
    private func startRecording() {
        stopRecording()
        isRecording = true
        monitorToken = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if Int(event.keyCode) == kVK_Escape {
                stopRecording()
                return nil
            }
            if (Int(event.keyCode) == kVK_Delete || Int(event.keyCode) == kVK_ForwardDelete),
               event.modifierFlags.intersection([.command, .option, .control]).isEmpty {
                hotkey = nil
                stopRecording()
                return nil
            }
            if let captured = ProfileHotkey.from(event: event) {
                hotkey = captured
                stopRecording()
                return nil
            }
            NSSound.beep()
            return nil
        }
    }
    
    private func stopRecording() {
        if let token = monitorToken {
            NSEvent.removeMonitor(token)
            monitorToken = nil
        }
        isRecording = false
    }
}

private struct ToolsSettingsTab: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var monitor: DeviceMonitor
    
    var body: some View {
        Form {
            ToolBinarySection(
                sectionTitle: "settings_tool_adb",
                detectedPath: monitor.adbPath,
                detectedVersion: monitor.adbVersion,
                customPath: $settings.customADBPath,
                placeholder: "settings_path_auto_placeholder",
                onBrowse: {
                    if let path = pickExecutable(initialPath: monitor.adbPath) {
                        settings.customADBPath = path
                    }
                }
            )
            
            ToolBinarySection(
                sectionTitle: "settings_tool_scrcpy",
                detectedPath: monitor.scrcpyPath,
                detectedVersion: monitor.scrcpyVersion,
                customPath: $settings.customScrcpyPath,
                placeholder: "settings_path_auto_placeholder",
                onBrowse: {
                    if let path = pickExecutable(initialPath: monitor.scrcpyPath) {
                        settings.customScrcpyPath = path
                    }
                }
            )
            
            Section {
                HStack {
                    Spacer()
                    Button(action: {
                        monitor.refresh(isManual: true)
                    }) {
                        HStack(spacing: 6) {
                            if monitor.isChecking {
                                ProgressView()
                                    .controlSize(.mini)
                            }
                            Text("btn_rescan_tools")
                        }
                    }
                    .disabled(monitor.isChecking)
                }
            }
        }
        .formStyle(.grouped)
    }
    
    private func pickExecutable(initialPath: String?) -> String? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.showsHiddenFiles = true
        if let initialPath {
            panel.directoryURL = URL(fileURLWithPath: initialPath).deletingLastPathComponent()
        } else {
            panel.directoryURL = URL(fileURLWithPath: "/opt/homebrew/bin")
        }
        return panel.runModal() == .OK ? panel.url?.path : nil
    }
}

private struct ToolBinarySection: View {
    let sectionTitle: LocalizedStringKey
    let detectedPath: String?
    let detectedVersion: String?
    @Binding var customPath: String
    let placeholder: LocalizedStringKey
    let onBrowse: () -> Void
    
    var body: some View {
        Section(sectionTitle) {
            LabeledContent("settings_tool_status") {
                HStack(spacing: 6) {
                    Circle()
                        .fill(detectedPath != nil ? Color.green : Color.orange)
                        .frame(width: 7, height: 7)
                    
                    if let detectedVersion, detectedPath != nil {
                        Text(String(format: NSLocalizedString("settings_tool_detected_version", comment: ""), detectedVersion))
                            .foregroundStyle(.primary)
                    } else if detectedPath != nil {
                        Text("settings_tool_detected")
                            .foregroundStyle(.primary)
                    } else {
                        Text("settings_tool_not_found")
                            .foregroundStyle(.orange)
                    }
                }
            }
            
            if let detectedPath {
                LabeledContent("settings_tool_active_path") {
                    Text(detectedPath)
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                }
            }
            
            LabeledContent("settings_tool_custom_path") {
                HStack(spacing: 6) {
                    TextField(placeholder, text: $customPath)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 11.5, design: .monospaced))
                    
                    Button("btn_browse") {
                        onBrowse()
                    }
                    .controlSize(.small)
                    
                    if !customPath.isEmpty {
                        Button("btn_auto") {
                            customPath = ""
                        }
                        .controlSize(.small)
                    }
                }
            }
        }
    }
}
