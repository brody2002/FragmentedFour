import SwiftUI

struct LevelsView: View {
    let model: AppModel
    static let colors: [Color] = [.lime, .lilac, .punch, .lemon, Color(hex: 0x92DDF8)]
    static func packName(_ pack: Int) -> String {
        ["First light", "City beats", "High tide", "Night shift", "Outer space"][pack]
    }

    var body: some View {
        Page {
            Text("Level packs").font(.largeTitle.weight(.medium))
            Text("Reach 15 points to open the next level. Come back any time to improve your score.")
                .foregroundStyle(Color.muted)
            ForEach(0..<5, id: \.self) { pack in
                let start = pack * 5 + 1
                VStack(spacing: 0) {
                    HStack {
                        Text("0\(pack + 1)").font(.subheadline.bold()).monospacedDigit()
                            .foregroundStyle(Color.ink).padding(10)
                            .background(Self.colors[pack], in: .circle)
                        Text(Self.packName(pack)).font(.title2.weight(.medium))
                        Spacer()
                        Text("\(max(0, min(5, model.book.completed - pack * 5)))/5").foregroundStyle(Color.muted)
                    }
                    .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
                    .padding(.bottom, 10)
                    ForEach(start..<(start + 5), id: \.self) { number in
                        Divider()
                        level(number)
                    }
                }
                .padding(.bottom, 14)
            }
        }
    }

    private func level(_ number: Int) -> some View {
        let record = model.book[.level(number)]
        let locked = number > model.book.next
        return NavigationLink(value: Route.game(.level(number))) {
            HStack(spacing: 12) {
                Text("Level \(number)").font(.body.weight(.medium))
                Spacer()
                if !record.words.isEmpty, let library = model.library {
                    let score = Round(
                        puzzle: library.levels[number - 1], dictionary: library.dictionary, saved: record.words
                    ).score
                    Text("\(score) pts").foregroundStyle(Rank.at(score).color)
                }
                Image(systemName: locked ? "lock" : record.passed ? "checkmark.circle.fill" : "arrow.right")
                    .accessibilityLabel(locked ? "Locked" : record.passed ? "Completed" : "Play")
            }
            .foregroundStyle(locked ? Color.muted : Color.primary)
            .padding(.vertical, 17).contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(locked)
        .accessibilityIdentifier("level-\(number)")
    }
}
