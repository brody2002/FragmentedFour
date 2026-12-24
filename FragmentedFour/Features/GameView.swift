import SwiftUI

struct GameView: View {
    let model: AppModel
    @State
    private var game: GameModel
    @State
    private var showWords = false
    @State
    private var restarting = false
    @AppStorage("v2.pinSolved")
    private var pinSolved = true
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
    private var round: Round { game.displayedRound }
    private var next: Int? {
        guard case .level(let number) = id, number < Puzzle.levelCount, model.book[id].passed else { return nil }
        if round.score < Puzzle.passScore && game.round.score >= Puzzle.passScore { return nil }
        return number + 1
    }

    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.height < 700 && typeSize <= .large
            ScrollView {
                VStack(spacing: compact ? 6 : 16) {
                    scoreHeader
                    Spacer(minLength: 0)
                    WordComposition(game: game)
                    grid(compact: compact)
                        .allowsHitTesting(game.submission == nil)
                    actions
                        .disabled(game.submission != nil)
                    if let next {
                        Button("Next level  →") { advance(next) }
                            .frame(minHeight: 44)
                            .disabled(game.submission != nil)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 20).padding(.vertical, 12)
                .frame(maxWidth: 540, minHeight: geo.size.height)
                .frame(maxWidth: .infinity)
            }
        }
        .task(id: game.submission?.id) {
            await game.playSubmission(sound: audio ? model.sound : nil)
        }
        .background(Color.paper)
        .navigationTitle(id.title).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Toggle(isOn: $pinSolved) {
                    Label("Pin solved words", systemImage: pinSolved ? "pin.fill" : "pin")
                }
                .toggleStyle(.button)
                .tint(Color.coreBlue)
                .accessibilityIdentifier("pinSolved")
                .disabled(game.submission != nil)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    NavigationLink(value: Route.guide) { Label("How to play", systemImage: "questionmark.circle") }
                    Button {
                        restarting = true
                    } label: {
                        Label("Restart puzzle", systemImage: "arrow.counterclockwise")
                    }
                } label: {
                    Label("Puzzle options", systemImage: "ellipsis")
                }
                .disabled(game.submission != nil)
            }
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
                        Label(
                            round.words.count == 1 ? "1 word" : "\(round.words.count) words",
                            systemImage: "list.bullet"
                        )
                        .font(.headline)
                        Text("\(round.solved.count)/5 targets").font(.subheadline).foregroundStyle(Color.muted)
                    }
                    .frame(minHeight: 50)
                }
                .disabled(game.submission != nil)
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

    private func grid(compact: Bool) -> some View {
        let columns = typeSize.isAccessibilitySize ? 2 : 4
        let order = round.order(pinningSolved: pinSolved)
        let layout = Array(repeating: GridItem(.flexible(), spacing: 10), count: columns)
        return LazyVGrid(columns: layout, spacing: 10) {
            ForEach(order, id: \.self) { tile in
                let index = round.selection.firstIndex(of: tile)
                let hint = round.hint.firstIndex(of: tile)
                let target = round.solved.first { $0.contains(tile) }
                Button {
                    guard game.submission == nil else { return }
                    game.round.toggle(tile)
                    game.notice = ""
                    if audio { model.sound.play(.tap) }
                } label: {
                    TileFace(
                        tile: tile, selection: index, hint: hint, solved: target != nil,
                        pinned: pinSolved && target != nil, height: compact ? 46 : tileHeight)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tile.uppercased())
                .accessibilityValue(
                    [
                        index.map { "Selected \($0 + 1)" }, hint.map { "Hint \($0 + 1)" },
                        target.map { "Solved word " + $0.joined() }
                    ].compactMap { $0 }.joined(separator: ", ")
                )
                .accessibilityAddTraits(index != nil ? .isSelected : [])
                .accessibilityIdentifier("tile-\(tile)")
            }
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.32, extraBounce: 0.04), value: order)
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
                    game.round.shuffle()
                } label: {
                    Label("Shuffle", systemImage: "shuffle")
                }
                .disabled(pinSolved && round.solved.count == 5)
                .accessibilityIdentifier("shuffle")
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
            .tint(Color.accentInk)
            .controlSize(.large)
            .labelStyle(ActionLabelStyle(compact: typeSize > .large))
            .frame(minHeight: 44)
            Button {
                game.submit(sound: audio ? model.sound : nil) { model.save($0) }
            } label: {
                Text("Submit")
            }
            .buttonStyle(PrimaryAction())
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
    let pinned: Bool
    let height: CGFloat
    @Environment(\.accessibilityReduceMotion)
    private var reduced
    @State
    private var pulse = false

    var body: some View {
        let base = pinned ? Color.paper : Color.panel
        let fill = selection == nil ? base : Color.tileBlue
        let shape = RoundedRectangle(cornerRadius: 17)
        Text(tile.uppercased()).font(.title3.weight(.medium)).tracking(0.5)
            .lineLimit(1).minimumScaleFactor(0.5)
            .padding(.horizontal, 5)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(fill, in: shape)
            .overlay {
                if pinned && selection == nil {
                    shape.strokeBorder(Color.coreBlue, lineWidth: 1.5)
                }
            }
            .overlay(alignment: .topTrailing) {
                if let selection {
                    Text("\(selection + 1)").font(.caption2.bold()).padding(.trailing, 7).padding(.top, 2)
                } else if solved {
                    Image(systemName: "checkmark").font(.caption2.bold()).foregroundStyle(Color.accentInk).padding(
                        6)
                }
            }
            .foregroundStyle(selection == nil ? Color.primary : Color.white)
            .overlay {
                if let hint {
                    shape.stroke(Color.coreBlue, lineWidth: 3)
                        .shadow(
                            color: .coreBlue.opacity(reduced || pulse ? 1 : 0.5), radius: reduced || pulse ? 9 : 2
                        )
                        .overlay(alignment: .bottom) {
                            Text(hint == 0 ? "•" : "••").font(.caption.bold()).foregroundStyle(
                                selection == nil ? Color.accentInk : Color.white)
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
                                .foregroundStyle(Color.accentInk)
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
                            Text(word.joined().uppercased())
                            Spacer()
                            Text("+\(round.points(at: index))").foregroundStyle(.secondary)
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
