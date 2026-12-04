import SwiftUI
import AppKit

struct DeviceOptionsView: View {
    @ObservedObject var monitor: DeviceMonitor
    let device: Device
    let startRenaming: Bool
    let onBack: () -> Void
    
    @ObservedObject var options: DeviceOptions
    @State private var isSavingProfile = false
    @State private var isPickingApp = false
    @State private var isRenamingDevice = false
    @State private var isAdvancedExpanded = false
    @State private var newProfileName = ""
    @State private var nicknameDraft = ""
    @State private var bodyContentHeight: CGFloat = 0
    @FocusState private var isProfileNameFocused: Bool
    @FocusState private var isNicknameFocused: Bool
    
    init(
        monitor: DeviceMonitor,
        device: Device,
        startRenaming: Bool = false,
        onBack: @escaping () -> Void
    ) {
        self.monitor = monitor
        self.device = device
        self.startRenaming = startRenaming
        self.onBack = onBack
        self.options = monitor.options(for: device.id)
    }
    
    private var deviceName: String {
        monitor.displayName(for: device)
    }
    
    private var deviceSessions: [ScrcpySession] {
        monitor.sessions(for: device.id)
    }
    
    private var deviceDisplays: [DeviceDisplay] {
        monitor.displaysByDevice[device.id] ?? []
    }
    
    private var isCameraMode: Bool {
        options.videoSource == "camera"
    }
    
    private var canLaunch: Bool {
        device.isAvailable && monitor.scrcpyPath != nil
    }
    
    var body: some View {
        Group {
            if isPickingApp {
                AppPickerView(
                    monitor: monitor,
                    device: device,
                    selectedPackage: $options.startAppPackage,
                    selectedName: $options.startAppName,
                    onBack: {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            isPickingApp = false
                        }
                    }
                )
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .trailing).combined(with: .opacity)
                ))
            } else {
                optionsMainView
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
            }
        }
        .clipped()
        .onAppear {
            monitor.fetchDisplays(for: device)
            if startRenaming {
                beginRenaming()
            }
        }
    }
    
    private var optionsMainView: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                CircularIconButton(
                    systemImage: "chevron.left",
                    size: 24,
                    iconSize: 11,
                    tint: .primary,
                    action: {
                        if isRenamingDevice {
                            cancelRenaming()
                        } else if isSavingProfile {
                            cancelSavingProfile()
                        } else {
                            onBack()
                        }
                    }
                )
                .keyboardShortcut(.escape, modifiers: [])
                .help(Text("help_back"))
                
                VStack(alignment: .leading, spacing: 0) {
                    Text(deviceName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    
                    Text(device.serial)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                
                Spacer(minLength: 4)
                
                CircularIconButton(
                    systemImage: "pencil",
                    size: 24,
                    iconSize: 11,
                    tint: .secondary,
                    isHighlighted: isRenamingDevice,
                    action: {
                        if isRenamingDevice {
                            cancelRenaming()
                        } else {
                            beginRenaming()
                        }
                    }
                )
                .help(Text("ctx_rename_device"))
                
                if options.hasCustomOptions {
                    CircularIconButton(
                        systemImage: "arrow.counterclockwise",
                        size: 24,
                        iconSize: 11,
                        tint: .secondary,
                        action: {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                options.resetToDefaults()
                            }
                        }
                    )
                    .help(Text("ctx_reset_options"))
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 10)
            .padding(.bottom, 8)
            
            if isRenamingDevice {
                HStack(spacing: 6) {
                    TextField(device.shortName, text: $nicknameDraft)
                        .textFieldStyle(.roundedBorder)
                        .controlSize(.small)
                        .focused($isNicknameFocused)
                        .onSubmit {
                            commitNickname()
                        }
                    
                    Button("btn_save") {
                        commitNickname()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    
                    CircularIconButton(
                        systemImage: "xmark",
                        size: 22,
                        iconSize: 10,
                        tint: .secondary,
                        action: cancelRenaming
                    )
                    .help(Text("btn_cancel"))
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
                .transition(.opacity)
            }
            
            PopoverDivider()
            
            if let banner = monitor.actionBanner, banner.isError {
                ActionBannerView(
                    banner: banner,
                    onReveal: { url in
                        NSWorkspace.shared.activateFileViewerSelecting([url])
                        monitor.dismissActionBanner()
                    },
                    onDismiss: {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            monitor.dismissActionBanner()
                        }
                    }
                )
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                
                PopoverDivider()
            }
            
            ScrollView(.vertical) {
                optionsBodyContent
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.size.height
                    } action: { newHeight in
                        bodyContentHeight = newHeight
                    }
            }
            .frame(height: bodyContentHeight > 0 ? min(bodyContentHeight, 360) : nil)
            .clipped()
            
            PopoverDivider()
            
            if isSavingProfile {
                HStack(spacing: 6) {
                    TextField("profile_name_placeholder", text: $newProfileName)
                        .textFieldStyle(.roundedBorder)
                        .controlSize(.small)
                        .focused($isProfileNameFocused)
                        .onSubmit {
                            commitProfile()
                        }
                    
                    Button("btn_save") {
                        commitProfile()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .disabled(newProfileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    
                    CircularIconButton(
                        systemImage: "xmark",
                        size: 22,
                        iconSize: 10,
                        tint: .secondary,
                        action: cancelSavingProfile
                    )
                    .help(Text("btn_cancel"))
                }
                .padding(.horizontal, 12)
                .padding(.top, 9)
                .padding(.bottom, 4)
                .transition(.opacity)
            }
            
            HStack(spacing: 8) {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        isSavingProfile.toggle()
                        if isSavingProfile {
                            isProfileNameFocused = true
                        } else {
                            newProfileName = ""
                        }
                    }
                }) {
                    Label("btn_save_profile", systemImage: "bookmark.badge.plus")
                        .font(.system(size: 12, weight: .medium))
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                
                Button(action: {
                    monitor.launchScrcpy(for: device)
                }) {
                    Label(
                        deviceSessions.isEmpty
                            ? LocalizedStringKey("btn_launch_session")
                            : LocalizedStringKey("btn_new_session"),
                        systemImage: deviceSessions.isEmpty ? "play.fill" : "plus"
                    )
                    .font(.system(size: 12, weight: .medium))
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                .disabled(!canLaunch)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }
    
    private var optionsBodyContent: some View {
        VStack(spacing: 0) {
            if !deviceSessions.isEmpty {
                VStack(spacing: 2) {
                    HStack {
                        SectionHeader(title: "section_active_sessions")
                        
                        if deviceSessions.count > 1 {
                            Button("btn_stop_all") {
                                monitor.stopAllSessions(for: device.id)
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.red)
                            .padding(.trailing, 14)
                            .padding(.top, 6)
                        }
                    }
                    
                    ForEach(deviceSessions) { session in
                        DeviceSessionItemRow(session: session) {
                            monitor.stopSession(session.id)
                        }
                    }
                }
                .padding(.bottom, 6)
                
                PopoverDivider()
            }
            
            VStack(spacing: 0) {
                SectionHeader(title: "section_display_window")
                
                Picker("", selection: $options.videoSource.animation(.easeInOut(duration: 0.16))) {
                    Text("video_source_display").tag("display")
                    Text("video_source_camera").tag("camera")
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .controlSize(.small)
                .padding(.horizontal, 14)
                .padding(.top, 2)
                .padding(.bottom, 6)
                
                if isCameraMode {
                    VStack(spacing: 0) {
                        OptionPickerRow(
                            title: "label_camera_facing",
                            systemImage: "camera",
                            helpKey: "help_camera_facing",
                            selection: $options.cameraFacing
                        ) {
                            Text("camera_facing_back").tag("back")
                            Text("camera_facing_front").tag("front")
                            Text("camera_facing_external").tag("external")
                        }
                        
                        OptionToggleRow(
                            title: "opt_camera_torch",
                            systemImage: "flashlight.on.fill",
                            isOn: $options.cameraTorch
                        )
                        .help(Text("help_camera_torch"))
                    }
                    .clipped()
                    .transition(.opacity)
                }
                
                OptionToggleRow(
                    title: "opt_always_on_top",
                    systemImage: "pin",
                    isOn: $options.alwaysOnTop
                )
                
                OptionToggleRow(
                    title: "opt_fullscreen",
                    systemImage: "arrow.up.left.and.arrow.down.right",
                    isOn: $options.fullscreen
                )
                
                OptionToggleRow(
                    title: "opt_window_borderless",
                    systemImage: "macwindow",
                    isOn: $options.windowBorderless
                )
                .help(Text("help_window_borderless"))
                
                OptionToggleRow(
                    title: "opt_record_session",
                    systemImage: "record.circle",
                    isOn: $options.recordSession.animation(.easeInOut(duration: 0.16))
                )
                .help(Text("help_record_session"))
                
                if options.recordSession {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text("label_record_format")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                            
                            Spacer()
                            
                            Picker("", selection: $options.recordFormat) {
                                Text(verbatim: "MP4").tag("mp4")
                                Text(verbatim: "MKV").tag("mkv")
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .controlSize(.small)
                            .fixedSize()
                        }
                        
                        Text(String(format: NSLocalizedString("hint_record_location_format", comment: ""), monitor.settings.displayRecordingsDirectory))
                            .font(.system(size: 10.5))
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    .padding(.leading, 36)
                    .padding(.trailing, 14)
                    .padding(.top, 2)
                    .padding(.bottom, 6)
                    .clipped()
                    .transition(.opacity)
                }
                
                if !isCameraMode {
                    VStack(spacing: 0) {
                        if !options.newDisplay && (deviceDisplays.count > 1 || options.displayId != "default") {
                            HStack(spacing: 8) {
                                Image(systemName: "display.2")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 16, alignment: .center)
                                
                                Text("label_target_display")
                                    .font(.system(size: 13))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                
                                Spacer(minLength: 8)
                                
                                Picker("", selection: $options.displayId) {
                                    Text("res_default").tag("default")
                                    ForEach(deviceDisplays) { display in
                                        Text(
                                            display.details.isEmpty
                                                ? String(format: NSLocalizedString("display_id_format", comment: ""), display.id)
                                                : String(format: NSLocalizedString("display_id_details_format", comment: ""), display.id, display.details)
                                        )
                                        .tag(display.id)
                                    }
                                    if options.displayId != "default" && !deviceDisplays.contains(where: { $0.id == options.displayId }) {
                                        Text(String(format: NSLocalizedString("display_id_format", comment: ""), options.displayId))
                                            .tag(options.displayId)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.menu)
                                .controlSize(.small)
                                .fixedSize()
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 5)
                            .help(Text("help_target_display"))
                        }
                        
                        OptionToggleRow(
                            title: "opt_new_display",
                            systemImage: "rectangle.badge.plus",
                            isOn: $options.newDisplay.animation(.easeInOut(duration: 0.16))
                        )
                        
                        if options.newDisplay {
                            VStack(spacing: 6) {
                                HStack(spacing: 8) {
                                    Text("label_resolution")
                                        .font(.system(size: 12))
                                        .foregroundStyle(.secondary)
                                    
                                    Spacer()
                                    
                                    Picker("", selection: $options.newDisplayResolutionType.animation(.easeInOut(duration: 0.15))) {
                                        Text("res_default").tag("default")
                                        Text(verbatim: "2560 × 1440").tag("2560x1440")
                                        Text(verbatim: "1920 × 1080").tag("1920x1080")
                                        Text(verbatim: "1080 × 1920").tag("1080x1920")
                                        Text(verbatim: "1280 × 720").tag("1280x720")
                                        Text(verbatim: "720 × 1280").tag("720x1280")
                                        Text("res_custom").tag("custom")
                                    }
                                    .labelsHidden()
                                    .pickerStyle(.menu)
                                    .controlSize(.small)
                                    .fixedSize()
                                }
                                
                                if options.newDisplayResolutionType == "custom" {
                                    HStack(spacing: 6) {
                                        Spacer()
                                        
                                        TextField("lbl_width", text: $options.newDisplayCustomWidth)
                                            .textFieldStyle(.roundedBorder)
                                            .controlSize(.small)
                                            .monospacedDigit()
                                            .multilineTextAlignment(.trailing)
                                            .frame(width: 68)
                                        
                                        Text(verbatim: "×")
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(.secondary)
                                        
                                        TextField("lbl_height", text: $options.newDisplayCustomHeight)
                                            .textFieldStyle(.roundedBorder)
                                            .controlSize(.small)
                                            .monospacedDigit()
                                            .multilineTextAlignment(.trailing)
                                            .frame(width: 68)
                                    }
                                    .transition(.opacity)
                                }
                                
                                HStack(spacing: 8) {
                                    Text("label_dpi")
                                        .font(.system(size: 12))
                                        .foregroundStyle(.secondary)
                                    
                                    Spacer()
                                    
                                    Picker("", selection: $options.newDisplayDpiType.animation(.easeInOut(duration: 0.15))) {
                                        Text("res_default").tag("default")
                                        Text(verbatim: "160 dpi").tag("160")
                                        Text(verbatim: "240 dpi").tag("240")
                                        Text(verbatim: "320 dpi").tag("320")
                                        Text(verbatim: "420 dpi").tag("420")
                                        Text("res_custom").tag("custom")
                                    }
                                    .labelsHidden()
                                    .pickerStyle(.menu)
                                    .controlSize(.small)
                                    .fixedSize()
                                }
                                
                                if options.newDisplayDpiType == "custom" {
                                    HStack(spacing: 6) {
                                        Spacer()
                                        
                                        TextField("lbl_dpi", text: $options.newDisplayCustomDpi)
                                            .textFieldStyle(.roundedBorder)
                                            .controlSize(.small)
                                            .monospacedDigit()
                                            .multilineTextAlignment(.trailing)
                                            .frame(width: 72)
                                        
                                        Text(verbatim: "dpi")
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(.secondary)
                                    }
                                    .transition(.opacity)
                                }
                                
                                HStack(spacing: 8) {
                                    Text("label_ime_policy")
                                        .font(.system(size: 12))
                                        .foregroundStyle(.secondary)
                                    
                                    Spacer()
                                    
                                    Picker("", selection: $options.displayIMEPolicy) {
                                        Text("res_default").tag("default")
                                        Text("ime_policy_hide").tag("hide")
                                        Text("ime_policy_local").tag("local")
                                        Text("ime_policy_fallback").tag("fallback")
                                    }
                                    .labelsHidden()
                                    .pickerStyle(.menu)
                                    .controlSize(.small)
                                    .fixedSize()
                                }
                                .help(Text("help_ime_policy"))
                                
                                SubOptionToggleRow(
                                    title: "opt_flex_display",
                                    helpKey: "help_flex_display",
                                    isOn: $options.flexDisplay
                                )
                                
                                SubOptionToggleRow(
                                    title: "opt_no_vd_system_decorations",
                                    helpKey: "help_no_vd_system_decorations",
                                    isOn: $options.noVDSystemDecorations
                                )
                                
                                SubOptionToggleRow(
                                    title: "opt_no_vd_destroy_content",
                                    helpKey: "help_no_vd_destroy_content",
                                    isOn: $options.noVDDestroyContent
                                )
                            }
                            .padding(.leading, 36)
                            .padding(.trailing, 14)
                            .padding(.top, 2)
                            .padding(.bottom, 6)
                            .clipped()
                            .transition(.opacity)
                        }
                        
                        OptionToggleRow(
                            title: "opt_start_app",
                            systemImage: "square.grid.2x2",
                            isOn: $options.startApp.animation(.easeInOut(duration: 0.16))
                        )
                        .onChange(of: options.startApp) { _, enabled in
                            if enabled {
                                monitor.fetchInstalledApps(for: device)
                            }
                        }
                        
                        if options.startApp {
                            VStack(spacing: 6) {
                                StartAppPickerTriggerRow(
                                    selectedName: options.startAppName,
                                    selectedPackage: options.startAppPackage,
                                    isLoading: monitor.loadingAppsForDevice.contains(device.id)
                                ) {
                                    monitor.fetchInstalledApps(for: device)
                                    withAnimation(.easeInOut(duration: 0.18)) {
                                        isPickingApp = true
                                    }
                                }
                                
                                SubOptionToggleRow(
                                    title: "opt_start_app_force_stop",
                                    helpKey: "help_start_app_force_stop",
                                    isOn: $options.startAppForceStop
                                )
                                .padding(.leading, 6)
                                .padding(.trailing, 6)
                            }
                            .padding(.leading, 30)
                            .padding(.trailing, 8)
                            .padding(.top, 2)
                            .padding(.bottom, 6)
                            .clipped()
                            .transition(.opacity)
                        }
                    }
                    .clipped()
                    .transition(.opacity)
                }
            }
            .padding(.bottom, 4)
            
            PopoverDivider()
            
            VStack(spacing: 0) {
                SectionHeader(title: "section_device_audio")
                
                HStack(spacing: 8) {
                    Image(systemName: audioModeIcon)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 16, alignment: .center)
                    
                    Text("label_audio_mode")
                        .font(.system(size: 13))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    
                    Spacer(minLength: 8)
                    
                    Picker("", selection: $options.audioMode) {
                        Text("audio_mode_forward").tag("forward")
                        Text("audio_mode_duplicate").tag("duplicate")
                        Text("audio_mode_device").tag("device")
                        Text("audio_mode_mic").tag("mic")
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .controlSize(.small)
                    .fixedSize()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .help(Text("help_audio_mode"))
                
                if !isCameraMode {
                    VStack(spacing: 0) {
                        OptionToggleRow(
                            title: "opt_stay_awake",
                            systemImage: "bolt",
                            isOn: $options.stayAwake
                        )
                        
                        OptionToggleRow(
                            title: "opt_turn_screen_off",
                            systemImage: "moon",
                            isOn: $options.turnScreenOff
                        )
                        
                        OptionToggleRow(
                            title: "opt_power_off_on_close",
                            systemImage: "power",
                            isOn: $options.powerOffOnClose
                        )
                        .help(Text("help_power_off_on_close"))
                        
                        OptionToggleRow(
                            title: "opt_no_power_on",
                            systemImage: "moon.zzz",
                            isOn: $options.noPowerOn
                        )
                        .help(Text("help_no_power_on"))
                        
                        OptionToggleRow(
                            title: "opt_read_only",
                            systemImage: "eye",
                            isOn: $options.noControl
                        )
                    }
                    .clipped()
                    .transition(.opacity)
                }
            }
            .padding(.bottom, 6)
            
            PopoverDivider()
            
            VStack(spacing: 0) {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        isAdvancedExpanded.toggle()
                    }
                }) {
                    HStack(spacing: 6) {
                        Text("section_advanced")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                        
                        if !isAdvancedExpanded && options.advancedOptionsCount > 0 {
                            Text("\(options.advancedOptionsCount)")
                                .font(.system(size: 10, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(Color.accentColor)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(
                                    Capsule()
                                        .fill(Color.accentColor.opacity(0.14))
                                )
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.tertiary)
                            .rotationEffect(.degrees(isAdvancedExpanded ? 90 : 0))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                
                if isAdvancedExpanded {
                    VStack(spacing: 0) {
                        OptionPickerRow(
                            title: "label_orientation",
                            systemImage: "rotate.right",
                            helpKey: "help_orientation",
                            selection: $options.captureOrientation
                        ) {
                            Text("res_default").tag("default")
                            Text("orientation_lock_current").tag("@")
                            Text("orientation_lock_0").tag("@0")
                            Text("orientation_lock_90").tag("@90")
                            Text("orientation_lock_180").tag("@180")
                            Text("orientation_lock_270").tag("@270")
                            Text("orientation_flip_horizontal").tag("flip0")
                        }
                        
                        OptionPickerRow(
                            title: "label_max_fps",
                            systemImage: "speedometer",
                            helpKey: "help_max_fps",
                            selection: $options.maxFps
                        ) {
                            Text("opt_auto").tag("auto")
                            Text(verbatim: "30 fps").tag("30")
                            Text(verbatim: "60 fps").tag("60")
                            Text(verbatim: "120 fps").tag("120")
                        }
                        
                        OptionPickerRow(
                            title: "label_max_size",
                            systemImage: "arrow.up.left.and.down.right.magnifyingglass",
                            helpKey: "help_max_size",
                            selection: $options.maxSize
                        ) {
                            Text("opt_unlimited").tag("unlimited")
                            Text(verbatim: "1024 px").tag("1024")
                            Text(verbatim: "1440 px").tag("1440")
                            Text(verbatim: "1920 px").tag("1920")
                        }
                        
                        OptionPickerRow(
                            title: "label_video_bitrate",
                            systemImage: "waveform.path",
                            helpKey: "help_video_bitrate",
                            selection: $options.videoBitRate
                        ) {
                            Text("res_default").tag("default")
                            Text(verbatim: "4 Mbps").tag("4M")
                            Text(verbatim: "8 Mbps").tag("8M")
                            Text(verbatim: "16 Mbps").tag("16M")
                            Text(verbatim: "24 Mbps").tag("24M")
                        }
                        
                        OptionPickerRow(
                            title: "label_video_codec",
                            systemImage: "film",
                            helpKey: "help_video_codec",
                            selection: $options.videoCodec
                        ) {
                            Text("res_default").tag("default")
                            Text(verbatim: "H.264").tag("h264")
                            Text(verbatim: "H.265").tag("h265")
                            Text(verbatim: "AV1").tag("av1")
                        }
                        
                        if !isCameraMode {
                            VStack(spacing: 0) {
                                OptionToggleRow(
                                    title: "opt_hid_keyboard",
                                    systemImage: "keyboard",
                                    isOn: $options.hidKeyboard
                                )
                                .disabled(options.noControl)
                                .opacity(options.noControl ? 0.5 : 1.0)
                                .help(Text("help_hid_keyboard"))
                                
                                OptionToggleRow(
                                    title: "opt_hid_mouse",
                                    systemImage: "computermouse",
                                    isOn: $options.hidMouse
                                )
                                .disabled(options.noControl)
                                .opacity(options.noControl ? 0.5 : 1.0)
                                .help(Text("help_hid_mouse"))
                                
                                OptionToggleRow(
                                    title: "opt_hid_gamepad",
                                    systemImage: "gamecontroller",
                                    isOn: $options.hidGamepad
                                )
                                .disabled(options.noControl)
                                .opacity(options.noControl ? 0.5 : 1.0)
                                .help(Text("help_hid_gamepad"))
                                
                                OptionToggleRow(
                                    title: "opt_show_touches",
                                    systemImage: "hand.tap",
                                    isOn: $options.showTouches
                                )
                                .help(Text("help_show_touches"))
                                
                                OptionToggleRow(
                                    title: "opt_no_clipboard_autosync",
                                    systemImage: "doc.on.clipboard",
                                    isOn: $options.noClipboardAutosync
                                )
                                .help(Text("help_no_clipboard_autosync"))
                            }
                            .clipped()
                            .transition(.opacity)
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Image(systemName: "terminal")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 16, alignment: .center)
                                
                                Text("label_extra_flags")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(.primary)
                            }
                            
                            TextField("placeholder_extra_flags", text: $options.extraArgs)
                                .textFieldStyle(.roundedBorder)
                                .controlSize(.small)
                                .font(.system(size: 11.5, design: .monospaced))
                        }
                        .padding(.horizontal, 14)
                        .padding(.top, 5)
                        .padding(.bottom, 8)
                        .help(Text("help_extra_flags"))
                    }
                    .clipped()
                    .transition(.opacity)
                }
            }
            
            if !monitor.profiles.isEmpty {
                PopoverDivider()
                
                VStack(spacing: 2) {
                    SectionHeader(title: "section_profiles")
                    
                    ForEach(monitor.profiles) { profile in
                        DeviceProfileRow(
                            profile: profile,
                            canLaunch: canLaunch,
                            onLaunch: {
                                monitor.launchProfile(profile, for: device)
                            },
                            onLoad: {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    options.apply(profile.configuration)
                                }
                            },
                            onOverwrite: {
                                monitor.updateProfile(profile.id, configuration: options.configuration)
                            },
                            onDelete: {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    monitor.deleteProfile(profile.id)
                                }
                            }
                        )
                    }
                }
                .padding(.bottom, 6)
            }
        }
    }
    
    private var audioModeIcon: String {
        switch options.audioMode {
        case "device":
            return "speaker.slash"
        case "mic":
            return "mic"
        default:
            return "speaker.wave.2"
        }
    }
    
    private func commitProfile() {
        let trimmed = newProfileName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        withAnimation(.easeInOut(duration: 0.16)) {
            monitor.saveProfile(name: trimmed, configuration: options.configuration)
            newProfileName = ""
            isSavingProfile = false
            isProfileNameFocused = false
        }
    }
    
    private func cancelSavingProfile() {
        withAnimation(.easeInOut(duration: 0.15)) {
            newProfileName = ""
            isSavingProfile = false
            isProfileNameFocused = false
        }
    }
    
    private func beginRenaming() {
        nicknameDraft = monitor.settings.deviceNicknames[device.id] ?? ""
        withAnimation(.easeInOut(duration: 0.15)) {
            isRenamingDevice = true
            isNicknameFocused = true
        }
    }
    
    private func commitNickname() {
        monitor.settings.setNickname(nicknameDraft, for: device.id)
        withAnimation(.easeInOut(duration: 0.15)) {
            isRenamingDevice = false
            isNicknameFocused = false
        }
    }
    
    private func cancelRenaming() {
        withAnimation(.easeInOut(duration: 0.15)) {
            isRenamingDevice = false
            isNicknameFocused = false
        }
    }
}

private struct StartAppPickerTriggerRow: View {
    let selectedName: String
    let selectedPackage: String
    let isLoading: Bool
    let action: () -> Void
    
    @State private var isHovering = false
    
    private var hasSelection: Bool {
        !selectedPackage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                VStack(alignment: .leading, spacing: 1) {
                    if hasSelection {
                        Text(selectedName.isEmpty ? selectedPackage : selectedName)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        
                        if !selectedName.isEmpty && selectedName != selectedPackage {
                            Text(selectedPackage)
                                .font(.system(size: 10.5))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                    } else {
                        Text("btn_choose_app")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                }
                
                Spacer(minLength: 4)
                
                if isLoading {
                    ProgressView()
                        .controlSize(.mini)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.primary.opacity(isHovering ? 0.1 : 0.05))
            )
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}

private struct DeviceSessionItemRow: View {
    let session: ScrcpySession
    let onStop: () -> Void
    
    @State private var isHoveringStop = false
    
    var body: some View {
        HStack(spacing: 8) {
            if session.recordingURL != nil {
                Image(systemName: "record.circle.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(.red)
            } else {
                Circle()
                    .fill(Color.green)
                    .frame(width: 6, height: 6)
            }
            
            Text(session.label)
                .font(.system(size: 12))
                .foregroundStyle(.primary)
                .lineLimit(1)
            
            Spacer(minLength: 4)
            
            Button(action: onStop) {
                Image(systemName: "stop.fill")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(isHoveringStop ? .white : .secondary)
                    .frame(width: 20, height: 20)
                    .background(
                        Circle()
                            .fill(isHoveringStop ? Color.red : Color.primary.opacity(0.08))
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
        .padding(.horizontal, 14)
        .padding(.vertical, 3)
    }
}

private struct DeviceProfileRow: View {
    let profile: LaunchProfile
    let canLaunch: Bool
    let onLaunch: () -> Void
    let onLoad: () -> Void
    let onOverwrite: () -> Void
    let onDelete: () -> Void
    
    @State private var isHoveringRow = false
    @State private var isHoveringMenu = false
    
    var body: some View {
        HStack(spacing: 6) {
            Button(action: onLaunch) {
                HStack(spacing: 8) {
                    Image(systemName: profile.iconName)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 16, alignment: .center)
                    
                    VStack(alignment: .leading, spacing: 1) {
                        Text(profile.name)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(canLaunch ? .primary : .secondary)
                            .lineLimit(1)
                        
                        Text(profile.configuration.summary)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    
                    Spacer(minLength: 4)
                    
                    if canLaunch && isHoveringRow {
                        Image(systemName: "play.fill")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!canLaunch)
            
            Menu {
                if canLaunch {
                    Button(action: onLaunch) {
                        Label("ctx_launch_profile_now", systemImage: "play.fill")
                    }
                }
                
                Button(action: onLoad) {
                    Label("ctx_load_profile", systemImage: "square.and.arrow.down")
                }
                
                Button(action: onOverwrite) {
                    Label("ctx_overwrite_profile", systemImage: "arrow.triangle.2.circlepath")
                }
                
                Divider()
                
                Button(role: .destructive, action: onDelete) {
                    Label("ctx_delete_profile", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isHoveringMenu ? .primary : .secondary)
                    .frame(width: 22, height: 22)
                    .background(
                        Circle()
                            .fill(isHoveringMenu ? Color.primary.opacity(0.1) : Color.clear)
                    )
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .onHover { hovering in
                isHoveringMenu = hovering
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(isHoveringRow ? Color.primary.opacity(0.08) : Color.clear)
        )
        .padding(.horizontal, 6)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) {
                isHoveringRow = hovering
            }
        }
    }
}

private struct OptionPickerRow<Content: View>: View {
    let title: LocalizedStringKey
    let systemImage: String
    let helpKey: LocalizedStringKey
    @Binding var selection: String
    @ViewBuilder let content: () -> Content
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 16, alignment: .center)
            
            Text(title)
                .font(.system(size: 12.5))
                .foregroundStyle(.primary)
                .lineLimit(1)
            
            Spacer(minLength: 8)
            
            Picker("", selection: $selection) {
                content()
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .controlSize(.small)
            .fixedSize()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
        .help(Text(helpKey))
    }
}

private struct SubOptionToggleRow: View {
    let title: LocalizedStringKey
    let helpKey: LocalizedStringKey
    @Binding var isOn: Bool
    
    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            
            Spacer(minLength: 8)
            
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
        }
        .help(Text(helpKey))
    }
}

private struct OptionToggleRow: View {
    let title: LocalizedStringKey
    let systemImage: String
    @Binding var isOn: Bool
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 16, alignment: .center)
            
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(.primary)
                .lineLimit(1)
            
            Spacer(minLength: 8)
            
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 5)
    }
}
