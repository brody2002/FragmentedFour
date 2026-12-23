import SwiftUI

struct WordComposition: View {
    let game: GameModel
    let showWords: () -> Void
    @Environment(\.accessibilityReduceMotion)
    private var reduced

    var body: some View {
        Group {
            if let move = game.submission {
                fragments(move.before.selection, beat: move.beat, joined: move.joined)
            } else if !game.round.selection.isEmpty {
                fragments(game.round.selection, beat: 0, joined: false)
            } else if !game.notice.isEmpty || game.round.words.isEmpty {
                Text(game.notice.isEmpty ? "Tap tiles to build a word" : game.notice)
                    .font(.headline.weight(.medium))
                    .foregroundStyle(game.notice.isEmpty ? Color.muted : Color.primary)
                    .accessibilityIdentifier("notice")
            } else {
                history
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, minHeight: 56)
    }

    private func fragments(_ pieces: [String], beat: Int, joined: Bool) -> some View {
        HStack(spacing: joined ? 0 : 6) {
            ForEach(pieces.indices, id: \.self) { index in
                let played = index < beat
                Text(pieces[index].uppercased())
                    .lineLimit(1).minimumScaleFactor(0.45)
                    .padding(.vertical, 8)
                    .padding(.horizontal, joined ? 0 : 9)
                    .background(
                        played ? Color.lime : Color.fragmentColors[index], in: .rect(cornerRadius: joined ? 0 : 10)
                    )
                    .scaleEffect(!reduced && !joined && beat == index + 1 ? 1.12 : 1)
            }
            if joined, let move = game.submission {
                Text("+\(move.points)").monospacedDigit().padding(.leading, 7)
            }
        }
        .font((joined ? Font.subheadline : Font.title3).weight(.semibold))
        .foregroundStyle(Color.ink)
        .padding(.horizontal, joined ? 14 : 0)
        .background(joined ? Color.lime : Color.clear, in: .capsule)
        .frame(maxWidth: .infinity, alignment: joined ? .leading : .center)
        .animation(reduced ? nil : .snappy(duration: 0.14), value: beat)
        .animation(reduced ? nil : .snappy(duration: 0.2), value: joined)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pieces.joined().uppercased())
        .accessibilityAddTraits(.isStaticText)
        .accessibilityIdentifier("draft")
    }

    private var history: some View {
        let words = game.round.words
        return ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(words.indices.reversed(), id: \.self) { index in
                    let word = words[index]
                    let latest = index == words.count - 1
                    Button(action: showWords) {
                        HStack(spacing: 7) {
                            Text(word.joined().uppercased())
                            Text("+\(game.round.points(at: index))").monospacedDigit()
                        }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .foregroundStyle(latest ? Color.ink : Color.primary)
                        .background(latest ? Color.lime : Color.panel, in: .capsule)
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("word-\(word.joined())")
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
    }
}
