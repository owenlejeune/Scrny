import Foundation

struct Device: Identifiable, Equatable {
    let id: String
    let serial: String
    let status: String
    let model: String?
    
    var isAvailable: Bool {
        status == "device"
    }
    
    var statusLabel: String? {
        switch status {
        case "device":
            return nil
        case "unauthorized":
            return NSLocalizedString("status_unauthorized", comment: "")
        case "offline":
            return NSLocalizedString("status_offline", comment: "")
        case "unknown":
            return NSLocalizedString("status_unknown", comment: "")
        default:
            return status.capitalized
        }
    }
    
    var isEmulator: Bool {
        let lowerSerial = serial.lowercased()
        return lowerSerial.contains("emulator") ||
               lowerSerial.contains("127.0.0.1:") ||
               lowerSerial.contains("localhost:")
    }
    
    var isWireless: Bool {
        guard !isEmulator else { return false }
        return serial.contains("._adb-tls-connect._tcp") || serial.contains(":")
    }
    
    var isUSB: Bool {
        !isEmulator && !isWireless
    }
    
    var shortName: String {
        if let model = model {
            return model.replacingOccurrences(of: "_", with: " ")
        }
        return serial
    }
    
    var displayName: String {
        if model != nil {
            return "\(shortName) (\(serial))"
        }
        return serial
    }
}
