import Foundation

enum LegacyReset {
    // v1 used a single SwiftData default store for Level and Pack, with no other entities.
    // Opening that store would involve a migration before the app could show the home screen.
    static func run(defaults: UserDefaults, directory: URL = .applicationSupportDirectory) {
        guard !defaults.bool(forKey: "v2.cleanedLegacy") else { return }
        let files = FileManager.default
        for name in ["default.store", "default.store-shm", "default.store-wal", "default.store-journal"] {
            let file = directory.appending(path: name)
            guard files.fileExists(atPath: file.path) else { continue }
            do { try files.removeItem(at: file) } catch { return }
        }
        for key in ["firstLoad", "update1.1.0", "lastLoadedVersion", "backgroundAudioOn", "soundEffectAudioOn"] {
            defaults.removeObject(forKey: key)
        }
        defaults.set(true, forKey: "v2.cleanedLegacy")
    }
}
