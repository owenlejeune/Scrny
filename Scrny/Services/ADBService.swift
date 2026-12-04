import Foundation

enum WirelessSwitchResult: Sendable {
    case connected(address: String)
    case noIP
    case failed(String)
}

final class ADBDeviceTracker {
    private var process: Process?
    private var readHandle: FileHandle?
    private var trackedPath: String?
    
    deinit {
        stop()
    }
    
    func start(adbPath: String, onEvent: @escaping @Sendable () -> Void) {
        guard trackedPath != adbPath || process?.isRunning != true else { return }
        stop()
        
        let proc = Process()
        let pipe = Pipe()
        proc.executableURL = URL(fileURLWithPath: adbPath)
        proc.arguments = ["track-devices"]
        proc.standardOutput = pipe
        proc.standardError = FileHandle.nullDevice
        
        let handle = pipe.fileHandleForReading
        handle.readabilityHandler = { fileHandle in
            let chunk = fileHandle.availableData
            if chunk.isEmpty {
                fileHandle.readabilityHandler = nil
            } else {
                onEvent()
            }
        }
        
        proc.terminationHandler = { _ in
            handle.readabilityHandler = nil
            try? handle.close()
        }
        
        do {
            try proc.run()
            process = proc
            readHandle = handle
            trackedPath = adbPath
        } catch {
            handle.readabilityHandler = nil
            try? handle.close()
        }
    }
    
    func stop() {
        readHandle?.readabilityHandler = nil
        try? readHandle?.close()
        readHandle = nil
        if let proc = process, proc.isRunning {
            proc.terminate()
        }
        process = nil
        trackedPath = nil
    }
}

struct ADBService: Sendable {
    nonisolated func findExecutable(customPath: String) async -> String? {
        let standardPaths = [
            "/opt/homebrew/bin/adb",
            "/usr/local/bin/adb",
            FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Android/sdk/platform-tools/adb").path
        ]
        return await ProcessRunner.findExecutable(named: "adb", customPath: customPath, standardPaths: standardPaths)
    }
    
    nonisolated func detectVersion(adbPath: String) async -> String? {
        let result = await ProcessRunner.run(executablePath: adbPath, arguments: ["version"])
        guard result.exitCode == 0 else { return nil }
        return ADBParser.parseVersion(result.stdoutString)
    }
    
    nonisolated func fetchDevices(adbPath: String) async -> [Device]? {
        let result = await ProcessRunner.run(executablePath: adbPath, arguments: ["devices", "-l"])
        guard result.exitCode == 0 else { return nil }
        return ADBParser.parseDevices(result.stdoutString)
    }
    
    nonisolated func fetchPackages(adbPath: String, serial: String) async -> [InstalledApp] {
        async let userResult = ProcessRunner.run(executablePath: adbPath, arguments: ["-s", serial, "shell", "pm", "list", "packages", "-3"])
        async let systemResult = ProcessRunner.run(executablePath: adbPath, arguments: ["-s", serial, "shell", "pm", "list", "packages", "-s"])
        let (user, system) = await (userResult, systemResult)
        return ADBParser.parsePackages(userOutput: user.stdoutString, systemOutput: system.stdoutString)
    }
    
    nonisolated func captureScreenshotPNG(adbPath: String, serial: String) async -> Data? {
        let result = await ProcessRunner.run(executablePath: adbPath, arguments: ["-s", serial, "exec-out", "screencap", "-p"])
        let pngHeader = Data([0x89, 0x50, 0x4E, 0x47])
        guard result.exitCode == 0, result.stdout.starts(with: pngHeader) else { return nil }
        return result.stdout
    }
    
    nonisolated func installAPK(adbPath: String, serial: String, path: String) async -> (succeeded: Bool, output: String) {
        let result = await ProcessRunner.run(executablePath: adbPath, arguments: ["-s", serial, "install", "-r", path])
        let output = result.combinedOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        let ok = result.exitCode == 0 && output.lowercased().contains("success")
        return (ok, output)
    }
    
    nonisolated func pushFile(adbPath: String, serial: String, path: String) async -> (succeeded: Bool, output: String) {
        let result = await ProcessRunner.run(executablePath: adbPath, arguments: ["-s", serial, "push", path, "/sdcard/Download/"])
        let output = result.combinedOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        return (result.exitCode == 0, output)
    }
    
    nonisolated func togglePower(adbPath: String, serial: String) async {
        _ = await ProcessRunner.run(executablePath: adbPath, arguments: ["-s", serial, "shell", "input", "keyevent", "KEYCODE_POWER"])
    }
    
    nonisolated func openDeveloperSettings(adbPath: String, serial: String) async {
        _ = await ProcessRunner.run(
            executablePath: adbPath,
            arguments: ["-s", serial, "shell", "am", "start", "-a", "android.settings.APPLICATION_DEVELOPMENT_SETTINGS"]
        )
    }
    
    nonisolated func reboot(adbPath: String, serial: String) async {
        _ = await ProcessRunner.run(executablePath: adbPath, arguments: ["-s", serial, "reboot"])
    }
    
    nonisolated func switchToWireless(adbPath: String, serial: String) async -> WirelessSwitchResult {
        let routeResult = await ProcessRunner.run(executablePath: adbPath, arguments: ["-s", serial, "shell", "ip", "route"])
        var ip = ADBParser.parseLANIPv4(routeOutput: routeResult.stdoutString, wlanOutput: nil)
        if ip == nil {
            let wlanResult = await ProcessRunner.run(executablePath: adbPath, arguments: ["-s", serial, "shell", "ip", "-f", "inet", "addr", "show", "wlan0"])
            ip = ADBParser.parseLANIPv4(routeOutput: nil, wlanOutput: wlanResult.stdoutString)
        }
        guard let ip else { return .noIP }
        
        _ = await ProcessRunner.run(executablePath: adbPath, arguments: ["-s", serial, "tcpip", "5555"])
        try? await Task.sleep(for: .seconds(1))
        
        let address = "\(ip):5555"
        var connectResult = await ProcessRunner.run(executablePath: adbPath, arguments: ["connect", address])
        if !ADBParser.isConnectSuccess(connectResult.combinedOutput) {
            try? await Task.sleep(for: .seconds(1))
            connectResult = await ProcessRunner.run(executablePath: adbPath, arguments: ["connect", address])
        }
        
        let output = connectResult.combinedOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        return ADBParser.isConnectSuccess(output) ? .connected(address: address) : .failed(output)
    }
    
    nonisolated func connectWireless(adbPath: String, address: String) async -> (succeeded: Bool, output: String) {
        let result = await ProcessRunner.run(executablePath: adbPath, arguments: ["connect", address])
        let output = result.combinedOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        return (ADBParser.isConnectSuccess(output), output)
    }
    
    nonisolated func pairWireless(adbPath: String, address: String, code: String) async -> (succeeded: Bool, output: String) {
        let result = await ProcessRunner.run(executablePath: adbPath, arguments: ["pair", address, code])
        let output = result.combinedOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        return (output.lowercased().contains("successfully paired"), output)
    }
    
    nonisolated func disconnectWireless(adbPath: String, serial: String) async {
        _ = await ProcessRunner.run(executablePath: adbPath, arguments: ["disconnect", serial])
    }
}
