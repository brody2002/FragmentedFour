import XCTest

@testable import FragmentedFour

final class LegacyResetTests: XCTestCase {
    func testResetSkipsUnrelatedFilesAndRunsOnce() throws {
        let name = UUID().uuidString
        let directory = FileManager.default.temporaryDirectory.appending(path: name)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: directory)
            defaults.removePersistentDomain(forName: name)
        }
        let file = directory.appending(path: "default.store")
        let other = directory.appending(path: "unrelated.store")
        try Data([1]).write(to: file)
        try Data([2]).write(to: other)
        defaults.set("1.1.2", forKey: "lastLoadedVersion")
        defaults.set(true, forKey: "v2.sound")
        LegacyReset.run(defaults: defaults, directory: directory)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        XCTAssertNil(defaults.object(forKey: "lastLoadedVersion"))
        XCTAssertTrue(defaults.bool(forKey: "v2.sound"))
        XCTAssertEqual(try Data(contentsOf: other), Data([2]))
        try Data([3]).write(to: file)
        LegacyReset.run(defaults: defaults, directory: directory)
        XCTAssertEqual(try Data(contentsOf: file), Data([3]))
    }
}
