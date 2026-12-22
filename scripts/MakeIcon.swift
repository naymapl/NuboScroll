// Generuje Resources/AppIcon.icns z widoku NuboIcon. Uruchamia go make-icon.sh.
import AppKit
import SwiftUI

@main
struct MakeIcon {
    @MainActor static func main() throws {
        let folder = URL(fileURLWithPath: CommandLine.arguments[1])
        for points in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let pixels = Double(points * scale)
                // Siatka ikon macOS: kształt zajmuje 824 z 1024 punktów.
                let icon = NuboIcon(size: pixels * 824 / 1024)
                    .shadow(color: .black.opacity(0.28), radius: pixels * 0.012, y: pixels * 0.01)
                    .frame(width: pixels, height: pixels)
                let image = ImageRenderer(content: icon).cgImage!
                let name = scale == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
                try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
                    .write(to: folder.appendingPathComponent(name))
            }
        }
    }
}
