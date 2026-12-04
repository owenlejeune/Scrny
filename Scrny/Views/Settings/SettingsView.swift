import SwiftUI
import AppKit
import Carbon.HIToolbox

struct SettingsView: View {
    let settings: AppSettings
    let monitor: DeviceMonitor
    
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
            
            AboutSettingsTab()
                .tabItem {
                    Label("settings_tab_about", systemImage: "info.circle")
                }
        }
        .frame(width: 600, height: 460)
    }
}

private struct GeneralSettingsTab: View {
    @Bindable var settings: AppSettings
    let monitor: DeviceMonitor
    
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
                
                Toggle("settings_keep_sessions_on_quit", isOn: $settings.keepSessionsOnQuit)
                    .help("help_keep_sessions_on_quit")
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
                            if let url = FilePicker.chooseDirectory(initialURL: settings.resolvedRecordingsDirectory) {
                                settings.recordingsDirectoryPath = url.path
                            }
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
}

private struct ProfilesSettingsTab: View {
    let monitor: DeviceMonitor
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
                        get: { monitor.profiles.first(where: { $0.id == id }) ?? profile },
                        set: { updated in monitor.updateProfile(updated) }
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
            ? "~/Movies/Scrny/recording.\(profile.configuration.recordFormat.rawValue)"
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
                            Button(action: { profile.iconName = icon }) {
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
                    VideoSourceOptions()
                }
                .pickerStyle(.segmented)
                
                if profile.configuration.isCameraMode {
                    Picker("label_camera_facing", selection: $profile.configuration.cameraFacing) {
                        CameraFacingOptions()
                    }
                    Toggle("opt_camera_torch", isOn: $profile.configuration.cameraTorch)
                }
                
                Toggle("opt_always_on_top", isOn: $profile.configuration.alwaysOnTop)
                Toggle("opt_fullscreen", isOn: $profile.configuration.fullscreen)
                Toggle("opt_window_borderless", isOn: $profile.configuration.windowBorderless)
                Toggle("opt_record_session", isOn: $profile.configuration.recordSession)
                
                if profile.configuration.recordSession {
                    Picker("label_record_format", selection: $profile.configuration.recordFormat) {
                        RecordFormatOptions()
                    }
                }
                
                if !profile.configuration.isCameraMode {
                    Toggle("opt_new_display", isOn: $profile.configuration.newDisplay)
                    
                    if profile.configuration.newDisplay {
                        Picker("label_resolution", selection: $profile.configuration.newDisplayResolutionType) {
                            ResolutionPresetOptions()
                        }
                        
                        if profile.configuration.newDisplayResolutionType == .custom {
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
                            DpiPresetOptions()
                        }
                        
                        if profile.configuration.newDisplayDpiType == .custom {
                            TextField("lbl_dpi", text: $profile.configuration.newDisplayCustomDpi)
                        }
                        
                        Picker("label_ime_policy", selection: $profile.configuration.displayIMEPolicy) {
                            DisplayIMEPolicyOptions()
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
                    AudioModeOptions()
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
                    CaptureOrientationOptions()
                }
                Picker("label_max_fps", selection: $profile.configuration.maxFps) {
                    MaxFpsPresetOptions()
                }
                Picker("label_max_size", selection: $profile.configuration.maxSize) {
                    MaxSizePresetOptions()
                }
                Picker("label_video_bitrate", selection: $profile.configuration.videoBitRate) {
                    VideoBitRatePresetOptions()
                }
                Picker("label_video_codec", selection: $profile.configuration.videoCodec) {
                    VideoCodecPresetOptions()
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
                        ClipboardService.copyString(cliPreview)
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
                Button(action: { hotkey = nil }) {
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
    @Bindable var settings: AppSettings
    let monitor: DeviceMonitor
    
    var body: some View {
        Form {
            ToolBinarySection(
                sectionTitle: "settings_tool_adb",
                detectedPath: monitor.adbPath,
                detectedVersion: monitor.adbVersion,
                customPath: $settings.customADBPath,
                placeholder: "settings_path_auto_placeholder",
                onBrowse: {
                    if let path = FilePicker.chooseExecutable(initialPath: monitor.adbPath) {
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
                versionWarning: scrcpyVersionWarning,
                footerText: String(
                    format: NSLocalizedString("settings_tool_scrcpy_recommended_footer", comment: ""),
                    ScrcpyParser.minimumRecommendedVersion
                ),
                onBrowse: {
                    if let path = FilePicker.chooseExecutable(initialPath: monitor.scrcpyPath) {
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
    
    private var scrcpyVersionWarning: String? {
        guard monitor.scrcpyPath != nil,
              let version = monitor.scrcpyVersion,
              !ScrcpyParser.isVersion(version, atLeast: ScrcpyParser.minimumRecommendedVersion) else {
            return nil
        }
        return String(
            format: NSLocalizedString("settings_tool_scrcpy_outdated", comment: ""),
            version,
            ScrcpyParser.minimumRecommendedVersion
        )
    }
}

private struct ToolBinarySection: View {
    let sectionTitle: LocalizedStringKey
    let detectedPath: String?
    let detectedVersion: String?
    @Binding var customPath: String
    let placeholder: LocalizedStringKey
    var versionWarning: String? = nil
    var footerText: String? = nil
    let onBrowse: () -> Void
    
    var body: some View {
        Section {
            LabeledContent("settings_tool_status") {
                HStack(spacing: 6) {
                    Circle()
                        .fill(statusColor)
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
            
            if let versionWarning {
                Label(versionWarning, systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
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
                    
                    Button("btn_browse") { onBrowse() }
                        .controlSize(.small)
                    
                    if !customPath.isEmpty {
                        Button("btn_auto") { customPath = "" }
                            .controlSize(.small)
                    }
                }
            }
        } header: {
            Text(sectionTitle)
        } footer: {
            if let footerText {
                Text(footerText)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    private var statusColor: Color {
        guard detectedPath != nil else { return .orange }
        return versionWarning == nil ? .green : .orange
    }
}

private struct AboutSettingsTab: View {
    private static let repositoryURL = URL(string: "https://github.com/owenlejeune/Scrny")!
    private static let releasesURL = URL(string: "https://github.com/owenlejeune/Scrny/releases")!
    private static let scrcpyURL = URL(string: "https://github.com/Genymobile/scrcpy")!
    private static let adbURL = URL(string: "https://developer.android.com/tools/releases/platform-tools")!
    
    private var versionString: String {
        let shortVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let buildNumber = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return String(format: NSLocalizedString("settings_about_version_format", comment: ""), shortVersion, buildNumber)
    }
    
    private var copyrightString: String {
        if let value = Bundle.main.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String,
           !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return value
        }
        return NSLocalizedString("settings_about_copyright_fallback", comment: "")
    }
    
    var body: some View {
        Form {
            Section {
                HStack(spacing: 16) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 68, height: 68)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("app_title")
                            .font(.system(size: 18, weight: .semibold))
                        Text(versionString)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                        Text("settings_about_tagline")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.vertical, 4)
            }
            
            Section("settings_about_section_project") {
                LabeledContent("settings_about_source_code") {
                    Link("settings_about_github_link", destination: Self.repositoryURL)
                }
                
                LabeledContent("settings_about_updates") {
                    Link("settings_about_releases_link", destination: Self.releasesURL)
                }
                
                LabeledContent("settings_about_license") {
                    Text("settings_about_mit_license")
                        .foregroundStyle(.secondary)
                }
            }
            
            Section {
                LabeledContent {
                    Link(destination: Self.scrcpyURL) {
                        Text(verbatim: "Genymobile/scrcpy")
                    }
                } label: {
                    Text(verbatim: "scrcpy")
                }
                
                LabeledContent("settings_tool_adb") {
                    Link("settings_about_adb_link", destination: Self.adbURL)
                }
            } header: {
                Text("settings_about_section_credits")
            } footer: {
                Text(copyrightString)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 4)
            }
        }
        .formStyle(.grouped)
    }
}
