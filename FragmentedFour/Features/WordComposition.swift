import SwiftUI

struct WordComposition: View {
    let game: GameModel
    @Environment(\.accessibilityReduceMotion)
    private var reduced

    var body: some View {
        let pieces = game.displayedRound.selection
        Group {
            if let move = game.submission {
                TimelineView(.animation) { _ in
                    let elapsed = move.start.map { $0.duration(to: .now) / .seconds(1) } ?? 0
                    line(move.before.selection, rhythm: move.rhythm, elapsed: elapsed)
                }
            } else if !pieces.isEmpty {
                line(pieces)
            } else {
                Text(game.notice.isEmpty ? "Tap tiles to build a word" : game.notice)
                    .font(.headline.weight(.medium))
                    .foregroundStyle(game.notice.isEmpty ? Color.muted : Color.primary)
                    .accessibilityIdentifier("notice")
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, minHeight: 56)
    }

    private func line(_ pieces: [String], rhythm: WordRhythm? = nil, elapsed: TimeInterval = 0) -> some View {
        let finish = elapsed - (rhythm?.finish.time ?? .infinity)
        let bounce = rebound(since: finish)
        let contact = rhythm?.fragments.last { $0.time <= elapsed }
        let compression = rebound(since: elapsed - (contact?.time ?? .infinity))
        return HStack(spacing: 0) {
            ForEach(pieces.indices, id: \.self) { index in
                let left = index == 0 ? 0 : seam(index, rhythm, elapsed)
                let right = index == pieces.count - 1 ? 0 : seam(index + 1, rhythm, elapsed)
                let approach = rhythm?.approach(index, at: elapsed) ?? 0
                let lift = reduced ? 0 : 5 * sin(.pi * approach)
                let color = Color.tileBlue.mix(with: .darkBlue, by: approach)
                Text(pieces[index].uppercased())
                    .lineLimit(1).minimumScaleFactor(0.45)
                    .padding(.vertical, 8)
                    .padding(.leading, 10 * (1 - left))
                    .padding(.trailing, 10 * (1 - right))
                    .background {
                        // Cover the subpixel seam as adjacent pieces settle into one face.
                        shape(left: left, right: right).fill(color).padding(.leading, -left * 0.5)
                    }
                    .padding(.leading, index == 0 ? 0 : 8 * (1 - left))
                    .scaleEffect(y: approach == 1 ? 1 - 0.09 * compression : 1)
                    .offset(y: -lift)
            }
        }
        .font(.title3.weight(.semibold))
        .foregroundStyle(.white)
        .compositingGroup()
        .scaleEffect(1 + 0.09 * bounce)
        .opacity(1 - min(1, max(0, (finish - 0.26) / 0.17)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pieces.joined().uppercased())
        .accessibilityAddTraits(.isStaticText)
        .accessibilityIdentifier("draft")
    }

    private func seam(_ index: Int, _ rhythm: WordRhythm?, _ elapsed: TimeInterval) -> Double {
        guard let rhythm else { return 0 }
        if reduced { return elapsed >= rhythm.finish.time ? 1 : 0 }
        return rhythm.approach(index, at: elapsed)
    }

    private func shape(left: Double, right: Double) -> UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: 11 * (1 - left), bottomLeadingRadius: 11 * (1 - left),
            bottomTrailingRadius: 11 * (1 - right), topTrailingRadius: 11 * (1 - right))
    }

    private func rebound(since contact: TimeInterval) -> Double {
        guard !reduced, contact >= 0 else { return 0 }
        return Spring.bouncy(duration: 0.28).value(target: 0.0, initialVelocity: 48, time: contact)
    }
}
