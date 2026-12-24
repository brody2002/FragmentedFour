import XCTest

@testable import FragmentedFour

final class PuzzleTests: XCTestCase {
    func testOriginalCampaign() throws {
        let library = try PuzzleLibrary.load()
        XCTAssertEqual(library.levels.count, 25)
        for (index, puzzle) in library.levels.enumerated() {
            XCTAssertEqual(puzzle.id, .level(index + 1))
            try checkBoard(puzzle, library)
        }
    }

    func testYearOfDailyPuzzles() throws {
        let library = try PuzzleLibrary.load()
        var boards = Set<[String]>()
        for day in 20_819...21_184 {
            let puzzle = library.daily(day)
            XCTAssertEqual(puzzle, library.daily(day))
            XCTAssertEqual(puzzle.id, .daily(day))
            XCTAssertTrue(boards.insert(puzzle.tiles).inserted)
            try checkBoard(puzzle, library)
        }
    }

    private func checkBoard(_ puzzle: Puzzle, _ library: PuzzleLibrary) throws {
        XCTAssertEqual(Set(puzzle.tiles).count, 20)
        XCTAssertEqual(puzzle.targets.count, 5)
        var round = Round(puzzle: puzzle, dictionary: library.dictionary)
        for (index, target) in puzzle.targets.enumerated() {
            XCTAssertEqual(target.count, 4)
            XCTAssertTrue(library.dictionary.contains(target.joined()))
            target.forEach { round.toggle($0) }
            XCTAssertEqual(round.submit(), .scored(points: index == 4 ? 48 : 8, target: true))
        }
        XCTAssertEqual(round.score, 80)
        XCTAssertEqual(round.solved.count, 5)
        round.shuffle()
        XCTAssertEqual(round.order(), puzzle.targets.flatMap { $0 })
        round.showHint()
        XCTAssertTrue(round.hint.isEmpty)
        for first in puzzle.tiles {
            for second in puzzle.tiles where second != first && library.dictionary.contains(first + second) {
                round.toggle(first)
                round.toggle(second)
                XCTAssertEqual(round.submit(), .scored(points: 2, target: false))
                if round.score >= 100 { return }
            }
        }
        if case .daily = puzzle.id { XCTFail("Daily did not reach 100 with targets and pairs") }
    }

    func testUTCRollover() {
        XCTAssertEqual(BoardID.today(Date(timeIntervalSince1970: 86_399)), .daily(0))
        XCTAssertEqual(BoardID.today(Date(timeIntervalSince1970: 86_400)), .daily(1))
    }

    func testScoringAndSelection() throws {
        let library = try PuzzleLibrary.load()
        var round = Round(puzzle: library.levels[0], dictionary: library.dictionary)
        XCTAssertEqual((0...5).map { Round.points(for: Array(repeating: "a", count: $0)) }, [0, 1, 2, 4, 8, 0])
        round.toggle("fake")
        round.toggle("zz")
        XCTAssertEqual(round.submit(), .invalid)
        round.showHint()
        XCTAssertEqual(round.hint, ["cr", "oss"])
        for tile in ["cr", "oss", "ro", "ad", "zz"] { round.toggle(tile) }
        round.shuffle()
        XCTAssertEqual(round.selection, ["cr", "oss", "ro", "ad"])
        XCTAssertEqual(round.submit(), .scored(points: 8, target: true))
        round.showHint()
        XCTAssertEqual(round.hint, ["hap", "pi"])
        XCTAssertEqual(Array(round.order().suffix(4)), ["cr", "oss", "ro", "ad"])
        for tile in ["cr", "oss", "ro", "ad"] { round.toggle(tile) }
        XCTAssertEqual(round.submit(), .duplicate)
        for tile in ["cr", "oss"] { round.toggle(tile) }
        XCTAssertEqual(round.submit(), .scored(points: 2, target: false))
        XCTAssertEqual(round.score, 10)
        let saved = round.words + [["zzz"], ["cr", "cr"], ["cr", "oss"]]
        XCTAssertEqual(Round(puzzle: round.puzzle, dictionary: library.dictionary, saved: saved).score, 10)
    }

    func testRankBoundaries() {
        XCTAssertEqual(Rank.allCases.count, 7)
        for rank in Rank.allCases {
            XCTAssertEqual(Rank.at(rank.threshold), rank)
            if rank != .spark { XCTAssertNotEqual(Rank.at(rank.threshold - 1), rank) }
        }
    }

    func testProgressMergeAndErasure() throws {
        var first = ProgressBook()
        first[.level(1)] = Record(words: [["ad"]])
        var second = ProgressBook()
        second[.level(1)] = Record(words: [["cr", "oss"]], passed: true)
        let merged = first.merging(second)
        XCTAssertEqual(merged, second.merging(first))
        XCTAssertEqual(merged.next, 2)
        XCTAssertEqual(merged[.level(1)].words.count, 2)
        first[.level(1)] = Record(reset: .now)
        XCTAssertTrue(merged.merging(first)[.level(1)].words.isEmpty)
        XCTAssertEqual(merged.merging(first).next, 2)
        let erased = ProgressBook(erasedAt: .now)
        XCTAssertEqual(merged.merging(erased), erased)
        for day in 0..<60 { first[.daily(day)] = Record(passed: true) }
        let bounded = first.merging(second)
        XCTAssertEqual(bounded.records.count, 31)
        XCTAssertEqual(try JSONDecoder().decode(ProgressBook.self, from: JSONEncoder().encode(bounded)), bounded)
    }

    func testCachedAccessIsLimitedToUnexpiredOfflinePurchases() {
        let end = Date(timeIntervalSince1970: 200)
        let start = Date(timeIntervalSince1970: 100)
        let cached = Access.resolve(verified: nil, cached: end, offline: true, revoked: false)
        XCTAssertTrue(cached.allows(start))
        XCTAssertFalse(cached.allows(end))
        XCTAssertFalse(Access.resolve(verified: nil, cached: end, offline: false, revoked: false).allows(start))
        XCTAssertFalse(Access.resolve(verified: end, cached: end, offline: true, revoked: true).allows(start))
    }
}
