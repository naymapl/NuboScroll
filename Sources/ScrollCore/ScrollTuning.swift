import Foundation

/// Ustawienia użytkownika (oba suwaki 0...1) przeliczone na wielkości fizyczne.
public struct ScrollTuning: Equatable, Sendable {
    public var speed: Double
    public var smoothness: Double

    public init(speed: Double = 0.5, smoothness: Double = 0.5) {
        self.speed = min(max(speed, 0), 1)
        self.smoothness = min(max(smoothness, 0), 1)
    }

    /// Punkty na jeden ząbek przy wolnym kręceniu: 20...200.
    public var pointsPerNotch: Double { 20 * pow(10, speed) }

    /// Stała czasowa ruchu w sekundach: 0,02...0,12.
    public var timeConstant: Double { 0.02 + 0.10 * smoothness }
}

/// Rozpoznaje tempo ruchu ręki: 0 = pojedyncze ząbki, 1 = szybkie zakręcenie.
public struct WheelCadence: Sendable {
    static let slow = 0.110, fast = 0.018, burstGap = 0.30

    private var lastTime: Double?
    private var direction = 0.0
    private var interval = WheelCadence.slow

    public init() {}

    public mutating func intensity(notches: Double, at time: Double) -> Double {
        let sign = notches < 0 ? -1.0 : 1.0
        defer { lastTime = time; direction = sign }
        guard let last = lastTime, sign == direction, time - last < Self.burstGap else {
            interval = Self.slow
            return 0
        }
        let measured = max(time - last, 0.001) / max(abs(notches), 1)
        // Wygładzenie, żeby jeden nierówny ząbek nie powodował skoku.
        interval += (min(measured, Self.slow) - interval) * 0.4
        let x = min(max((Self.slow - interval) / (Self.slow - Self.fast), 0), 1)
        return x * x * (3 - 2 * x)
    }
}
