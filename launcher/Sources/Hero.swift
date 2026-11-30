import SwiftUI

struct HorizonArt: View {
    let season: Season
    var animate: Bool = true

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let horizon = h * 0.74
            let sunX = w * 0.60
            let sunR = h * 0.17

            ZStack {
                LinearGradient(colors: season.sky, startPoint: .top, endPoint: .bottom)

                Circle()
                    .fill(RadialGradient(colors: [season.sun.opacity(0.55), season.sun.opacity(0.0)],
                                         center: .center, startRadius: sunR * 0.4, endRadius: sunR * 4.2))
                    .frame(width: sunR * 8, height: sunR * 8)
                    .position(x: sunX, y: horizon - h * 0.04)

                Circle()
                    .fill(LinearGradient(colors: [season.sun, season.sun.opacity(0.75)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: sunR * 2, height: sunR * 2)
                    .position(x: sunX, y: horizon - h * 0.04)
                    .blur(radius: 0.6)

                LinearGradient(colors: [season.sun.opacity(0.0), season.sun.opacity(0.22), season.sun.opacity(0.0)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: h * 0.16)
                    .position(x: w / 2, y: horizon)
                    .blendMode(.plusLighter)

                ridge(w: w, h: h, base: horizon - h * 0.10, amp: h * 0.055, seed: 1.7,
                      fill: season.ground.opacity(0.42), rim: 0.35)
                ridge(w: w, h: h, base: horizon - h * 0.055, amp: h * 0.05, seed: 4.1,
                      fill: season.ground.opacity(0.68), rim: 0.45)
                ridge(w: w, h: h, base: horizon + h * 0.005, amp: h * 0.042, seed: 9.3,
                      fill: season.ground.opacity(0.88), rim: 0.30)

                road(w: w, h: h, horizon: horizon)
                ground(w: w, h: h)

                if animate { Particles(kind: season) }

                RadialGradient(colors: [.clear, .black.opacity(0.55)],
                               center: .center, startRadius: h * 0.32, endRadius: h * 0.95)
                    .allowsHitTesting(false)

                LinearGradient(colors: [.clear, Theme.bg.opacity(0.97)], startPoint: .center, endPoint: .bottom)
                    .frame(height: h * 0.22)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .clipped()
        }
    }

    private struct RidgeShape: Shape {
        var base: CGFloat
        var amp: CGFloat
        var seed: Double
        var height: CGFloat

        func path(in rect: CGRect) -> Path {
            var p = Path()
            let steps = 11
            var points: [CGPoint] = []
            for i in 0...steps {
                let t = Double(i) / Double(steps)
                let x = CGFloat(t) * rect.width
                let wave = sin(t * 4.2 + seed) * 0.55 + sin(t * 9.1 + seed * 1.9) * 0.45
                let y = base + CGFloat(wave) * amp
                points.append(CGPoint(x: x, y: y))
            }
            p.move(to: CGPoint(x: 0, y: height))
            p.addLine(to: points[0])
            for point in points.dropFirst() { p.addLine(to: point) }
            p.addLine(to: CGPoint(x: rect.width, y: height))
            p.closeSubpath()
            return p
        }
    }

    private struct RidgeLine: Shape {
        var base: CGFloat
        var amp: CGFloat
        var seed: Double

        func path(in rect: CGRect) -> Path {
            var p = Path()
            let steps = 11
            for i in 0...steps {
                let t = Double(i) / Double(steps)
                let x = CGFloat(t) * rect.width
                let wave = sin(t * 4.2 + seed) * 0.55 + sin(t * 9.1 + seed * 1.9) * 0.45
                let y = base + CGFloat(wave) * amp
                if i == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
            }
            return p
        }
    }

    private func ridge(w: CGFloat, h: CGFloat, base: CGFloat, amp: CGFloat, seed: Double,
                       fill: Color, rim: Double) -> some View {
        ZStack {
            RidgeShape(base: base, amp: amp, seed: seed, height: h + 2)
                .fill(fill)
            RidgeLine(base: base, amp: amp, seed: seed)
                .stroke(season.sun.opacity(rim), lineWidth: 1.1)
                .blur(radius: 0.3)
        }
    }

    private func road(w: CGFloat, h: CGFloat, horizon: CGFloat) -> some View {
        ZStack {
            Path { p in
                p.move(to: CGPoint(x: w * 0.5 - w * 0.46, y: h))
                p.addLine(to: CGPoint(x: w * 0.5 + w * 0.46, y: h))
                p.addLine(to: CGPoint(x: w * 0.5 + 10, y: horizon))
                p.addLine(to: CGPoint(x: w * 0.5 - 10, y: horizon))
                p.closeSubpath()
            }
            .fill(LinearGradient(colors: [Color.black.opacity(0.55), Color.black.opacity(0.85)],
                                 startPoint: .top, endPoint: .bottom))

            Path { p in
                p.move(to: CGPoint(x: w * 0.5, y: horizon + 1))
                p.addLine(to: CGPoint(x: w * 0.5, y: h))
            }
            .stroke(Color.white.opacity(0.16),
                    style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [14, 22]))

            Path { p in
                p.move(to: CGPoint(x: w * 0.5 - 10, y: horizon))
                p.addLine(to: CGPoint(x: w * 0.5 - w * 0.46, y: h))
                p.move(to: CGPoint(x: w * 0.5 + 10, y: horizon))
                p.addLine(to: CGPoint(x: w * 0.5 + w * 0.46, y: h))
            }
            .stroke(Color.white.opacity(0.10), lineWidth: 1.5)
        }
    }

    private func ground(w: CGFloat, h: CGFloat) -> some View {
        ZStack {
            Path { p in
                p.move(to: CGPoint(x: 0, y: h))
                p.addLine(to: CGPoint(x: 0, y: h * 0.90))
                p.addQuadCurve(to: CGPoint(x: w * 0.30, y: h * 0.94),
                               control: CGPoint(x: w * 0.15, y: h * 0.90))
                p.addLine(to: CGPoint(x: w * 0.5, y: h))
                p.closeSubpath()
            }
            .fill(Color.black.opacity(0.55))

            Path { p in
                p.move(to: CGPoint(x: w, y: h))
                p.addLine(to: CGPoint(x: w, y: h * 0.89))
                p.addQuadCurve(to: CGPoint(x: w * 0.68, y: h * 0.95),
                               control: CGPoint(x: w * 0.86, y: h * 0.89))
                p.addLine(to: CGPoint(x: w * 0.5, y: h))
                p.closeSubpath()
            }
            .fill(Color.black.opacity(0.62))
        }
    }
}

struct Particles: View {
    let kind: Season

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                for i in 0..<40 {
                    let seed = Double(i) * 12.9898 + Double(kind.rawValue.count) * 3.1
                    let baseX = (sin(seed) * 0.5 + 0.5) * size.width
                    let speed = 18.0 + (cos(seed) * 0.5 + 0.5) * 40.0
                    let drift = sin(t * 0.5 + seed) * 16.0
                    let y = (t * speed + seed * 137).truncatingRemainder(dividingBy: size.height + 20) - 10
                    let radius = 0.9 + (sin(seed * 3.0) * 0.5 + 0.5) * 1.8
                    var color = Color.white.opacity(0.28)
                    switch kind {
                    case .autumn: color = Color(red: 1.0, green: 0.62, blue: 0.24).opacity(0.40)
                    case .spring: color = Color(red: 1.0, green: 0.75, blue: 0.85).opacity(0.36)
                    case .summer: color = Color(red: 1.0, green: 0.95, blue: 0.75).opacity(0.24)
                    case .winter: color = Color.white.opacity(0.45)
                    }
                    ctx.fill(Path(ellipseIn: CGRect(x: baseX + drift, y: y, width: radius * 2, height: radius * 2)),
                             with: .color(color))
                }
            }
        }
        .allowsHitTesting(false)
    }
}
