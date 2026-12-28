import AppKit
import QuartzCore
import ScrollCore
import os

/// Przechwytuje skoki rolki i zamienia je na płynny ruch.
/// Zdarzenia i klatki obsługuje osobny wątek, żeby okna aplikacji nie zacinały przewijania.
final class ScrollEngine: NSObject {
    private struct Shared {
        var tuning = ScrollTuning()
        var excluded: Set<String> = []
        var reversed = false
        var needsLinkRebuild = false
    }

    private static let marker: Int64 = 0x4E55_424F   // "NUBO"
    private let shared = OSAllocatedUnfairLock(initialState: Shared())

    // Tylko wątek główny.
    private var thread: Thread?
    private(set) var isRunning = false

    // Tylko wątek przewijania (po starcie).
    private var runLoop: CFRunLoop?
    private var tap: CFMachPort?
    private var tapSource: CFRunLoopSource?
    private var link: CADisplayLink?
    private var vertical = AxisGlide()
    private var horizontal = AxisGlide()
    private var pointer = AppUnderPointer()
    private var lastFrame: CFTimeInterval = 0
    private var lastTick: CFTimeInterval = 0
    private let eventSource = CGEventSource(stateID: .hidSystemState)

    var tuning: ScrollTuning {
        get { shared.withLock { $0.tuning } }
        set { shared.withLock { $0.tuning = newValue } }
    }
    /// Kierunek przeciwny do ustawionego w systemie.
    var reversed: Bool {
        get { shared.withLock { $0.reversed } }
        set { shared.withLock { $0.reversed = newValue } }
    }
    var excluded: Set<String> {
        get { shared.withLock { $0.excluded } }
        set {
            shared.withLock { $0.excluded = newValue }
            onScrollThread { [self] in pointer.forget() }
        }
    }

    override init() {
        super.init()
        NotificationCenter.default.addObserver(
            self, selector: #selector(displaysChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(displaysChanged),
            name: NSWorkspace.didWakeNotification, object: nil)
    }

    // MARK: Start i stop (wątek główny)

    @discardableResult
    func start() -> Bool {
        if isRunning { return true }
        guard Access.granted else { return false }
        let callback: CGEventTapCallBack = { _, type, event, info in
            Unmanaged<ScrollEngine>.fromOpaque(info!).takeUnretainedValue().handle(type, event)
        }
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: 1 << CGEventType.scrollWheel.rawValue,
            callback: callback, userInfo: Unmanaged.passUnretained(self).toOpaque())
        else { return false }

        self.tap = tap
        let source = CFMachPortCreateRunLoopSource(nil, tap, 0)
        tapSource = source
        let ready = DispatchSemaphore(value: 0)
        let thread = Thread { [self] in
            runLoop = CFRunLoopGetCurrent()
            CFRunLoopAddSource(runLoop, source, .commonModes)
            ready.signal()
            CFRunLoopRun()
        }
        thread.name = "NuboScroll"
        thread.qualityOfService = .userInteractive
        thread.start()
        ready.wait()
        self.thread = thread
        isRunning = true
        displaysChanged()
        return true
    }

    func stop() {
        guard isRunning, let loop = runLoop else { return }
        isRunning = false
        let done = DispatchSemaphore(value: 0)
        onScrollThread { [self] in
            if let tap { CGEvent.tapEnable(tap: tap, enable: false); CFMachPortInvalidate(tap) }
            tap = nil; tapSource = nil
            link?.invalidate(); link = nil
            halt()
            done.signal()
            CFRunLoopStop(loop)
        }
        _ = done.wait(timeout: .now() + 1)
        runLoop = nil
        thread = nil
    }

    @objc private func displaysChanged() {
        guard isRunning,
              let screen = NSScreen.screens.max(by: { $0.maximumFramesPerSecond < $1.maximumFramesPerSecond })
        else { return }
        let fresh = screen.displayLink(target: self, selector: #selector(tick(_:)))
        fresh.isPaused = true
        shared.withLock { $0.needsLinkRebuild = false }
        onScrollThread { [self] in
            link?.invalidate()
            halt()
            fresh.add(to: .current, forMode: .common)
            link = fresh
        }
    }

    private func onScrollThread(_ work: @escaping () -> Void) {
        guard let loop = runLoop else { return }
        CFRunLoopPerformBlock(loop, CFRunLoopMode.commonModes.rawValue, work)
        CFRunLoopWakeUp(loop)
    }

    // MARK: Zdarzenia (wątek przewijania)

    private func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            halt()
            if let tap, Access.granted { CGEvent.tapEnable(tap: tap, enable: true) }
            return pass
        }
        guard type == .scrollWheel,
              event.getIntegerValueField(.eventSourceUserData) != Self.marker else { return pass }

        let continuous = event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0
        if continuous { return pass }      // gładzik i Magic Mouse bez zmian
        let reversed = self.reversed
        let y = reading(event, raw: 178, lines: .scrollWheelEventDeltaAxis1, fixed: .scrollWheelEventFixedPtDeltaAxis1).notches(reversed: reversed)
        let x = reading(event, raw: 177, lines: .scrollWheelEventDeltaAxis2, fixed: .scrollWheelEventFixedPtDeltaAxis2).notches(reversed: reversed)

        // Option = zwykła rolka; Control i Command to skróty powiększania.
        let flags = event.flags
        if !flags.isDisjoint(with: [.maskAlternate, .maskControl, .maskCommand]) {
            halt()
            return pass
        }
        guard x != 0 || y != 0, let link else { return pass }

        let now = CACurrentMediaTime()
        let excluded = self.excluded
        if !excluded.isEmpty, pointer.isExcluded(event, now: now, excluded: excluded) {
            halt()
            return pass
        }
        // Zegar ekranu stanął (np. po uśpieniu): nie blokuj rolki, odbuduj zegar.
        if !link.isPaused, now - lastTick > 0.3 {
            halt()
            let ask = shared.withLock { s -> Bool in
                defer { s.needsLinkRebuild = true }
                return !s.needsLinkRebuild
            }
            if ask { DispatchQueue.main.async { [weak self] in self?.displaysChanged() } }
            return pass
        }

        let tuning = self.tuning
        if flags.contains(.maskShift), x == 0 {
            horizontal.addNotches(y, at: now, tuning: tuning)
        } else {
            vertical.addNotches(y, at: now, tuning: tuning)
            horizontal.addNotches(x, at: now, tuning: tuning)
        }
        if link.isPaused {
            lastFrame = 0
            lastTick = now
            link.isPaused = false
        }
        return nil
    }

    private func reading(_ e: CGEvent, raw: UInt32, lines: CGEventField, fixed: CGEventField) -> WheelReading {
        WheelReading(raw: e.getIntegerValueField(CGEventField(rawValue: raw)!),
                     lines: e.getIntegerValueField(lines), fixed: e.getDoubleValueField(fixed))
    }

    @objc private func tick(_ link: CADisplayLink) {
        lastTick = CACurrentMediaTime()
        let dt = lastFrame == 0 ? link.duration : min(link.timestamp - lastFrame, 0.1)
        lastFrame = link.timestamp
        let y = vertical.advance(by: dt), x = horizontal.advance(by: dt)
        if x != 0 || y != 0 { post(x: x, y: y) }
        if !vertical.isActive && !horizontal.isActive { link.isPaused = true }
    }

    private func post(x: Int, y: Int) {
        guard let event = CGEvent(
            scrollWheelEvent2Source: eventSource, units: .pixel, wheelCount: 2,
            wheel1: Int32(y), wheel2: Int32(x), wheel3: 0) else { return }
        event.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        event.setIntegerValueField(.eventSourceUserData, value: Self.marker)
        event.flags = []                   // Shift jest już uwzględniony w osi
        event.post(tap: .cgSessionEventTap)
    }

    private func halt() {
        vertical.stop(); horizontal.stop()
        link?.isPaused = true
    }
}
