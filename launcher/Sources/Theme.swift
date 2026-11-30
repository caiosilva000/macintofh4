import SwiftUI

enum Season: String, CaseIterable, Identifiable, Codable {
    case spring, summer, autumn, winter

    var id: String { rawValue }

    var title: String {
        switch self {
        case .spring: return "Spring"
        case .summer: return "Summer"
        case .autumn: return "Autumn"
        case .winter: return "Winter"
        }
    }

    var icon: String {
        switch self {
        case .spring: return "leaf.fill"
        case .summer: return "sun.max.fill"
        case .autumn: return "wind"
        case .winter: return "snowflake"
        }
    }

    var sky: [Color] {
        switch self {
        case .spring:
            return [Color(red: 0.08, green: 0.04, blue: 0.14),
                    Color(red: 0.36, green: 0.10, blue: 0.31),
                    Color(red: 0.83, green: 0.30, blue: 0.44),
                    Color(red: 1.00, green: 0.70, blue: 0.48)]
        case .summer:
            return [Color(red: 0.02, green: 0.06, blue: 0.11),
                    Color(red: 0.04, green: 0.26, blue: 0.38),
                    Color(red: 0.10, green: 0.62, blue: 0.69),
                    Color(red: 1.00, green: 0.82, blue: 0.45)]
        case .autumn:
            return [Color(red: 0.07, green: 0.04, blue: 0.05),
                    Color(red: 0.29, green: 0.10, blue: 0.08),
                    Color(red: 0.70, green: 0.25, blue: 0.11),
                    Color(red: 1.00, green: 0.63, blue: 0.22)]
        case .winter:
            return [Color(red: 0.02, green: 0.03, blue: 0.08),
                    Color(red: 0.08, green: 0.13, blue: 0.30),
                    Color(red: 0.23, green: 0.37, blue: 0.66),
                    Color(red: 0.75, green: 0.85, blue: 1.00)]
        }
    }

    var sun: Color {
        switch self {
        case .spring: return Color(red: 1.0, green: 0.80, blue: 0.60)
        case .summer: return Color(red: 1.0, green: 0.93, blue: 0.65)
        case .autumn: return Color(red: 1.0, green: 0.78, blue: 0.42)
        case .winter: return Color(red: 0.85, green: 0.93, blue: 1.00)
        }
    }

    var ground: Color {
        switch self {
        case .spring: return Color(red: 0.05, green: 0.10, blue: 0.08)
        case .summer: return Color(red: 0.02, green: 0.07, blue: 0.09)
        case .autumn: return Color(red: 0.10, green: 0.05, blue: 0.03)
        case .winter: return Color(red: 0.05, green: 0.07, blue: 0.12)
        }
    }
}

enum Theme {
    static let bg = Color(red: 0.039, green: 0.039, blue: 0.051)
    static let panel = Color(red: 0.071, green: 0.071, blue: 0.086)
    static let stroke = Color.white.opacity(0.075)
    static let text = Color(red: 0.96, green: 0.96, blue: 0.97)
    static let subtext = Color(red: 0.58, green: 0.58, blue: 0.64)
    static let faint = Color(red: 0.38, green: 0.38, blue: 0.44)
    static let accent = Color(red: 1.0, green: 0.42, blue: 0.10)
    static let accent2 = Color(red: 1.0, green: 0.20, blue: 0.34)
    static let green = Color(red: 0.32, green: 0.86, blue: 0.55)
    static let amber = Color(red: 1.0, green: 0.72, blue: 0.24)

    static var accentGradient: LinearGradient {
        LinearGradient(colors: [accent, accent2], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct Panel: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.panel)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(LinearGradient(colors: [Color.white.opacity(0.045), .clear],
                                                 startPoint: .top, endPoint: .center))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Theme.stroke, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
    }
}

extension View {
    func panel(padding: CGFloat = 16) -> some View { modifier(Panel(padding: padding)) }
}

struct Chip: View {
    let text: String
    var color: Color = Theme.subtext
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 5) {
            if let icon { Image(systemName: icon).font(.system(size: 9, weight: .bold)) }
            Text(text).font(.system(size: 10.5, weight: .bold)).tracking(0.6)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(color.opacity(0.13), in: Capsule())
        .overlay(Capsule().strokeBorder(color.opacity(0.25), lineWidth: 1))
    }
}

struct GradientButtonStyle: ButtonStyle {
    var height: CGFloat = 34

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(height: height)
            .background(Theme.accentGradient, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.2), lineWidth: 1)
            )
            .shadow(color: Theme.accent.opacity(configuration.isPressed ? 0.15 : 0.4), radius: 14, y: 4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct GhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Theme.text.opacity(configuration.isPressed ? 0.6 : 0.85))
            .padding(.horizontal, 11)
            .frame(height: 28)
            .background(Color.white.opacity(configuration.isPressed ? 0.12 : 0.06),
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
            )
    }
}

struct PanelHeader: View {
    let icon: String
    let title: String
    var caption: String = ""
    var trailing: AnyView? = nil

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 22, height: 22)
                .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.text)
                if !caption.isEmpty {
                    Text(caption).font(.system(size: 11)).foregroundStyle(Theme.subtext)
                }
            }
            Spacer(minLength: 8)
            if let trailing { trailing }
        }
    }
}
