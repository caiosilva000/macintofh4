import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

enum Theme {
    static let bg = Color(hex: 0x10131F)
    static let sidebar = Color(hex: 0x0C0F18)
    static let surface = Color(hex: 0x1A2030)
    static let raised = Color(hex: 0x212938)
    static let purple = Color(hex: 0x8247E5)
    static let cyan = Color(hex: 0x35D5DF)
    static let orange = Color(hex: 0xFF7048)
    static let gold = Color(hex: 0xF5BB62)
    static let text = Color(hex: 0xF5F6FA)
    static let secondary = Color(hex: 0xA8AFBF)
    static let faint = Color(hex: 0x6D7689)
    static let green = Color(hex: 0x5BD6A0)
    static let red = Color(hex: 0xFF6B7A)
    static let hairline = Color.white.opacity(0.07)
    static let stroke = Color.white.opacity(0.10)

    static let display = Font.system(size: 38, weight: .bold, design: .default)
    static let title = Font.system(size: 22, weight: .semibold)
    static let heading = Font.system(size: 15, weight: .semibold)
    static let body = Font.system(size: 13, weight: .regular)
    static let small = Font.system(size: 11.5, weight: .regular)
    static let micro = Font.system(size: 10, weight: .semibold)
    static let mono = Font.system(size: 11, weight: .regular, design: .monospaced)

    static var brandGradient: LinearGradient {
        LinearGradient(colors: [purple, cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static var driveGradient: LinearGradient {
        LinearGradient(colors: [orange, gold], startPoint: .leading, endPoint: .trailing)
    }
}

// MARK: - Layout primitives

struct Hairline: View {
    var body: some View { Rectangle().fill(Theme.hairline).frame(height: 1) }
}

struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(Theme.micro)
            .tracking(1.4)
            .foregroundStyle(Theme.faint)
    }
}

struct Tag: View {
    let text: String
    var color: Color = Theme.secondary
    var filled = false

    var body: some View {
        Text(text)
            .font(.system(size: 9.5, weight: .bold))
            .tracking(0.9)
            .foregroundStyle(filled ? Theme.bg : color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(filled ? color : color.opacity(0.12), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous)
                     .strokeBorder(color.opacity(filled ? 0 : 0.3), lineWidth: 1))
    }
}

struct StateDot: View {
    var state: Check.State
    var size: CGFloat = 7

    var color: Color {
        switch state {
        case .ok: return Theme.green
        case .warn: return Theme.gold
        case .fail: return Theme.red
        }
    }

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .shadow(color: color.opacity(0.7), radius: 4)
    }
}

struct Panel: ViewModifier {
    var padding: CGFloat = 18
    var radius: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Theme.hairline, lineWidth: 1))
    }
}

extension View {
    func panel(padding: CGFloat = 18, radius: CGFloat = 14) -> some View {
        modifier(Panel(padding: padding, radius: radius))
    }
}

// MARK: - Buttons

struct DriveButtonStyle: ButtonStyle {
    var height: CGFloat = 44
    var compact = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        HoverBody(configuration: configuration, height: height, compact: compact, isEnabled: isEnabled)
    }

    private struct HoverBody: View {
        let configuration: Configuration
        let height: CGFloat
        let compact: Bool
        let isEnabled: Bool
        @Local private var hover = false

        var body: some View {
            configuration.label
                .font(.system(size: compact ? 12.5 : 14, weight: .semibold))
                .foregroundStyle(Theme.bg)
                .padding(.horizontal, compact ? 14 : 20)
                .frame(height: height)
                .background(Theme.driveGradient, in: RoundedRectangle(cornerRadius: compact ? 9 : 11, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: compact ? 9 : 11, style: .continuous)
                         .strokeBorder(Color.white.opacity(hover ? 0.35 : 0.12), lineWidth: 1))
                .shadow(color: Theme.orange.opacity(configuration.isPressed ? 0.1 : (hover ? 0.4 : 0.24)),
                        radius: hover ? 20 : 14, y: 6)
                .scaleEffect(configuration.isPressed ? 0.985 : (hover ? 1.012 : 1))
                .brightness(hover ? 0.04 : 0)
                .opacity(isEnabled ? (configuration.isPressed ? 0.9 : 1) : 0.45)
                .animation(.easeOut(duration: 0.14), value: hover)
                .onHover { hover = $0 }
        }
    }
}

struct QuietButtonStyle: ButtonStyle {
    var height: CGFloat = 30
    var selected = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        HoverBody(configuration: configuration, height: height, selected: selected, isEnabled: isEnabled)
    }

    private struct HoverBody: View {
        let configuration: Configuration
        let height: CGFloat
        let selected: Bool
        let isEnabled: Bool
        @Local private var hover = false

        var body: some View {
            configuration.label
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(selected ? Theme.text : (hover ? Theme.text : Theme.secondary))
                .padding(.horizontal, 12)
                .frame(height: height)
                .background(selected ? Theme.purple.opacity(hover ? 0.28 : 0.22) : Color.white.opacity(configuration.isPressed ? 0.1 : (hover ? 0.075 : 0.045)),
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                         .strokeBorder(selected ? Theme.purple.opacity(0.55) : (hover ? Theme.stroke : Theme.hairline), lineWidth: 1))
                .opacity(isEnabled ? 1 : 0.4)
                .animation(.easeOut(duration: 0.12), value: hover)
                .onHover { hover = $0 }
        }
    }
}

struct GhostButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        HoverBody(configuration: configuration, isEnabled: isEnabled)
    }

    private struct HoverBody: View {
        let configuration: Configuration
        let isEnabled: Bool
        @Local private var hover = false

        var body: some View {
            configuration.label
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(hover ? Theme.text : Theme.text.opacity(0.78))
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(Color.white.opacity(configuration.isPressed ? 0.09 : (hover ? 0.07 : 0.04)),
                            in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous)
                         .strokeBorder(hover ? Theme.stroke : Theme.hairline, lineWidth: 1))
                .opacity(isEnabled ? 1 : 0.4)
                .animation(.easeOut(duration: 0.12), value: hover)
                .onHover { hover = $0 }
        }
    }
}
struct LinkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(configuration.isPressed ? Theme.cyan.opacity(0.6) : Theme.cyan)
    }
}

// MARK: - Fields

struct FieldLabel: View {
    let text: String

    var body: some View {
        Text(text).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Theme.secondary)
    }
}

struct TextFieldBox: View {
    let placeholder: String
    @Binding var text: String
    var secure = false

    var body: some View {
        Group {
            if secure {
                SecureField(placeholder, text: $text)
            } else {
                TextField(placeholder, text: $text)
            }
        }
        .textFieldStyle(.plain)
        .font(Theme.mono)
        .foregroundStyle(Theme.text)
        .padding(.horizontal, 10)
        .frame(height: 32)
        .background(Theme.bg.opacity(0.6), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Theme.hairline, lineWidth: 1))
    }
}
// MARK: - Background

struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x0C0F18), Theme.bg, Color(hex: 0x0B0E16)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)

            RadialGradient(colors: [Theme.purple.opacity(0.22), .clear],
                           center: UnitPoint(x: 0.92, y: -0.08),
                           startRadius: 0, endRadius: 640)

            RadialGradient(colors: [Theme.cyan.opacity(0.08), .clear],
                           center: UnitPoint(x: 0.05, y: 1.05),
                           startRadius: 0, endRadius: 520)

            Canvas { context, size in
                // Sparse asphalt speckle, deterministic so it never flickers.
                var seed: UInt64 = 0x9E3779B97F4A7C15
                for _ in 0..<170 {
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    let x = CGFloat((seed >> 33) % 10_000) / 10_000 * size.width
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    let y = CGFloat((seed >> 33) % 10_000) / 10_000 * size.height
                    let radius = CGFloat(seed % 3) * 0.4 + 0.3
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: radius, height: radius)),
                                 with: .color(.white.opacity(0.05)))
                }

                // Two long, very quiet track lines.
                for offset in [-140.0, 220.0] as [CGFloat] {
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: size.height * 0.25 + offset))
                    path.addLine(to: CGPoint(x: size.width, y: size.height * 0.05 + offset))
                    context.stroke(path, with: .color(Theme.purple.opacity(0.05)), lineWidth: 1)
                }
            }
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}
