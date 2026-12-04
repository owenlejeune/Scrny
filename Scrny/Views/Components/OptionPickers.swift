import SwiftUI

struct VideoSourceOptions: View {
    var body: some View {
        ForEach(VideoSource.allCases) { source in
            Text(source.localizedKey).tag(source)
        }
    }
}

struct CameraFacingOptions: View {
    var body: some View {
        ForEach(CameraFacing.allCases) { facing in
            Text(facing.localizedKey).tag(facing)
        }
    }
}

struct AudioModeOptions: View {
    var body: some View {
        ForEach(AudioMode.allCases) { mode in
            Text(mode.localizedKey).tag(mode)
        }
    }
}

struct RecordFormatOptions: View {
    var body: some View {
        ForEach(RecordFormat.allCases) { format in
            Text(verbatim: format.displayLabel).tag(format)
        }
    }
}

struct ResolutionPresetOptions: View {
    var body: some View {
        ForEach(ResolutionPreset.allCases) { preset in
            if let key = preset.localizedKey {
                Text(key).tag(preset)
            } else if let verbatim = preset.verbatimLabel {
                Text(verbatim: verbatim).tag(preset)
            }
        }
    }
}

struct DpiPresetOptions: View {
    var body: some View {
        ForEach(DpiPreset.allCases) { preset in
            if let key = preset.localizedKey {
                Text(key).tag(preset)
            } else if let verbatim = preset.verbatimLabel {
                Text(verbatim: verbatim).tag(preset)
            }
        }
    }
}

struct DisplayIMEPolicyOptions: View {
    var body: some View {
        ForEach(DisplayIMEPolicy.allCases) { policy in
            Text(policy.localizedKey).tag(policy)
        }
    }
}

struct CaptureOrientationOptions: View {
    var body: some View {
        ForEach(CaptureOrientation.allCases) { orientation in
            Text(orientation.localizedKey).tag(orientation)
        }
    }
}

struct MaxFpsPresetOptions: View {
    var body: some View {
        ForEach(MaxFpsPreset.allCases) { preset in
            if let verbatim = preset.verbatimLabel {
                Text(verbatim: verbatim).tag(preset)
            } else {
                Text("opt_auto").tag(preset)
            }
        }
    }
}

struct MaxSizePresetOptions: View {
    var body: some View {
        ForEach(MaxSizePreset.allCases) { preset in
            if let verbatim = preset.verbatimLabel {
                Text(verbatim: verbatim).tag(preset)
            } else {
                Text("opt_unlimited").tag(preset)
            }
        }
    }
}

struct VideoBitRatePresetOptions: View {
    var body: some View {
        ForEach(VideoBitRatePreset.allCases) { preset in
            if let verbatim = preset.verbatimLabel {
                Text(verbatim: verbatim).tag(preset)
            } else {
                Text("res_default").tag(preset)
            }
        }
    }
}

struct VideoCodecPresetOptions: View {
    var body: some View {
        ForEach(VideoCodecPreset.allCases) { preset in
            if let verbatim = preset.verbatimLabel {
                Text(verbatim: verbatim).tag(preset)
            } else {
                Text("res_default").tag(preset)
            }
        }
    }
}
