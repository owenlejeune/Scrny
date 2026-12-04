import Foundation

nonisolated struct CommandResult: Sendable {
    let exitCode: Int32
    let stdout: Data
    let stderr: Data
    
    var stdoutString: String {
        String(data: stdout, encoding: .utf8) ?? ""
    }
    
    var stderrString: String {
        String(data: stderr, encoding: .utf8) ?? ""
    }
    
    var combinedOutput: String {
        if stderr.isEmpty { return stdoutString }
        if stdout.isEmpty { return stderrString }
        return stdoutString + "\n" + stderrString
    }
}

nonisolated final class SessionLogBuffer: @unchecked Sendable {
    private let lock = NSLock()
    private var data = Data()
    private let maxBytes: Int
    
    init(maxBytes: Int = 16_384) {
        self.maxBytes = maxBytes
    }
    
    func append(_ chunk: Data) {
        guard !chunk.isEmpty else { return }
        lock.lock()
        data.append(chunk)
        if data.count > maxBytes {
            data.removeFirst(data.count - maxBytes)
        }
        lock.unlock()
    }
    
    func text() -> String {
        lock.lock()
        let snapshot = data
        lock.unlock()
        return String(data: snapshot, encoding: .utf8) ?? ""
    }
}

private nonisolated final class DataAccumulator: @unchecked Sendable {
    private let lock = NSLock()
    private var data = Data()
    
    func append(_ chunk: Data) {
        guard !chunk.isEmpty else { return }
        lock.lock()
        data.append(chunk)
        lock.unlock()
    }
    
    func snapshot() -> Data {
        lock.lock()
        let copy = data
        lock.unlock()
        return copy
    }
}

enum ProcessRunner {
    nonisolated static func run(
        executablePath: String,
        arguments: [String],
        environment: [String: String]? = nil
    ) async -> CommandResult {
        await withCheckedContinuation { continuation in
            let process = Process()
            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()
            let stdoutBuffer = DataAccumulator()
            let stderrBuffer = DataAccumulator()
            
            process.executableURL = URL(fileURLWithPath: executablePath)
            process.arguments = arguments
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe
            if let environment {
                process.environment = environment
            }
            
            let outHandle = stdoutPipe.fileHandleForReading
            let errHandle = stderrPipe.fileHandleForReading
            
            outHandle.readabilityHandler = { handle in
                let chunk = handle.availableData
                if chunk.isEmpty {
                    handle.readabilityHandler = nil
                } else {
                    stdoutBuffer.append(chunk)
                }
            }
            
            errHandle.readabilityHandler = { handle in
                let chunk = handle.availableData
                if chunk.isEmpty {
                    handle.readabilityHandler = nil
                } else {
                    stderrBuffer.append(chunk)
                }
            }
            
            process.terminationHandler = { terminated in
                outHandle.readabilityHandler = nil
                errHandle.readabilityHandler = nil
                stdoutBuffer.append(outHandle.readDataToEndOfFile())
                stderrBuffer.append(errHandle.readDataToEndOfFile())
                try? outHandle.close()
                try? errHandle.close()
                
                continuation.resume(returning: CommandResult(
                    exitCode: terminated.terminationStatus,
                    stdout: stdoutBuffer.snapshot(),
                    stderr: stderrBuffer.snapshot()
                ))
            }
            
            do {
                try process.run()
            } catch {
                outHandle.readabilityHandler = nil
                errHandle.readabilityHandler = nil
                try? outHandle.close()
                try? errHandle.close()
                continuation.resume(returning: CommandResult(exitCode: -1, stdout: Data(), stderr: Data()))
            }
        }
    }
    
    nonisolated static func findExecutable(
        named binaryName: String,
        customPath: String,
        standardPaths: [String]
    ) async -> String? {
        let trimmedCustom = (customPath.trimmingCharacters(in: .whitespacesAndNewlines) as NSString).expandingTildeInPath
        if !trimmedCustom.isEmpty, FileManager.default.isExecutableFile(atPath: trimmedCustom) {
            return trimmedCustom
        }
        
        for path in standardPaths {
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }
        
        let result = await run(executablePath: "/bin/zsh", arguments: ["-l", "-c", "which \(binaryName)"])
        let pathFromWhich = result.stdoutString.trimmingCharacters(in: .whitespacesAndNewlines)
        if result.exitCode == 0, !pathFromWhich.isEmpty, pathFromWhich.starts(with: "/") {
            return pathFromWhich
        }
        return nil
    }
}
