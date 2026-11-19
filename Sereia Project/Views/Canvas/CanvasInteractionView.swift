import SwiftUI
import AppKit

/// A transparent layer over the canvas that turns the mouse and trackpad into zoom and pan:
///
/// - drag to pan (open hand, closed while dragging)
/// - two-finger scroll to pan
/// - pinch, or ⌘-scroll, to zoom around the pointer
/// - double-click, or two-finger double-tap, to fit the diagram in the window
///
/// Dragging always pans, so a Space-drag isn't needed.
struct CanvasInteractionView: NSViewRepresentable {
    let model: CanvasViewModel

    func makeNSView(context: Context) -> InteractionNSView {
        let view = InteractionNSView()
        view.model = model
        return view
    }

    func updateNSView(_ nsView: InteractionNSView, context: Context) {
        nsView.model = model
    }
}

final class InteractionNSView: NSView {
    var model: CanvasViewModel?
    private var isDragging = false {
        didSet { window?.invalidateCursorRects(for: self) }
    }

    /// Flipped, so positions use the same top-left origin as SwiftUI and the web page.
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: isDragging ? .closedHand : .openHand)
    }

    // MARK: Mouse

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            model?.fit()
        }
        isDragging = true
    }

    override func mouseDragged(with event: NSEvent) {
        model?.pan(by: CGSize(width: event.deltaX, height: event.deltaY))
    }

    override func mouseUp(with event: NSEvent) {
        isDragging = false
    }

    // MARK: Trackpad and wheel

    override func scrollWheel(with event: NSEvent) {
        guard let model else { return }
        let point = convert(event.locationInWindow, from: nil)
        if event.modifierFlags.contains(.command) {
            // ⌘-scroll zooms around the pointer.
            let sensitivity: CGFloat = event.hasPreciseScrollingDeltas ? 0.01 : 0.05
            model.zoom(by: exp(event.scrollingDeltaY * sensitivity), around: point)
        } else {
            model.pan(by: CGSize(width: event.scrollingDeltaX, height: event.scrollingDeltaY))
        }
    }

    override func magnify(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        model?.zoom(by: 1 + event.magnification, around: point)
    }

    override func smartMagnify(with event: NSEvent) {
        model?.fit()
    }
}
