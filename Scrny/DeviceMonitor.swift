import SwiftUI
import Combine

class DeviceMonitor: ObservableObject {
    @Published var adbPath: String? = nil
    @Published var scrcpyPath: String? = nil
    @Published var devices: [Device] = []
    @Published var isChecking: Bool = false
    @Published var errorMessage: String? = nil
    
    var emulators: [Device] {
        devices.filter { $0.isEmulator }
    }
    
    var physicalDevices: [Device] {
        devices.filter { !$0.isEmulator }
    }
    
    struct Device: Identifiable {
        let id: String
        let serial: String
        let status: String
        let model: String?
        
        var isEmulator: Bool {
            let lowerSerial = serial.lowercased()
            return lowerSerial.contains("emulator") ||
                   lowerSerial.contains("127.0.0.1:") ||
                   lowerSerial.contains("localhost:")
        }
        
        var displayName: String {
            if let model = model {
                let cleanedModel = model.replacingOccurrences(of: "_", with: " ")
                return "\(cleanedModel) (\(serial))"
            }
            return serial
        }
    }
    
    private var timer: AnyCancellable?
    
    init() {
        refresh()
        setupTimer()
    }
    
    private func setupTimer() {
        timer = Timer.publish(every: 10.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.refresh()
            }
    }
    
    func refresh() {
        guard !isChecking else { return }
        isChecking = true
        errorMessage = nil
        
        // Run check on background thread to prevent UI freezing
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            let adb = self.findADBPath()
            let scrcpy = self.findScrcpyPath()
            
            DispatchQueue.main.async {
                self.adbPath = adb
                self.scrcpyPath = scrcpy
                if let adbPath = adb {
                    self.fetchDevices(adbPath: adbPath)
                } else {
                    self.devices = []
                    self.isChecking = false
                }
            }
        }
    }
    
    private func findADBPath() -> String? {
        let standardPaths = [
            "/opt/homebrew/bin/adb",
            "/usr/local/bin/adb",
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Android/sdk/platform-tools/adb").path
        ]
        
        for path in standardPaths {
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }
        
        // Check using shell command `which adb`
        if let pathFromWhich = self.runShellCommand("which adb")?.trimmingCharacters(in: .whitespacesAndNewlines),
           !pathFromWhich.isEmpty,
           pathFromWhich.starts(with: "/") {
            return pathFromWhich
        }
        
        return nil
    }
    
    private func findScrcpyPath() -> String? {
        let standardPaths = [
            "/opt/homebrew/bin/scrcpy",
            "/usr/local/bin/scrcpy"
        ]
        
        for path in standardPaths {
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }
        
        // Check using shell command `which scrcpy`
        if let pathFromWhich = self.runShellCommand("which scrcpy")?.trimmingCharacters(in: .whitespacesAndNewlines),
           !pathFromWhich.isEmpty,
           pathFromWhich.starts(with: "/") {
            return pathFromWhich
        }
        
        return nil
    }
    
    private func fetchDevices(adbPath: String) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let output = self.runADBCommand(adbPath: adbPath, arguments: ["devices", "-l"])
            
            DispatchQueue.main.async {
                self.isChecking = false
                if let output = output {
                    self.parseDevices(output)
                } else {
                    self.errorMessage = "Failed to run adb devices"
                }
            }
        }
    }
    
    private func runADBCommand(adbPath: String, arguments: [String]) -> String? {
        let process = Process()
        let pipe = Pipe()
        
        process.standardOutput = pipe
        process.standardError = pipe
        process.executableURL = URL(fileURLWithPath: adbPath)
        process.arguments = arguments
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)
        } catch {
            return nil
        }
    }
    
    private func runShellCommand(_ command: String) -> String? {
        let process = Process()
        let pipe = Pipe()
        
        process.standardOutput = pipe
        process.standardError = pipe
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-l", "-c", command]
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)
        } catch {
            return nil
        }
    }
    
    private func parseDevices(_ output: String) {
        var newDevices: [Device] = []
        let lines = output.components(separatedBy: .newlines)
        
        // Skip the first line ("List of devices attached")
        for line in lines.dropFirst() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }
            
            let parts = trimmed.components(separatedBy: .whitespacesAndTabs).filter { !$0.isEmpty }
            if parts.count >= 1 {
                let serial = parts[0]
                let status = parts.count > 1 ? parts[1] : "unknown"
                
                // Extract model if present
                var model: String? = nil
                for part in parts {
                    if part.hasPrefix("model:") {
                        model = part.replacingOccurrences(of: "model:", with: "")
                        break
                    }
                }
                
                newDevices.append(Device(id: serial, serial: serial, status: status, model: model))
            }
        }
        
        self.devices = newDevices
    }
}

extension CharacterSet {
    static var whitespacesAndTabs: CharacterSet {
        return CharacterSet(charactersIn: " \t")
    }
}
