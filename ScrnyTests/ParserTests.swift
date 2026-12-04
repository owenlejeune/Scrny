import Testing
@testable import Scrny

@Suite("ADB and scrcpy Parsers")
struct ParserTests {
    @Test("Parses physical, emulator, wireless, unauthorized, and offline devices")
    func parseDevices() {
        let output = """
        List of devices attached
        1234567890ABCDEF       device usb:1-1 product:cheetah model:Pixel_7_Pro device:cheetah transport_id:1
        emulator-5554          device product:sdk_gphone64_arm64 model:sdk_gphone64_arm64 device:emu64a transport_id:2
        192.168.1.42:5555      device product:barbet model:Pixel_5a device:barbet transport_id:3
        ABCD1111               unauthorized usb:1-2 transport_id:4
        DEAD2222               offline transport_id:5
        """
        let devices = ADBParser.parseDevices(output)
        #expect(devices.count == 5)
        
        #expect(devices[0].serial == "1234567890ABCDEF")
        #expect(devices[0].shortName == "Pixel 7 Pro")
        #expect(devices[0].isAvailable)
        #expect(devices[0].isUSB)
        #expect(!devices[0].isEmulator)
        #expect(!devices[0].isWireless)
        
        #expect(devices[1].isEmulator)
        #expect(!devices[1].isWireless)
        
        #expect(devices[2].isWireless)
        #expect(!devices[2].isEmulator)
        
        #expect(devices[3].status == "unauthorized")
        #expect(!devices[3].isAvailable)
        
        #expect(devices[4].status == "offline")
        #expect(!devices[4].isAvailable)
    }
    
    @Test("Deduplicates packages and prioritizes user packages over system packages")
    func parsePackages() {
        let packages = ADBParser.parsePackages(
            userOutput: "package:com.example.app\npackage:com.foo.bar\n",
            systemOutput: "package:com.android.settings\npackage:com.example.app\n"
        )
        #expect(packages.count == 3)
        #expect(packages.first(where: { $0.packageName == "com.example.app" })?.isSystem == false)
        #expect(packages.first(where: { $0.packageName == "com.android.settings" })?.isSystem == true)
    }
    
    @Test("Extracts LAN IPv4 from route output or wlan0 fallback while rejecting loopback and link-local")
    func parseLANIPv4() {
        let fromRoute = ADBParser.parseLANIPv4(
            routeOutput: "192.168.1.0/24 dev wlan0 proto kernel scope link src 192.168.1.77",
            wlanOutput: nil
        )
        #expect(fromRoute == "192.168.1.77")
        
        let fromFallback = ADBParser.parseLANIPv4(
            routeOutput: "127.0.0.0/8 dev lo src 127.0.0.1\n169.254.0.0/16 dev wlan0 src 169.254.10.1",
            wlanOutput: "    inet 10.0.0.15/24 brd 10.0.0.255 scope global wlan0"
        )
        #expect(fromFallback == "10.0.0.15")
        
        #expect(!ADBParser.isUsableLANIPv4("127.0.0.1"))
        #expect(!ADBParser.isUsableLANIPv4("169.254.1.2"))
        #expect(!ADBParser.isUsableLANIPv4("999.1.1.1"))
        #expect(ADBParser.isUsableLANIPv4("192.168.0.5"))
    }
    
    @Test("Normalizes wireless addresses and parses adb connect output")
    func wirelessHelpers() {
        #expect(ADBParser.normalizeWirelessAddress("192.168.1.10") == "192.168.1.10:5555")
        #expect(ADBParser.normalizeWirelessAddress("192.168.1.10:40123") == "192.168.1.10:40123")
        #expect(ADBParser.normalizeWirelessAddress("   ") == "")
        #expect(ADBParser.normalizeWirelessAddress("192.168.1.10 extra") == "")
        
        #expect(ADBParser.isConnectSuccess("connected to 192.168.1.10:5555"))
        #expect(ADBParser.isConnectSuccess("already connected to 192.168.1.10:5555"))
        #expect(!ADBParser.isConnectSuccess("cannot connect to 192.168.1.10:5555: Connection refused"))
        #expect(!ADBParser.isConnectSuccess("failed to connect to 192.168.1.10:5555"))
    }
    
    @Test("Parses adb version strings")
    func parseADBVersion() {
        let output = """
        Android Debug Bridge version 1.0.41
        Version 35.0.2-12147458
        Installed as /opt/homebrew/bin/adb
        """
        #expect(ADBParser.parseVersion(output) == "35.0.2-12147458")
    }
    
    @Test("Parses scrcpy --list-apps output sorting user apps before system apps")
    func parseScrcpyApps() {
        let output = """
        INFO: Listing applications:
         * Settings                       com.android.settings
         - YouTube Music                  com.google.android.apps.youtube.music
         - Calculator                     com.google.android.calculator
        """
        let apps = ScrcpyParser.parseApps(output)
        #expect(apps.count == 3)
        #expect(apps[0].name == "Calculator")
        #expect(!apps[0].isSystem)
        #expect(apps[1].name == "YouTube Music")
        #expect(apps[1].packageName == "com.google.android.apps.youtube.music")
        #expect(apps[2].name == "Settings")
        #expect(apps[2].isSystem)
    }
    
    @Test("Parses scrcpy --list-displays output without duplicates")
    func parseScrcpyDisplays() {
        let output = """
        INFO: Listing displays:
            --display-id=0    (1080x2400)
            --display-id=2    (1920x1080)
            --display-id=0    (1080x2400)
        """
        let displays = ScrcpyParser.parseDisplays(output)
        #expect(displays.count == 2)
        #expect(displays[0].id == "0")
        #expect(displays[0].details == "(1080x2400)")
        #expect(displays[1].id == "2")
    }
    
    @Test("Parses and compares scrcpy semantic versions")
    func scrcpyVersions() {
        #expect(ScrcpyParser.parseVersion("scrcpy 5.0.1 <https://github.com/Genymobile/scrcpy>\n") == "5.0.1")
        #expect(ScrcpyParser.isVersion("5.0.1", atLeast: "3.1"))
        #expect(ScrcpyParser.isVersion("3.1", atLeast: "3.1"))
        #expect(ScrcpyParser.isVersion("3.1.0", atLeast: "3.1"))
        #expect(ScrcpyParser.isVersion("v3.2-beta", atLeast: "3.1"))
        #expect(!ScrcpyParser.isVersion("3.0.9", atLeast: "3.1"))
        #expect(!ScrcpyParser.isVersion("2.7", atLeast: "3.1"))
        #expect(ScrcpyParser.isVersion("custom-dev-build", atLeast: "3.1"))
    }
    
    @Test("Extracts error summaries and formats diagnostic logs")
    func scrcpyDiagnostics() {
        let output = """
        INFO: scrcpy 5.0.1
        ERROR: Could not find any ADB device
        ERROR: Server connection failed
        """
        #expect(ScrcpyParser.extractErrorSummary(from: output, exitCode: 1) == "Server connection failed")
        
        let log = ScrcpyParser.buildDiagnosticLog(command: "scrcpy -s ABC", exitCode: 1, output: output)
        #expect(log.contains("Command: scrcpy -s ABC"))
        #expect(log.contains("Exit code: 1"))
        #expect(log.contains("ERROR: Server connection failed"))
    }
}
