import Foundation

struct InstalledApp: Identifiable, Equatable, Hashable {
    var id: String { packageName }
    let name: String
    let packageName: String
    let isSystem: Bool
}

struct LaunchConfiguration: Codable, Equatable, Hashable {
    var alwaysOnTop: Bool = false
    var fullscreen: Bool = false
    var noControl: Bool = false
    var stayAwake: Bool = false
    var noAudio: Bool = false
    var turnScreenOff: Bool = false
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
    
    init(
        alwaysOnTop: Bool = false,
        fullscreen: Bool = false,
        noControl: Bool = false,
        stayAwake: Bool = false,
        noAudio: Bool = false,
        turnScreenOff: Bool = false,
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
        startAppForceStop: Bool = false
    ) {
        self.alwaysOnTop = alwaysOnTop
        self.fullscreen = fullscreen
        self.noControl = noControl
        self.stayAwake = stayAwake
        self.noAudio = noAudio
        self.turnScreenOff = turnScreenOff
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
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        alwaysOnTop = try container.decodeIfPresent(Bool.self, forKey: .alwaysOnTop) ?? false
        fullscreen = try container.decodeIfPresent(Bool.self, forKey: .fullscreen) ?? false
        noControl = try container.decodeIfPresent(Bool.self, forKey: .noControl) ?? false
        stayAwake = try container.decodeIfPresent(Bool.self, forKey: .stayAwake) ?? false
        noAudio = try container.decodeIfPresent(Bool.self, forKey: .noAudio) ?? false
        turnScreenOff = try container.decodeIfPresent(Bool.self, forKey: .turnScreenOff) ?? false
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
    }
    
    var resolvedStartAppPackage: String? {
        guard startApp else { return nil }
        let trimmed = startAppPackage.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
    
    var resolvedStartAppDisplayName: String? {
        guard let pkg = resolvedStartAppPackage else { return nil }
        let trimmedName = startAppName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedName.isEmpty ? pkg : trimmedName
    }
    
    var resolvedNewDisplaySpec: String? {
        guard newDisplay else { return nil }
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
        guard newDisplay else { return nil }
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
    
    var activeOptionsCount: Int {
        [
            alwaysOnTop,
            fullscreen,
            noControl,
            stayAwake,
            noAudio,
            turnScreenOff,
            newDisplay,
            newDisplay && flexDisplay,
            newDisplay && noVDSystemDecorations,
            newDisplay && noVDDestroyContent,
            newDisplay && displayIMEPolicy != "default",
            resolvedStartAppPackage != nil
        ].filter { $0 }.count
    }
    
    var hasCustomOptions: Bool {
        activeOptionsCount > 0
    }
    
    var summary: String {
        var tags: [String] = []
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
        }
        if alwaysOnTop { tags.append(NSLocalizedString("opt_always_on_top", comment: "")) }
        if fullscreen { tags.append(NSLocalizedString("opt_fullscreen", comment: "")) }
        if noControl { tags.append(NSLocalizedString("opt_read_only", comment: "")) }
        if stayAwake { tags.append(NSLocalizedString("opt_stay_awake", comment: "")) }
        if turnScreenOff { tags.append(NSLocalizedString("opt_turn_screen_off", comment: "")) }
        if noAudio { tags.append(NSLocalizedString("opt_no_audio", comment: "")) }
        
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
        return NSLocalizedString("session_label_mirror", comment: "")
    }
    
    func scrcpyArguments() -> [String] {
        var args: [String] = []
        if alwaysOnTop { args.append("--always-on-top") }
        if fullscreen { args.append("--fullscreen") }
        if noControl { args.append("--no-control") }
        if stayAwake { args.append("--stay-awake") }
        if noAudio { args.append("--no-audio") }
        if turnScreenOff { args.append("--turn-screen-off") }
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
        }
        if let pkg = resolvedStartAppPackage {
            let prefix = startAppForceStop ? "+" : ""
            args.append("--start-app=\(prefix)\(pkg)")
        }
        return args
    }
}

struct LaunchProfile: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var configuration: LaunchConfiguration
    
    init(id: UUID = UUID(), name: String, configuration: LaunchConfiguration) {
        self.id = id
        self.name = name
        self.configuration = configuration
    }
}

struct ScrcpySession: Identifiable, Equatable {
    let id: UUID
    let deviceID: String
    let deviceName: String
    let label: String
    let startedAt: Date
    
    init(id: UUID = UUID(), deviceID: String, deviceName: String, label: String, startedAt: Date = Date()) {
        self.id = id
        self.deviceID = deviceID
        self.deviceName = deviceName
        self.label = label
        self.startedAt = startedAt
    }
}
