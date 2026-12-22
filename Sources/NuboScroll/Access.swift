import AppKit
import ApplicationServices

/// Zgoda na przechwytywanie rolki we wszystkich aplikacjach.
enum Access {
    /// Od macOS 27.3 zwykłe AXIsProcessTrusted() zwraca prawdę także przy dostępie
    /// tylko do wybranych aplikacji, a to nie wystarcza do przechwytywania rolki.
    static var granted: Bool { check(prompt: false) }

    static func request() {
        _ = check(prompt: true)
        let url = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        NSWorkspace.shared.open(URL(string: url)!)
    }

    static var steps: String {
        if #available(macOS 27.3, *) {
            return [
                String(localized: "1. Kliknij + pod listą i wybierz NuboScroll."),
                String(localized: "2. Kliknij szary przycisk po lewej (obejście ochrony), nie wybór pojedynczych aplikacji."),
                String(localized: "3. Kliknij OK przy każdej z 5 pozycji, potem przycisk na dole."),
            ].joined(separator: "\n")
        }
        return String(localized: "Włącz NuboScroll na liście w „Dostępności”.")
    }

    private static func check(prompt: Bool) -> Bool {
        var options: [String: Any] = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt]
        if #available(macOS 27.3, *) {
            options[kAXTrustedCheckOptionTargetBundleIdentifier as String] = kAXTrustedCheckTargetAllApplications
        }
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
}
