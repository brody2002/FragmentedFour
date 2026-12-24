import AuthenticationServices
import CryptoKit
import Foundation

@MainActor
protocol CloudSnapshotStore: AnyObject {
    func data(forKey key: String) -> Data?
    func put(_ data: Data, forKey key: String)
    func startSync()
}

extension NSUbiquitousKeyValueStore: CloudSnapshotStore {
    func put(_ data: Data, forKey key: String) { set(data, forKey: key) }
    func startSync() { synchronize() }
}

@MainActor
protocol ProgressStoring: AnyObject {
    var account: String? { get }
    func read() -> ProgressBook
    func write(_ book: ProgressBook)
    func connect(_ user: String)
    func disconnect()
    func verifyAccount() async
}

@MainActor
final class ProgressStore: ProgressStoring {
    private let defaults: UserDefaults
    private let cloud: CloudSnapshotStore
    private let accountKey = "v2.appleUser"
    private let guestKey = "v2.guest"
    var account: String? { defaults.string(forKey: accountKey) }
    private var key: String {
        guard let account else { return guestKey }
        return "v2." + SHA256.hash(data: Data(account.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    init(defaults: UserDefaults = .standard, cloud: CloudSnapshotStore = NSUbiquitousKeyValueStore.default) {
        self.defaults = defaults
        if defaults === UserDefaults.standard { LegacyReset.run(defaults: defaults) }
        self.cloud = cloud
        if account != nil { cloud.startSync() }
    }

    private func decode(_ data: Data?) -> ProgressBook {
        guard let data else { return ProgressBook() }
        return (try? JSONDecoder().decode(ProgressBook.self, from: data)) ?? ProgressBook()
    }

    func read() -> ProgressBook {
        let local = decode(defaults.data(forKey: key))
        guard account != nil else { return local }
        let remote = decode(cloud.data(forKey: key))
        let merged = local.merging(remote)
        if merged != remote || merged != local { write(merged) }
        return merged
    }

    func write(_ book: ProgressBook) {
        guard let data = try? JSONEncoder().encode(book) else { return }
        defaults.set(data, forKey: key)
        if account != nil { cloud.put(data, forKey: key) }
    }

    func connect(_ user: String) {
        let guest = decode(defaults.data(forKey: guestKey))
        defaults.set(user, forKey: accountKey)
        cloud.startSync()
        var book = read()
        // Guest play belongs to the new session. An empty guest must never reset a saved profile.
        if !guest.records.isEmpty {
            var imported = guest
            imported.erasedAt = book.erasedAt
            book = book.merging(imported)
            write(book)
        }
        defaults.removeObject(forKey: guestKey)
    }

    func disconnect() {
        defaults.removeObject(forKey: accountKey)
    }

    func verifyAccount() async {
        guard let user = account else { return }
        do {
            let state = try await ASAuthorizationAppleIDProvider().credentialState(forUserID: user)
            guard user == account else { return }
            if state != .authorized { disconnect() }
        } catch {
            // A transient check failure must not sign an offline player out.
        }
    }
}
