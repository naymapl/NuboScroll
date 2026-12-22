import SwiftUI

extension Color {
    static let nubo = Color(red: 0.16, green: 0.42, blue: 1.0)
    static let nuboCanvas = dynamic(light: 0.976, dark: 0.105)
    static let nuboCard = dynamic(light: 1.0, dark: 0.150)
    static let nuboInset = dynamic(light: 0.965, dark: 0.118)
    static let nuboLine = Color.primary.opacity(0.09)

    private static func dynamic(light: Double, dark: Double) -> Color {
        Color(nsColor: NSColor(name: nil) {
            NSColor(white: $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light, alpha: 1)
        })
    }
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color.nuboCard, in: .rect(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.nuboLine))
    }
}

/// Własny przełącznik: w menu systemowe kontrolki są wyszarzone.
struct NuboToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 10) {
            configuration.label
            Spacer(minLength: 8)
            Capsule()
                .fill(configuration.isOn ? Color.nubo : Color.primary.opacity(0.18))
                .frame(width: 36, height: 21)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle().fill(.white).padding(2.5).shadow(color: .black.opacity(0.2), radius: 1, y: 0.5)
                }
                .animation(.snappy(duration: 0.18), value: configuration.isOn)
        }
        .contentShape(.rect)
        .onTapGesture { configuration.isOn.toggle() }
    }
}

struct NuboSlider: View {
    let title: String
    let value: String
    @Binding var position: Double

    var body: some View {
        VStack(spacing: 7) {
            HStack {
                Text(title)
                Spacer()
                Text(value).foregroundStyle(.secondary).monospacedDigit()
            }
            GeometryReader { geo in
                let knob = 18.0, span = geo.size.width - knob
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.10)).frame(height: 5)
                    Capsule().fill(Color.nubo).frame(width: knob / 2 + span * position, height: 5)
                    Circle().fill(.white)
                        .overlay(Circle().strokeBorder(.black.opacity(0.08)))
                        .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
                        .frame(width: knob, height: knob)
                        .offset(x: span * position)
                }
                .frame(maxHeight: .infinity)
                .contentShape(.rect)
                .gesture(DragGesture(minimumDistance: 0).onChanged {
                    position = min(max(($0.location.x - knob / 2) / span, 0), 1)
                })
            }
            .frame(height: 20)
        }
        .accessibilityRepresentation {
            Slider(value: $position, in: 0...1) { Text(title) }.accessibilityValue(value)
        }
    }
}

struct KeyCap: View {
    let text: String
    var body: some View {
        Text(text).font(.system(size: 12, weight: .medium))
            .padding(.horizontal, 7).frame(minWidth: 26, minHeight: 22)
            .background(Color.nuboInset, in: .rect(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.nuboLine))
    }
}

struct PillButtonStyle: ButtonStyle {
    var prominent = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .lineLimit(1)
            .padding(.horizontal, 12).frame(height: 27)
            .foregroundStyle(prominent ? Color.nuboCard : .primary)
            .background(prominent ? Color.primary : Color.primary.opacity(0.06), in: .capsule)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(.capsule)
    }
}
