import SwiftUI

struct HomeView: View {
    let model: AppModel
    @Environment(\.dynamicTypeSize)
    private var typeSize
    private var next: Int { model.book.next }
    private var finished: Bool { model.book.completed == Puzzle.levelCount }
    private var action: String {
        if finished { return "Revisit levels" }
        let playing = !model.book[.level(next)].words.isEmpty
        return "\(playing ? "Resume" : "Play") level \(next)"
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    Spacer(minLength: 20)
                    Hero()
                        .frame(maxWidth: 345, maxHeight: 265)
                        .aspectRatio(1.35, contentMode: .fit)
                    Spacer(minLength: 24)
                    Text(finished ? "All packs cleared" : LevelsView.packName((next - 1) / 5))
                        .font(.subheadline.weight(.medium)).foregroundStyle(Color.muted)
                    Text(finished ? "Nice work!" : "Level \(next)")
                        .font(.system(.largeTitle, weight: .medium)).tracking(-1)
                        .padding(.top, 5)
                    NavigationLink(value: finished ? Route.levels : .game(.level(next))) {
                        HStack(spacing: 12) {
                            Text(action)
                            Image(systemName: "arrow.right")
                        }
                    }
                    .buttonStyle(PrimaryAction()).accessibilityIdentifier("play")
                    .padding(.vertical, 24)
                    Spacer(minLength: 4)
                    Divider()
                    Button {
                        model.openDaily()
                    } label: {
                        row(
                            "Daily puzzle", detail: dailyDetail, symbol: "sun.max.fill", color: .lemon,
                            locked: !model.access.allows(.now))
                    }
                    .accessibilityIdentifier("daily")
                    Divider()
                    NavigationLink(value: Route.levels) {
                        row(
                            "Level packs", detail: "\(model.book.completed) of 25 complete",
                            symbol: "square.stack.3d.up.fill", color: .lilac)
                    }
                    .accessibilityIdentifier("levels")
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 28).padding(.bottom, 16)
                .frame(maxWidth: 510, minHeight: proxy.size.height)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Color.paper)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink(value: Route.settings) { Label("Settings", systemImage: "slider.horizontal.3") }
                    .accessibilityIdentifier("settings")
            }
            if !typeSize.isAccessibilitySize {
                ToolbarItem(placement: .principal) { Wordmark() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: Route.guide) { Label("How to play", systemImage: "questionmark") }
                    .accessibilityIdentifier("guide")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private var dailyDetail: String {
        guard model.access.allows(.now) else { return "One new board every day" }
        return model.book[model.today].passed ? "Cleared today" : "Today’s challenge"
    }

    private func row(_ title: String, detail: String, symbol: String, color: Color, locked: Bool = false)
        -> some View {
        HStack(spacing: 16) {
            Emblem(symbol: symbol, color: color)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(Color.muted)
            }
            Spacer(minLength: 0)
            Image(systemName: locked ? "lock" : "chevron.right")
                .font(.body.weight(.medium)).foregroundStyle(Color.muted)
                .accessibilityLabel(locked ? "Subscription required" : "")
        }
        .multilineTextAlignment(.leading)
        .padding(.vertical, 19)
        .contentShape(Rectangle())
    }
}

private struct Hero: View {
    var body: some View {
        GeometryReader { proxy in
            let unit = min(proxy.size.width / 4.4, proxy.size.height / 3.25)
            ZStack {
                Image("Pip").resizable().scaledToFit()
                    .frame(width: unit * 2.55)
                    .rotationEffect(.degrees(-7)).offset(y: -unit * 0.45)
                Image(systemName: "sparkle").font(.system(size: unit * 0.4))
                    .foregroundStyle(Color.violet).offset(x: -unit * 1.55, y: -unit * 0.72)
                Image(systemName: "sparkle").font(.system(size: unit * 0.23))
                    .foregroundStyle(Color.punch).offset(x: unit * 1.4, y: -unit * 1.03)
                ForEach(0..<4, id: \.self) { index in
                    let distance = CGFloat(index) - 1.5
                    Text(["FR", "AG", "ME", "NT"][index])
                        .font(.system(size: unit * 0.34, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.ink)
                        .frame(width: unit * 1.02, height: unit * 1.02)
                        .background(
                            [Color.punch, .lemon, .lilac, .lime][index], in: .rect(cornerRadius: unit * 0.23)
                        )
                        .overlay(RoundedRectangle(cornerRadius: unit * 0.23).stroke(Color.paper, lineWidth: 3))
                        .rotationEffect(.degrees(distance * 11))
                        .offset(x: distance * unit * 0.91, y: unit * (0.72 + distance * distance * 0.115))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .accessibilityHidden(true)
    }
}
