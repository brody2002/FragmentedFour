import SwiftUI

extension Color {
    static let ink = Color(hex: 0x100F15)
    static let sky = Color(hex: 0x92DDF8)
    static let punch = Color(hex: 0xFF8ABB)
    static let lime = Color(hex: 0xB5F961)
    static let lemon = Color(hex: 0xFFF539)
    static let lilac = Color(hex: 0xCCCFFF)
    static let fragmentColors: [Color] = [.lime, .lilac, .punch, .lemon]
    static let violet = Color(hex: 0x9F59F8)
    static let paper = adaptive(0xF3F4F5, 0x242628)
    static let panel = adaptive(0xE1E4E7, 0x383B3E)
    static let muted = adaptive(0x5A6066, 0xB9BEC4)
    static let accentInk = adaptive(0x6630AA, 0xCBBCFF)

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
        case .spark: .adaptive(0x5A527D, 0xCCCFFF)
        case .tempo: .adaptive(0x26569C, 0x85BCFF)
        case .flow: .adaptive(0x027267, 0x64E8C3)
        case .blaze: .adaptive(0xA53611, 0xFF996E)
        case .electric: .adaptive(0x873EB0, 0xCB93FF)
        case .stellar: .adaptive(0xA5195A, 0xFF8ABB)
        case .supernova: .adaptive(0x755300, 0xFFF539)
        }
    }
}

struct Wordmark: View {
    var body: some View {
        HStack(spacing: 5) {
            Text("Fragment").font(.title3.weight(.semibold)).tracking(-0.6)
            Text("4").font(.headline.weight(.heavy)).foregroundStyle(Color.ink)
                .frame(minWidth: 26, minHeight: 26).background(Color.lime, in: .rect(cornerRadius: 7))
                .rotationEffect(.degrees(9))
        }
        .accessibilityElement(children: .ignore).accessibilityLabel("Fragment 4")
    }
}

struct PrimaryAction: ButtonStyle {
    var background: Color = .lime

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline).foregroundStyle(Color.ink)
            .padding(.horizontal, 16).padding(.vertical, 15)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(background, in: Capsule())
            .opacity(configuration.isPressed ? 0.65 : 1)
            .contentShape(Capsule())
    }
}

struct Emblem: View {
    let symbol: String
    let color: Color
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
