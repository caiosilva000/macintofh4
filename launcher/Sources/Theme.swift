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
        configuration.label
            .font(.system(size: compact ? 12.5 : 14, weight: .semibold))
            .foregroundStyle(Theme.bg)
            .padding(.horizontal, compact ? 14 : 20)
            .frame(height: height)
            .background(Theme.driveGradient, in: RoundedRectangle(cornerRadius: compact ? 9 : 11, style: .continuous))
            .shadow(color: Theme.orange.opacity(configuration.isPressed ? 0.1 : 0.28), radius: 16, y: 6)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .opacity(isEnabled ? (configuration.isPressed ? 0.9 : 1) : 0.45)
    }
}

struct QuietButtonStyle: ButtonStyle {
    var height: CGFloat = 30
    var selected = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(selected ? Theme.text : Theme.secondary)
            .padding(.horizontal, 12)
            .frame(height: height)
            .background(selected ? Theme.purple.opacity(0.22) : Color.white.opacity(configuration.isPressed ? 0.1 : 0.045),
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                     .strokeBorder(selected ? Theme.purple.opacity(0.55) : Theme.hairline, lineWidth: 1))
            .opacity(isEnabled ? 1 : 0.4)
    }
}

struct GhostButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(configuration.isPressed ? Theme.secondary : Theme.text.opacity(0.8))
            .padding(.horizontal, 10)
            .frame(height: 26)
            .background(Color.white.opacity(configuration.isPressed ? 0.09 : 0.04),
                        in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous)
                     .strokeBorder(Theme.hairline, lineWidth: 1))
            .opacity(isEnabled ? 1 : 0.4)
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