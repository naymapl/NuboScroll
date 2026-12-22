import CryptoKit
import XCTest
@testable import UpdateCore

final class UpdateCoreTests: XCTestCase {
    private var folder: URL!

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }
    override func tearDown() { try? FileManager.default.removeItem(at: folder) }

    private func release(_ version: String, sha: String, asset: String = "App.zip") throws -> Release {
        let json: [String: Any] = [
            "tag_name": "v\(version)", "html_url": "https://example.com", "body": "## Zmiany\r\n- Coś\r\n\r\n---\r\nSHA-256: `\(sha)`",
            "assets": [["name": asset, "browser_download_url": "https://example.com/App.zip"]]]
        return try Release(json: JSONSerialization.data(withJSONObject: json), assetName: "App.zip")
    }

    func testVersions() {
        XCTAssertTrue(Release.isNewer("1.10", than: "1.9"))
        XCTAssertTrue(Release.isNewer("0.3.1", than: "0.3"))
        XCTAssertFalse(Release.isNewer("0.3.0", than: "0.3"))
        XCTAssertFalse(Release.isNewer("0.2.9", than: "0.3.0"))
    }

    func testReleaseParsing() throws {
        let sum = String(repeating: "aB", count: 32)
        let parsed = try release("1.2", sha: sum)
        XCTAssertEqual(parsed.version, "1.2")
        XCTAssertEqual(parsed.sha256, sum.lowercased())
        XCTAssertEqual(parsed.notes, "## Zmiany\n- Coś")
        XCTAssertThrowsError(try release("1.2", sha: "abc"))
        XCTAssertThrowsError(try release("1.2", sha: sum, asset: "Inny.zip"))
    }

    // MARK: Prawdziwe podpisane aplikacje. Wymaga certyfikatu projektu w pęku kluczy.

    private static let identity = "NuboScroll Local Signing"

    @discardableResult
    private func shell(_ tool: String, _ arguments: String...) throws -> Int32 {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: tool); p.arguments = arguments
        p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        try p.run(); p.waitUntilExit()
        return p.terminationStatus
    }

    private func makeApp(_ place: String, version: String, id: String = "pl.test.app", signer: String = identity) throws -> URL {
        let app = folder.appendingPathComponent("\(place)/App.app"), macOS = app.appendingPathComponent("Contents/MacOS")
        try FileManager.default.createDirectory(at: macOS, withIntermediateDirectories: true)
        try FileManager.default.copyItem(atPath: "/usr/bin/true", toPath: macOS.appendingPathComponent("App").path)
        let plist = ["CFBundleIdentifier": id, "CFBundleShortVersionString": version, "CFBundleExecutable": "App", "CFBundlePackageType": "APPL"]
        try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            .write(to: app.appendingPathComponent("Contents/Info.plist"))
        XCTAssertEqual(try shell("/usr/bin/codesign", "--force", "--sign", signer, app.path), 0)
        return app
    }

    private func attempt(_ app: URL, as version: String, over current: URL, badSum: Bool = false) throws -> URL {
        let work = folder.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        let zip = work.appendingPathComponent("App.zip")
        try shell("/usr/bin/ditto", "-c", "-k", "--keepParent", app.path, zip.path)
        let sum = SHA256.hash(data: try Data(contentsOf: zip)).map { String(format: "%02x", $0) }.joined()
        let expected = try release(version, sha: badSum ? String(repeating: "0", count: 64) : sum)
        return try Installer.unpack(zip, release: expected, replacing: current, in: work)
    }

    func testInstallsOnlyGenuineNewerVersions() throws {
        guard try shell("/usr/bin/security", "find-certificate", "-c", Self.identity) == 0 else {
            throw XCTSkip("Brak certyfikatu podpisu")
        }
        let current = try makeApp("current", version: "1.0")
        let good = try makeApp("good", version: "1.1")

        XCTAssertThrowsError(try attempt(good, as: "1.1", over: current, badSum: true), "zła suma")
        XCTAssertThrowsError(try attempt(good, as: "1.2", over: current), "inna wersja niż w wydaniu")
        XCTAssertThrowsError(try attempt(makeApp("old", version: "0.9"), as: "0.9", over: current), "starsza")
        XCTAssertThrowsError(try attempt(makeApp("adhoc", version: "1.1", signer: "-"), as: "1.1", over: current), "obcy podpis")
        XCTAssertThrowsError(try attempt(makeApp("id", version: "1.1", id: "pl.inny"), as: "1.1", over: current), "inny program")
        let tampered = try makeApp("tampered", version: "1.1")
        let binary = tampered.appendingPathComponent("Contents/MacOS/App")
        try FileManager.default.removeItem(at: binary)
        try FileManager.default.copyItem(atPath: "/bin/echo", toPath: binary.path)
        XCTAssertThrowsError(try attempt(tampered, as: "1.1", over: current), "zmieniony po podpisaniu")

        let app = try attempt(good, as: "1.1", over: current)
        try Installer.replace(current, with: app, backup: folder.appendingPathComponent("previous.app"))
        let plist = try Data(contentsOf: current.appendingPathComponent("Contents/Info.plist"))
        XCTAssertTrue(String(decoding: plist, as: UTF8.self).contains("1.1"))
    }

    func testFailedReplaceRestoresPreviousVersion() throws {
        let current = folder.appendingPathComponent("App.app")
        try Data("stara".utf8).write(to: current)
        XCTAssertThrowsError(try Installer.replace(current, with: folder.appendingPathComponent("brak.app"),
                                                   backup: folder.appendingPathComponent("previous.app")))
        XCTAssertEqual(try String(contentsOf: current, encoding: .utf8), "stara")
    }
}
