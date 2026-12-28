import Foundation

/// Odczyt rolki na jednej osi.
/// Surowa wartość mówi tylko, ile było ząbków. Kierunek bierzemy z wartości, którą dostają
/// zwykłe aplikacje, bo tylko ona na pewno uwzględnia systemowe „przewijanie naturalne”.
public struct WheelReading: Sendable {
    public var raw: Int64
    public var lines: Int64
    public var fixed: Double

    public init(raw: Int64, lines: Int64, fixed: Double) {
        self.raw = raw; self.lines = lines; self.fixed = fixed
    }

    /// Liczba ząbków bez systemowego przyspieszenia; `reversed` odwraca kierunek systemu.
    public func notches(reversed: Bool) -> Double {
        let delivered = lines != 0 ? Double(lines) : fixed
        guard delivered != 0 else { return 0 }
        let count = raw == 0 ? 1 : min(Double(raw.magnitude), 4)
        return (delivered > 0) == reversed ? -count : count
    }
}
