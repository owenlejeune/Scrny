import Foundation

struct InstalledApp: Identifiable, Equatable, Hashable {
    var id: String { packageName }
    let name: String
    let packageName: String
    let isSystem: Bool
}

struct DeviceDisplay: Identifiable, Equatable, Hashable {
    let id: String
    let details: String
}

struct WirelessEndpoint: Identifiable, Codable, Equatable, Hashable {
    var id: String { address }
    let address: String
    var name: String?
}

struct LaunchConfiguration: Codable, Equatable, Hashable {
    var videoSource: String = "display"
    var cameraFacing: String = "back"
    var cameraTorch: Bool = false
    var displayId: String = "default"
    var alwaysOnTop: Bool = false
    var fullscreen: Bool = false
    var windowBorderless: Bool = false
    var noControl: Bool = false
    var stayAwake: Bool = false
    var audioMode: String = "forward"
    var turnScreenOff: Bool = false
    var powerOffOnClose: Bool = false
    var noPowerOn: Bool = false
    var newDisplay: Bool = false
    var newDisplayResolutionType: String = "default"
    var newDisplayCustomWidth: String = "1920"
    var newDisplayCustomHeight: String = "1080"
    var newDisplayDpiType: String = "default"
    var newDisplayCustomDpi: String = "240"
    var flexDisplay: Bool = false
    var noVDSystemDecorations: Bool = false
    var noVDDestroyContent: Bool = false
    var displayIMEPolicy: String = "default"
    var startApp: Bool = false
    var startAppPackage: String = ""
    var startAppName: String = ""
    var startAppForceStop: Bool = false
    var recordSession: Bool = false
    var recordFormat: String = "mp4"
    var captureOrientation: String = "default"
    var hidKeyboard: Bool = false
    var hidMouse: Bool = false
    var hidGamepad: Bool = false
    var showTouches: Bool = false
    var noClipboardAutosync: Bool = false
    var maxFps: String = "auto"
    var maxSize: String = "unlimited"
    var videoBitRate: String = "default"
    var videoCodec: String = "default"
    var extraArgs: String = ""
    
    private enum CodingKeys: String, CodingKey {
        case videoSource
        case cameraFacing
        case cameraTorch
        case displayId
        case alwaysOnTop
        case fullscreen
        case windowBorderless
        case noControl
        case stayAwake
        case audioMode
        case noAudio
        case turnScreenOff
        case powerOffOnClose
        case noPowerOn
        case newDisplay
        case newDisplayResolutionType
        case newDisplayCustomWidth
        case newDisplayCustomHeight
        case newDisplayDpiType
        case newDisplayCustomDpi
        case flexDisplay
        case noVDSystemDecorations
        case noVDDestroyContent
        case displayIMEPolicy
        case startApp
        case startAppPackage
        case startAppName
        case startAppForceStop
        case recordSession
        case recordFormat
        case captureOrientation
        case hidKeyboard
        case hidMouse
        case hidGamepad
        case showTouches
        case noClipboardAutosync
        case maxFps
        case maxSize
        case videoBitRate
        case videoCodec
        case extraArgs
    }
    
    init(
        videoSource: String = "display",
        cameraFacing: String = "back",
        cameraTorch: Bool = false,
        displayId: String = "default",
        alwaysOnTop: Bool = false,
        fullscreen: Bool = false,
        windowBorderless: Bool = false,
        noControl: Bool = false,
        stayAwake: Bool = false,
        audioMode: String = "forward",
        turnScreenOff: Bool = false,
        powerOffOnClose: Bool = false,
        noPowerOn: Bool = false,
        newDisplay: Bool = false,
        newDisplayResolutionType: String = "default",
        newDisplayCustomWidth: String = "1920",
        newDisplayCustomHeight: String = "1080",
        newDisplayDpiType: String = "default",
        newDisplayCustomDpi: String = "240",
        flexDisplay: Bool = false,
        noVDSystemDecorations: Bool = false,
        noVDDestroyContent: Bool = false,
        displayIMEPolicy: String = "default",
        startApp: Bool = false,
        startAppPackage: String = "",
        startAppName: String = "",
        startAppForceStop: Bool = false,
        recordSession: Bool = false,
        recordFormat: String = "mp4",
        captureOrientation: String = "default",
        hidKeyboard: Bool = false,
        hidMouse: Bool = false,
        hidGamepad: Bool = false,
        showTouches: Bool = false,
        noClipboardAutosync: Bool = false,
        maxFps: String = "auto",
        maxSize: String = "unlimited",
        videoBitRate: String = "default",
        videoCodec: String = "default",
        extraArgs: String = ""
    ) {
        self.videoSource = videoSource
        self.cameraFacing = cameraFacing
        self.cameraTorch = cameraTorch
        self.displayId = displayId
        self.alwaysOnTop = alwaysOnTop
        self.fullscreen = fullscreen
        self.windowBorderless = windowBorderless
        self.noControl = noControl
        self.stayAwake = stayAwake
        self.audioMode = audioMode
        self.turnScreenOff = turnScreenOff
        self.powerOffOnClose = powerOffOnClose
        self.noPowerOn = noPowerOn
        self.newDisplay = newDisplay
        self.newDisplayResolutionType = newDisplayResolutionType
        self.newDisplayCustomWidth = newDisplayCustomWidth
        self.newDisplayCustomHeight = newDisplayCustomHeight
        self.newDisplayDpiType = newDisplayDpiType
        self.newDisplayCustomDpi = newDisplayCustomDpi
        self.flexDisplay = flexDisplay
        self.noVDSystemDecorations = noVDSystemDecorations
        self.noVDDestroyContent = noVDDestroyContent
        self.displayIMEPolicy = displayIMEPolicy
        self.startApp = startApp
        self.startAppPackage = startAppPackage
        self.startAppName = startAppName
        self.startAppForceStop = startAppForceStop
        self.recordSession = recordSession
        self.recordFormat = recordFormat
        self.captureOrientation = captureOrientation
        self.hidKeyboard = hidKeyboard
        self.hidMouse = hidMouse
        self.hidGamepad = hidGamepad
        self.showTouches = showTouches
        self.noClipboardAutosync = noClipboardAutosync
        self.maxFps = maxFps
        self.maxSize = maxSize
        self.videoBitRate = videoBitRate
        self.videoCodec = videoCodec
        self.extraArgs = extraArgs
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        videoSource = try container.decodeIfPresent(String.self, forKey: .videoSource) ?? "display"
        cameraFacing = try container.decodeIfPresent(String.self, forKey: .cameraFacing) ?? "back"
        cameraTorch = try container.decodeIfPresent(Bool.self, forKey: .cameraTorch) ?? false
        displayId = try container.decodeIfPresent(String.self, forKey: .displayId) ?? "default"
        alwaysOnTop = try container.decodeIfPresent(Bool.self, forKey: .alwaysOnTop) ?? false
        fullscreen = try container.decodeIfPresent(Bool.self, forKey: .fullscreen) ?? false
        windowBorderless = try container.decodeIfPresent(Bool.self, forKey: .windowBorderless) ?? false
        noControl = try container.decodeIfPresent(Bool.self, forKey: .noControl) ?? false
        stayAwake = try container.decodeIfPresent(Bool.self, forKey: .stayAwake) ?? false
        if let decodedAudioMode = try container.decodeIfPresent(String.self, forKey: .audioMode) {
            audioMode = decodedAudioMode
        } else {
            let legacyNoAudio = try container.decodeIfPresent(Bool.self, forKey: .noAudio) ?? false
            audioMode = legacyNoAudio ? "device" : "forward"
        }
        turnScreenOff = try container.decodeIfPresent(Bool.self, forKey: .turnScreenOff) ?? false
        powerOffOnClose = try container.decodeIfPresent(Bool.self, forKey: .powerOffOnClose) ?? false
        noPowerOn = try container.decodeIfPresent(Bool.self, forKey: .noPowerOn) ?? false
        newDisplay = try container.decodeIfPresent(Bool.self, forKey: .newDisplay) ?? false
        newDisplayResolutionType = try container.decodeIfPresent(String.self, forKey: .newDisplayResolutionType) ?? "default"
        newDisplayCustomWidth = try container.decodeIfPresent(String.self, forKey: .newDisplayCustomWidth) ?? "1920"
        newDisplayCustomHeight = try container.decodeIfPresent(String.self, forKey: .newDisplayCustomHeight) ?? "1080"
        newDisplayDpiType = try container.decodeIfPresent(String.self, forKey: .newDisplayDpiType) ?? "default"
        newDisplayCustomDpi = try container.decodeIfPresent(String.self, forKey: .newDisplayCustomDpi) ?? "240"
        flexDisplay = try container.decodeIfPresent(Bool.self, forKey: .flexDisplay) ?? false
        noVDSystemDecorations = try container.decodeIfPresent(Bool.self, forKey: .noVDSystemDecorations) ?? false
        noVDDestroyContent = try container.decodeIfPresent(Bool.self, forKey: .noVDDestroyContent) ?? false
        displayIMEPolicy = try container.decodeIfPresent(String.self, forKey: .displayIMEPolicy) ?? "default"
        startApp = try container.decodeIfPresent(Bool.self, forKey: .startApp) ?? false
        startAppPackage = try container.decodeIfPresent(String.self, forKey: .startAppPackage) ?? ""
        startAppName = try container.decodeIfPresent(String.self, forKey: .startAppName) ?? ""
        startAppForceStop = try container.decodeIfPresent(Bool.self, forKey: .startAppForceStop) ?? false
        recordSession = try container.decodeIfPresent(Bool.self, forKey: .recordSession) ?? false
        recordFormat = try container.decodeIfPresent(String.self, forKey: .recordFormat) ?? "mp4"
        captureOrientation = try container.decodeIfPresent(String.self, forKey: .captureOrientation) ?? "default"
        hidKeyboard = try container.decodeIfPresent(Bool.self, forKey: .hidKeyboard) ?? false
        hidMouse = try container.decodeIfPresent(Bool.self, forKey: .hidMouse) ?? false
        hidGamepad = try container.decodeIfPresent(Bool.self, forKey: .hidGamepad) ?? false
        showTouches = try container.decodeIfPresent(Bool.self, forKey: .showTouches) ?? false
        noClipboardAutosync = try container.decodeIfPresent(Bool.self, forKey: .noClipboardAutosync) ?? false
        maxFps = try container.decodeIfPresent(String.self, forKey: .maxFps) ?? "auto"
        maxSize = try container.decodeIfPresent(String.self, forKey: .maxSize) ?? "unlimited"
        videoBitRate = try container.decodeIfPresent(String.self, forKey: .videoBitRate) ?? "default"
        videoCodec = try container.decodeIfPresent(String.self, forKey: .videoCodec) ?? "default"
        extraArgs = try container.decodeIfPresent(String.self, forKey: .extraArgs) ?? ""
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(videoSource, forKey: .videoSource)
        try container.encode(cameraFacing, forKey: .cameraFacing)
        try container.encode(cameraTorch, forKey: .cameraTorch)
        try container.encode(displayId, forKey: .displayId)
        try container.encode(alwaysOnTop, forKey: .alwaysOnTop)
        try container.encode(fullscreen, forKey: .fullscreen)
        try container.encode(windowBorderless, forKey: .windowBorderless)
        try container.encode(noControl, forKey: .noControl)
        try container.encode(stayAwake, forKey: .stayAwake)
        try container.encode(audioMode, forKey: .audioMode)
        try container.encode(turnScreenOff, forKey: .turnScreenOff)
        try container.encode(powerOffOnClose, forKey: .powerOffOnClose)
        try container.encode(noPowerOn, forKey: .noPowerOn)
        try container.encode(newDisplay, forKey: .newDisplay)
        try container.encode(newDisplayResolutionType, forKey: .newDisplayResolutionType)
        try container.encode(newDisplayCustomWidth, forKey: .newDisplayCustomWidth)
        try container.encode(newDisplayCustomHeight, forKey: .newDisplayCustomHeight)
        try container.encode(newDisplayDpiType, forKey: .newDisplayDpiType)
        try container.encode(newDisplayCustomDpi, forKey: .newDisplayCustomDpi)
        try container.encode(flexDisplay, forKey: .flexDisplay)
        try container.encode(noVDSystemDecorations, forKey: .noVDSystemDecorations)
        try container.encode(noVDDestroyContent, forKey: .noVDDestroyContent)
        try container.encode(displayIMEPolicy, forKey: .displayIMEPolicy)
        try container.encode(startApp, forKey: .startApp)
        try container.encode(startAppPackage, forKey: .startAppPackage)
        try container.encode(startAppName, forKey: .startAppName)
        try container.encode(startAppForceStop, forKey: .startAppForceStop)
        try container.encode(recordSession, forKey: .recordSession)
        try container.encode(recordFormat, forKey: .recordFormat)
        try container.encode(captureOrientation, forKey: .captureOrientation)
        try container.encode(hidKeyboard, forKey: .hidKeyboard)
        try container.encode(hidMouse, forKey: .hidMouse)
        try container.encode(hidGamepad, forKey: .hidGamepad)
        try container.encode(showTouches, forKey: .showTouches)
        try container.encode(noClipboardAutosync, forKey: .noClipboardAutosync)
        try container.encode(maxFps, forKey: .maxFps)
        try container.encode(maxSize, forKey: .maxSize)
        try container.encode(videoBitRate, forKey: .videoBitRate)
        try container.encode(videoCodec, forKey: .videoCodec)
        try container.encode(extraArgs, forKey: .extraArgs)
    }
    
    var isCameraMode: Bool {
        videoSource == "camera"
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
        case "default":
            return nil
        case "custom":
            let w = newDisplayCustomWidth.trimmingCharacters(in: .whitespacesAndNewlines)
            let h = newDisplayCustomHeight.trimmingCharacters(in: .whitespacesAndNewlines)
            if !w.isEmpty && !h.isEmpty {
                return "\(w)x\(h)"
            }
            return nil
        default:
            return newDisplayResolutionType
        }
    }
    
    var resolvedNewDisplayDpi: String? {
        guard !isCameraMode, newDisplay else { return nil }
        switch newDisplayDpiType {
        case "default":
            return nil
        case "custom":
            let dpi = newDisplayCustomDpi.trimmingCharacters(in: .whitespacesAndNewlines)
            return dpi.isEmpty ? nil : dpi
        default:
            return newDisplayDpiType
        }
    }
    
    var parsedExtraArguments: [String] {
        Self.splitArguments(extraArgs)
    }
    
    var advancedOptionsCount: Int {
        [
            captureOrientation != "default",
            !isCameraMode && !noControl && hidKeyboard,
            !isCameraMode && !noControl && hidMouse,
            !isCameraMode && !noControl && hidGamepad,
            !isCameraMode && showTouches,
            !isCameraMode && noClipboardAutosync,
            maxFps != "auto",
            maxSize != "unlimited",
            videoBitRate != "default",
            videoCodec != "default",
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
            audioMode != "forward",
            !isCameraMode && turnScreenOff,
            !isCameraMode && powerOffOnClose,
            !isCameraMode && noPowerOn,
            !isCameraMode && newDisplay,
            !isCameraMode && newDisplay && flexDisplay,
            !isCameraMode && newDisplay && noVDSystemDecorations,
            !isCameraMode && newDisplay && noVDDestroyContent,
            !isCameraMode && newDisplay && displayIMEPolicy != "default",
            resolvedStartAppPackage != nil
        ].filter { $0 }.count + advancedOptionsCount
    }
    
    var hasCustomOptions: Bool {
        activeOptionsCount > 0
    }
    
    var summary: String {
        var tags: [String] = []
        if isCameraMode {
            tags.append(cameraFacingSummary)
            if cameraTorch {
                tags.append(NSLocalizedString("opt_camera_torch", comment: ""))
            }
        } else {
            if let appName = resolvedStartAppDisplayName {
                tags.append(appName)
            }
            if newDisplay {
                let resTag = resolvedNewDisplaySpec?.replacingOccurrences(of: "x", with: "×")
                let dpiTag = resolvedNewDisplayDpi.map { String(format: NSLocalizedString("dpi_value_format", comment: ""), $0) }
                switch (resTag, dpiTag) {
                case let (res?, dpi?):
                    tags.append("\(res) / \(dpi)")
                case let (res?, nil):
                    tags.append(res)
                case let (nil, dpi?):
                    tags.append("\(NSLocalizedString("opt_new_display", comment: "")) (\(dpi))")
                case (nil, nil):
                    tags.append(NSLocalizedString("opt_new_display", comment: ""))
                }
                if flexDisplay {
                    tags.append(NSLocalizedString("opt_flex_display", comment: ""))
                }
                if noVDSystemDecorations {
                    tags.append(NSLocalizedString("opt_no_vd_system_decorations", comment: ""))
                }
                if noVDDestroyContent {
                    tags.append(NSLocalizedString("opt_no_vd_destroy_content", comment: ""))
                }
                switch displayIMEPolicy {
                case "hide":
                    tags.append(NSLocalizedString("ime_policy_hide_summary", comment: ""))
                case "local":
                    tags.append(NSLocalizedString("ime_policy_local_summary", comment: ""))
                case "fallback":
                    tags.append(NSLocalizedString("ime_policy_fallback_summary", comment: ""))
                default:
                    break
                }
            } else if displayId != "default" {
                tags.append(String(format: NSLocalizedString("display_id_format", comment: ""), displayId))
            }
        }
        if recordSession {
            tags.append(NSLocalizedString("opt_record_session", comment: ""))
        }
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
        switch audioMode {
        case "duplicate":
            tags.append(NSLocalizedString("audio_mode_duplicate", comment: ""))
        case "device":
            tags.append(NSLocalizedString("audio_mode_device", comment: ""))
        case "mic":
            tags.append(NSLocalizedString("audio_mode_mic", comment: ""))
        default:
            break
        }
        if captureOrientation != "default" {
            tags.append(orientationSummary)
        }
        if !isCameraMode && !noControl {
            if hidKeyboard { tags.append(NSLocalizedString("opt_hid_keyboard", comment: "")) }
            if hidMouse { tags.append(NSLocalizedString("opt_hid_mouse", comment: "")) }
            if hidGamepad { tags.append(NSLocalizedString("opt_hid_gamepad", comment: "")) }
        }
        if maxFps != "auto" {
            tags.append(String(format: NSLocalizedString("fps_value_format", comment: ""), maxFps))
        }
        if maxSize != "unlimited" {
            tags.append(String(format: NSLocalizedString("max_size_value_format", comment: ""), maxSize))
        }
        if videoBitRate != "default" {
            tags.append(videoBitRate)
        }
        if videoCodec != "default" {
            tags.append(videoCodec.uppercased())
        }
        if !isCameraMode {
            if showTouches { tags.append(NSLocalizedString("opt_show_touches", comment: "")) }
            if noClipboardAutosync { tags.append(NSLocalizedString("opt_no_clipboard_autosync", comment: "")) }
        }
        if !parsedExtraArguments.isEmpty {
            tags.append(NSLocalizedString("summary_extra_flags", comment: ""))
        }
        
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
        if isCameraMode {
            return cameraFacingSummary
        }
        if let appName = resolvedStartAppDisplayName {
            return appName
        }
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
    
    private var cameraFacingSummary: String {
        switch cameraFacing {
        case "front":
            return NSLocalizedString("session_label_camera_front", comment: "")
        case "external":
            return NSLocalizedString("session_label_camera_external", comment: "")
        default:
            return NSLocalizedString("session_label_camera_back", comment: "")
        }
    }
    
    private var orientationSummary: String {
        switch captureOrientation {
        case "@":
            return NSLocalizedString("orientation_lock_current", comment: "")
        case "@0":
            return NSLocalizedString("orientation_lock_0", comment: "")
        case "@90":
            return NSLocalizedString("orientation_lock_90", comment: "")
        case "@180":
            return NSLocalizedString("orientation_lock_180", comment: "")
        case "@270":
            return NSLocalizedString("orientation_lock_270", comment: "")
        case "flip0":
            return NSLocalizedString("orientation_flip_horizontal", comment: "")
        default:
            return captureOrientation
        }
    }
    
    func scrcpyArguments(recordingPath: String? = nil) -> [String] {
        var args: [String] = []
        if alwaysOnTop { args.append("--always-on-top") }
        if fullscreen { args.append("--fullscreen") }
        if windowBorderless { args.append("--window-borderless") }
        switch audioMode {
        case "duplicate":
            args.append(contentsOf: ["--audio-source=playback", "--audio-dup"])
        case "device":
            args.append("--no-audio")
        case "mic":
            args.append("--audio-source=mic")
        default:
            break
        }
        if isCameraMode {
            args.append("--video-source=camera")
            args.append("--camera-facing=\(cameraFacing)")
            if cameraTorch {
                args.append("--camera-torch")
            }
        } else {
            if noControl { args.append("--no-control") }
            if stayAwake { args.append("--stay-awake") }
            if turnScreenOff { args.append("--turn-screen-off") }
            if powerOffOnClose { args.append("--power-off-on-close") }
            if noPowerOn { args.append("--no-power-on") }
            if newDisplay {
                switch (resolvedNewDisplaySpec, resolvedNewDisplayDpi) {
                case let (spec?, dpi?):
                    args.append("--new-display=\(spec)/\(dpi)")
                case let (spec?, nil):
                    args.append("--new-display=\(spec)")
                case let (nil, dpi?):
                    args.append("--new-display=/\(dpi)")
                case (nil, nil):
                    args.append("--new-display")
                }
                if flexDisplay {
                    args.append("--flex-display")
                }
                if noVDSystemDecorations {
                    args.append("--no-vd-system-decorations")
                }
                if noVDDestroyContent {
                    args.append("--no-vd-destroy-content")
                }
                if displayIMEPolicy != "default" {
                    args.append("--display-ime-policy=\(displayIMEPolicy)")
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
        if captureOrientation != "default" {
            args.append("--capture-orientation=\(captureOrientation)")
        }
        if maxFps != "auto" { args.append("--max-fps=\(maxFps)") }
        if maxSize != "unlimited" { args.append("--max-size=\(maxSize)") }
        if videoBitRate != "default" { args.append("--video-bit-rate=\(videoBitRate)") }
        if videoCodec != "default" { args.append("--video-codec=\(videoCodec)") }
        if let recordingPath {
            args.append("--record=\(recordingPath)")
        }
        args.append(contentsOf: parsedExtraArguments)
        return args
    }
    
    private static func splitArguments(_ input: String) -> [String] {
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

struct LaunchProfile: Identifiable, Codable, Equatable {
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
        case id
        case name
        case iconName
        case hotkey
        case configuration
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

struct ScrcpySession: Identifiable, Equatable {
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
