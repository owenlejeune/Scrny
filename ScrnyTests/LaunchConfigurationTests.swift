import Foundation
import Testing
@testable import Scrny

@Suite("LaunchConfiguration and CLI Flags")
struct LaunchConfigurationTests {
    @Test("Splits extra CLI arguments respecting quotes and escapes")
    func splitArguments() {
        let parsed = LaunchConfiguration.splitArguments(
            "--crop 100:200:0:0 --window-title \"My Phone\" --foo='a b' --bar=c\\ d"
        )
        #expect(parsed == ["--crop", "100:200:0:0", "--window-title", "My Phone", "--foo=a b", "--bar=c d"])
    }
    
    @Test("Builds expected scrcpy flags for virtual display, app launch, audio, video, HID, and recording")
    func virtualDisplayArguments() {
        var config = LaunchConfiguration()
        config.alwaysOnTop = true
        config.fullscreen = true
        config.windowBorderless = true
        config.stayAwake = true
        config.turnScreenOff = true
        config.powerOffOnClose = true
        config.noPowerOn = true
        config.audioMode = .mic
        config.newDisplay = true
        config.newDisplayResolutionType = .fhdLandscape
        config.newDisplayDpiType = .dpi320
        config.flexDisplay = true
        config.noVDSystemDecorations = true
        config.noVDDestroyContent = true
        config.displayIMEPolicy = .hide
        config.startApp = true
        config.startAppPackage = "com.example.app"
        config.startAppForceStop = true
        config.captureOrientation = .lock90
        config.hidKeyboard = true
        config.hidMouse = true
        config.hidGamepad = true
        config.showTouches = true
        config.noClipboardAutosync = true
        config.maxFps = .fps60
        config.maxSize = .px1920
        config.videoBitRate = .mbps16
        config.videoCodec = .h265
        config.extraArgs = "--no-mipmaps --render-driver=metal"
        
        let args = config.scrcpyArguments(recordingPath: "/tmp/capture.mp4")
        #expect(args.contains("--always-on-top"))
        #expect(args.contains("--fullscreen"))
        #expect(args.contains("--window-borderless"))
        #expect(args.contains("--stay-awake"))
        #expect(args.contains("--turn-screen-off"))
        #expect(args.contains("--power-off-on-close"))
        #expect(args.contains("--no-power-on"))
        #expect(args.contains("--audio-source=mic"))
        #expect(args.contains("--new-display=1920x1080/320"))
        #expect(args.contains("--flex-display"))
        #expect(args.contains("--no-vd-system-decorations"))
        #expect(args.contains("--no-vd-destroy-content"))
        #expect(args.contains("--display-ime-policy=hide"))
        #expect(args.contains("--start-app=+com.example.app"))
        #expect(args.contains("--capture-orientation=@90"))
        #expect(args.contains("--keyboard=uhid"))
        #expect(args.contains("--mouse=uhid"))
        #expect(args.contains("--gamepad=uhid"))
        #expect(args.contains("--show-touches"))
        #expect(args.contains("--no-clipboard-autosync"))
        #expect(args.contains("--max-fps=60"))
        #expect(args.contains("--max-size=1920"))
        #expect(args.contains("--video-bit-rate=16M"))
        #expect(args.contains("--video-codec=h265"))
        #expect(args.contains("--record=/tmp/capture.mp4"))
        #expect(args.contains("--no-mipmaps"))
        #expect(args.contains("--render-driver=metal"))
        #expect(config.hasCustomOptions)
        #expect(config.activeOptionsCount > 0)
        #expect(config.advancedOptionsCount > 0)
    }
    
    @Test("Read-only mode emits --no-control and suppresses HID input flags")
    func readOnlySuppressesHIDFlags() {
        var config = LaunchConfiguration()
        config.noControl = true
        config.hidKeyboard = true
        config.hidMouse = true
        config.hidGamepad = true
        
        let args = config.scrcpyArguments()
        #expect(args.contains("--no-control"))
        #expect(!args.contains("--keyboard=uhid"))
        #expect(!args.contains("--mouse=uhid"))
        #expect(!args.contains("--gamepad=uhid"))
    }
    
    @Test("Builds camera mode flags and omits display-only flags")
    func cameraModeArguments() {
        var config = LaunchConfiguration()
        config.videoSource = .camera
        config.cameraFacing = .front
        config.cameraTorch = true
        config.newDisplay = true
        config.turnScreenOff = true
        config.audioMode = .duplicate
        
        let args = config.scrcpyArguments()
        #expect(args.contains("--video-source=camera"))
        #expect(args.contains("--camera-facing=front"))
        #expect(args.contains("--camera-torch"))
        #expect(args.contains("--audio-source=playback"))
        #expect(args.contains("--audio-dup"))
        #expect(!args.contains(where: { $0.hasPrefix("--new-display") }))
        #expect(!args.contains("--turn-screen-off"))
    }
    
    @Test("Emits --display-id when targeting a non-default physical display")
    func targetDisplayArgument() {
        var config = LaunchConfiguration()
        config.displayId = "2"
        #expect(config.scrcpyArguments().contains("--display-id=2"))
        
        config.newDisplay = true
        #expect(!config.scrcpyArguments().contains("--display-id=2"))
    }
    
    @Test("Decodes legacy raw string JSON and migrates legacy noAudio boolean")
    func legacyJSONDecoding() throws {
        let json = """
        {
          "videoSource": "camera",
          "cameraFacing": "back",
          "audioMode": "duplicate",
          "newDisplayResolutionType": "2560x1440",
          "newDisplayDpiType": "420",
          "displayIMEPolicy": "local",
          "captureOrientation": "@90",
          "maxFps": "120",
          "maxSize": "1920",
          "videoBitRate": "16M",
          "videoCodec": "av1",
          "recordFormat": "mkv",
          "recordSession": true
        }
        """.data(using: .utf8)!
        
        let decoded = try JSONDecoder().decode(LaunchConfiguration.self, from: json)
        #expect(decoded.videoSource == .camera)
        #expect(decoded.cameraFacing == .back)
        #expect(decoded.audioMode == .duplicate)
        #expect(decoded.newDisplayResolutionType == .qhd)
        #expect(decoded.newDisplayDpiType == .dpi420)
        #expect(decoded.displayIMEPolicy == .local)
        #expect(decoded.captureOrientation == .lock90)
        #expect(decoded.maxFps == .fps120)
        #expect(decoded.maxSize == .px1920)
        #expect(decoded.videoBitRate == .mbps16)
        #expect(decoded.videoCodec == .av1)
        #expect(decoded.recordFormat == .mkv)
        #expect(decoded.recordSession)
        
        let legacyNoAudio = "{\"noAudio\": true}".data(using: .utf8)!
        let migrated = try JSONDecoder().decode(LaunchConfiguration.self, from: legacyNoAudio)
        #expect(migrated.audioMode == .device)
    }
}
