import AppKit

/// Makes the gallery thumbnails.
///
/// It draws each diagram, fitted, in its own web view in a window parked far off screen. That way the user's
/// zoom and pan on the canvas never change, and the thumbnail always shows the whole diagram.
@MainActor
final class ThumbnailService {
    static let shared = ThumbnailService()

    /// The size of the off-screen page, in points. It has the same 4:3 shape as a gallery card.
    private static let pageSize = CGSize(width: 640, height: 480)
    /// The width of the PNG, in pixels.
    private static let imageWidth: CGFloat = 480

    private let renderer = MermaidRenderer(transparent: false)
    private var window: NSWindow?
    private var isBusy = false

    /// A PNG of the whole diagram on its canvas background, or `nil` if the code can't be drawn.
    func makeThumbnail(code: String, background: CanvasBackground, showsGrid: Bool) async -> Data? {
        // One thumbnail at a time, because they share one web view.
        while isBusy {
            try? await Task.sleep(for: .milliseconds(50))
            if Task.isCancelled { return nil }
        }
        isBusy = true
        defer { isBusy = false }

        let window = offscreenWindow()
        window.orderFrontRegardless()

        renderer.setPalette(background, solidBackground: true, showsGrid: showsGrid)
        guard case .success(let size) = await renderer.render(code), size.width > 0, size.height > 0 else {
            return nil
        }
        renderer.setView(.fit(content: size, in: Self.pageSize, padding: 32), animated: false)
        // Give the page a moment to paint the new position.
        try? await Task.sleep(for: .milliseconds(80))
        guard !Task.isCancelled else { return nil }
        return await renderer.snapshotPNG(width: Self.imageWidth)
    }

    private func offscreenWindow() -> NSWindow {
        if let window { return window }
        let window = NSWindow(contentRect: NSRect(origin: CGPoint(x: -30_000, y: -30_000), size: Self.pageSize),
                              styleMask: [.borderless],
                              backing: .buffered,
                              defer: false)
        window.isReleasedWhenClosed = false
        window.ignoresMouseEvents = true
        window.hasShadow = false
        window.collectionBehavior = [.transient, .ignoresCycle, .stationary]
        window.isExcludedFromWindowsMenu = true
        window.contentView = renderer.webView
        self.window = window
        return window
    }
}
