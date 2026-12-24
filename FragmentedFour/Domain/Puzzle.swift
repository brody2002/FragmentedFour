import Foundation

enum BoardID: Hashable, Sendable {
    case level(Int)
    case daily(Int)

    static func today(_ date: Date = .now) -> BoardID {
        .daily(Int(floor(date.timeIntervalSince1970 / 86_400)))
    }

    var key: String {
        switch self {
        case .level(let number): "level-\(number)"
        case .daily(let day): "daily-\(day)"
        }
    }

    var title: String {
        switch self {
        case .level(let number): "Level \(number)"
        case .daily: "Daily puzzle"
        }
    }
}

struct Puzzle: Equatable, Sendable {
    static let levelCount = 25
    static let passScore = 15
    let id: BoardID
    let targets: [[String]]
    let tiles: [String]

    init?(id: BoardID, fragments: [String], dictionary: Set<String>) {
        guard fragments.count == 20, Set(fragments).count == 20,
            fragments.allSatisfy({ !$0.isEmpty && $0.count <= 4 })
        else { return nil }
        let groups = stride(from: 0, to: 20, by: 4).map { Array(fragments[$0..<$0 + 4]) }
        let words = Set(groups.map { $0.joined() })
        guard words.count == 5, words.isSubset(of: dictionary) else { return nil }
        self.id = id
        targets = groups
        var random = BoardRandom(seed: id)
        tiles = random.mix(fragments)
    }

    func accepts(_ word: [String], dictionary: Set<String>) -> Bool {
        (1...4).contains(word.count) && Set(word).count == word.count && word.allSatisfy(tiles.contains)
            && dictionary.contains(word.joined())
    }
}

// A fixed PRNG and Fisher-Yates keep the daily independent of Swift's hash and shuffle implementations.
struct BoardRandom {
    private var state: UInt64

    init(seed: BoardID) {
        switch seed {
        case .level(let number): state = UInt64(truncatingIfNeeded: number)
        case .daily(let day): state = UInt64(truncatingIfNeeded: day) ^ 0x4FA1_48DA_7154_033B
        }
    }

    mutating func index(_ count: Int) -> Int {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return Int((value ^ (value >> 31)) % UInt64(count))
    }

    mutating func mix<T>(_ input: [T]) -> [T] {
        var result = input
        for position in result.indices.reversed() where position > 0 {
            result.swapAt(position, index(position + 1))
        }
        return result
    }
}

enum Rank: String, CaseIterable {
    case spark = "Spark"
    case tempo = "Tempo"
    case flow = "Flow"
    case blaze = "Blaze"
    case electric = "Electric"
    case stellar = "Stellar"
    case supernova = "Supernova"

    var threshold: Int {
        switch self {
        case .spark: 0
        case .tempo: 5
        case .flow: 15
        case .blaze: 30
        case .electric: 50
        case .stellar: 80
        case .supernova: 100
        }
    }

    static func at(_ points: Int) -> Rank {
        allCases.last { $0.threshold <= points } ?? .spark
    }
}
