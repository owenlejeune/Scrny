import Foundation
import Testing
@testable import Scrny

@Suite("DeviceOptions and ProfileStore Persistence")
@MainActor
struct PersistenceTests {
    private func makeIsolatedDefaults() -> (UserDefaults, String) {
        let suiteName = "com.dnfapps.ScrnyTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return (defaults, suiteName)
    }
    
    @Test("DeviceOptions persists JSON via flushPendingSave and reloads cleanly")
    func deviceOptionsPersistence() {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        
        let options = DeviceOptions(deviceId: "PIXEL-TEST-1", defaults: defaults)
        options.config.newDisplay = true
        options.config.newDisplayResolutionType = .qhd
        options.config.audioMode = .duplicate
        options.config.extraArgs = "--stay-awake"
        options.flushPendingSave()
        
        let reloaded = DeviceOptions(deviceId: "PIXEL-TEST-1", defaults: defaults)
        #expect(reloaded.config.newDisplay)
        #expect(reloaded.config.newDisplayResolutionType == .qhd)
        #expect(reloaded.config.audioMode == .duplicate)
        #expect(reloaded.config.extraArgs == "--stay-awake")
        
        reloaded.resetToDefaults()
        reloaded.flushPendingSave()
        
        let afterReset = DeviceOptions(deviceId: "PIXEL-TEST-1", defaults: defaults)
        #expect(!afterReset.hasCustomOptions)
    }
    
    @Test("DeviceOptions migrates legacy per-key UserDefaults into JSON storage")
    func deviceOptionsLegacyMigration() {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        
        let prefix = "device_options_LEGACY-DEV_"
        defaults.set(true, forKey: prefix + "noAudio")
        defaults.set(true, forKey: prefix + "newDisplay")
        defaults.set("1920x1080", forKey: prefix + "newDisplayResolutionType")
        defaults.set("320", forKey: prefix + "newDisplayDpiType")
        defaults.set("hide", forKey: prefix + "displayIMEPolicy")
        defaults.set("60", forKey: prefix + "maxFps")
        
        let migrated = DeviceOptions(deviceId: "LEGACY-DEV", defaults: defaults)
        #expect(migrated.config.audioMode == .device)
        #expect(migrated.config.newDisplay)
        #expect(migrated.config.newDisplayResolutionType == .fhdLandscape)
        #expect(migrated.config.newDisplayDpiType == .dpi320)
        #expect(migrated.config.displayIMEPolicy == .hide)
        #expect(migrated.config.maxFps == .fps60)
        #expect(defaults.data(forKey: "device_config_v2_LEGACY-DEV") != nil)
    }
    
    @Test("ProfileStore supports create, save overwrite, duplicate, reorder, hotkey uniqueness, and delete")
    func profileStoreCRUD() {
        let (defaults, suiteName) = makeIsolatedDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        
        let store = ProfileStore(defaults: defaults)
        #expect(store.profiles.isEmpty)
        
        var gaming = LaunchConfiguration()
        gaming.maxFps = .fps120
        gaming.hidGamepad = true
        let p1 = store.create(name: "Gaming", iconName: "gamecontroller.fill", configuration: gaming)
        
        var work = LaunchConfiguration()
        work.newDisplay = true
        let p2 = store.create(name: "Work", configuration: work)
        #expect(store.profiles.count == 2)
        
        let hotkey = ProfileHotkey(keyCode: 18, modifiers: 0x100100)
        var p1Updated = p1
        p1Updated.hotkey = hotkey
        store.update(p1Updated)
        
        var p2Updated = p2
        p2Updated.hotkey = hotkey
        store.update(p2Updated)
        #expect(store.profiles[0].hotkey == nil)
        #expect(store.profiles[1].hotkey == hotkey)
        
        store.move(p2.id, offset: -1)
        #expect(store.profiles[0].id == p2.id)
        #expect(store.profiles[1].id == p1.id)
        
        let copy = store.duplicate(p2.id)
        #expect(copy != nil)
        #expect(copy?.hotkey == nil)
        #expect(store.profiles.count == 3)
        
        var updatedGaming = gaming
        updatedGaming.maxFps = .fps60
        store.save(name: "gaming", configuration: updatedGaming)
        #expect(store.profiles.count == 3)
        #expect(store.profiles.first(where: { $0.id == p1.id })?.configuration.maxFps == .fps60)
        
        let reloaded = ProfileStore(defaults: defaults)
        #expect(reloaded.profiles.count == 3)
        #expect(reloaded.profiles[0].id == p2.id)
        
        store.delete(p1.id)
        #expect(store.profiles.count == 2)
        #expect(!store.profiles.contains(where: { $0.id == p1.id }))
    }
}
