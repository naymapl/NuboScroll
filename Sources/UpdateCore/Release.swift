import Foundation

public struct UpdateError: LocalizedError, Equatable {
    public let errorDescription: String?
    public init(_ text: String) { errorDescription = text }
}

/// Wydanie z GitHuba. Opis musi zawierać linię „SHA-256: …”, którą dopisuje release.sh.
public struct Release: Equatable, Sendable {
    public let version: String
    public let notes: String
    public let page: URL
    public let archive: URL
    public let sha256: String

    public init(json data: Data, assetName: String) throws {
        struct Payload: Decodable {
            struct Asset: Decodable { let name: String; let browser_download_url: URL }
            let tag_name: String, html_url: URL, body: String?, assets: [Asset]
        }
        guard let payload = try? JSONDecoder().decode(Payload.self, from: data) else {
            throw UpdateError(String(localized: "GitHub odesłał nieoczekiwaną odpowiedź."))
        }
        let body = payload.body ?? ""
        guard let asset = payload.assets.first(where: { $0.name == assetName }),
              asset.browser_download_url.scheme == "https",
              let sum = body.firstMatch(of: #/SHA-256:\s*`?([0-9a-fA-F]{64})\b/#) else {
            throw UpdateError(String(localized: "Najnowsze wydanie nie zawiera poprawnej aktualizacji."))
        }
        version = payload.tag_name.hasPrefix("v") ? String(payload.tag_name.dropFirst()) : payload.tag_name
        page = payload.html_url
        archive = asset.browser_download_url
        sha256 = sum.1.lowercased()
        var lines = body.replacingOccurrences(of: "\r", with: "").components(separatedBy: "\n")
            .filter { !$0.contains("SHA-256:") }
        while let last = lines.last?.trimmingCharacters(in: .whitespaces), last.isEmpty || last == "---" { lines.removeLast() }
        notes = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Porównuje numery z kropkami: 1.10 jest nowsze niż 1.9.
    public static func isNewer(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let l = i < x.count ? x[i] : 0, r = i < y.count ? y[i] : 0
            if l != r { return l > r }
        }
        return false
    }
}
