import AppKit

extension NSWindow {
    /// Dopasowuje okno do treści i ustawia jego środek w podanym punkcie,
    /// a bez niego na środku ekranu, na którym jest kursor.
    func fitContent(around point: CGPoint? = nil) {
        guard let content = contentView else { return }
        content.layoutSubtreeIfNeeded()
        setContentSize(content.fittingSize)
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let middle = point ?? screen.map({ CGPoint(x: $0.visibleFrame.midX, y: $0.visibleFrame.midY) }) else { return }
        setFrameOrigin(CGPoint(x: (middle.x - frame.width / 2).rounded(), y: (middle.y - frame.height / 2).rounded()))
    }
}
