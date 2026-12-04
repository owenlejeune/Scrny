import Foundation
import Observation

@Observable
final class ProfileStore {
    private static let defaultsKey = "scrny_launch_profiles"
    
    var profiles: [LaunchProfile] = []
    
    private let defaults: UserDefaults
    private let hotkeyManager = GlobalHotkeyManager()
    private var onHotkeyTriggered: ((UUID) -> Void)?
    
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }
    
    func configureHotkeyHandler(_ handler: @escaping (UUID) -> Void) {
        onHotkeyTriggered = handler
        syncHotkeys()
    }
    
    func save(name: String, configuration: LaunchConfiguration) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        if let existingIndex = profiles.firstIndex(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            profiles[existingIndex].name = trimmed
            profiles[existingIndex].configuration = configuration
        } else {
            profiles.append(LaunchProfile(name: trimmed, configuration: configuration))
        }
        persist()
    }
    
    @discardableResult
    func create(
        name: String,
        iconName: String = "bookmark.fill",
        configuration: LaunchConfiguration = LaunchConfiguration()
    ) -> LaunchProfile {
        let profile = LaunchProfile(name: name, iconName: iconName, configuration: configuration)
        profiles.append(profile)
        persist()
        return profile
    }
    
    func update(_ profile: LaunchProfile) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        if let assignedHotkey = profile.hotkey {
            for otherIndex in profiles.indices where profiles[otherIndex].id != profile.id {
                if profiles[otherIndex].hotkey == assignedHotkey {
                    profiles[otherIndex].hotkey = nil
                }
            }
        }
        profiles[index] = profile
        persist()
    }
    
    func update(_ profileID: UUID, configuration: LaunchConfiguration) {
        guard let index = profiles.firstIndex(where: { $0.id == profileID }) else { return }
        profiles[index].configuration = configuration
        persist()
    }
    
    @discardableResult
    func duplicate(_ profileID: UUID) -> LaunchProfile? {
        guard let index = profiles.firstIndex(where: { $0.id == profileID }) else { return nil }
        let source = profiles[index]
        let copyName = String(format: NSLocalizedString("profile_copy_name_format", comment: ""), source.name)
        let copy = LaunchProfile(name: copyName, iconName: source.iconName, hotkey: nil, configuration: source.configuration)
        profiles.insert(copy, at: index + 1)
        persist()
        return copy
    }
    
    func move(_ profileID: UUID, offset: Int) {
        guard let index = profiles.firstIndex(where: { $0.id == profileID }) else { return }
        let target = index + offset
        guard target >= 0 && target < profiles.count else { return }
        let item = profiles.remove(at: index)
        profiles.insert(item, at: target)
        persist()
    }
    
    func delete(_ profileID: UUID) {
        profiles.removeAll { $0.id == profileID }
        persist()
    }
    
    private func syncHotkeys() {
        guard let onHotkeyTriggered else { return }
        hotkeyManager.sync(profiles: profiles, onTrigger: onHotkeyTriggered)
    }
    
    private func persist() {
        guard let data = try? JSONEncoder().encode(profiles) else { return }
        defaults.set(data, forKey: Self.defaultsKey)
        syncHotkeys()
    }
    
    private func load() {
        guard let data = defaults.data(forKey: Self.defaultsKey),
              let decoded = try? JSONDecoder().decode([LaunchProfile].self, from: data) else {
            return
        }
        profiles = decoded
    }
}
