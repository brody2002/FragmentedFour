import XCTest

@testable import FragmentedFour

@MainActor
private final class SoundLog: PlayingSounds {
    var played: [Cue] = []
    func play(_ cue: Cue) { played.append(cue) }
}

final class GameFeedbackTests: XCTestCase {
    @MainActor
    func testEveryValidWordGetsOneBeatPerFragmentAndOneFinish() async throws {
        let library = try PuzzleLibrary.load()
        let cases: [([String], [Cue])] = [
            (["ad"], [.first, .confirm]),
            (["sk", "ate"], [.first, .second, .confirm]),
            (["sk", "ate", "rs"], [.first, .second, .third, .confirm]),
            (["bo", "ne", "le", "ss"], [.first, .second, .third, .fourth, .confirm]),
            (["sk", "ate", "bo", "ard"], [.first, .second, .third, .fourth, .complete])
        ]
        for (pieces, cues) in cases {
            let game = GameModel(puzzle: library.levels[0], dictionary: library.dictionary, saved: Record())
            let sound = SoundLog()
            pieces.forEach { game.round.toggle($0) }
            var saves = 0
            game.submit(sound: sound) { round in
                saves += 1
                XCTAssertEqual(round.words, [pieces])
            }
            game.submit(sound: sound) { _ in saves += 1 }
            XCTAssertEqual(saves, 1)
            XCTAssertTrue(game.displayedRound.words.isEmpty)
            await game.playSubmission(sound: sound) { _ in
                let joined = sound.played.count == cues.count
                XCTAssertEqual(game.submission?.beat, min(sound.played.count, pieces.count))
                XCTAssertEqual(game.submission?.joined, joined)
                XCTAssertEqual(game.displayedRound.words, joined ? [pieces] : [])
            }
            XCTAssertEqual(sound.played, cues)
            XCTAssertNil(game.submission)
            XCTAssertEqual(game.displayedRound.score, Round.points(for: pieces))
            XCTAssertEqual(game.round.solved.count, cues.last == .complete ? 1 : 0)
        }
    }

    @MainActor
    func testMissDuplicateAndMutedSubmission() async throws {
        let library = try PuzzleLibrary.load()
        let game = GameModel(puzzle: library.levels[0], dictionary: library.dictionary, saved: Record())
        let sound = SoundLog()
        game.round.toggle("zz")
        game.submit(sound: sound) { _ in XCTFail("Invalid word saved") }
        XCTAssertNil(game.submission)
        game.round.toggle("ad")
        game.submit(sound: nil) { _ in }
        await game.playSubmission(sound: nil) { _ in }
        game.round.toggle("ad")
        game.submit(sound: sound) { _ in XCTFail("Duplicate saved") }
        XCTAssertNil(game.submission)
        XCTAssertEqual(sound.played, [.miss, .miss])
        XCTAssertEqual(game.round.words, [["ad"]])
    }

    @MainActor
    func testInterruptedPlaybackKeepsTheSavedWordAndStopsTheNotes() async throws {
        let library = try PuzzleLibrary.load()
        let game = GameModel(puzzle: library.levels[0], dictionary: library.dictionary, saved: Record())
        let sound = SoundLog()
        ["sk", "ate"].forEach { game.round.toggle($0) }
        game.submit(sound: sound) { _ in }
        await game.playSubmission(sound: sound) { _ in throw CancellationError() }
        XCTAssertNil(game.submission)
        XCTAssertEqual(sound.played, [.first])
        XCTAssertEqual(game.displayedRound.score, 2)
        XCTAssertNil(game.milestone)
    }

    func testPinsInDiscoveryOrderAfterShuffleAndRestore() throws {
        let library = try PuzzleLibrary.load()
        let board = library.levels[0]
        let skateboard = ["sk", "ate", "bo", "ard"]
        let crossroad = ["cr", "oss", "ro", "ad"]
        var round = Round(puzzle: board, dictionary: library.dictionary)
        for word in [skateboard, ["sk", "ate"], crossroad] {
            word.forEach { round.toggle($0) }
            _ = round.submit()
        }
        XCTAssertEqual(round.order(pinningSolved: false), board.tiles)
        round.toggle("sk")
        for _ in 0..<5 {
            round.shuffle()
            XCTAssertEqual(Array(round.order().suffix(8)), skateboard + crossroad)
            XCTAssertEqual(round.selection, ["sk"])
            XCTAssertEqual(round.order().count, 20)
            XCTAssertEqual(Set(round.order()), Set(board.tiles))
        }
        let restored = Round(puzzle: board, dictionary: library.dictionary, saved: round.words)
        XCTAssertEqual(Array(restored.order().suffix(8)), skateboard + crossroad)
    }

    func testBonusStaysWithTheFifthTargetAfterAnotherWordAndRestore() throws {
        let library = try PuzzleLibrary.load()
        let board = library.levels[0]
        let words = [["sk", "ate"]] + board.targets + [["ad"]]
        let restored = Round(puzzle: board, dictionary: library.dictionary, saved: words)
        XCTAssertEqual(restored.words.indices.map { restored.points(at: $0) }, [2, 8, 8, 8, 8, 48, 1])
        XCTAssertEqual(restored.score, 83)
    }

    func testCuesAreBundled() throws {
        for cue in Cue.allCases {
            XCTAssertNotNil(Bundle.main.url(forResource: cue.rawValue, withExtension: "wav"))
        }
    }
}
