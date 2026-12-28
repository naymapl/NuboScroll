import XCTest
@testable import ScrollCore

final class ScrollCoreTests: XCTestCase {
    let tuning = ScrollTuning()

    func run(_ g: inout AxisGlide, hz: Double = 60) -> [Int] {
        var out: [Int] = []
        while g.isActive && out.count < 5000 { out.append(g.advance(by: 1 / hz)) }
        return out
    }

    func testSingleNotchLandsExactlyAtAnyRefreshRate() {
        for hz in [30.0, 60, 120, 144] {
            for sign in [1.0, -1.0] {
                var g = AxisGlide()
                g.addNotches(sign, at: 0, tuning: tuning)
                let frames = run(&g, hz: hz)
                XCTAssertEqual(frames.reduce(0, +), Int((sign * tuning.pointsPerNotch).rounded()))
                XCTAssertGreaterThan(frames.count, 5)
                XCTAssertTrue(frames.allSatisfy { Double($0) * sign >= 0 }, "ruch wstecz")
            }
        }
    }

    func testMotionStartsGently() {
        var g = AxisGlide()
        g.addNotches(1, at: 0, tuning: ScrollTuning(speed: 1, smoothness: 1))
        let frames = run(&g, hz: 120)
        XCTAssertLessThan(frames[0], frames.max()!)
    }

    func testFastSpinTravelsFurtherThanSlowNotches() {
        func distance(gap: Double) -> Int {
            var g = AxisGlide(), total = 0
            for i in 0..<10 {
                g.addNotches(1, at: Double(i) * gap, tuning: tuning)
                total += g.advance(by: gap)
            }
            return total + run(&g).reduce(0, +)
        }
        let slow = distance(gap: 0.25), fast = distance(gap: 0.015)
        XCTAssertEqual(Double(slow), 10 * tuning.pointsPerNotch, accuracy: 10)
        XCTAssertGreaterThan(fast, slow * 2)
    }

    func testReverseBrakesImmediately() {
        var g = AxisGlide()
        for i in 0..<10 { g.addNotches(1, at: Double(i) * 0.015, tuning: tuning); _ = g.advance(by: 0.015) }
        g.addNotches(-1, at: 0.16, tuning: tuning)
        let frames = run(&g)
        XCTAssertTrue(frames.allSatisfy { $0 <= 0 })
        XCTAssertEqual(frames.reduce(0, +), -Int(tuning.pointsPerNotch.rounded()))
    }

    func testDirectionFollowsDeliveredValueNotRaw() {
        for raw: Int64 in [2, -2] {
            XCTAssertEqual(WheelReading(raw: raw, lines: 1, fixed: 0.1).notches(reversed: false), 2)
            XCTAssertEqual(WheelReading(raw: raw, lines: -1, fixed: -0.1).notches(reversed: false), -2)
            XCTAssertEqual(WheelReading(raw: raw, lines: 1, fixed: 0.1).notches(reversed: true), -2)
            XCTAssertEqual(WheelReading(raw: raw, lines: 0, fixed: -0.1).notches(reversed: true), 2)
        }
    }

    func testReadingCountsNotches() {
        XCTAssertEqual(WheelReading(raw: 0, lines: 7, fixed: 7).notches(reversed: false), 1)
        XCTAssertEqual(WheelReading(raw: -9, lines: -30, fixed: -30).notches(reversed: false), -4)
        XCTAssertEqual(WheelReading(raw: 0, lines: 0, fixed: 0).notches(reversed: true), 0)
    }

    func testRandomInputNeverGoesBackwardsAndAlwaysStops() {
        var rng = SystemRandomNumberGenerator()
        for _ in 0..<300 {
            var g = AxisGlide(), t = 0.0
            let tune = ScrollTuning(speed: .random(in: 0...1, using: &rng), smoothness: .random(in: 0...1, using: &rng))
            for _ in 0..<40 {
                let gap = Double.random(in: 0.004...0.2, using: &rng); t += gap
                g.addNotches(1, at: t, tuning: tune)
                XCTAssertGreaterThanOrEqual(g.advance(by: gap), 0)
            }
            let tail = run(&g)
            XCTAssertTrue(tail.allSatisfy { $0 >= 0 })
            XCTAssertLessThan(tail.count, 300)
        }
    }
}
