import Foundation

/// Seconds from the same start instant for audio scheduling and on-screen contact.
struct WordRhythm {
    struct Note {
        let cue: Cue
        let time: TimeInterval
    }

    let fragments: [Note]
    let finish: Note

    init(count: Int, target: Bool) {
        // The first piece gets a short pickup. Alternate longer and shorter steps into the downbeat.
        let pattern: [(Cue, TimeInterval)] = [
            (.first, 0.100), (.second, 0.310), (.third, 0.465), (.fourth, 0.655)
        ]
        fragments = pattern.prefix(count).map { Note(cue: $0.0, time: $0.1) }
        let landing = fragments.last?.time ?? 0
        finish = Note(cue: target ? .complete : .confirm, time: landing + (count.isMultiple(of: 2) ? 0.17 : 0.21))
    }

    var end: TimeInterval { finish.time + 0.43 }

    // Travel into the beat. The pieces are touching when the note starts.
    func approach(_ index: Int, at elapsed: TimeInterval) -> Double {
        let travel = index == 0 ? 0.10 : 0.135
        let progress = min(1, max(0, 1 + (elapsed - fragments[index].time) / travel))
        return progress * progress * (3 - 2 * progress)
    }
}
