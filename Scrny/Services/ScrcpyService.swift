import Foundation

struct ScrcpyLaunchError: Error {
    let error: Error
    let commandSummary: String
}

struct SessionTerminationInfo: Sendable {
    let sessionID: UUID
    let exitCode: Int32
    let wasUserStopped: Bool
    let rawLog: String
    let commandSummary: String
    let recordingURL: URL?
}

final class ScrcpyService {
    private var runningProcesses: [UUID: Process] = [:]
    private var userStoppedSessionIDs: Set<UUID> = []
    
    nonisolated func findExecutable(customPath: String) async -> String? {
        let standardPaths = [
            "/opt/homebrew/bin/scrcpy",
            "/usr/local/bin/scrcpy"
        ]
        return await ProcessRunner.findExecutable(named: "scrcpy", customPath: customPath, standardPaths: standardPaths)
    }
    
    nonisolated func detectVersion(scrcpyPath: String) async -> String? {
        let result = await ProcessRunner.run(executablePath: scrcpyPath, arguments: ["--version"])
        guard result.exitCode == 0 else { return nil }
        return ScrcpyParser.parseVersion(result.stdoutString)
    }
    
    nonisolated func buildEnvironment(adbPath: String?) -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        var pathEnv = env["PATH"] ?? ""
        let additionalPaths = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin"]
        if let adbPath {
            let adbDir = URL(fileURLWithPath: adbPath).deletingLastPathComponent().path
            pathEnv = "\(adbDir):\(pathEnv)"
            env["ADB"] = adbPath
        }
        for path in additionalPaths where !pathEnv.contains(path) {
            pathEnv = "\(path):\(pathEnv)"
        }
        env["PATH"] = pathEnv
        return env
    }
    
    nonisolated func fetchInstalledApps(scrcpyPath: String?, adbPath: String?, serial: String, adbService: ADBService) async -> [InstalledApp] {
        if let scrcpyPath {
            let env = buildEnvironment(adbPath: adbPath)
            let result = await ProcessRunner.run(
                executablePath: scrcpyPath,
                arguments: ["-s", serial, "--list-apps"],
                environment: env
            )
            let apps = ScrcpyParser.parseApps(result.combinedOutput)
            if !apps.isEmpty { return apps }
        }
        if let adbPath {
            return await adbService.fetchPackages(adbPath: adbPath, serial: serial)
        }
        return []
    }
    
    nonisolated func fetchDisplays(scrcpyPath: String, adbPath: String?, serial: String) async -> [DeviceDisplay] {
        let env = buildEnvironment(adbPath: adbPath)
        let result = await ProcessRunner.run(
            executablePath: scrcpyPath,
            arguments: ["-s", serial, "--list-displays"],
            environment: env
        )
        return ScrcpyParser.parseDisplays(result.combinedOutput)
    }
    
    func launchSession(
        scrcpyPath: String,
        adbPath: String?,
        device: Device,
        deviceName: String,
        config: LaunchConfiguration,
        label: String?,
        existingCount: Int,
        recordingURL: URL?,
        onTerminated: @escaping @MainActor (SessionTerminationInfo) -> Void
    ) -> Result<ScrcpySession, ScrcpyLaunchError> {
        let sessionLabel = label ?? config.defaultSessionLabel
        var args = ["-s", device.serial]
        args.append(contentsOf: config.scrcpyArguments(recordingPath: recordingURL?.path))
        
        let windowTitle = makeWindowTitle(
            deviceName: deviceName,
            explicitLabel: label,
            sessionLabel: sessionLabel,
            config: config,
            existingCount: existingCount
        )
        args.append(contentsOf: ["--window-title", windowTitle])
        
        let process = Process()
        process.executableURL = URL(fileURLWithPath: scrcpyPath)
        process.arguments = args
        process.environment = buildEnvironment(adbPath: adbPath)
        
        let outputPipe = Pipe()
        let logBuffer = SessionLogBuffer()
        process.standardOutput = outputPipe
        process.standardError = outputPipe
        
        let readHandle = outputPipe.fileHandleForReading
        readHandle.readabilityHandler = { handle in
            let chunk = handle.availableData
            if chunk.isEmpty {
                handle.readabilityHandler = nil
            } else {
                logBuffer.append(chunk)
            }
        }
        
        let commandSummary = ([scrcpyPath] + args).joined(separator: " ")
        let session = ScrcpySession(
            deviceID: device.id,
            deviceName: deviceName,
            label: sessionLabel,
            recordingURL: recordingURL
        )
        let sessionID = session.id
        
        process.terminationHandler = { [weak self] terminated in
            readHandle.readabilityHandler = nil
            logBuffer.append(readHandle.readDataToEndOfFile())
            try? readHandle.close()
            
            let exitCode = terminated.terminationStatus
            let rawLog = logBuffer.text().trimmingCharacters(in: .whitespacesAndNewlines)
            
            Task { @MainActor [weak self] in
                let wasUserStopped = self?.consumeStopState(for: sessionID) ?? false
                onTerminated(SessionTerminationInfo(
                    sessionID: sessionID,
                    exitCode: exitCode,
                    wasUserStopped: wasUserStopped,
                    rawLog: rawLog,
                    commandSummary: commandSummary,
                    recordingURL: recordingURL
                ))
            }
        }
        
        do {
            try process.run()
            runningProcesses[sessionID] = process
            return .success(session)
        } catch {
            readHandle.readabilityHandler = nil
            try? readHandle.close()
            return .failure(ScrcpyLaunchError(error: error, commandSummary: commandSummary))
        }
    }
    
    func stopSession(_ sessionID: UUID) {
        if let process = runningProcesses[sessionID] {
            userStoppedSessionIDs.insert(sessionID)
            process.terminate()
        }
    }
    
    func stopSessions(_ sessionIDs: [UUID]) {
        for id in sessionIDs {
            stopSession(id)
        }
    }
    
    func stopAll() {
        for (id, process) in runningProcesses {
            userStoppedSessionIDs.insert(id)
            process.terminate()
        }
    }
    
    private func consumeStopState(for sessionID: UUID) -> Bool {
        runningProcesses.removeValue(forKey: sessionID)
        return userStoppedSessionIDs.remove(sessionID) != nil
    }
    
    private func makeWindowTitle(
        deviceName: String,
        explicitLabel: String?,
        sessionLabel: String,
        config: LaunchConfiguration,
        existingCount: Int
    ) -> String {
        let activeLabel: String?
        if let explicitLabel {
            activeLabel = explicitLabel
        } else if config.isCameraMode || config.newDisplay || config.resolvedStartAppPackage != nil || config.displayId != "default" {
            activeLabel = sessionLabel
        } else {
            activeLabel = nil
        }
        
        if let activeLabel {
            return existingCount > 0
                ? String(format: NSLocalizedString("window_title_labeled_numbered", comment: ""), deviceName, activeLabel, existingCount + 1)
                : String(format: NSLocalizedString("window_title_labeled", comment: ""), deviceName, activeLabel)
        }
        return existingCount > 0
            ? String(format: NSLocalizedString("window_title_numbered", comment: ""), deviceName, existingCount + 1)
            : deviceName
    }
}
