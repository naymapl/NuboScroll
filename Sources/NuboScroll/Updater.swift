import AppKit
import SwiftUI
import UpdateCore

/// Raz dziennie sprawdza wydania na GitHubie i za zgodą użytkownika instaluje nowszą wersję.
@MainActor
final class Updater: ObservableObject {
    enum Phase: Equatable {
        case idle, checking, upToDate, offer(Release), working(String), failed(String)
    }

    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    private static let feed = URL(string: "https://api.github.com/repos/naymapl/NuboScroll/releases/latest")!
    private static let archiveName = "NuboScroll.zip"

    @Published private(set) var phase = Phase.idle {
        didSet {
            // Każdy etap ma inną wysokość: okno rośnie od środka, a nie w dół.
            guard phase != oldValue, let window else { return }
            let middle = CGPoint(x: window.frame.midX, y: window.frame.midY)
            DispatchQueue.main.async { [weak self] in self?.window?.fitContent(around: middle) }
        }
    }
    @Published var automatic: Bool { didSet { defaults.set(automatic, forKey: "autoUpdateCheck") } }

    private let defaults = UserDefaults.standard
    private var window: NSWindow?
    private var timer: Timer?

    init() {
        defaults.register(defaults: ["autoUpdateCheck": true])
        automatic = defaults.bool(forKey: "autoUpdateCheck")
    }

    func start() {
        let timer = Timer(timeInterval: 3600, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkIfDue() }
        }
        timer.tolerance = 600
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        checkIfDue()
    }

    private func checkIfDue() {
        let last = defaults.object(forKey: "lastUpdateCheck") as? Date ?? .distantPast
        guard automatic, Date().timeIntervalSince(last) > 24 * 3600 else { return }
        check(byUser: false)
    }

    func check(byUser: Bool) {
        switch phase {
        case .checking, .working: if byUser { showWindow() }; return
        case .offer: if !byUser { return }
        default: break
        }
        phase = .checking
        if byUser { showWindow() }
        Task {
            do {
                let release = try await fetch()
                defaults.set(Date(), forKey: "lastUpdateCheck")
                guard Release.isNewer(release.version, than: Self.version) else { phase = .upToDate; return }
                if !byUser, defaults.string(forKey: "skippedUpdate") == release.version { phase = .idle; return }
                phase = .offer(release)
                showWindow()
            } catch {
                phase = byUser ? .failed(error.localizedDescription) : .idle
            }
        }
    }

    private func fetch() async throws -> Release {
        var request = URLRequest(url: Self.feed, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("NuboScroll/\(Self.version)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        try Self.requireOK(response)
        return try Release(json: data, assetName: Self.archiveName)
    }

    func install(_ release: Release) {
        phase = .working(String(localized: "Pobieranie…"))
        Task {
            let files = FileManager.default
            let folder = files.temporaryDirectory.appendingPathComponent("NuboScroll-\(UUID().uuidString)")
            do {
                try files.createDirectory(at: folder, withIntermediateDirectories: true)
                let (download, response) = try await URLSession.shared.download(from: release.archive)
                try Self.requireOK(response)
                let archive = folder.appendingPathComponent(Self.archiveName)
                try files.moveItem(at: download, to: archive)
                phase = .working(String(localized: "Sprawdzanie i instalowanie…"))
                let current = Bundle.main.bundleURL
                try await Task.detached {
                    let app = try Installer.unpack(archive, release: release, replacing: current, in: folder)
                    try Installer.replace(current, with: app, backup: folder.appendingPathComponent("previous.app"))
                }.value
                relaunch(removing: folder)
            } catch {
                try? files.removeItem(at: folder)
                phase = .failed(error.localizedDescription)
            }
        }
    }

    /// Uruchamia nową wersję, gdy ta się zakończy.
    private func relaunch(removing folder: URL) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; rm -rf \"$3\"; /usr/bin/open \"$2\"", "sh",
                             "\(ProcessInfo.processInfo.processIdentifier)", Bundle.main.bundleURL.path, folder.path]
        do { try process.run() } catch {
            phase = .failed(String(localized: "Aktualizacja jest gotowa. Uruchom NuboScroll ponownie."))
            return
        }
        NSApp.terminate(nil)
    }

    func skip(_ release: Release) { defaults.set(release.version, forKey: "skippedUpdate"); close() }

    func close() {
        window?.orderOut(nil)
        window = nil
        if case .working = phase { return }
        phase = .idle
    }

    private static func requireOK(_ response: URLResponse) throws {
        guard let status = (response as? HTTPURLResponse)?.statusCode, status != 200 else { return }
        throw UpdateError(String(localized: "GitHub odpowiedział błędem \(status). Spróbuj później."))
    }

    private func showWindow() {
        if window == nil {
            let hosting = NSHostingController(rootView: UpdateView(updater: self))
            let w = NSWindow(contentViewController: hosting)
            w.title = String(localized: "Aktualizacja NuboScroll")
            w.styleMask = [.titled, .fullSizeContentView]
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isMovableByWindowBackground = true
            w.isReleasedWhenClosed = false
            w.fitContent()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

struct UpdateView: View {
    @ObservedObject var updater: Updater

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                NuboIcon(size: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 16, weight: .bold))
                    Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if busy { ProgressView().controlSize(.small) }
            }
            if case .offer(let release) = updater.phase {
                ScrollView {
                    Text(Self.styled(release.notes)).font(.system(size: 12)).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(12)
                }
                .frame(height: 150)
                .background(Color.nuboInset, in: .rect(cornerRadius: 12, style: .continuous))
                HStack(spacing: 8) {
                    Button("Pomiń tę wersję") { updater.skip(release) }.buttonStyle(PillButtonStyle())
                    Spacer()
                    Button("Później") { updater.close() }.buttonStyle(PillButtonStyle()).keyboardShortcut(.cancelAction)
                    Button("Zainstaluj") { updater.install(release) }
                        .buttonStyle(PillButtonStyle(prominent: true)).keyboardShortcut(.defaultAction)
                }
            } else if !busy {
                HStack {
                    Spacer()
                    Button("OK") { updater.close() }
                        .buttonStyle(PillButtonStyle(prominent: true)).keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(20)
        .frame(width: 420)
        .background(Color.nuboCard)
        .ignoresSafeArea()
    }

    private var busy: Bool {
        switch updater.phase { case .checking, .working: true; default: false }
    }

    private var title: String {
        switch updater.phase {
        case .idle, .checking: String(localized: "Sprawdzanie aktualizacji")
        case .upToDate: String(localized: "Masz najnowszą wersję")
        case .offer(let release): String(localized: "NuboScroll \(release.version) jest gotowy")
        case .working: String(localized: "Aktualizowanie")
        case .failed: String(localized: "Nie udało się")
        }
    }

    private var subtitle: String {
        switch updater.phase {
        case .idle, .checking: String(localized: "Łączenie z GitHubem…")
        case .upToDate: "NuboScroll \(Updater.version)"
        case .offer: String(localized: "Masz wersję \(Updater.version). Program sam uruchomi się ponownie.")
        case .working(let step): step
        case .failed(let reason): reason
        }
    }

    /// Prosty Markdown z opisu wydania: nagłówki, listy i pogrubienia.
    private static func styled(_ notes: String) -> AttributedString {
        let lines = notes.components(separatedBy: "\n").map { line -> AttributedString in
            var text = line, heading = false
            if let mark = text.range(of: #"^#+\s*"#, options: .regularExpression) { text.removeSubrange(mark); heading = true }
            if text.hasPrefix("- ") { text = "•  " + text.dropFirst(2) }
            var result = (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
                ?? AttributedString(text)
            if heading { result.font = .system(size: 13, weight: .semibold) }
            return result
        }
        return lines.reduce(into: AttributedString()) { $0 += ($0.characters.isEmpty ? $1 : AttributedString("\n") + $1) }
    }
}
