import XCTest

@testable import FragmentedFour

@MainActor
private final class SoundLog: PlayingSounds {
    var played: [Cue] = []
    var scheduled: [WordRhythm] = []
    var cancelled: [UUID] = []
    func play(_ cue: Cue) { played.append(cue) }

    func schedule(_ rhythm: WordRhythm, id: UUID) -> ContinuousClock.Instant {
        scheduled.append(rhythm)
        return .now
    }

    func cancel(_ id: UUID) { cancelled.append(id) }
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
            let move = try XCTUnwrap(game.submission)
            var deadlines: [ContinuousClock.Instant] = []
            await game.playSubmission(sound: sound) { deadline in
                let origin = try XCTUnwrap(game.submission?.start)
                let joined = !deadlines.isEmpty
                let offset = joined ? move.rhythm.end : move.rhythm.finish.time
                XCTAssertEqual(deadline, origin + .seconds(offset))
                XCTAssertEqual(game.submission?.joined, joined)
                XCTAssertEqual(game.displayedRound.words, joined ? [pieces] : [])
                deadlines.append(deadline)
            }
            XCTAssertEqual(deadlines.count, 2)
            XCTAssertEqual(sound.scheduled.count, 1)
            let rhythm = try XCTUnwrap(sound.scheduled.first)
            XCTAssertEqual(rhythm.fragments.map(\.cue) + [rhythm.finish.cue], cues)
            XCTAssertEqual(sound.cancelled, [move.id])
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
        XCTAssertEqual(sound.scheduled.count, 1)
        XCTAssertEqual(sound.cancelled.count, 1)
        XCTAssertEqual(game.displayedRound.score, 2)
        XCTAssertNil(game.milestone)
    }

    func testFragmentsTravelBeforeContactAndLandOnTheirScheduledNotes() {
        let rhythm = WordRhythm(count: 4, target: true)
        let notes = rhythm.fragments
        for (index, note) in notes.enumerated() {
            let previous = index == 0 ? 0 : notes[index - 1].time
            XCTAssertEqual(rhythm.approach(index, at: previous), 0, accuracy: 0.001)
            let halfway = rhythm.approach(index, at: note.time - 0.06)
            XCTAssertGreaterThan(halfway, 0)
            XCTAssertLessThan(halfway, 1)
            XCTAssertEqual(rhythm.approach(index, at: note.time), 1)
            XCTAssertEqual(rhythm.approach(index, at: rhythm.finish.time), 1)
        }
        let short = notes[2].time - notes[1].time
        XCTAssertGreaterThan(notes[1].time - notes[0].time, short)
        XCTAssertGreaterThan(notes[3].time - notes[2].time, short)
        XCTAssertGreaterThan(rhythm.finish.time, notes[3].time)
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
