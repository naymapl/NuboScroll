import AppKit
import ScrollCore
import ServiceManagement
import UniformTypeIdentifiers

struct Preset: Identifiable {
    let id, name: String
    let speed, smoothness: Double

    static let all = [
        Preset(id: "precise", name: String(localized: "Precyzyjny"), speed: 0.35, smoothness: 0.25),
        Preset(id: "balanced", name: String(localized: "Zrównoważony"), speed: 0.5, smoothness: 0.5),
        Preset(id: "silky", name: String(localized: "Jedwabisty"), speed: 0.6, smoothness: 0.85),
    ]
}

struct ExcludedApp: Identifiable {
    let id: String
    let name: String
    let icon: NSImage

    init(bundleID: String) {
        id = bundleID
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
            icon = NSWorkspace.shared.icon(forFile: url.path)
        } else {
            name = bundleID
            icon = NSWorkspace.shared.icon(for: .applicationBundle)
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    enum Status { case active, off, needsAccess, failed }

    @Published var enabled: Bool { didSet { defaults.set(enabled, forKey: "enabled"); refresh() } }
    @Published var speed: Double { didSet { defaults.set(speed, forKey: "speed"); applyTuning() } }
    @Published var smoothness: Double { didSet { defaults.set(smoothness, forKey: "smoothness"); applyTuning() } }
    @Published private(set) var natural = true
    @Published private(set) var excluded: [ExcludedApp] = []
    @Published private(set) var trusted = Access.granted
    @Published private(set) var running = false
    @Published private(set) var opensAtLogin = false
    @Published private(set) var loginNote: String?
    @Published var frontApp: NSRunningApplication?

    private let defaults: UserDefaults
    private let engine = ScrollEngine()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["enabled": true, "speed": 0.5, "smoothness": 0.5])
        enabled = defaults.bool(forKey: "enabled")
        speed = defaults.double(forKey: "speed")
        smoothness = defaults.double(forKey: "smoothness")
        excluded = (defaults.stringArray(forKey: "excluded") ?? []).map(ExcludedApp.init)
        engine.excluded = Set(excluded.map(\.id))
        applyTuning()
        refresh()
        // Rzadkie sprawdzanie, czy zgoda została nadana lub cofnięta.
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
    }

    var status: Status {
        if !trusted { return .needsAccess }
        if !enabled { return .off }
        return running ? .active : .failed
    }

    var tuning: ScrollTuning { ScrollTuning(speed: speed, smoothness: smoothness) }

    func refresh() {
        let now = Access.granted
        if trusted != now { trusted = now }
        refreshDirection()
        if enabled && now { engine.start() } else { engine.stop() }
        if running != engine.isRunning { running = engine.isRunning }
    }

    // MARK: Ruch

    func apply(_ preset: Preset) { speed = preset.speed; smoothness = preset.smoothness }

    func matches(_ preset: Preset) -> Bool {
        abs(preset.speed - speed) < 0.005 && abs(preset.smoothness - smoothness) < 0.005
    }

    private func applyTuning() { engine.tuning = tuning }

    // MARK: Kierunek

    /// Dopóki użytkownik sam nie wybierze, rolka ma kierunek z Ustawień systemowych.
    func setNatural(_ value: Bool) {
        defaults.set(value, forKey: "naturalDirection")
        refreshDirection()
    }

    private func refreshDirection() {
        let system = defaults.object(forKey: "com.apple.swipescrolldirection") as? Bool ?? true
        let wanted = defaults.object(forKey: "naturalDirection") as? Bool ?? system
        if natural != wanted { natural = wanted }
        engine.reversed = wanted != system
    }

    // MARK: Wyjątki

    func isExcluded(_ id: String) -> Bool { excluded.contains { $0.id == id } }

    func setExcluded(_ id: String, _ value: Bool) {
        if value, !isExcluded(id) { excluded.append(ExcludedApp(bundleID: id)) }
        if !value { excluded.removeAll { $0.id == id } }
        excluded.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        defaults.set(excluded.map(\.id), forKey: "excluded")
        engine.excluded = Set(excluded.map(\.id))
    }

    func chooseExcludedApps() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = true
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = String(localized: "Dodaj")
        panel.message = String(localized: "Wybierz aplikacje, w których rolka ma działać po staremu.")
        guard panel.runModal() == .OK else { return }
        for url in panel.urls {
            if let id = Bundle(url: url)?.bundleIdentifier { setExcluded(id, true) }
        }
    }

    // MARK: Start przy logowaniu

    func refreshLogin() {
        let status = SMAppService.mainApp.status
        opensAtLogin = status == .enabled || status == .requiresApproval
        loginNote = status == .requiresApproval ? String(localized: "Potwierdź w Ustawieniach systemowych.") : nil
    }

    func setOpensAtLogin(_ value: Bool) {
        do {
            if value { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            refreshLogin()
        } catch {
            refreshLogin()
            loginNote = String(localized: "Nie udało się: \(error.localizedDescription)")
        }
        if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }

    func requestAccess() { Access.request() }
}
