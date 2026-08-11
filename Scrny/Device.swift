import Foundation

struct Device: Identifiable, Equatable {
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
