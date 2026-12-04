import Foundation
import SwiftUI

enum VideoSource: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case display
    case camera
    
    var id: String { rawValue }
    
    var localizedKey: LocalizedStringKey {
        switch self {
        case .display: return "video_source_display"
        case .camera: return "video_source_camera"
        }
    }
}

enum CameraFacing: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case back
    case front
    case external
    
    var id: String { rawValue }
    
    var localizedKey: LocalizedStringKey {
        switch self {
        case .back: return "camera_facing_back"
        case .front: return "camera_facing_front"
        case .external: return "camera_facing_external"
        }
    }
    
    var sessionLabel: String {
        switch self {
        case .back: return NSLocalizedString("session_label_camera_back", comment: "")
        case .front: return NSLocalizedString("session_label_camera_front", comment: "")
        case .external: return NSLocalizedString("session_label_camera_external", comment: "")
        }
    }
}

enum AudioMode: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case forward
    case duplicate
    case device
    case mic
    
    var id: String { rawValue }
    
    var localizedKey: LocalizedStringKey {
        switch self {
        case .forward: return "audio_mode_forward"
        case .duplicate: return "audio_mode_duplicate"
        case .device: return "audio_mode_device"
        case .mic: return "audio_mode_mic"
        }
    }
    
    var summaryLabel: String? {
        switch self {
        case .forward: return nil
        case .duplicate: return NSLocalizedString("audio_mode_duplicate", comment: "")
        case .device: return NSLocalizedString("audio_mode_device", comment: "")
        case .mic: return NSLocalizedString("audio_mode_mic", comment: "")
        }
    }
    
    var systemImage: String {
        switch self {
        case .device: return "speaker.slash"
        case .mic: return "mic"
        case .forward, .duplicate: return "speaker.wave.2"
        }
    }
    
    var scrcpyArguments: [String] {
        switch self {
        case .forward: return []
        case .duplicate: return ["--audio-source=playback", "--audio-dup"]
        case .device: return ["--no-audio"]
        case .mic: return ["--audio-source=mic"]
        }
    }
}

enum RecordFormat: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case mp4
    case mkv
    
    var id: String { rawValue }
    
    var displayLabel: String {
        rawValue.uppercased()
    }
}

enum ResolutionPreset: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case `default` = "default"
    case qhd = "2560x1440"
    case fhdLandscape = "1920x1080"
    case fhdPortrait = "1080x1920"
    case hdLandscape = "1280x720"
    case hdPortrait = "720x1280"
    case custom = "custom"
    
    var id: String { rawValue }
    
    var verbatimLabel: String? {
        switch self {
        case .qhd: return "2560 × 1440"
        case .fhdLandscape: return "1920 × 1080"
        case .fhdPortrait: return "1080 × 1920"
        case .hdLandscape: return "1280 × 720"
        case .hdPortrait: return "720 × 1280"
        case .default, .custom: return nil
        }
    }
    
    var localizedKey: LocalizedStringKey? {
        switch self {
        case .default: return "res_default"
        case .custom: return "res_custom"
        default: return nil
        }
    }
}

enum DpiPreset: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case `default` = "default"
    case dpi160 = "160"
    case dpi240 = "240"
    case dpi320 = "320"
    case dpi420 = "420"
    case custom = "custom"
    
    var id: String { rawValue }
    
    var verbatimLabel: String? {
        switch self {
        case .dpi160: return "160 dpi"
        case .dpi240: return "240 dpi"
        case .dpi320: return "320 dpi"
        case .dpi420: return "420 dpi"
        case .default, .custom: return nil
        }
    }
    
    var localizedKey: LocalizedStringKey? {
        switch self {
        case .default: return "res_default"
        case .custom: return "res_custom"
        default: return nil
        }
    }
}

enum DisplayIMEPolicy: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case `default` = "default"
    case hide = "hide"
    case local = "local"
    case fallback = "fallback"
    
    var id: String { rawValue }
    
    var localizedKey: LocalizedStringKey {
        switch self {
        case .default: return "res_default"
        case .hide: return "ime_policy_hide"
        case .local: return "ime_policy_local"
        case .fallback: return "ime_policy_fallback"
        }
    }
    
    var summaryLabel: String? {
        switch self {
        case .default: return nil
        case .hide: return NSLocalizedString("ime_policy_hide_summary", comment: "")
        case .local: return NSLocalizedString("ime_policy_local_summary", comment: "")
        case .fallback: return NSLocalizedString("ime_policy_fallback_summary", comment: "")
        }
    }
}

enum CaptureOrientation: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case `default` = "default"
    case lockCurrent = "@"
    case lock0 = "@0"
    case lock90 = "@90"
    case lock180 = "@180"
    case lock270 = "@270"
    case flipHorizontal = "flip0"
    
    var id: String { rawValue }
    
    var localizedKey: LocalizedStringKey {
        switch self {
        case .default: return "res_default"
        case .lockCurrent: return "orientation_lock_current"
        case .lock0: return "orientation_lock_0"
        case .lock90: return "orientation_lock_90"
        case .lock180: return "orientation_lock_180"
        case .lock270: return "orientation_lock_270"
        case .flipHorizontal: return "orientation_flip_horizontal"
        }
    }
    
    var summaryLabel: String? {
        switch self {
        case .default: return nil
        case .lockCurrent: return NSLocalizedString("orientation_lock_current", comment: "")
        case .lock0: return NSLocalizedString("orientation_lock_0", comment: "")
        case .lock90: return NSLocalizedString("orientation_lock_90", comment: "")
        case .lock180: return NSLocalizedString("orientation_lock_180", comment: "")
        case .lock270: return NSLocalizedString("orientation_lock_270", comment: "")
        case .flipHorizontal: return NSLocalizedString("orientation_flip_horizontal", comment: "")
        }
    }
}

enum MaxFpsPreset: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case auto = "auto"
    case fps30 = "30"
    case fps60 = "60"
    case fps120 = "120"
    
    var id: String { rawValue }
    
    var verbatimLabel: String? {
        switch self {
        case .auto: return nil
        case .fps30: return "30 fps"
        case .fps60: return "60 fps"
        case .fps120: return "120 fps"
        }
    }
}

enum MaxSizePreset: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case unlimited = "unlimited"
    case px1024 = "1024"
    case px1440 = "1440"
    case px1920 = "1920"
    
    var id: String { rawValue }
    
    var verbatimLabel: String? {
        switch self {
        case .unlimited: return nil
        case .px1024: return "1024 px"
        case .px1440: return "1440 px"
        case .px1920: return "1920 px"
        }
    }
}

enum VideoBitRatePreset: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case `default` = "default"
    case mbps4 = "4M"
    case mbps8 = "8M"
    case mbps16 = "16M"
    case mbps24 = "24M"
    
    var id: String { rawValue }
    
    var verbatimLabel: String? {
        switch self {
        case .default: return nil
        case .mbps4: return "4 Mbps"
        case .mbps8: return "8 Mbps"
        case .mbps16: return "16 Mbps"
        case .mbps24: return "24 Mbps"
        }
    }
}

enum VideoCodecPreset: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case `default` = "default"
    case h264 = "h264"
    case h265 = "h265"
    case av1 = "av1"
    
    var id: String { rawValue }
    
    var verbatimLabel: String? {
        switch self {
        case .default: return nil
        case .h264: return "H.264"
        case .h265: return "H.265"
        case .av1: return "AV1"
        }
    }
}
