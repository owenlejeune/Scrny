import Foundation

struct InstalledApp: Identifiable, Equatable, Hashable, Sendable {
    var id: String { packageName }
    let name: String
    let packageName: String
    let isSystem: Bool
}

struct DeviceDisplay: Identifiable, Equatable, Hashable, Sendable {
    let id: String
    let details: String
}

struct WirelessEndpoint: Identifiable, Codable, Equatable, Hashable, Sendable {
    var id: String { address }
    let address: String
    var name: String?
}

struct ActionBanner: Equatable, Sendable {
    let icon: String
    let title: String
    let subtitle: String?
    let isError: Bool
    let revealURL: URL?
    let copyLogText: String?
    
    init(
        icon: String,
        title: String,
        subtitle: String? = nil,
        isError: Bool = false,
        revealURL: URL? = nil,
        copyLogText: String? = nil
    ) {
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
        self.isError = isError
        self.revealURL = revealURL
        self.copyLogText = copyLogText
    }
}

struct LaunchConfiguration: Codable, Equatable, Hashable, Sendable {
    var videoSource: VideoSource = .display
    var cameraFacing: CameraFacing = .back
    var cameraTorch: Bool = false
    var displayId: String = "default"
    var alwaysOnTop: Bool = false
    var fullscreen: Bool = false
    var windowBorderless: Bool = false
    var noControl: Bool = false
    var stayAwake: Bool = false
    var audioMode: AudioMode = .forward
    var turnScreenOff: Bool = false
    var powerOffOnClose: Bool = false
    var noPowerOn: Bool = false
    var newDisplay: Bool = false
    var newDisplayResolutionType: ResolutionPreset = .default
    var newDisplayCustomWidth: String = "1920"
    var newDisplayCustomHeight: String = "1080"
    var newDisplayDpiType: DpiPreset = .default
    var newDisplayCustomDpi: String = "240"
    var flexDisplay: Bool = false
    var noVDSystemDecorations: Bool = false
    var noVDDestroyContent: Bool = false
    var displayIMEPolicy: DisplayIMEPolicy = .default
    var startApp: Bool = false
    var startAppPackage: String = ""
    var startAppName: String = ""
    var startAppForceStop: Bool = false
    var recordSession: Bool = false
    var recordFormat: RecordFormat = .mp4
    var captureOrientation: CaptureOrientation = .default
    var hidKeyboard: Bool = false
    var hidMouse: Bool = false
    var hidGamepad: Bool = false
    var showTouches: Bool = false
    var noClipboardAutosync: Bool = false
    var maxFps: MaxFpsPreset = .auto
    var maxSize: MaxSizePreset = .unlimited
    var videoBitRate: VideoBitRatePreset = .default
    var videoCodec: VideoCodecPreset = .default
    var extraArgs: String = ""
    
    private enum CodingKeys: String, CodingKey {
        case videoSource, cameraFacing, cameraTorch, displayId
        case alwaysOnTop, fullscreen, windowBorderless
        case noControl, stayAwake, audioMode, noAudio
        case turnScreenOff, powerOffOnClose, noPowerOn
        case newDisplay, newDisplayResolutionType, newDisplayCustomWidth, newDisplayCustomHeight
        case newDisplayDpiType, newDisplayCustomDpi
        case flexDisplay, noVDSystemDecorations, noVDDestroyContent, displayIMEPolicy
        case startApp, startAppPackage, startAppName, startAppForceStop
        case recordSession, recordFormat, captureOrientation
        case hidKeyboard, hidMouse, hidGamepad
        case showTouches, noClipboardAutosync
        case maxFps, maxSize, videoBitRate, videoCodec, extraArgs
    }
    
    init() {}
    
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        videoSource = try c.decodeIfPresent(VideoSource.self, forKey: .videoSource) ?? .display
        cameraFacing = try c.decodeIfPresent(CameraFacing.self, forKey: .cameraFacing) ?? .back
        cameraTorch = try c.decodeIfPresent(Bool.self, forKey: .cameraTorch) ?? false
        displayId = try c.decodeIfPresent(String.self, forKey: .displayId) ?? "default"
        alwaysOnTop = try c.decodeIfPresent(Bool.self, forKey: .alwaysOnTop) ?? false
        fullscreen = try c.decodeIfPresent(Bool.self, forKey: .fullscreen) ?? false
        windowBorderless = try c.decodeIfPresent(Bool.self, forKey: .windowBorderless) ?? false
        noControl = try c.decodeIfPresent(Bool.self, forKey: .noControl) ?? false
        stayAwake = try c.decodeIfPresent(Bool.self, forKey: .stayAwake) ?? false
        if let decodedAudio = try c.decodeIfPresent(AudioMode.self, forKey: .audioMode) {
            audioMode = decodedAudio
        } else {
            let legacyNoAudio = try c.decodeIfPresent(Bool.self, forKey: .noAudio) ?? false
            audioMode = legacyNoAudio ? .device : .forward
        }
        turnScreenOff = try c.decodeIfPresent(Bool.self, forKey: .turnScreenOff) ?? false
        powerOffOnClose = try c.decodeIfPresent(Bool.self, forKey: .powerOffOnClose) ?? false
        noPowerOn = try c.decodeIfPresent(Bool.self, forKey: .noPowerOn) ?? false
        newDisplay = try c.decodeIfPresent(Bool.self, forKey: .newDisplay) ?? false
        newDisplayResolutionType = try c.decodeIfPresent(ResolutionPreset.self, forKey: .newDisplayResolutionType) ?? .default
        newDisplayCustomWidth = try c.decodeIfPresent(String.self, forKey: .newDisplayCustomWidth) ?? "1920"
        newDisplayCustomHeight = try c.decodeIfPresent(String.self, forKey: .newDisplayCustomHeight) ?? "1080"
        newDisplayDpiType = try c.decodeIfPresent(DpiPreset.self, forKey: .newDisplayDpiType) ?? .default
        newDisplayCustomDpi = try c.decodeIfPresent(String.self, forKey: .newDisplayCustomDpi) ?? "240"
        flexDisplay = try c.decodeIfPresent(Bool.self, forKey: .flexDisplay) ?? false
        noVDSystemDecorations = try c.decodeIfPresent(Bool.self, forKey: .noVDSystemDecorations) ?? false
        noVDDestroyContent = try c.decodeIfPresent(Bool.self, forKey: .noVDDestroyContent) ?? false
        displayIMEPolicy = try c.decodeIfPresent(DisplayIMEPolicy.self, forKey: .displayIMEPolicy) ?? .default
        startApp = try c.decodeIfPresent(Bool.self, forKey: .startApp) ?? false
        startAppPackage = try c.decodeIfPresent(String.self, forKey: .startAppPackage) ?? ""
        startAppName = try c.decodeIfPresent(String.self, forKey: .startAppName) ?? ""
        startAppForceStop = try c.decodeIfPresent(Bool.self, forKey: .startAppForceStop) ?? false
        recordSession = try c.decodeIfPresent(Bool.self, forKey: .recordSession) ?? false
        recordFormat = try c.decodeIfPresent(RecordFormat.self, forKey: .recordFormat) ?? .mp4
        captureOrientation = try c.decodeIfPresent(CaptureOrientation.self, forKey: .captureOrientation) ?? .default
        hidKeyboard = try c.decodeIfPresent(Bool.self, forKey: .hidKeyboard) ?? false
        hidMouse = try c.decodeIfPresent(Bool.self, forKey: .hidMouse) ?? false
        hidGamepad = try c.decodeIfPresent(Bool.self, forKey: .hidGamepad) ?? false
        showTouches = try c.decodeIfPresent(Bool.self, forKey: .showTouches) ?? false
        noClipboardAutosync = try c.decodeIfPresent(Bool.self, forKey: .noClipboardAutosync) ?? false
        maxFps = try c.decodeIfPresent(MaxFpsPreset.self, forKey: .maxFps) ?? .auto
        maxSize = try c.decodeIfPresent(MaxSizePreset.self, forKey: .maxSize) ?? .unlimited
        videoBitRate = try c.decodeIfPresent(VideoBitRatePreset.self, forKey: .videoBitRate) ?? .default
        videoCodec = try c.decodeIfPresent(VideoCodecPreset.self, forKey: .videoCodec) ?? .default
        extraArgs = try c.decodeIfPresent(String.self, forKey: .extraArgs) ?? ""
    }
    
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(videoSource, forKey: .videoSource)
        try c.encode(cameraFacing, forKey: .cameraFacing)
        try c.encode(cameraTorch, forKey: .cameraTorch)
        try c.encode(displayId, forKey: .displayId)
        try c.encode(alwaysOnTop, forKey: .alwaysOnTop)
        try c.encode(fullscreen, forKey: .fullscreen)
        try c.encode(windowBorderless, forKey: .windowBorderless)
        try c.encode(noControl, forKey: .noControl)
        try c.encode(stayAwake, forKey: .stayAwake)
        try c.encode(audioMode, forKey: .audioMode)
        try c.encode(turnScreenOff, forKey: .turnScreenOff)
        try c.encode(powerOffOnClose, forKey: .powerOffOnClose)
        try c.encode(noPowerOn, forKey: .noPowerOn)
        try c.encode(newDisplay, forKey: .newDisplay)
        try c.encode(newDisplayResolutionType, forKey: .newDisplayResolutionType)
        try c.encode(newDisplayCustomWidth, forKey: .newDisplayCustomWidth)
        try c.encode(newDisplayCustomHeight, forKey: .newDisplayCustomHeight)
        try c.encode(newDisplayDpiType, forKey: .newDisplayDpiType)
        try c.encode(newDisplayCustomDpi, forKey: .newDisplayCustomDpi)
        try c.encode(flexDisplay, forKey: .flexDisplay)
        try c.encode(noVDSystemDecorations, forKey: .noVDSystemDecorations)
        try c.encode(noVDDestroyContent, forKey: .noVDDestroyContent)
        try c.encode(displayIMEPolicy, forKey: .displayIMEPolicy)
        try c.encode(startApp, forKey: .startApp)
        try c.encode(startAppPackage, forKey: .startAppPackage)
        try c.encode(startAppName, forKey: .startAppName)
        try c.encode(startAppForceStop, forKey: .startAppForceStop)
        try c.encode(recordSession, forKey: .recordSession)
        try c.encode(recordFormat, forKey: .recordFormat)
        try c.encode(captureOrientation, forKey: .captureOrientation)
        try c.encode(hidKeyboard, forKey: .hidKeyboard)
        try c.encode(hidMouse, forKey: .hidMouse)
        try c.encode(hidGamepad, forKey: .hidGamepad)
        try c.encode(showTouches, forKey: .showTouches)
        try c.encode(noClipboardAutosync, forKey: .noClipboardAutosync)
        try c.encode(maxFps, forKey: .maxFps)
        try c.encode(maxSize, forKey: .maxSize)
        try c.encode(videoBitRate, forKey: .videoBitRate)
        try c.encode(videoCodec, forKey: .videoCodec)
        try c.encode(extraArgs, forKey: .extraArgs)
    }
    
    var isCameraMode: Bool {
        videoSource == .camera
    }
    
    var resolvedStartAppPackage: String? {
        guard !isCameraMode, startApp else { return nil }
        let trimmed = startAppPackage.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
    
    var resolvedStartAppDisplayName: String? {
        guard let pkg = resolvedStartAppPackage else { return nil }
        let trimmedName = startAppName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedName.isEmpty ? pkg : trimmedName
    }
    
    var resolvedNewDisplaySpec: String? {
        guard !isCameraMode, newDisplay else { return nil }
        switch newDisplayResolutionType {
        case .default:
            return nil
        case .custom:
            let w = newDisplayCustomWidth.trimmingCharacters(in: .whitespacesAndNewlines)
            let h = newDisplayCustomHeight.trimmingCharacters(in: .whitespacesAndNewlines)
            return (!w.isEmpty && !h.isEmpty) ? "\(w)x\(h)" : nil
        default:
            return newDisplayResolutionType.rawValue
        }
    }
    
    var resolvedNewDisplayDpi: String? {
        guard !isCameraMode, newDisplay else { return nil }
        switch newDisplayDpiType {
        case .default:
            return nil
        case .custom:
            let dpi = newDisplayCustomDpi.trimmingCharacters(in: .whitespacesAndNewlines)
            return dpi.isEmpty ? nil : dpi
        default:
            return newDisplayDpiType.rawValue
        }
    }
    
    var parsedExtraArguments: [String] {
        Self.splitArguments(extraArgs)
    }
    
    var advancedOptionsCount: Int {
        [
            captureOrientation != .default,
            !isCameraMode && !noControl && hidKeyboard,
            !isCameraMode && !noControl && hidMouse,
            !isCameraMode && !noControl && hidGamepad,
            !isCameraMode && showTouches,
            !isCameraMode && noClipboardAutosync,
            maxFps != .auto,
            maxSize != .unlimited,
            videoBitRate != .default,
            videoCodec != .default,
            !parsedExtraArguments.isEmpty
        ].filter { $0 }.count
    }
    
    var activeOptionsCount: Int {
        [
            isCameraMode,
            isCameraMode && cameraTorch,
            !isCameraMode && !newDisplay && displayId != "default",
            alwaysOnTop,
            fullscreen,
            windowBorderless,
            recordSession,
            !isCameraMode && noControl,
            !isCameraMode && stayAwake,
            audioMode != .forward,
            !isCameraMode && turnScreenOff,
            !isCameraMode && powerOffOnClose,
            !isCameraMode && noPowerOn,
            !isCameraMode && newDisplay,
            !isCameraMode && newDisplay && flexDisplay,
            !isCameraMode && newDisplay && noVDSystemDecorations,
            !isCameraMode && newDisplay && noVDDestroyContent,
            !isCameraMode && newDisplay && displayIMEPolicy != .default,
            resolvedStartAppPackage != nil
        ].filter { $0 }.count + advancedOptionsCount
    }
    
    var hasCustomOptions: Bool {
        activeOptionsCount > 0
    }
    
    var summary: String {
        var tags: [String] = []
        if isCameraMode {
            tags.append(cameraFacing.sessionLabel)
            if cameraTorch { tags.append(NSLocalizedString("opt_camera_torch", comment: "")) }
        } else {
            if let appName = resolvedStartAppDisplayName {
                tags.append(appName)
            }
            if newDisplay {
                let resTag = resolvedNewDisplaySpec?.replacingOccurrences(of: "x", with: "×")
                let dpiTag = resolvedNewDisplayDpi.map { String(format: NSLocalizedString("dpi_value_format", comment: ""), $0) }
                switch (resTag, dpiTag) {
                case let (res?, dpi?): tags.append("\(res) / \(dpi)")
                case let (res?, nil): tags.append(res)
                case let (nil, dpi?): tags.append("\(NSLocalizedString("opt_new_display", comment: "")) (\(dpi))")
                case (nil, nil): tags.append(NSLocalizedString("opt_new_display", comment: ""))
                }
                if flexDisplay { tags.append(NSLocalizedString("opt_flex_display", comment: "")) }
                if noVDSystemDecorations { tags.append(NSLocalizedString("opt_no_vd_system_decorations", comment: "")) }
                if noVDDestroyContent { tags.append(NSLocalizedString("opt_no_vd_destroy_content", comment: "")) }
                if let imeLabel = displayIMEPolicy.summaryLabel { tags.append(imeLabel) }
            } else if displayId != "default" {
                tags.append(String(format: NSLocalizedString("display_id_format", comment: ""), displayId))
            }
        }
        if recordSession { tags.append(NSLocalizedString("opt_record_session", comment: "")) }
        if alwaysOnTop { tags.append(NSLocalizedString("opt_always_on_top", comment: "")) }
        if fullscreen { tags.append(NSLocalizedString("opt_fullscreen", comment: "")) }
        if windowBorderless { tags.append(NSLocalizedString("opt_window_borderless", comment: "")) }
        if !isCameraMode {
            if noControl { tags.append(NSLocalizedString("opt_read_only", comment: "")) }
            if stayAwake { tags.append(NSLocalizedString("opt_stay_awake", comment: "")) }
            if turnScreenOff { tags.append(NSLocalizedString("opt_turn_screen_off", comment: "")) }
            if powerOffOnClose { tags.append(NSLocalizedString("opt_power_off_on_close", comment: "")) }
            if noPowerOn { tags.append(NSLocalizedString("opt_no_power_on", comment: "")) }
        }
        if let audioLabel = audioMode.summaryLabel { tags.append(audioLabel) }
        if let orientationLabel = captureOrientation.summaryLabel { tags.append(orientationLabel) }
        if !isCameraMode && !noControl {
            if hidKeyboard { tags.append(NSLocalizedString("opt_hid_keyboard", comment: "")) }
            if hidMouse { tags.append(NSLocalizedString("opt_hid_mouse", comment: "")) }
            if hidGamepad { tags.append(NSLocalizedString("opt_hid_gamepad", comment: "")) }
        }
        if maxFps != .auto {
            tags.append(String(format: NSLocalizedString("fps_value_format", comment: ""), maxFps.rawValue))
        }
        if maxSize != .unlimited {
            tags.append(String(format: NSLocalizedString("max_size_value_format", comment: ""), maxSize.rawValue))
        }
        if videoBitRate != .default { tags.append(videoBitRate.rawValue) }
        if videoCodec != .default { tags.append(videoCodec.rawValue.uppercased()) }
        if !isCameraMode {
            if showTouches { tags.append(NSLocalizedString("opt_show_touches", comment: "")) }
            if noClipboardAutosync { tags.append(NSLocalizedString("opt_no_clipboard_autosync", comment: "")) }
        }
        if !parsedExtraArguments.isEmpty { tags.append(NSLocalizedString("summary_extra_flags", comment: "")) }
        
        if tags.isEmpty {
            return NSLocalizedString("profile_default_summary", comment: "")
        }
        let base = tags.prefix(3).joined(separator: " · ")
        if tags.count > 3 {
            let overflow = String(format: NSLocalizedString("profile_summary_more", comment: ""), tags.count - 3)
            return "\(base) \(overflow)"
        }
        return base
    }
    
    var defaultSessionLabel: String {
        if isCameraMode { return cameraFacing.sessionLabel }
        if let appName = resolvedStartAppDisplayName { return appName }
        if newDisplay {
            if let spec = resolvedNewDisplaySpec {
                return String(
                    format: NSLocalizedString("session_label_new_display_res", comment: ""),
                    spec.replacingOccurrences(of: "x", with: "×")
                )
            }
            return NSLocalizedString("opt_new_display", comment: "")
        }
        if displayId != "default" {
            return String(format: NSLocalizedString("display_id_format", comment: ""), displayId)
        }
        return NSLocalizedString("session_label_mirror", comment: "")
    }
    
    func scrcpyArguments(recordingPath: String? = nil) -> [String] {
        var args: [String] = []
        if alwaysOnTop { args.append("--always-on-top") }
        if fullscreen { args.append("--fullscreen") }
        if windowBorderless { args.append("--window-borderless") }
        args.append(contentsOf: audioMode.scrcpyArguments)
        if isCameraMode {
            args.append("--video-source=camera")
            args.append("--camera-facing=\(cameraFacing.rawValue)")
            if cameraTorch { args.append("--camera-torch") }
        } else {
            if noControl { args.append("--no-control") }
            if stayAwake { args.append("--stay-awake") }
            if turnScreenOff { args.append("--turn-screen-off") }
            if powerOffOnClose { args.append("--power-off-on-close") }
            if noPowerOn { args.append("--no-power-on") }
            if newDisplay {
                switch (resolvedNewDisplaySpec, resolvedNewDisplayDpi) {
                case let (spec?, dpi?): args.append("--new-display=\(spec)/\(dpi)")
                case let (spec?, nil): args.append("--new-display=\(spec)")
                case let (nil, dpi?): args.append("--new-display=/\(dpi)")
                case (nil, nil): args.append("--new-display")
                }
                if flexDisplay { args.append("--flex-display") }
                if noVDSystemDecorations { args.append("--no-vd-system-decorations") }
                if noVDDestroyContent { args.append("--no-vd-destroy-content") }
                if displayIMEPolicy != .default {
                    args.append("--display-ime-policy=\(displayIMEPolicy.rawValue)")
                }
            } else if displayId != "default" {
                args.append("--display-id=\(displayId)")
            }
            if let pkg = resolvedStartAppPackage {
                let prefix = startAppForceStop ? "+" : ""
                args.append("--start-app=\(prefix)\(pkg)")
            }
            if !noControl {
                if hidKeyboard { args.append("--keyboard=uhid") }
                if hidMouse { args.append("--mouse=uhid") }
                if hidGamepad { args.append("--gamepad=uhid") }
            }
            if showTouches { args.append("--show-touches") }
            if noClipboardAutosync { args.append("--no-clipboard-autosync") }
        }
        if captureOrientation != .default {
            args.append("--capture-orientation=\(captureOrientation.rawValue)")
        }
        if maxFps != .auto { args.append("--max-fps=\(maxFps.rawValue)") }
        if maxSize != .unlimited { args.append("--max-size=\(maxSize.rawValue)") }
        if videoBitRate != .default { args.append("--video-bit-rate=\(videoBitRate.rawValue)") }
        if videoCodec != .default { args.append("--video-codec=\(videoCodec.rawValue)") }
        if let recordingPath {
            args.append("--record=\(recordingPath)")
        }
        args.append(contentsOf: parsedExtraArguments)
        return args
    }
    
    static func splitArguments(_ input: String) -> [String] {
        var result: [String] = []
        var current = ""
        var activeQuote: Character? = nil
        var isEscaping = false
        
        for char in input {
            if isEscaping {
                current.append(char)
                isEscaping = false
                continue
            }
            if char == "\\" && activeQuote != "'" {
                isEscaping = true
                continue
            }
            if let quote = activeQuote {
                if char == quote {
                    activeQuote = nil
                } else {
                    current.append(char)
                }
            } else if char == "\"" || char == "'" {
                activeQuote = char
            } else if char.isWhitespace {
                if !current.isEmpty {
                    result.append(current)
                    current = ""
                }
            } else {
                current.append(char)
            }
        }
        
        if !current.isEmpty {
            result.append(current)
        }
        return result
    }
}

struct LaunchProfile: Identifiable, Codable, Equatable, Sendable {
    static let availableIcons: [String] = [
        "bookmark.fill",
        "play.rectangle.fill",
        "rectangle.on.rectangle",
        "display",
        "globe",
        "gamecontroller.fill",
        "camera.fill",
        "record.circle",
        "bolt.fill",
        "tv.fill",
        "sparkles",
        "terminal.fill"
    ]
    
    let id: UUID
    var name: String
    var iconName: String
    var hotkey: ProfileHotkey?
    var configuration: LaunchConfiguration
    
    private enum CodingKeys: String, CodingKey {
        case id, name, iconName, hotkey, configuration
    }
    
    init(
        id: UUID = UUID(),
        name: String,
        iconName: String = "bookmark.fill",
        hotkey: ProfileHotkey? = nil,
        configuration: LaunchConfiguration
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.hotkey = hotkey
        self.configuration = configuration
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        iconName = try container.decodeIfPresent(String.self, forKey: .iconName) ?? "bookmark.fill"
        hotkey = try container.decodeIfPresent(ProfileHotkey.self, forKey: .hotkey)
        configuration = try container.decode(LaunchConfiguration.self, forKey: .configuration)
    }
}

struct ScrcpySession: Identifiable, Equatable, Sendable {
    let id: UUID
    let deviceID: String
    let deviceName: String
    let label: String
    let recordingURL: URL?
    let startedAt: Date
    
    init(
        id: UUID = UUID(),
        deviceID: String,
        deviceName: String,
        label: String,
        recordingURL: URL? = nil,
        startedAt: Date = Date()
    ) {
        self.id = id
        self.deviceID = deviceID
        self.deviceName = deviceName
        self.label = label
        self.recordingURL = recordingURL
        self.startedAt = startedAt
    }
}
