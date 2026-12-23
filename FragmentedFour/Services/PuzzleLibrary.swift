import Foundation

struct PuzzleLibrary: Sendable {
    enum ContentError: Error { case missingResource, invalidLevel, invalidPool }
    let dictionary: Set<String>
    let levels: [Puzzle]
    private let candidates: [String]

    static func load(bundle: Bundle = .main) throws -> Self {
        guard let file = bundle.url(forResource: "dictionary", withExtension: "txt"),
            let boards = bundle.url(forResource: "levels", withExtension: "json"),
            let pool = bundle.url(forResource: "daily", withExtension: "txt")
        else {
            throw ContentError.missingResource
        }
        let dictionary = try String(contentsOf: file, encoding: .utf8)
        let allowed = try String(contentsOf: pool, encoding: .utf8)
        return try Self(
            dictionary: Set(dictionary.split(whereSeparator: \.isWhitespace).map(String.init)),
            fragments: JSONDecoder().decode([[String]].self, from: Data(contentsOf: boards)),
            allowed: Set(allowed.split(whereSeparator: \.isWhitespace).map(String.init))
        )
    }

    init(dictionary: Set<String>, fragments: [[String]], allowed: Set<String>) throws {
        self.dictionary = dictionary
        guard fragments.count == Puzzle.levelCount else { throw ContentError.invalidLevel }
        levels = try fragments.enumerated().map { index, tiles in
            guard let board = Puzzle(id: .level(index + 1), fragments: tiles, dictionary: dictionary)
            else { throw ContentError.invalidLevel }
            return board
        }
        candidates = dictionary.intersection(allowed).filter { (8...12).contains($0.count) }.sorted()
        guard candidates.count >= 50 else { throw ContentError.invalidPool }
    }

    // Try different cuts until 20 distinct tiles support the five targets and a 100-point run.
    func daily(_ day: Int) -> Puzzle {
        let id = BoardID.daily(day)
        var random = BoardRandom(seed: id)
        for _ in 0..<32 {
            var tiles = [String]()
            for word in random.mix(candidates) {
                let pieces = split(word, using: &random)
                guard Set(tiles + pieces).count == tiles.count + 4 else { continue }
                tiles += pieces
                if tiles.count == 20 { break }
            }
            if let result = Puzzle(id: id, fragments: tiles, dictionary: dictionary), hasBonusWords(tiles) {
                return result
            }
        }
        // Bounded fallback for a damaged or unusually sparse word list.
        let fallback = levels[random.index(levels.count)]
        return Puzzle(id: id, fragments: fallback.targets.flatMap { $0 }, dictionary: dictionary) ?? fallback
    }

    private func split(_ word: String, using random: inout BoardRandom) -> [String] {
        var lengths = [2, 2, 2, 2]
        for index in random.mix(Array(0..<4)).prefix(word.count - 8) { lengths[index] += 1 }
        var rest = word[...]
        return lengths.map { length in
            defer { rest = rest.dropFirst(length) }
            return String(rest.prefix(length))
        }
    }

    private func hasBonusWords(_ tiles: [String]) -> Bool {
        var words = Set<String>()
        for first in tiles {
            for second in tiles where first != second && dictionary.contains(first + second) {
                words.insert(first + second)
                if words.count == 10 { return true }
            }
        }
        return false
    }
}
