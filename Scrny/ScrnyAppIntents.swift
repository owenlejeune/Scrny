import Foundation
import AppIntents

struct ProfileAppEntity: AppEntity, Sendable {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "intent_entity_profile")
    static let defaultQuery = ProfileEntityQuery()
    
    let id: UUID
    let name: String
    let summary: String
    let iconName: String
    
    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            subtitle: "\(summary)",
            image: .init(systemName: iconName)
        )
    }
}

struct ProfileEntityQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [ProfileAppEntity] {
        await MainActor.run {
            let profiles = DeviceMonitor.shared?.profiles ?? []
            return profiles
                .filter { identifiers.contains($0.id) }
                .map { ProfileAppEntity(id: $0.id, name: $0.name, summary: $0.configuration.summary, iconName: $0.iconName) }
        }
    }
    
    func suggestedEntities() async throws -> [ProfileAppEntity] {
        await MainActor.run {
            let profiles = DeviceMonitor.shared?.profiles ?? []
            return profiles.map {
                ProfileAppEntity(id: $0.id, name: $0.name, summary: $0.configuration.summary, iconName: $0.iconName)
            }
        }
    }
}

struct DeviceAppEntity: AppEntity, Sendable {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "intent_entity_device")
    static let defaultQuery = DeviceEntityQuery()
    
    let id: String
    let name: String
    let serial: String
    let isEmulator: Bool
    
    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            subtitle: "\(serial)",
            image: .init(systemName: isEmulator ? "display" : "smartphone")
        )
    }
}

struct DeviceEntityQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [DeviceAppEntity] {
        await MainActor.run {
            guard let monitor = DeviceMonitor.shared else { return [] }
            return monitor.availableDevices
                .filter { identifiers.contains($0.id) }
                .map { DeviceAppEntity(id: $0.id, name: monitor.displayName(for: $0), serial: $0.serial, isEmulator: $0.isEmulator) }
        }
    }
    
    func suggestedEntities() async throws -> [DeviceAppEntity] {
        await MainActor.run {
            guard let monitor = DeviceMonitor.shared else { return [] }
            return monitor.availableDevices.map {
                DeviceAppEntity(id: $0.id, name: monitor.displayName(for: $0), serial: $0.serial, isEmulator: $0.isEmulator)
            }
        }
    }
}

enum ScrnyIntentError: Swift.Error, CustomLocalizedStringResourceConvertible {
    case noAvailableDevice
    case profileNotFound
    case scrcpyMissing
    case adbMissing
    
    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .noAvailableDevice:
            return "intent_err_no_device"
        case .profileNotFound:
            return "intent_err_profile_not_found"
        case .scrcpyMissing:
            return "err_scrcpy_not_found"
        case .adbMissing:
            return "err_adb_not_found"
        }
    }
}

struct LaunchProfileIntent: AppIntent {
    static let title: LocalizedStringResource = "intent_launch_profile_title"
    static let description = IntentDescription("intent_launch_profile_desc")
    static let openAppWhenRun = false
    
    @Parameter(title: "intent_param_profile")
    var profile: ProfileAppEntity
    
    @Parameter(title: "intent_param_device")
    var device: DeviceAppEntity?
    
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let message: String = try await MainActor.run {
            guard let monitor = DeviceMonitor.shared else { throw ScrnyIntentError.noAvailableDevice }
            guard monitor.scrcpyPath != nil else { throw ScrnyIntentError.scrcpyMissing }
            guard let matchedProfile = monitor.profiles.first(where: { $0.id == profile.id }) else {
                throw ScrnyIntentError.profileNotFound
            }
            guard let targetDevice = resolveDevice(monitor: monitor, requested: device) else {
                throw ScrnyIntentError.noAvailableDevice
            }
            monitor.launchProfile(matchedProfile, for: targetDevice)
            return String(
                format: NSLocalizedString("intent_dialog_launched_profile", comment: ""),
                matchedProfile.name,
                monitor.displayName(for: targetDevice)
            )
        }
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

struct MirrorDeviceIntent: AppIntent {
    static let title: LocalizedStringResource = "intent_mirror_device_title"
    static let description = IntentDescription("intent_mirror_device_desc")
    static let openAppWhenRun = false
    
    @Parameter(title: "intent_param_device")
    var device: DeviceAppEntity?
    
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let message: String = try await MainActor.run {
            guard let monitor = DeviceMonitor.shared else { throw ScrnyIntentError.noAvailableDevice }
            guard monitor.scrcpyPath != nil else { throw ScrnyIntentError.scrcpyMissing }
            guard let targetDevice = resolveDevice(monitor: monitor, requested: device) else {
                throw ScrnyIntentError.noAvailableDevice
            }
            monitor.launchScrcpy(for: targetDevice)
            return String(
                format: NSLocalizedString("intent_dialog_mirroring", comment: ""),
                monitor.displayName(for: targetDevice)
            )
        }
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

struct StopAllSessionsIntent: AppIntent {
    static let title: LocalizedStringResource = "intent_stop_all_title"
    static let description = IntentDescription("intent_stop_all_desc")
    static let openAppWhenRun = false
    
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let count: Int = await MainActor.run {
            guard let monitor = DeviceMonitor.shared else { return 0 }
            let active = monitor.activeSessions.count
            monitor.stopAllSessions()
            return active
        }
        let message = count == 0
            ? NSLocalizedString("intent_dialog_no_sessions", comment: "")
            : String(format: NSLocalizedString("intent_dialog_stopped_sessions", comment: ""), count)
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

struct CaptureScreenshotIntent: AppIntent {
    static let title: LocalizedStringResource = "intent_screenshot_title"
    static let description = IntentDescription("intent_screenshot_desc")
    static let openAppWhenRun = false
    
    @Parameter(title: "intent_param_device")
    var device: DeviceAppEntity?
    
    @Parameter(title: "intent_param_save_to_disk", default: false)
    var saveToDisk: Bool
    
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let message: String = try await MainActor.run {
            guard let monitor = DeviceMonitor.shared else { throw ScrnyIntentError.noAvailableDevice }
            guard monitor.adbPath != nil else { throw ScrnyIntentError.adbMissing }
            guard let targetDevice = resolveDevice(monitor: monitor, requested: device) else {
                throw ScrnyIntentError.noAvailableDevice
            }
            monitor.captureScreenshot(for: targetDevice, saveToDisk: saveToDisk)
            return String(
                format: NSLocalizedString("intent_dialog_screenshot", comment: ""),
                monitor.displayName(for: targetDevice)
            )
        }
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

struct ScrnyAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LaunchProfileIntent(),
            phrases: [
                "Launch a profile in \(.applicationName)",
                "Start a profile in \(.applicationName)"
            ],
            shortTitle: "intent_launch_profile_short",
            systemImageName: "bookmark.fill"
        )
        AppShortcut(
            intent: MirrorDeviceIntent(),
            phrases: [
                "Mirror device in \(.applicationName)",
                "Mirror Android in \(.applicationName)"
            ],
            shortTitle: "intent_mirror_device_short",
            systemImageName: "smartphone"
        )
        AppShortcut(
            intent: StopAllSessionsIntent(),
            phrases: [
                "Stop all sessions in \(.applicationName)",
                "Stop mirroring in \(.applicationName)"
            ],
            shortTitle: "intent_stop_all_short",
            systemImageName: "stop.circle.fill"
        )
        AppShortcut(
            intent: CaptureScreenshotIntent(),
            phrases: [
                "Capture screenshot in \(.applicationName)",
                "Take Android screenshot in \(.applicationName)"
            ],
            shortTitle: "intent_screenshot_short",
            systemImageName: "camera.viewfinder"
        )
    }
}

@MainActor
private func resolveDevice(monitor: DeviceMonitor, requested: DeviceAppEntity?) -> Device? {
    if let requested, let match = monitor.availableDevices.first(where: { $0.id == requested.id }) {
        return match
    }
    if let selectedID = monitor.selectedDeviceID,
       let selected = monitor.availableDevices.first(where: { $0.id == selectedID }) {
        return selected
    }
    return monitor.availableDevices.first
}
