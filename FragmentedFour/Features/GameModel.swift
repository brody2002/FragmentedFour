import SwiftUI

@MainActor
@Observable
final class GameModel {
    struct Submission: Identifiable {
        let id = UUID()
        let before: Round
        let points: Int
        let target: Bool
        var beat = 0
        var joined = false
    }

    var round: Round
    private(set) var submission: Submission?
    var notice = ""
    var milestone: String?
    private let dictionary: Set<String>

    // Save the move immediately. Reveal the score, word list and pinned row together on the final note.
    var displayedRound: Round {
        if let submission, !submission.joined { return submission.before }
        return round
    }

    init(puzzle: Puzzle, dictionary: Set<String>, saved: Record) {
        self.dictionary = dictionary
        round = Round(puzzle: puzzle, dictionary: dictionary, saved: saved.words)
    }

    func restore(_ record: Record) {
        guard record.words != round.words else { return }
        submission = nil
        notice = ""
        milestone = nil
        round = Round(puzzle: round.puzzle, dictionary: dictionary, saved: record.words)
    }

    func hint() {
        round.showHint()
        notice =
            round.hint.isEmpty
            ? "All five solved" : "Try " + round.hint.map { $0.uppercased() }.joined(separator: " then ")
        AccessibilityNotification.Announcement(notice).post()
    }

    func submit(sound: PlayingSounds?, save: (Round) -> Void) {
        guard submission == nil, !round.selection.isEmpty else { return }
        let before = round
        switch round.submit() {
        case .invalid:
            notice = "Try another word"
        case .duplicate:
            notice = "Already found"
        case .scored(let points, let target):
            notice = ""
            submission = Submission(before: before, points: points, target: target)
            save(round)
            return
        }
        sound?.play(.miss)
        AccessibilityNotification.Announcement(notice).post()
    }

    func playSubmission(
        sound: PlayingSounds?,
        pause: (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    ) async {
        guard let move = submission else { return }
        defer {
            if submission?.id == move.id { submission = nil }
        }
        do {
            for (index, cue) in Cue.fragments.prefix(move.before.selection.count).enumerated() {
                guard submission?.id == move.id, !Task.isCancelled else { return }
                submission?.beat = index + 1
                sound?.play(cue)
                try await pause(.milliseconds(165))
            }
            guard submission?.id == move.id, !Task.isCancelled else { return }
            submission?.joined = true
            sound?.play(move.target ? .complete : .confirm)
            let word = move.before.selection.joined()
            AccessibilityNotification.Announcement("\(word), plus \(move.points) points").post()
            // Let the tiles settle before accepting input or presenting the level alert.
            try await pause(.milliseconds(420))
        } catch {
            return
        }
        guard submission?.id == move.id, !Task.isCancelled else { return }
        if move.target && round.solved.count == 5 {
            milestone = "Full set! +40 bonus"
        } else if move.before.score < Puzzle.passScore && round.score >= Puzzle.passScore {
            milestone = "Puzzle cleared"
        } else if move.before.score < 100 && round.score >= 100 {
            milestone = "Supernova!"
        }
    }

    func restart() {
        submission = nil
        round = Round(puzzle: round.puzzle, dictionary: dictionary)
        notice = ""
        milestone = nil
    }
}
