import Foundation

/// Ruch jednej osi: sprężyna tłumiona krytycznie, liczona dokładnie,
/// więc wynik nie zależy od częstotliwości odświeżania ekranu.
public struct AxisGlide: Sendable {
    static let maxBoost = 4.0          // dodatkowy dystans przy pełnym zakręceniu
    static let maxStretch = 0.8        // o tyle dłuższy ślizg przy pełnym zakręceniu

    private var remaining = 0.0
    private var velocity = 0.0
    private var carry = 0.0
    private var timeConstant = 0.07
    private var cadence = WheelCadence()

    public init() {}

    public var isActive: Bool { remaining != 0 }

    public mutating func stop() {
        remaining = 0; velocity = 0; carry = 0
    }

    public mutating func addNotches(_ notches: Double, at time: Double, tuning: ScrollTuning) {
        guard notches != 0 else { return }
        if remaining * notches < 0 { stop() }   // ruch w przeciwną stronę = hamulec
        let intensity = cadence.intensity(notches: notches, at: time)
        remaining += notches * tuning.pointsPerNotch * (1 + Self.maxBoost * intensity)
        timeConstant = tuning.timeConstant * (1 + Self.maxStretch * intensity)
    }

    /// Przesuwa ruch o `dt` sekund i zwraca pełne punkty do wysłania.
    public mutating func advance(by dt: Double) -> Int {
        guard isActive, dt > 0 else { return 0 }
        // Sztywność na tyle duża, by nigdy nie przelecieć celu.
        let omega = max(1 / timeConstant, velocity / remaining)
        let decay = exp(-omega * dt)
        let b = velocity - omega * remaining
        let next = (remaining - b * dt) * decay
        let moved: Double
        if next * remaining <= 0 || abs(next) < 0.5 {
            moved = remaining
            remaining = 0; velocity = 0
        } else {
            moved = remaining - next
            velocity = (velocity - b * omega * dt) * decay
            remaining = next
        }
        carry += moved
        let whole = isActive ? carry.rounded(.towardZero) : carry.rounded()
        carry = isActive ? carry - whole : 0
        return Int(whole)
    }
}
