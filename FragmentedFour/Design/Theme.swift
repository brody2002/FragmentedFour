import SwiftUI

extension Color {
    static let ink = Color(hex: 0x100F15)
    // The original Fragment 4 palette. Small text needs a darker blue on light surfaces.
    static let coreBlue = Color(hex: 0x0099FF)
    static let darkBlue = Color(hex: 0x003CE2)
    static let tileBlue = Color(hex: 0x006ACA)
    static let trophyYellow = Color(hex: 0xFFCC00)
    static let accentInk = adaptive(0x004AC3, 0x33ACFF)
    static let paper = adaptive(0xF3F4F5, 0x242628)
    static let panel = adaptive(0xE1E4E7, 0x383B3E)
    static let muted = adaptive(0x5A6066, 0xB9BEC4)

    init(hex: Int) {
        self.init(
            red: Double(hex >> 16) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }

    static func adaptive(_ light: Int, _ dark: Int) -> Color {
        Color(
            uiColor: UIColor { traits in
                let hex = traits.userInterfaceStyle == .dark ? dark : light
                return UIColor(
                    red: CGFloat(hex >> 16) / 255, green: CGFloat((hex >> 8) & 255) / 255,
                    blue: CGFloat(hex & 255) / 255, alpha: 1)
            })
    }
}

extension Rank {
    var color: Color {
        switch self {
        case .spark: .accentInk
        case .tempo: .adaptive(0x006778, 0x32D5F6)
        case .flow: .adaptive(0x027267, 0x64E8C3)
        case .blaze: .adaptive(0xA53611, 0xFF996E)
        case .electric: .adaptive(0x873EB0, 0xCB93FF)
        case .stellar: .adaptive(0xA5195A, 0xFF8ABB)
        case .supernova: .adaptive(0x755300, 0xFFCC00)
        }
    }
}

// The original icon used raised blue tiles with white, rounded lettering.
struct LetterTile: View {
    let letters: String
    let size: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.22)
        let edge = size * 0.055
        Text(letters)
            .font(.system(size: size * (letters.count == 1 ? 0.62 : 0.42), weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                LinearGradient(colors: [.coreBlue, .tileBlue], startPoint: .top, endPoint: .bottom), in: shape
            )
            .background { shape.fill(Color.darkBlue).offset(y: edge) }
            .overlay {
                shape.stroke(Color.paper, lineWidth: size * 0.035).offset(y: edge / 2).scaleEffect(y: 1.055)
            }
    }
}

struct Wordmark: View {
    var body: some View {
        HStack(spacing: 5) {
            Text("Fragment").font(.title3.weight(.semibold)).tracking(-0.6)
            LetterTile(letters: "4", size: 30)
                .rotationEffect(.degrees(9))
        }
        .accessibilityElement(children: .ignore).accessibilityLabel("Fragment 4")
    }
}

struct PrimaryAction: ButtonStyle {
    @Environment(\.isEnabled)
    private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline).foregroundStyle(enabled ? Color.ink : Color.muted)
            .padding(.horizontal, 16).padding(.vertical, 15)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(enabled ? Color.coreBlue : Color.panel, in: Capsule())
            .opacity(configuration.isPressed ? 0.65 : 1)
            .contentShape(Capsule())
    }
}

struct Emblem: View {
    let symbol: String
    var color: Color = .coreBlue
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 21, weight: .semibold))
            .foregroundStyle(Color.ink)
            .frame(width: 44, height: 44)
            .background(color, in: .rect(cornerRadius: 14))
            .rotationEffect(.degrees(-7))
            .accessibilityHidden(true)
    }
}

struct Page<Content: View>: View {
    @ViewBuilder
    let content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24, content: content)
                .padding(.horizontal, 24).padding(.vertical, 20)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
        }
        .background(Color.paper)
        .navigationBarTitleDisplayMode(.inline)
    }
}
