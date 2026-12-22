import AppKit

/// Ustala, do której aplikacji trafia rolka. Używane tylko, gdy są wyjątki,
/// i tylko na początku serii ruchów albo po przesunięciu kursora.
struct AppUnderPointer {
    private var bundleIDs: [pid_t: String] = [:]
    private var lastTime: CFTimeInterval = -1
    private var lastPoint = CGPoint.zero
    private var lastResult = false

    mutating func isExcluded(_ event: CGEvent, now: CFTimeInterval, excluded: Set<String>) -> Bool {
        let point = event.location
        defer { lastTime = now }
        if now - lastTime < 0.3, hypot(point.x - lastPoint.x, point.y - lastPoint.y) < 20 { return lastResult }
        lastPoint = point
        lastResult = bundleID(event, at: point).map(excluded.contains) ?? false
        return lastResult
    }

    mutating func forget() { lastTime = -1; bundleIDs.removeAll() }

    private mutating func bundleID(_ event: CGEvent, at point: CGPoint) -> String? {
        let target = pid_t(event.getIntegerValueField(.eventTargetUnixProcessID))
        guard let pid = target > 0 ? target : owner(at: point) else { return nil }
        if let known = bundleIDs[pid] { return known }
        let id = NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
        if let id { bundleIDs[pid] = id }
        return id
    }

    private func owner(at point: CGPoint) -> pid_t? {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[CFString: Any]] else { return nil }
        for window in list {
            // Zwykłe okna i panele; pomija Dock, pasek menu i nakładki na cały ekran.
            guard let layer = window[kCGWindowLayer] as? Int, (0..<20).contains(layer),
                  (window[kCGWindowAlpha] as? Double ?? 1) > 0.01,
                  let bounds = window[kCGWindowBounds] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: bounds), rect.contains(point)
            else { continue }
            return window[kCGWindowOwnerPID] as? pid_t
        }
        return nil
    }
}
