import SwiftUI
import Combine

class DeviceMonitor: ObservableObject {
    @Published var adbPath: String? = nil
    @Published var scrcpyPath: String? = nil
    @Published var devices: [Device] = []
    @Published var isChecking: Bool = false
    @Published var errorMessage: String? = nil
    
    @Published var selectedDeviceID: String? = nil
    @Published var activeSessions: Set<String> = []
    var deviceOptions: [String: DeviceOptions] = [:]
    private var runningProcesses: [String: Process] = [:]
    
    var emulators: [Device] {
        devices.filter { $0.isEmulator }
    }
    
    var physicalDevices: [Device] {
        devices.filter { !$0.isEmulator }
    }
    
    private var timer: AnyCancellable?
    private var isCurrentlyFetching = false
    
    init() {
        refresh()
        setupTimer()
    }
    
    private func setupTimer() {
        timer = Timer.publish(every: 5.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.refresh()
            }
    }
    
    func refresh(isManual: Bool = false) {
        guard !isCurrentlyFetching else { return }
        isCurrentlyFetching = true
        
        if isManual {
            isChecking = true
        }
        
        // Run check on background thread to prevent UI freezing
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            let adb = self.findADBPath()
            let scrcpy = self.findScrcpyPath()
            
            DispatchQueue.main.async {
                if self.adbPath != adb {
                    self.adbPath = adb
                }
                if self.scrcpyPath != scrcpy {
                    self.scrcpyPath = scrcpy
                }
                
                if let adbPath = adb {
                    self.fetchDevices(adbPath: adbPath, isManual: isManual)
                } else {
                    if !self.devices.isEmpty {
                        self.devices = []
                    }
                    self.isChecking = false
                    self.isCurrentlyFetching = false
                }
            }
        }
    }
    
    func options(for deviceID: String) -> DeviceOptions {
        if let existing = deviceOptions[deviceID] {
            return existing
        }
        let newOptions = DeviceOptions(deviceId: deviceID)
        deviceOptions[deviceID] = newOptions
        return newOptions
    }
    
    func launchScrcpy(for device: Device) {
        guard let scrcpyPath = scrcpyPath else { return }
        guard device.isAvailable else { return }
        guard runningProcesses[device.id] == nil else { return }
        
        let process = Process()
        process.executableURL = URL(fileURLWithPath: scrcpyPath)
        
        var args = ["-s", device.serial]
        let opts = options(for: device.id)
        
        if opts.alwaysOnTop { args.append("--always-on-top") }
        if opts.fullscreen { args.append("--fullscreen") }
        if opts.noControl { args.append("--no-control") }
        if opts.stayAwake { args.append("--stay-awake") }
        if opts.noAudio { args.append("--no-audio") }
        if opts.turnScreenOff { args.append("--turn-screen-off") }
        if opts.newDisplay {
            switch opts.newDisplayResolutionType {
            case "default":
                args.append("--new-display")
            case "custom":
                let w = opts.newDisplayCustomWidth.trimmingCharacters(in: .whitespacesAndNewlines)
                let h = opts.newDisplayCustomHeight.trimmingCharacters(in: .whitespacesAndNewlines)
                if !w.isEmpty && !h.isEmpty {
                    args.append("--new-display=\(w)x\(h)")
                } else {
                    args.append("--new-display")
                }
            default:
                args.append("--new-display=\(opts.newDisplayResolutionType)")
            }
        }
        
        process.arguments = args
        
        // Configure environment variables so scrcpy can locate the adb executable
        var env = ProcessInfo.processInfo.environment
        var pathEnv = env["PATH"] ?? ""
        let additionalPaths = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin"]
        if let adbPath = adbPath {
            let adbDir = URL(fileURLWithPath: adbPath).deletingLastPathComponent().path
            pathEnv = "\(adbDir):\(pathEnv)"
            env["ADB"] = adbPath
        }
        for path in additionalPaths {
            if !pathEnv.contains(path) {
                pathEnv = "\(path):\(pathEnv)"
            }
        }
        env["PATH"] = pathEnv
        process.environment = env
        
        // Update activeSessions and runningProcesses when termination completes
        process.terminationHandler = { [weak self] _ in
            DispatchQueue.main.async {
                self?.runningProcesses.removeValue(forKey: device.id)
                self?.activeSessions.remove(device.id)
            }
        }
        
        do {
            try process.run()
            runningProcesses[device.id] = process
            activeSessions.insert(device.id)
        } catch {
            print("Failed to launch scrcpy: \(error)")
        }
    }
    
    func stopScrcpy(for device: Device) {
        if let process = runningProcesses[device.id] {
            process.terminate()
        }
    }
    
    func stopAllSessions() {
        for process in runningProcesses.values {
            process.terminate()
        }
    }
    
    func toggleSession(for device: Device) {
        if activeSessions.contains(device.id) {
            stopScrcpy(for: device)
        } else {
            launchScrcpy(for: device)
        }
    }
    
    func launchSelectedDevice() {
        guard let selectedID = selectedDeviceID,
              let device = devices.first(where: { $0.id == selectedID }) else {
            // Fallback to first connected device if no active selection yet
            if let firstDevice = devices.first {
                launchScrcpy(for: firstDevice)
            }
            return
        }
        launchScrcpy(for: device)
    }
    
    func stopSelectedDevice() {
        guard let selectedID = selectedDeviceID,
              let device = devices.first(where: { $0.id == selectedID }) else {
            return
        }
        stopScrcpy(for: device)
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
    
    private func fetchDevices(adbPath: String, isManual: Bool) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let output = self.runADBCommand(adbPath: adbPath, arguments: ["devices", "-l"])
            
            DispatchQueue.main.async {
                self.isCurrentlyFetching = false
                if self.isChecking {
                    self.isChecking = false
                }
                
                if let output = output {
                    let parsed = self.parseDevices(output)
                    
                    if self.devices != parsed {
                        self.devices = parsed
                        
                        // Auto-select selection management
                        if let selected = self.selectedDeviceID, !parsed.contains(where: { $0.id == selected }) {
                            self.selectedDeviceID = nil
                        }
                        
                        if self.selectedDeviceID == nil, let firstDevice = parsed.first {
                            self.selectedDeviceID = firstDevice.id
                        }
                    }
                    
                    if self.errorMessage != nil {
                        self.errorMessage = nil
                    }
                } else {
                    let newError = NSLocalizedString("err_failed_to_run_adb", comment: "")
                    if self.errorMessage != newError {
                        self.errorMessage = newError
                    }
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
    
    private func parseDevices(_ output: String) -> [Device] {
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
        
        return newDevices
    }
}

extension CharacterSet {
    static var whitespacesAndTabs: CharacterSet {
        return CharacterSet(charactersIn: " \t")
    }
}
