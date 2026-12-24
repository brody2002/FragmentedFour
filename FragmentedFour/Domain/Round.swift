import Foundation

struct Round {
    enum Outcome: Equatable {
        case invalid, duplicate
        case scored(points: Int, target: Bool)
    }

    let puzzle: Puzzle
    private let dictionary: Set<String>
    private var arrangement: [String]
    private var bonusWordIndex: Int?
    private(set) var words: [[String]] = []
    private(set) var solved: [[String]] = []
    private(set) var selection: [String] = []
    private(set) var hint: [String] = []

    init(puzzle: Puzzle, dictionary: Set<String>, saved: [[String]] = []) {
        self.puzzle = puzzle
        self.dictionary = dictionary
        arrangement = puzzle.tiles
        for word in saved where puzzle.accepts(word, dictionary: dictionary) && !words.contains(word) {
            record(word)
        }
    }

    private mutating func record(_ word: [String]) {
        words.append(word)
        guard word.count == 4,
            let target = puzzle.targets.first(where: { $0.joined() == word.joined() }),
            !solved.contains(target)
        else { return }
        // Pin the board's four tiles in discovery order, even if another split spells the same word.
        solved.append(target)
        if solved.count == puzzle.targets.count { bonusWordIndex = words.count - 1 }
        hint = []
    }

    static func points(for fragments: [String]) -> Int {
        guard (1...4).contains(fragments.count) else { return 0 }
        return 1 << (fragments.count - 1)
    }

    func points(at index: Int) -> Int {
        Self.points(for: words[index]) + (index == bonusWordIndex ? 40 : 0)
    }

    var score: Int {
        words.indices.reduce(0) { $0 + points(at: $1) }
    }

    mutating func toggle(_ tile: String) {
        guard puzzle.tiles.contains(tile) else { return }
        if let index = selection.firstIndex(of: tile) {
            selection.remove(at: index)
        } else if selection.count < 4 {
            selection.append(tile)
        }
    }

    mutating func clear() { selection = [] }
    mutating func shuffle() { arrangement.shuffle() }

    func order(pinningSolved: Bool = true) -> [String] {
        guard pinningSolved, !solved.isEmpty else { return arrangement }
        let pinned = solved.flatMap { $0 }
        return arrangement.filter { !pinned.contains($0) } + pinned
    }

    mutating func showHint() {
        let remaining = puzzle.targets.filter { !solved.contains($0) }
        let target = remaining.first { $0.starts(with: selection) } ?? remaining.first
        hint = Array((target ?? []).prefix(2))
    }

    mutating func submit() -> Outcome {
        defer { clear() }
        guard puzzle.accepts(selection, dictionary: dictionary) else { return .invalid }
        guard !words.contains(selection) else { return .duplicate }
        let count = solved.count
        record(selection)
        return .scored(points: points(at: words.count - 1), target: solved.count > count)
    }
}
