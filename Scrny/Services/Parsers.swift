import Foundation

enum ADBParser {
    nonisolated static func parseDevices(_ output: String) -> [Device] {
        var devices: [Device] = []
        let lines = output.components(separatedBy: .newlines)
        
        for line in lines.dropFirst() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }
            
            let parts = trimmed.components(separatedBy: .whitespacesAndTabs).filter { !$0.isEmpty }
            guard let serial = parts.first else { continue }
            let status = parts.count > 1 ? parts[1] : "unknown"
            
            var model: String? = nil
            for part in parts where part.hasPrefix("model:") {
                model = String(part.dropFirst("model:".count))
                break
            }
            
            devices.append(Device(id: serial, serial: serial, status: status, model: model))
        }
        return devices
    }
    
    nonisolated static func parsePackages(userOutput: String, systemOutput: String) -> [InstalledApp] {
        var appsByPackage: [String: InstalledApp] = [:]
        
        func ingest(_ output: String, isSystem: Bool) {
            for line in output.components(separatedBy: .newlines) {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                guard trimmed.hasPrefix("package:") else { continue }
                let pkg = String(trimmed.dropFirst("package:".count)).trimmingCharacters(in: .whitespacesAndNewlines)
                guard !pkg.isEmpty else { continue }
                appsByPackage[pkg] = InstalledApp(name: pkg, packageName: pkg, isSystem: isSystem)
            }
        }
        
        ingest(systemOutput, isSystem: true)
        ingest(userOutput, isSystem: false)
        
        return appsByPackage.values.sorted { lhs, rhs in
            if lhs.isSystem != rhs.isSystem { return !lhs.isSystem }
            return lhs.packageName.localizedCaseInsensitiveCompare(rhs.packageName) == .orderedAscending
        }
    }
    
    nonisolated static func parseLANIPv4(routeOutput: String?, wlanOutput: String?) -> String? {
        if let routeOutput {
            for line in routeOutput.components(separatedBy: .newlines) {
                let tokens = line.components(separatedBy: .whitespacesAndTabs).filter { !$0.isEmpty }
                if let srcIndex = tokens.firstIndex(of: "src"), srcIndex + 1 < tokens.count {
                    let ip = tokens[srcIndex + 1]
                    if isUsableLANIPv4(ip) { return ip }
                }
            }
        }
        
        if let wlanOutput {
            for line in wlanOutput.components(separatedBy: .newlines) {
                let tokens = line.components(separatedBy: .whitespacesAndTabs).filter { !$0.isEmpty }
                if let inetIndex = tokens.firstIndex(of: "inet"), inetIndex + 1 < tokens.count {
                    let ip = tokens[inetIndex + 1].components(separatedBy: "/").first ?? ""
                    if isUsableLANIPv4(ip) { return ip }
                }
            }
        }
        
        return nil
    }
    
    nonisolated static func isUsableLANIPv4(_ candidate: String) -> Bool {
        let octets = candidate.split(separator: ".")
        guard octets.count == 4, octets.allSatisfy({ UInt8($0) != nil }) else { return false }
        return !candidate.hasPrefix("127.") && !candidate.hasPrefix("169.254.")
    }
    
    nonisolated static func parseVersion(_ output: String) -> String? {
        for line in output.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.lowercased().hasPrefix("version ") {
                return String(trimmed.dropFirst("version ".count))
            }
        }
        return output.components(separatedBy: .newlines).first?.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    nonisolated static func isConnectSuccess(_ output: String) -> Bool {
        let lower = output.lowercased()
        return lower.contains("connected to") && !lower.contains("cannot connect") && !lower.contains("failed to connect")
    }
    
    nonisolated static func normalizeWirelessAddress(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains(" ") else { return "" }
        return trimmed.contains(":") ? trimmed : "\(trimmed):5555"
    }
}

enum ScrcpyParser {
    nonisolated static func parseApps(_ output: String) -> [InstalledApp] {
        var appsByPackage: [String: InstalledApp] = [:]
        for line in output.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            let isSystem: Bool
            if trimmed.hasPrefix("* ") {
                isSystem = true
            } else if trimmed.hasPrefix("- ") {
                isSystem = false
            } else {
                continue
            }
            
            let remainder = String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespacesAndNewlines)
            guard let lastSpaceRange = remainder.rangeOfCharacter(from: .whitespacesAndTabs, options: .backwards) else {
                continue
            }
            
            let packageName = String(remainder[lastSpaceRange.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            let rawName = String(remainder[..<lastSpaceRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !packageName.isEmpty, packageName.contains(".") else { continue }
            
            let displayName = rawName.isEmpty ? packageName : rawName
            appsByPackage[packageName] = InstalledApp(name: displayName, packageName: packageName, isSystem: isSystem)
        }
        
        return appsByPackage.values.sorted { lhs, rhs in
            if lhs.isSystem != rhs.isSystem { return !lhs.isSystem }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }
    
    nonisolated static func parseDisplays(_ output: String) -> [DeviceDisplay] {
        var displays: [DeviceDisplay] = []
        let prefix = "--display-id="
        
        for line in output.components(separatedBy: .newlines) {
            guard let range = line.range(of: prefix) else { continue }
            let remainder = String(line[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            let parts = remainder.components(separatedBy: .whitespacesAndTabs).filter { !$0.isEmpty }
            guard let id = parts.first, !id.isEmpty else { continue }
            let details = parts.dropFirst().joined(separator: " ")
            if !displays.contains(where: { $0.id == id }) {
                displays.append(DeviceDisplay(id: id, details: details))
            }
        }
        return displays
    }
    
    nonisolated static let minimumRecommendedVersion = "3.1"
    
    nonisolated static func parseVersion(_ output: String) -> String? {
        guard let firstLine = output.components(separatedBy: .newlines).first?.trimmingCharacters(in: .whitespacesAndNewlines) else {
            return nil
        }
        let tokens = firstLine.components(separatedBy: .whitespacesAndTabs).filter { !$0.isEmpty }
        if tokens.count >= 2, tokens[0].lowercased() == "scrcpy" {
            return tokens[1]
        }
        return firstLine
    }
    
    nonisolated static func isVersion(_ version: String, atLeast minimum: String) -> Bool {
        let lhs = parseVersionComponents(version)
        let rhs = parseVersionComponents(minimum)
        guard !lhs.isEmpty, !rhs.isEmpty else { return true }
        let count = max(lhs.count, rhs.count)
        for index in 0..<count {
            let a = index < lhs.count ? lhs[index] : 0
            let b = index < rhs.count ? rhs[index] : 0
            if a != b { return a > b }
        }
        return true
    }
    
    private nonisolated static func parseVersionComponents(_ version: String) -> [Int] {
        let trimmed = version.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = trimmed.hasPrefix("v") || trimmed.hasPrefix("V") ? String(trimmed.dropFirst()) : trimmed
        var parts: [Int] = []
        for segment in normalized.split(separator: ".") {
            let digits = segment.prefix(while: { $0.isNumber })
            guard let number = Int(digits) else { break }
            parts.append(number)
        }
        return parts
    }
    
    nonisolated static func extractErrorSummary(from output: String, exitCode: Int32) -> String {
        let lines = output
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        
        if let errorLine = lines.last(where: { $0.contains("ERROR:") }) {
            if let range = errorLine.range(of: "ERROR:") {
                let message = String(errorLine[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                if !message.isEmpty { return message }
            }
            return errorLine
        }
        
        if let lastLine = lines.last {
            return lastLine
        }
        
        if exitCode == 2 {
            return NSLocalizedString("err_session_disconnected_detail", comment: "")
        }
        return String(format: NSLocalizedString("err_session_exit_code", comment: ""), exitCode)
    }
    
    nonisolated static func buildDiagnosticLog(command: String, exitCode: Int32, output: String) -> String {
        var sections = [
            "Command: \(command)",
            "Exit code: \(exitCode)"
        ]
        if !output.isEmpty {
            sections.append("\n\(output)")
        }
        return sections.joined(separator: "\n")
    }
}

extension CharacterSet {
    nonisolated static var whitespacesAndTabs: CharacterSet {
        CharacterSet(charactersIn: " \t")
    }
}
