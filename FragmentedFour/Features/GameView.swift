import SwiftUI

@Observable
@MainActor
final class GameModel {
    var round: Round
    var notice = ""
    var milestone: String?
    var grouping = false
    private let dictionary: Set<String>

    init(puzzle: Puzzle, dictionary: Set<String>, saved: Record) {
        self.dictionary = dictionary
        round = Round(puzzle: puzzle, dictionary: dictionary, saved: saved.words)
    }

    func restore(_ record: Record) {
        guard record.words != round.words else { return }
        round = Round(puzzle: round.puzzle, dictionary: dictionary, saved: record.words)
        if grouping { round.group() }
    }

    func hint() {
        round.showHint()
        announce(
            round.hint.isEmpty
                ? "All five solved" : "Try " + round.hint.map { $0.uppercased() }.joined(separator: " then "))
    }

    func submit() -> Cue {
        let word = round.selection.joined().uppercased()
        let before = round.score
        switch round.submit() {
        case .invalid:
            announce("Try another word")
            return .miss
        case .duplicate:
            announce("Already found")
            return .miss
        case .scored(let points, let target):
            if grouping { round.group() }
            announce("\(word)  +\(points)")
            if target && round.solved.count == 5 {
                milestone = "Full set! +40 bonus"
            } else if before < Puzzle.passScore && round.score >= Puzzle.passScore {
                milestone = "Puzzle cleared"
            } else if before < 100 && round.score >= 100 {
                milestone = "Supernova!"
            }
            return (target || milestone != nil) ? .complete : .confirm
        }
    }

    private func announce(_ message: String) {
        notice = message
        AccessibilityNotification.Announcement(message).post()
    }

    func restart() {
        round = Round(puzzle: round.puzzle, dictionary: dictionary)
        notice = ""
        grouping = false
    }
}

struct GameView: View {
    let model: AppModel
    @State
    private var game: GameModel
    @State
    private var showWords = false
    @State
    private var restarting = false
    @AppStorage("v2.sound")
    private var audio = true
    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion
    @Environment(\.dynamicTypeSize)
    private var typeSize
    @ScaledMetric(relativeTo: .title3)
    private var tileHeight: CGFloat = 58

    init(puzzle: Puzzle, dictionary: Set<String>, model: AppModel) {
        self.model = model
        _game = State(initialValue: GameModel(puzzle: puzzle, dictionary: dictionary, saved: model.book[puzzle.id]))
    }

    private var id: BoardID { game.round.puzzle.id }
    private var round: Round { game.round }
    private var next: Int? {
        guard case .level(let number) = id, number < Puzzle.levelCount, model.book[id].passed else { return nil }
        return number + 1
    }

    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.height < 700 && typeSize <= .large
            ScrollView {
                VStack(spacing: compact ? 6 : 16) {
                    scoreHeader
                    Spacer(minLength: 0)
                    composition
                    grid(compact: compact)
                    actions
                    if let next {
                        Button("Next level  →") { advance(next) }
                            .frame(minHeight: 44)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 20).padding(.vertical, 12)
                .frame(maxWidth: 540, minHeight: geo.size.height)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Color.paper)
        .navigationTitle(id.title).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    NavigationLink(value: Route.guide) { Label("How to play", systemImage: "questionmark.circle") }
                    Button {
                        restarting = true
                    } label: {
                        Label("Restart puzzle", systemImage: "arrow.counterclockwise")
                    }
                    Toggle("Group solved tiles", isOn: $game.grouping)
                } label: {
                    Label("Puzzle options", systemImage: "ellipsis")
                }
            }
        }
        .onChange(of: game.grouping) {
            if game.grouping { game.round.group() } else { game.round.shuffle() }
        }
        .onChange(of: model.book[id]) { game.restore(model.book[id]) }
        .sheet(isPresented: $showWords) { FoundWords(round: round).presentationDetents([.medium, .large]) }
        .confirmationDialog(
            "Clear this puzzle’s words and score? Unlocked levels stay open.", isPresented: $restarting,
            titleVisibility: .visible
        ) {
            Button("Restart", role: .destructive) {
                game.restart()
                model.save(round, restarting: true)
            }
        }
        .alert(
            game.milestone ?? "",
            isPresented: Binding(get: { game.milestone != nil }, set: { if !$0 { game.milestone = nil } })
        ) {
            Button("Keep playing") {}
            if let next { Button("Play level \(next)") { advance(next) } }
            Button("Home") { model.path = [] }
        } message: {
            Text(
                "\(round.score) points · \(Rank.at(round.score).rawValue)\n\(round.solved.count) of 5 four-tile targets"
            )
        }
    }

    private var scoreHeader: some View {
        let rank = Rank.at(round.score)
        return VStack(spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(rank.rawValue).foregroundStyle(rank.color).font(.headline)
                    Text("\(round.score) pts").font(.largeTitle.weight(.medium)).monospacedDigit()
                        .accessibilityIdentifier("score")
                }
                Spacer()
                Button {
                    showWords = true
                } label: {
                    VStack(alignment: .trailing, spacing: 6) {
                        Label("\(round.words.count) words", systemImage: "list.bullet")
                            .font(.headline)
                        Text("\(round.solved.count)/5 targets").font(.subheadline).foregroundStyle(Color.muted)
                    }
                    .frame(minHeight: 50)
                }
                .accessibilityIdentifier("found")
            }
            HStack(spacing: 5) {
                ForEach(Rank.allCases, id: \.self) { item in
                    Capsule().fill(item.threshold <= round.score ? rank.color : Color.panel).frame(height: 5)
                }
            }.accessibilityHidden(true)
            if round.score < Puzzle.passScore {
                Text("\(Puzzle.passScore - round.score) points to clear")
                    .font(.subheadline).foregroundStyle(Color.muted)
            }
        }
    }

    private var composition: some View {
        VStack(spacing: 6) {
            if round.selection.isEmpty {
                Text(game.notice.isEmpty ? "Tap tiles to build a word" : game.notice)
                    .font(.headline.weight(.medium))
                    .foregroundStyle(game.notice.isEmpty ? Color.muted : Color.primary)
                    .accessibilityIdentifier("notice")
            } else {
                Text(round.selection.joined().uppercased())
                    .font(.title.weight(.medium)).tracking(1).lineLimit(1).minimumScaleFactor(0.4)
                    .accessibilityIdentifier("draft")
            }
            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { index in
                    Circle().fill(index < round.selection.count ? Color.primary : Color.muted.opacity(0.35))
                        .frame(width: 6, height: 6)
                }
            }.accessibilityHidden(true)
        }
        .multilineTextAlignment(.center).frame(minHeight: 56)
    }

    private func grid(compact: Bool) -> some View {
        let columns = typeSize.isAccessibilitySize ? 2 : 4
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns), spacing: 10) {
            ForEach(round.order, id: \.self) { tile in
                let index = round.selection.firstIndex(of: tile)
                let hint = round.hint.firstIndex(of: tile)
                let solved = round.solved.contains { $0.contains(tile) }
                Button {
                    game.round.toggle(tile)
                    game.notice = ""
                    if audio { model.sound.play(.tap) }
                } label: {
                    TileFace(
                        tile: tile, selection: index, hint: hint, solved: solved, height: compact ? 46 : tileHeight)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tile.uppercased())
                .accessibilityValue(
                    [
                        index.map { "Selected \($0 + 1)" }, hint.map { "Hint \($0 + 1)" },
                        solved ? "Solved target" : nil
                    ].compactMap { $0 }.joined(separator: ", ")
                )
                .accessibilityAddTraits(index != nil ? .isSelected : [])
                .accessibilityIdentifier("tile-\(tile)")
            }
        }
        .animation(reduceMotion ? nil : .snappy, value: round.order)
    }

    private var actions: some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    game.hint()
                } label: {
                    Label("Hint", systemImage: "lightbulb")
                }
                .disabled(round.solved.count == 5).accessibilityIdentifier("hint")
                Spacer()
                Button {
                    game.grouping = false
                    game.round.shuffle()
                } label: {
                    Label("Shuffle", systemImage: "shuffle")
                }
                Spacer()
                Button {
                    game.round.clear()
                } label: {
                    Label("Clear", systemImage: "delete.left")
                }
                .disabled(round.selection.isEmpty)
            }
            .font(.subheadline.weight(.medium))
            .buttonStyle(.borderless)
            .controlSize(.large)
            .labelStyle(ActionLabelStyle(compact: typeSize > .large))
            .frame(minHeight: 44)
            Button {
                let cue = game.submit()
                if cue != .miss { model.save(round) }
                if audio { model.sound.play(cue) }
            } label: {
                Text("Submit")
            }
            .buttonStyle(PrimaryAction())
            .opacity(round.selection.isEmpty ? 0.45 : 1)
            .disabled(round.selection.isEmpty).accessibilityIdentifier("submit")
        }
    }

    private func advance(_ number: Int) {
        model.path = Array(model.path.dropLast()) + [.game(.level(number))]
    }
}

private struct ActionLabelStyle: LabelStyle {
    let compact: Bool

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon
            if !compact { configuration.title }
        }
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityRepresentation { configuration.title }
    }
}

private struct TileFace: View {
    let tile: String
    let selection: Int?
    let hint: Int?
    let solved: Bool
    let height: CGFloat
    @Environment(\.accessibilityReduceMotion)
    private var reduced
    @State
    private var pulse = false

    var body: some View {
        let fill = selection.map { [Color.lime, .lilac, .punch, .lemon][$0] } ?? Color.panel
        let shape = RoundedRectangle(cornerRadius: 17)
        Text(tile.uppercased()).font(.title3.weight(.medium)).tracking(0.5)
            .lineLimit(1).minimumScaleFactor(0.5)
            .padding(.horizontal, 5)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(fill, in: shape)
            .overlay(alignment: .topTrailing) {
                if let selection {
                    Text("\(selection + 1)").font(.caption2.bold()).padding(.trailing, 7).padding(.top, 2)
                } else if solved {
                    Image(systemName: "checkmark").font(.caption2.bold()).padding(6)
                }
            }
            .foregroundStyle(selection == nil ? Color.primary : Color.ink)
            .overlay {
                if let hint {
                    shape.stroke(Color.violet, lineWidth: 3)
                        .shadow(
                            color: .violet.opacity(reduced || pulse ? 1 : 0.5), radius: reduced || pulse ? 9 : 2
                        )
                        .overlay(alignment: .bottom) {
                            Text(hint == 0 ? "•" : "••").font(.caption.bold()).foregroundStyle(
                                selection == nil ? Color.accentInk : Color.ink)
                        }
                        .onAppear { pulse = true }
                        .onDisappear { pulse = false }
                        .animation(reduced ? nil : .easeInOut(duration: 0.85).repeatForever(), value: pulse)
                }
            }
    }
}

private struct FoundWords: View {
    let round: Round
    @Environment(\.dismiss)
    private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Four-tile targets") {
                    ForEach(round.puzzle.targets.indices, id: \.self) { index in
                        let target = round.puzzle.targets[index]
                        if round.solved.contains(target) {
                            Label(target.joined().capitalized, systemImage: "checkmark.circle.fill")
                        } else {
                            Text("Target \(index + 1) · \(target.joined().count) letters").foregroundStyle(
                                .secondary)
                        }
                    }
                }
                Section("All words · \(round.words.count)") {
                    if round.words.isEmpty { Text("Your first word will appear here.") }
                    ForEach(round.words.indices.reversed(), id: \.self) { index in
                        let word = round.words[index]
                        HStack {
                            Text(word.joined(separator: " · ").uppercased())
                            Spacer()
                            Text("+\(Round.points(for: word))").foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden).background(Color.paper)
            .navigationTitle("Words found").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}
