import Foundation

struct Round {
    enum Outcome: Equatable {
        case invalid, duplicate
        case scored(points: Int, target: Bool)
    }

    let puzzle: Puzzle
    private let dictionary: Set<String>
    private(set) var words: [[String]] = []
    private(set) var order: [String]
    private(set) var selection: [String] = []
    private(set) var hint: [String] = []

    init(puzzle: Puzzle, dictionary: Set<String>, saved: [[String]] = []) {
        self.puzzle = puzzle
        self.dictionary = dictionary
        order = puzzle.tiles
        for word in saved where puzzle.accepts(word, dictionary: dictionary) && !words.contains(word) {
            words.append(word)
        }
    }

    var solved: [[String]] {
        puzzle.targets.filter { target in
            words.contains { $0.count == 4 && $0.joined() == target.joined() }
        }
    }

    static func points(for fragments: [String]) -> Int {
        guard (1...4).contains(fragments.count) else { return 0 }
        return 1 << (fragments.count - 1)
    }

    var score: Int {
        words.reduce(0) { $0 + Self.points(for: $1) } + (solved.count == 5 ? 40 : 0)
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
    mutating func shuffle() { order.shuffle() }

    mutating func group() {
        let grouped = solved.flatMap { $0 }
        order = grouped + order.filter { !grouped.contains($0) }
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
        let before = score
        let count = solved.count
        words.append(selection)
        let target = solved.count > count
        if target { hint = [] }
        return .scored(points: score - before, target: target)
    }
}
