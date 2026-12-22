import SwiftUI

/// Sylwetka myszy z wyciętą rolką. Proporcje 0,64 : 1.
struct MouseShape: Shape {
    func path(in rect: CGRect) -> Path {
        let h = min(rect.height, rect.width / 0.64), w = h * 0.64
        let body = CGRect(x: rect.midX - w / 2, y: rect.midY - h / 2, width: w, height: h)
        let wheel = CGRect(x: rect.midX - h * 0.055, y: body.minY + h * 0.17, width: h * 0.11, height: h * 0.27)
        return Path(roundedRect: body, cornerRadius: w / 2)
            .subtracting(Path(roundedRect: wheel, cornerRadius: h * 0.055))
    }
}

/// Ikona aplikacji; ten sam widok służy do wygenerowania pliku .icns.
struct NuboIcon: View {
    let size: Double

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)
        ZStack {
            LinearGradient(colors: [Color(red: 0.31, green: 0.72, blue: 0.98), Color(red: 0.36, green: 0.42, blue: 0.96),
                                    Color(red: 0.55, green: 0.30, blue: 0.93)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            // Smuga: mysz płynnie zsuwa się w dół.
            ForEach([3, 2, 1], id: \.self) { step in
                Capsule().fill(.white.opacity(0.36 - 0.09 * Double(step)))
                    .frame(width: size * 0.352, height: size * 0.55)
                    .offset(y: size * (0.13 - 0.1215 * Double(step)))
            }
            ZStack {
                // Rolka prześwituje przez wycięcie.
                Capsule().fill(Color(red: 0.24, green: 0.40, blue: 0.97))
                    .frame(width: size * 0.083, height: size * 0.17)
                    .offset(y: -size * 0.107)
                MouseShape().fill(LinearGradient(colors: [.white, Color(red: 0.88, green: 0.92, blue: 1)], startPoint: .top, endPoint: .bottom))
            }
            .frame(width: size * 0.352, height: size * 0.55)
            .shadow(color: Color(red: 0.10, green: 0.08, blue: 0.40).opacity(0.35), radius: size * 0.03, y: size * 0.015)
            .offset(y: size * 0.13)
        }
        .frame(width: size, height: size)
        .clipShape(shape)
        .overlay(shape.strokeBorder(.white.opacity(0.28), lineWidth: size * 0.006))
        .accessibilityHidden(true)
    }
}
