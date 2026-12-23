import Swinject
import XCTest

@testable import FragmentedFour

private final class MemoryProgress: ProgressStoring {
    var account: String?
    var book = ProgressBook()
    func read() -> ProgressBook { book }
    func write(_ book: ProgressBook) { self.book = book }
    func connect(_ user: String) { account = user }
    func disconnect() { account = nil }
    func verifyAccount() async {}
}

private final class TestDaily: DailyProviding {
    var access = Access()
    func entitlement() async -> Access { access }
    func price() async throws -> String { "$3.00" }
    func buy() async throws { access = Access(through: .distantFuture) }
    func restore() async throws {}
    func observe(_ onChange: @escaping @MainActor () async -> Void) async {}
}

@MainActor
private final class Overrides: @preconcurrency Assembly {
    let progress = MemoryProgress()
    let daily = TestDaily()

    func assemble(container: Container) {
        container.register(ProgressStoring.self) { [progress] _ in progress }
        container.register(DailyProviding.self) { [daily] _ in daily }
    }
}

final class AppTests: XCTestCase {
    @MainActor
    func testSaveResumeAndUnlock() async throws {
        let services = Overrides()
        let graph = Dependencies(overrides: [services])
        let app = graph.makeApp()
        await app.start()
        XCTAssertTrue(graph.resolve(ProgressStoring.self) === services.progress)
        XCTAssertTrue(graph.resolve(PlayingSounds.self) === graph.resolve(PlayingSounds.self))
        XCTAssertNil(app.board(.level(2)))
        let board = try XCTUnwrap(app.board(.level(1)))
        let library = try XCTUnwrap(app.library)
        var round = Round(puzzle: board, dictionary: library.dictionary)
        for target in board.targets.prefix(2) {
            target.forEach { round.toggle($0) }
            _ = round.submit()
            app.save(round)
        }
        let resumed = graph.makeApp()
        await resumed.start()
        XCTAssertEqual(resumed.book[.level(1)].words.count, 2)
        XCTAssertNotNil(resumed.board(.level(2)))
        XCTAssertNil(resumed.board(.level(26)))
        resumed.erase()
        XCTAssertEqual(services.progress.book.next, 1)
    }

    @MainActor
    func testDailyGateAndRevocation() async throws {
        let services = Overrides()
        let graph = Dependencies(overrides: [services])
        let app = graph.makeApp()
        await app.start()
        app.openDaily()
        XCTAssertEqual(app.path, [.daily])
        XCTAssertNil(app.board(app.today))
        try await services.daily.buy()
        await app.refreshAccess()
        app.path = []
        app.openDaily()
        XCTAssertEqual(app.path, [.game(app.today)])
        XCTAssertNotNil(app.board(app.today))
        services.daily.access = Access()
        await app.refreshAccess()
        XCTAssertEqual(app.path, [.daily])
    }
}
