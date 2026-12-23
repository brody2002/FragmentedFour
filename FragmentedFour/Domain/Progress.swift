import Foundation

struct Record: Codable, Equatable {
    var reset: Date = .distantPast
    var words: [[String]] = []
    var passed = false

    func merging(_ other: Record) -> Record {
        var result = reset >= other.reset ? self : other
        if reset == other.reset {
            if other.words.starts(with: words) {
                result.words = other.words
            } else if !words.starts(with: other.words) {
                // Devices that played independently must converge on the same order.
                result.words = Set(words + other.words).sorted { $0.lexicographicallyPrecedes($1) }
            }
        }
        result.passed = passed || other.passed
        return result
    }
}

struct ProgressBook: Codable, Equatable {
    var erasedAt: Date = .distantPast
    var records: [String: Record] = [:]

    subscript(_ id: BoardID) -> Record {
        get { records[id.key] ?? Record() }
        set { records[id.key] = newValue }
    }

    var completed: Int {
        (1...Puzzle.levelCount).filter { self[.level($0)].passed }.count
    }

    var next: Int {
        (1...Puzzle.levelCount).first { !self[.level($0)].passed } ?? Puzzle.levelCount
    }

    func merging(_ other: ProgressBook) -> ProgressBook {
        guard erasedAt == other.erasedAt else { return erasedAt > other.erasedAt ? self : other }
        var result = self
        result.records.merge(other.records) { $0.merging($1) }
        // Bound the iCloud snapshot regardless of how many years someone plays.
        let days = result.records.keys.compactMap { key -> Int? in
            guard key.hasPrefix("daily-") else { return nil }
            return Int(key.dropFirst(6))
        }.sorted(by: >)
        for day in days.dropFirst(30) { result.records.removeValue(forKey: BoardID.daily(day).key) }
        return result
    }
}
