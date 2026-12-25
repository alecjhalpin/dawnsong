import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { t in
            let h = t.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1)
        })
    }
}

/// A sunrise field guide: warm paper, pine ink, coral and gold light.
enum Theme {
    static let paper = Color(light: 0xF7F0E1, dark: 0x101B28)
    static let card = Color(light: 0xFFFBF1, dark: 0x1B2A3B)
    static let ink = Color(light: 0x20343A, dark: 0xF3ECDC)
    /// Text that sits straight on a sky.
    static let skyInk = Color(light: 0x17383A, dark: 0xF3ECDC)
    static let softInk = Color(light: 0x5C6B6B, dark: 0xA9B4BB)
    static let accent = Color(light: 0xC94A2C, dark: 0xF58A6B)
    static let button = Color(light: 0xC94A2C, dark: 0xD9583A)
    static let gold = Color(light: 0xE5A423, dark: 0xF2BE55)
    static let pine = Color(light: 0x1F5F57, dark: 0x2F7F74)
    static let line = Color(light: 0xE4D8BF, dark: 0x2C3E52)

    static let trees: [Color] = [
        Color(light: 0xE9B460, dark: 0xA9772E), Color(light: 0xE88A6E, dark: 0xA9533C),
        Color(light: 0xF0E2BE, dark: 0x8C8167), Color(light: 0x86B58E, dark: 0x43724F),
        Color(light: 0xC3D67F, dark: 0x72853A), Color(light: 0x5FA3A0, dark: 0x2A6967),
        Color(light: 0xF5D659, dark: 0xAE8F20), Color(light: 0x9CB8E3, dark: 0x4C6A9E),
        Color(light: 0xEDAEC2, dark: 0x9C5B72), Color(light: 0xB79DD8, dark: 0x6C5196),
    ]
}

extension Font {
    /// Serif for names and headings, rounded for everything a player taps or counts.
    static func display(_ style: Font.TextStyle) -> Font { .system(style, design: .serif).weight(.bold) }
    static func label(_ style: Font.TextStyle, _ weight: Font.Weight = .semibold) -> Font { .system(style, design: .rounded).weight(weight) }
}

struct CardStyle: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View { modifier(CardStyle(padding: padding)) }
}

struct MainButtonStyle: ButtonStyle {
    var color: Color = Theme.button
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.label(.headline, .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 22)
            .frame(minHeight: 50)
            .background(color, in: Capsule())
            .opacity(isEnabled ? 1 : 0.5)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

struct BirdImage: View {
    enum Pose: String { case idle, sing, sleep }
    let species: String
    var pose = Pose.idle
    var small = false
    var body: some View {
        Image("\(species)-\(pose.rawValue)\(small ? "-small" : "")")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .accessibilityHidden(true)
    }
}

/// A bird that sings its song when tapped.
struct SingingBird: View {
    let species: Species
    @Environment(AppModel.self) private var model
    @State private var singing = false
    var body: some View {
        Button {
            model.sound.song(species.id)
            singing = true
            Task {
                try? await Task.sleep(for: .seconds(1.6))
                singing = false
            }
        } label: {
            BirdImage(species: species.id, pose: singing ? .sing : .idle)
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("Hear the \(species.name)")
    }
}

func clock(_ seconds: Int) -> String { String(format: "%d:%02d", seconds / 60, seconds % 60) }
