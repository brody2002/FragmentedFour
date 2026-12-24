import SwiftUI

struct GuideView: View {
    @State
    private var demo = [String]()
    private let pieces = ["rain", "bow"]

    var body: some View {
        Page {
            Text("How to play").font(.largeTitle.weight(.medium))
            Text("Tap up to four tiles in any order to make a word. Tap a selected tile again to take it out.")
            VStack(spacing: 18) {
                HStack {
                    ForEach(pieces, id: \.self) { tile in
                        Button {
                            if demo.contains(tile) { demo.removeAll { $0 == tile } } else { demo.append(tile) }
                        } label: {
                            Text(tile.uppercased()).font(.title3.weight(.medium)).padding(16)
                                .foregroundStyle(demo.contains(tile) ? Color.white : Color.primary)
                                .background(
                                    demo.contains(tile) ? Color.tileBlue : Color.paper, in: .rect(cornerRadius: 15))
                        }
                        .accessibilityAddTraits(demo.contains(tile) ? .isSelected : [])
                    }
                }
                Text(
                    demo.isEmpty
                        ? "Try RAIN, then BOW" : demo == pieces ? "RAINBOW  +2" : demo.joined().uppercased()
                )
                .font(.headline)
                .accessibilityIdentifier("example")
            }
            .padding(24).frame(maxWidth: .infinity).background(Color.panel, in: .rect(cornerRadius: 25))
            step(
                "checkmark", "Submit a word",
                "Score 1, 2, 4 or 8 points for one, two, three or four tiles. Reuse tiles across words. Each combination scores once."
            )
            step(
                "flag.fill", "Clear the board",
                "Earn 15 points to unlock the next level. You can stay to improve your score or return later.")
            step(
                "sparkles", "Find the five",
                "Each board hides five four-tile targets. Solve the whole set for 40 extra points. Tap the word count to review your finds."
            )
            step(
                "pin.fill", "Pin solved words",
                "Solved targets line up at the bottom. Shuffle moves the other tiles. You can still play every tile. Tap the pin to switch this off."
            )
            step(
                "lightbulb", "Need a nudge?",
                "Hint marks the first pair of an unsolved target. Start with the single dot, then the double dot."
            )
            Divider()
            Text("Score ranks").font(.title2.weight(.medium))
            ForEach(Rank.allCases, id: \.self) { rank in
                HStack {
                    Text(rank.rawValue).foregroundStyle(rank.color).bold()
                    Spacer()
                    Text("\(rank.threshold) pts")
                }.accessibilityElement(children: .combine)
            }
        }
    }

    private func step(_ icon: String, _ title: String, _ description: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Emblem(symbol: icon)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline).accessibilityAddTraits(.isHeader)
                Text(description).foregroundStyle(Color.muted)
            }
        }
    }
}
