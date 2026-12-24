import SwiftUI
import WeatherDockCore

/// A lightweight, decorative weather layer. Geometry is deterministic; accessibility modes show a still frame.
struct WeatherMotion: View {
    let theme: ThemePreset
    var isActive = true
    var desktopPanel = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.scenePhase) private var scenePhase
    @State private var visible = false

    private var paused: Bool {
        !isActive || reduceMotion || reduceTransparency || !visible || (!desktopPanel && scenePhase == .background)
    }

    var body: some View {
        Group {
            if paused {
                weatherCanvas(time: 0)
            } else {
                // A nonactivating NSPanel can lack the animation schedule's display cadence.
                TimelineView(.periodic(from: .now, by: 1.0 / 30.0)) { timeline in
                    weatherCanvas(time: timeline.date.timeIntervalSinceReferenceDate)
                }
            }
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { visible = true }
        .onDisappear { visible = false }
    }

    private func weatherCanvas(time: Double) -> some View {
        Canvas(rendersAsynchronously: true) { context, size in
            draw(context: &context, size: size, time: time)
        }
    }

    private func draw(context: inout GraphicsContext, size: CGSize, time: Double) {
        guard size.width > 0, size.height > 0 else { return }
        switch theme {
        case .rain, .storm:
            rain(context: &context, size: size, time: time)
        case .snow, .winter:
            snow(context: &context, size: size, time: time)
        case .cloud, .fog:
            clouds(context: &context, size: size, time: time)
        case .midnight:
            stars(context: &context, size: size, time: time)
        case .spring, .autumn:
            leaves(context: &context, size: size, time: time)
        case .dawn, .daylight, .sunset, .summer:
            sunlight(context: &context, size: size, time: time)
        }
    }

    private func rain(context: inout GraphicsContext, size: CGSize, time: Double) {
        let storm = theme == .storm
        let count = storm ? 76 : 58
        let wind = storm ? 0.38 : 0.22
        if storm {
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                Gradient(colors: [.indigo.opacity(0.18), .clear]), startPoint: .zero,
                endPoint: CGPoint(x: size.width * 0.6, y: size.height)))
        }
        for index in 0..<count {
            let depth = unit(index, 3)
            let speed = (storm ? 180.0 : 108.0) + depth * 95
            let travel = time * speed
            let y = wrapped(unit(index, 7) * (size.height + 36) + travel, size.height + 36) - 18
            let x = wrapped(unit(index, 11) * (size.width + 80) - travel * wind, size.width + 80) - 40
            let length = 5 + depth * (storm ? 21 : 16)
            var path = Path()
            path.move(to: CGPoint(x: x + length * wind, y: y))
            path.addLine(to: CGPoint(x: x, y: y + length))
            context.stroke(path, with: .color(Color(red: 0.05, green: 0.18, blue: 0.29).opacity(0.35 + depth * 0.3)), style: StrokeStyle(lineWidth: 1.5 + depth * 1.8, lineCap: .round))
            context.stroke(path, with: .linearGradient(
                Gradient(colors: [.cyan.opacity(0.12), .white.opacity(0.76 + depth * 0.24)]),
                startPoint: CGPoint(x: x + length * wind, y: y), endPoint: CGPoint(x: x, y: y + length)),
                style: StrokeStyle(lineWidth: 0.8 + depth * 1.2, lineCap: .round))
        }
        // Staggered elliptical impacts suggest a wet surface without covering app icons.
        for index in 0..<8 {
            let phase = wrapped(time * (storm ? 0.9 : 0.6) + unit(index, 83), 1)
            let width = 2 + phase * (10 + unit(index, 89) * 12)
            let x = unit(index, 97) * size.width
            let y = size.height * (0.86 + unit(index, 101) * 0.11)
            let ripple = CGRect(x: x - width / 2, y: y - width * 0.09, width: width, height: width * 0.18)
            context.stroke(Path(ellipseIn: ripple), with: .color(.white.opacity((1 - phase) * 0.22)), lineWidth: 0.6)
        }
    }

    private func snow(context: inout GraphicsContext, size: CGSize, time: Double) {
        for index in 0..<60 {
            let depth = unit(index, 5)
            let y = wrapped(unit(index, 13) * (size.height + 16) + time * (13 + depth * 26), size.height + 16) - 8
            let drift = sin(time * (0.16 + depth * 0.15) + Double(index)) * (5 + depth * 13)
            let x = wrapped(unit(index, 17) * size.width + time * (1 + depth * 2) + drift, size.width)
            let radius = 0.8 + depth * 2.3
            let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: rect.insetBy(dx: -0.7, dy: -0.7)), with: .color(.blue.opacity(0.3)))
            context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.65 + depth * 0.35)))
            if depth > 0.65 {
                var crystal = context
                crystal.translateBy(x: x, y: y)
                crystal.rotate(by: .radians(time * 0.14 + Double(index)))
                var arms = Path()
                for arm in 0..<3 {
                    let angle = Double(arm) * .pi / 3
                    arms.move(to: CGPoint(x: cos(angle) * radius * 1.6, y: sin(angle) * radius * 1.6))
                    arms.addLine(to: CGPoint(x: -cos(angle) * radius * 1.6, y: -sin(angle) * radius * 1.6))
                }
                crystal.stroke(arms, with: .color(.white.opacity(0.9)), lineWidth: 0.75)
            }
        }
    }

    private func clouds(context: inout GraphicsContext, size: CGSize, time: Double) {
        let fog = theme == .fog
        for index in 0..<6 {
            let width = size.width * (fog ? 0.45 : 0.25) + unit(index, 19) * size.width * 0.2
            let speed = (fog ? 8.0 : 13.0) + Double(index) * 1.3
            let x = wrapped(unit(index, 23) * (size.width + width) + time * speed, size.width + width) - width
            let y = size.height * (fog ? 0.55 + unit(index, 29) * 0.35 : 0.15 + unit(index, 29) * 0.65)
            for lobe in 0..<3 {
                var mist = context
                mist.translateBy(x: x + width * Double(lobe) * 0.22, y: y + sin(Double(index + lobe)) * size.height * 0.04)
                mist.scaleBy(x: 1, y: (fog ? 0.15 : 0.42) * size.height / max(width * 0.4, 1))
                let radius = width * 0.4
                mist.fill(Path(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)), with: .radialGradient(
                    Gradient(colors: [.white.opacity(fog ? 0.28 : 0.38), .white.opacity(fog ? 0.12 : 0.18), .white.opacity(0)]),
                    center: .zero, startRadius: 0, endRadius: radius))
            }
        }
    }

    private func stars(context: inout GraphicsContext, size: CGSize, time: Double) {
        for index in 0..<28 {
            let x = unit(index, 31) * size.width
            let y = unit(index, 37) * size.height
            let radius = 0.6 + unit(index, 41) * 1.1
            let opacity = 0.25 + unit(index, 43) * 0.3 + sin(time * 0.35 + Double(index)) * 0.05
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: radius * 2, height: radius * 2)), with: .color(.white.opacity(opacity)))
        }
    }

    private func leaves(context: inout GraphicsContext, size: CGSize, time: Double) {
        for index in 0..<14 {
            let y = wrapped(unit(index, 47) * (size.height + 16) + time * (3 + unit(index, 53) * 5), size.height + 16) - 8
            let x = wrapped(unit(index, 59) * size.width + sin(time * 0.25 + Double(index)) * 12, size.width)
            var particle = context
            particle.translateBy(x: x, y: y)
            particle.rotate(by: .radians(Double(index) + time * 0.12))
            let color: Color = theme == .autumn ? .orange : .white
            particle.fill(Path(ellipseIn: CGRect(x: -2, y: -4, width: 4, height: 8)), with: .color(color.opacity(0.28)))
        }
    }

    private func sunlight(context: inout GraphicsContext, size: CGSize, time: Double) {
        let center = CGPoint(x: size.width * (0.16 + sin(time * 0.12) * 0.025), y: size.height * 0.12)
        let radius = min(size.width * 0.32, size.height * 1.2)
        context.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)), with: .radialGradient(
            Gradient(colors: [.orange.opacity(0.38), .yellow.opacity(0)]), center: center, startRadius: 0, endRadius: radius
        ))
        for beam in 0..<5 {
            let angle = 0.18 + Double(beam) * 0.23 + sin(time * 0.25) * 0.06
            let length = max(size.width, size.height) * 1.2
            let spread = 0.018 + Double(beam % 2) * 0.012
            var ray = Path()
            ray.move(to: center)
            ray.addLine(to: CGPoint(x: center.x + cos(angle - spread) * length, y: center.y + sin(angle - spread) * length))
            ray.addLine(to: CGPoint(x: center.x + cos(angle + spread) * length, y: center.y + sin(angle + spread) * length))
            ray.closeSubpath()
            context.fill(ray, with: .linearGradient(Gradient(colors: [.yellow.opacity(0.22), .white.opacity(0)]), startPoint: center,
                endPoint: CGPoint(x: center.x + cos(angle) * length, y: center.y + sin(angle) * length)))
        }
        for index in 0..<32 {
            let x = wrapped(unit(index, 61) * size.width + time * (5 + unit(index, 67) * 5), size.width)
            let y = wrapped(unit(index, 71) * size.height - time * 4.5, size.height)
            let radius = 0.7 + unit(index, 73) * 1.3
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: radius * 2, height: radius * 2)), with: .color(.yellow.opacity(0.45 + unit(index, 79) * 0.35)))
        }
    }

    private func unit(_ index: Int, _ seed: Int) -> Double {
        let value = sin(Double((index + 1) * seed) * 12.9898) * 43_758.5453
        return value - floor(value)
    }

    private func wrapped(_ value: Double, _ limit: Double) -> Double {
        guard limit > 0 else { return 0 }
        return value - floor(value / limit) * limit
    }
}
