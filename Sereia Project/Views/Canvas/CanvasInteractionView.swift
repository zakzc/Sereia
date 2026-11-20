import SwiftUI
import AppKit

/// A transparent layer over the canvas that turns the mouse, trackpad, and keyboard into zoom, pan, and highlighting:
///
/// - drag to pan (open hand, closed while dragging)
/// - two-finger scroll to pan
/// - pinch, or ⌘-scroll, to zoom around the pointer
/// - double-click on empty space, or two-finger double-tap, to fit the diagram in the window
/// - hover a node to preview its highlight, click it to pin the highlight, click empty space to clear it
/// - Tab and Shift-Tab to move between nodes, Return or Space to pin, Esc to clear
///
/// Dragging always pans, so a Space-drag isn't needed. A click is a press and release that moves less than a few points;
/// anything longer is a pan and never changes the highlight.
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

    /// How far (in points) the pointer may move between press and release and still count as a click.
    private static let clickSlop: CGFloat = 4

    private var mouseDownPoint: CGPoint?
    private var didDrag = false {
        didSet { window?.invalidateCursorRects(for: self) }
    }

    /// Flipped, so positions use the same top-left origin as SwiftUI and the web page.
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: didDrag ? .closedHand : .openHand)
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        // Take the keyboard if nothing else has it, so Tab works as soon as the diagram opens.
        if let window, window.firstResponder === window {
            window.makeFirstResponder(self)
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero,
                                       options: [.mouseMoved, .mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect],
                                       owner: self,
                                       userInfo: nil))
    }

    // MARK: Mouse

    override func mouseEntered(with event: NSEvent) {
        model?.pointerMoved(to: point(of: event))
    }

    override func mouseMoved(with event: NSEvent) {
        model?.pointerMoved(to: point(of: event))
    }

    override func mouseExited(with event: NSEvent) {
        model?.pointerExited()
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        mouseDownPoint = point(of: event)
        didDrag = false
        // Double-click on empty space fits the diagram. On a node, the two clicks just pin and unpin it.
        if event.clickCount == 2, !(model?.isPointerOverNode ?? false) {
            model?.fit()
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard let model, let start = mouseDownPoint else { return }
        let current = point(of: event)
        if !didDrag {
            let distance = hypot(current.x - start.x, current.y - start.y)
            guard distance > Self.clickSlop else { return }
            // Now it is a pan. Catch up on the movement so far, so the diagram doesn't jump.
            didDrag = true
            model.isDragging = true
            model.pan(by: CGSize(width: current.x - start.x, height: current.y - start.y))
            return
        }
        model.pan(by: CGSize(width: event.deltaX, height: event.deltaY))
    }

    override func mouseUp(with event: NSEvent) {
        guard let model else { return }
        if didDrag {
            // The pan is over. Hover picks up again from where the pointer is now.
            model.isDragging = false
            didDrag = false
            model.pointerMoved(to: point(of: event))
        } else if event.clickCount == 1 || model.isPointerOverNode {
            model.click(at: point(of: event))
        }
        mouseDownPoint = nil
    }

    // MARK: Trackpad and wheel

    override func scrollWheel(with event: NSEvent) {
        guard let model else { return }
        let point = point(of: event)
        if event.modifierFlags.contains(.command) {
            // ⌘-scroll zooms around the pointer.
            let sensitivity: CGFloat = event.hasPreciseScrollingDeltas ? 0.01 : 0.05
            model.zoom(by: exp(event.scrollingDeltaY * sensitivity), around: point)
        } else {
            model.pan(by: CGSize(width: event.scrollingDeltaX, height: event.scrollingDeltaY))
        }
    }

    override func magnify(with event: NSEvent) {
        model?.zoom(by: 1 + event.magnification, around: point(of: event))
    }

    override func smartMagnify(with event: NSEvent) {
        model?.fit()
    }

    // MARK: Keyboard

    private enum Key {
        static let tab: UInt16 = 48
        static let returnKey: UInt16 = 36
        static let keypadEnter: UInt16 = 76
        static let space: UInt16 = 49
        static let escape: UInt16 = 53
    }

    override func keyDown(with event: NSEvent) {
        guard let model else {
            super.keyDown(with: event)
            return
        }
        switch event.keyCode {
        case Key.tab:
            let backwards = event.modifierFlags.contains(.shift)
            if !model.focusNextNode(backwards: backwards) { super.keyDown(with: event) }
        case Key.returnKey, Key.keypadEnter, Key.space:
            model.togglePinOfFocusedNode()
        case Key.escape:
            if !model.escape() { super.keyDown(with: event) }
        default:
            super.keyDown(with: event)
        }
    }

    // MARK: VoiceOver

    /// One element per node, so VoiceOver can move between nodes, read how each one is connected, and pin it.
    private final class NodeElement: NSAccessibilityElement {
        var onPress: () -> Void = {}
        var onFocus: () -> Void = {}

        override func accessibilityPerformPress() -> Bool {
            onPress()
            return true
        }

        override func setAccessibilityFocused(_ focused: Bool) {
            if focused { onFocus() }
        }
    }

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .group }
    override func accessibilityLabel() -> String? { "Diagram" }

    override func accessibilityChildren() -> [Any]? {
        guard let model, model.graph.canHighlight else { return nil }
        return model.graph.nodes.map { node in
            let element = NodeElement()
            element.setAccessibilityRole(.button)
            element.setAccessibilityLabel(HighlightSelection.accessibilityLabel(for: node.id, in: model.graph))
            element.setAccessibilityParent(self)
            element.setAccessibilityFrameInParentSpace(model.nodeFrames[node.id] ?? .zero)
            element.setAccessibilitySelected(model.selection.pinned == node.id)
            element.onPress = { [weak model] in model?.pinNode(node.id) }
            element.onFocus = { [weak model] in model?.focusNode(node.id) }
            return element
        }
    }

    // MARK: Helpers

    private func point(of event: NSEvent) -> CGPoint {
        convert(event.locationInWindow, from: nil)
    }
}
