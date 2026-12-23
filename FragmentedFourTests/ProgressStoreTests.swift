import XCTest

@testable import FragmentedFour

private final class MemoryCloud: CloudSnapshotStore {
    var data = [String: Data]()
    func data(forKey key: String) -> Data? { data[key] }
    func put(_ value: Data, forKey key: String) { data[key] = value }
    func startSync() {}
}

final class ProgressStoreTests: XCTestCase {
    @MainActor
    func testReinstallRestoresOnlyTheMatchingAppleProfile() throws {
        let suite = UUID().uuidString
        let local = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { local.removePersistentDomain(forName: suite) }
        let cloud = MemoryCloud()
        let first = ProgressStore(defaults: local, cloud: cloud)
        var book = ProgressBook()
        book[.level(1)] = Record(words: [["ad"]], passed: true)
        first.write(book)
        XCTAssertTrue(cloud.data.isEmpty)
        first.connect("player-a")
        XCTAssertEqual(cloud.data.count, 1)
        local.removePersistentDomain(forName: suite)
        let fresh = ProgressStore(defaults: local, cloud: cloud)
        XCTAssertEqual(fresh.read(), ProgressBook())
        fresh.connect("player-b")
        XCTAssertEqual(fresh.read(), ProgressBook())
        fresh.disconnect()
        fresh.connect("player-a")
        XCTAssertEqual(fresh.read(), book)
        fresh.write(ProgressBook(erasedAt: .now))
        XCTAssertEqual(fresh.read().completed, 0)
    }
}
