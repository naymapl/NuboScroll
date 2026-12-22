import CryptoKit
import Foundation
import Security

/// Sprawdza pobrane archiwum i podmienia zainstalowaną aplikację.
public enum Installer {
    /// Rozpakowuje archiwum i zwraca aplikację dopiero po sprawdzeniu sumy, wersji i podpisu.
    public static func unpack(_ archive: URL, release: Release, replacing current: URL, in folder: URL) throws -> URL {
        let digest = SHA256.hash(data: try Data(contentsOf: archive)).map { String(format: "%02x", $0) }.joined()
        guard digest == release.sha256 else {
            throw UpdateError(String(localized: "Pobrany plik jest uszkodzony (niezgodna suma kontrolna)."))
        }
        let unpacked = folder.appendingPathComponent("unpacked")
        try run("/usr/bin/ditto", "-x", "-k", archive.path, unpacked.path)
        let app = unpacked.appendingPathComponent(current.lastPathComponent)
        try verifySignature(of: app, matches: current)
        guard let new = info(app), let old = info(current),
              new.id == old.id, new.version == release.version, Release.isNewer(new.version, than: old.version) else {
            throw UpdateError(String(localized: "Pobrany plik nie jest poprawną aktualizacją."))
        }
        return app
    }

    /// Nowa aplikacja musi spełniać wymaganie podpisu obecnej: ten sam identyfikator i certyfikat.
    static func verifySignature(of app: URL, matches current: URL) throws {
        let failure = UpdateError(String(localized: "Aktualizacja nie ma podpisu autora NuboScroll. Nie została zainstalowana."))
        var requirement: SecRequirement?
        guard let installed = staticCode(current), let new = staticCode(app),
              SecCodeCopyDesignatedRequirement(installed, [], &requirement) == errSecSuccess, let requirement
        else { throw failure }
        let flags = SecCSFlags(rawValue: kSecCSStrictValidate | kSecCSCheckAllArchitectures | kSecCSCheckNestedCode)
        guard SecStaticCodeCheckValidity(new, flags, requirement) == errSecSuccess else { throw failure }
    }

    public static func replace(_ current: URL, with app: URL, backup: URL) throws {
        let files = FileManager.default
        do { try files.moveItem(at: current, to: backup) } catch {
            throw UpdateError(String(localized: "Nie można podmienić aplikacji. Przenieś NuboScroll do folderu Aplikacje i spróbuj ponownie."))
        }
        do { try files.moveItem(at: app, to: current) } catch {
            try? files.moveItem(at: backup, to: current)   // przywróć poprzednią wersję
            throw error
        }
    }

    private static func staticCode(_ url: URL) -> SecStaticCode? {
        var code: SecStaticCode?
        return SecStaticCodeCreateWithPath(url as CFURL, [], &code) == errSecSuccess ? code : nil
    }

    /// Czyta plik wprost, bo Bundle zapamiętuje zawartość pod daną ścieżką.
    private static func info(_ app: URL) -> (id: String, version: String)? {
        guard let data = try? Data(contentsOf: app.appendingPathComponent("Contents/Info.plist")),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let id = plist["CFBundleIdentifier"] as? String,
              let version = plist["CFBundleShortVersionString"] as? String else { return nil }
        return (id, version)
    }

    private static func run(_ tool: String, _ arguments: String...) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw UpdateError(String(localized: "Nie udało się rozpakować aktualizacji.")) }
    }
}
