import ScrollCore
import SwiftUI

/// Wykres liczony tym samym silnikiem, który przewija: skoki rolki i gładki ruch.
struct MotionChart: View {
    let tuning: ScrollTuning

    private static let notches = [0.12, 0.52, 0.92, 1.32], length = 1.8

    var body: some View {
        Canvas { context, size in
            let total = Double(Self.notches.count) * tuning.pointsPerNotch
            let height = size.height * (0.35 + 0.65 * tuning.speed)
            func point(_ t: Double, _ distance: Double) -> CGPoint {
                CGPoint(x: t / Self.length * size.width, y: size.height - distance / total * height)
            }
            var steps = Path(), curve = Path()
            var glide = AxisGlide()
            var distance = 0.0, next = 0
            steps.move(to: point(0, 0)); curve.move(to: point(0, 0))
            let dt = 1.0 / 120
            for i in 1...Int(Self.length / dt) {
                let t = Double(i) * dt
                if next < Self.notches.count, t >= Self.notches[next] {
                    steps.addLine(to: point(t, Double(next) * tuning.pointsPerNotch))
                    next += 1
                    steps.addLine(to: point(t, Double(next) * tuning.pointsPerNotch))
                    glide.addNotches(1, at: t, tuning: tuning)
                }
                distance += Double(glide.advance(by: dt))
                curve.addLine(to: point(t, min(distance, total)))
            }
            steps.addLine(to: point(Self.length, total))
            context.stroke(steps, with: .color(.primary.opacity(0.35)), style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
            context.stroke(curve, with: .color(.nubo), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
        }
        .padding(.vertical, 4)
        .accessibilityLabel("Wykres ruchu: skoki rolki i płynny ruch NuboScroll")
    }
}
