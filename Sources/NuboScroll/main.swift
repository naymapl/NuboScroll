import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private let model = AppModel()
    private let updater = Updater()
    private var statusItem: NSStatusItem!
    private var window: NSWindow?
    private lazy var panel = NSHostingView(rootView: MenuView(model: model))

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = Self.menuBarImage
        let menu = NSMenu()
        menu.delegate = self
        let top = NSMenuItem()
        top.view = panel
        menu.addItem(top)
        menu.addItem(.separator())
        let settings = NSMenuItem(title: String(localized: "Ustawienia…"), action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self
        settings.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: nil)
        menu.addItem(settings)
        let update = NSMenuItem(title: String(localized: "Sprawdź aktualizacje…"), action: #selector(checkForUpdates), keyEquivalent: "")
        update.target = self
        update.image = NSImage(systemSymbolName: "arrow.down.circle", accessibilityDescription: nil)
        menu.addItem(update)
        let quit = NSMenuItem(title: String(localized: "Zakończ NuboScroll"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.image = NSImage(systemSymbolName: "power", accessibilityDescription: nil)
        menu.addItem(quit)
        statusItem.menu = menu
        if !model.trusted { showSettings() }
        updater.start()
    }

    private static let menuBarImage: NSImage = {
        let image = NSImage(size: NSSize(width: 16, height: 18), flipped: true) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.addPath(MouseShape().path(in: rect.insetBy(dx: 1, dy: 1)).cgPath)
            context.fillPath()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "NuboScroll"
        return image
    }()

    // Ponowne otwarcie aplikacji pokazuje ustawienia.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return true
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        model.frontApp = NSWorkspace.shared.frontmostApplication
        model.refresh()
        panel.layoutSubtreeIfNeeded()
        panel.setFrameSize(panel.fittingSize)
    }

    @objc private func checkForUpdates() { updater.check(byUser: true) }

    @objc private func showSettings() {
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: model, updater: updater)))
            w.title = "NuboScroll"
            w.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isMovableByWindowBackground = false
            w.isReleasedWhenClosed = false
            w.delegate = self
            w.fitContent()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    // Zwolnienie okna zatrzymuje też jego odświeżanie w tle.
    func windowWillClose(_ notification: Notification) { window = nil }
}

let app = NSApplication.shared
let delegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
