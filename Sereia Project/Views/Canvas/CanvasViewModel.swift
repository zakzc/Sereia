import SwiftUI

/// What the status pill shows.
enum RenderStatus: Equatable {
    case rendering
    case rendered
    case failed(message: String, line: Int?)
}

/// What the status pill says about the highlight.
enum HighlightStatus: Equatable {
    /// Nothing is selected: "Hover or click a node to explore".
    case hint
    case selection(text: String, isPinned: Bool)
}

/// The state of one canvas: what is drawn, how it is zoomed and panned, and the render status.
@MainActor
@Observable
final class CanvasViewModel {
    /// The current zoom and pan.
    private(set) var transform = CanvasTransform()
    private(set) var contentSize: CGSize = .zero
    private(set) var status = RenderStatus.rendering

    /// The size of the canvas on screen. When the window is resized, the diagram stays centered.
    var viewSize: CGSize = .zero {
        didSet { viewSizeChanged(from: oldValue) }
    }

    /// The arrow color follows the canvas background.
    var palette = CanvasBackground.light {
        didSet { renderer.setPalette(palette) }
    }

    /// Zoom buttons animate, unless the user turned on Reduce Motion. Gestures never animate.
    var animatesChanges = true

    /// `true` once the user has zoomed or panned. Only then is the view saved with the diagram.
    private(set) var userChangedView = false
    private(set) var hasRendered = false

    // MARK: Highlighting state

    /// The nodes and edges of the drawn diagram (empty for diagram types that can't be highlighted).
    private(set) var graph = DiagramGraph.empty
    /// Hovered and pinned node. Not saved: it lives only as long as the diagram is open.
    private(set) var selection = HighlightSelection()
    var highlightMode = HighlightMode.direct {
        didSet { applyHighlight() }
    }

    /// `true` while the user drags the canvas, so a pan never changes the highlight.
    var isDragging = false

    /// Where each node is on screen, for VoiceOver. Refreshed shortly after a redraw or a zoom or pan, not on every frame.
    private(set) var nodeFrames: [String: CGRect] = [:]
    @ObservationIgnored private var frameRefreshTask: Task<Void, Never>?

    @ObservationIgnored private var nodeUnderPointer: String?
    @ObservationIgnored private var pointerIsInside = false
    @ObservationIgnored private var pendingPoint: CGPoint?
    @ObservationIgnored private var isResolvingHover = false

    @ObservationIgnored lazy var renderer = MermaidRenderer()
    @ObservationIgnored private var savedView: CanvasTransform?
    @ObservationIgnored private var onSaveView: ((CanvasTransform) -> Void)?
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    @ObservationIgnored private var hasInitialView = false
    @ObservationIgnored private var isConfigured = false

    // MARK: Setup

    /// Called when the diagram opens. Later calls do nothing.
    /// - Parameter onSaveView: called (after a short pause) with the zoom and pan once the user has changed them.
    func configure(savedView: CanvasTransform, palette: CanvasBackground, onSaveView: @escaping (CanvasTransform) -> Void) {
        guard !isConfigured else { return }
        isConfigured = true
        self.savedView = savedView
        self.onSaveView = onSaveView
        self.palette = palette
    }

    /// Saves the view 600 ms after the last change, so panning doesn't write to the database on every frame.
    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled, let self else { return }
            onSaveView?(transform)
        }
    }

    func render(_ code: String) async {
        let result = await renderer.render(code, includeGraph: true)
        hasRendered = true
        switch result {
        case .success(size: let size, graph: let newGraph):
            status = .rendered
            contentSize = size
            graph = newGraph
            // The page was redrawn, so nodes that are gone can't stay selected, and the highlight is drawn again.
            var updated = selection
            updated.keepOnlyNodes(in: newGraph)
            selection = updated
            applyHighlight()
            applyInitialViewIfNeeded()
            refreshNodeFramesSoon()
        case .failure(let message, let line):
            status = .failed(message: message, line: line)
        }
    }

    /// The first time, the diagram opens at its saved zoom and pan, or fitted if it was never moved.
    private func applyInitialViewIfNeeded() {
        guard !hasInitialView, contentSize != .zero, viewSize != .zero else { return }
        hasInitialView = true
        if let savedView, !savedView.isUntouched {
            set(savedView, animated: false)
        } else {
            set(.fit(content: contentSize, in: viewSize), animated: false)
        }
    }

    private func viewSizeChanged(from old: CGSize) {
        guard viewSize != .zero else { return }
        if hasInitialView, old != .zero {
            // Keep what was in the middle of the window in the middle.
            let shift = CGSize(width: (viewSize.width - old.width) / 2, height: (viewSize.height - old.height) / 2)
            set(transform.panned(by: shift), animated: false)
        } else {
            applyInitialViewIfNeeded()
        }
    }

    // MARK: Highlighting

    /// `true` while the pointer is over a node.
    var isPointerOverNode: Bool { nodeUnderPointer != nil }

    /// What the status pill says about the highlight, or `nil` if this diagram can't be highlighted.
    var highlightStatus: HighlightStatus? {
        guard graph.canHighlight else { return nil }
        guard let selected = selection.selected,
              let result = selection.result(in: graph, mode: highlightMode)
        else { return .hint }
        return .selection(text: result.statusText(label: graph.label(of: selected)),
                          isPinned: selection.pinned == selected)
    }

    /// The pointer moved over the canvas. The page says which node, if any, is under it. Only one question is
    /// asked at a time, and only the latest position is kept, so fast mouse moves never queue up.
    func pointerMoved(to point: CGPoint) {
        pointerIsInside = true
        guard graph.canHighlight, !isDragging else { return }
        pendingPoint = point
        guard !isResolvingHover else { return }
        Task { await resolveHover() }
    }

    func pointerExited() {
        pointerIsInside = false
        pendingPoint = nil
        nodeUnderPointer = nil
        guard !isDragging else { return }
        var updated = selection
        updated.pointerLeft()
        setSelection(updated)
    }

    private func resolveHover() async {
        isResolvingHover = true
        while let point = pendingPoint {
            pendingPoint = nil
            let id = await renderer.node(at: point)
            // The pointer may have left, or a drag may have started, while the page was working.
            guard pointerIsInside, !isDragging else { break }
            nodeUnderPointer = id
            var updated = selection
            if let id {
                updated.pointerEntered(id)
            } else {
                updated.pointerLeft()
            }
            setSelection(updated)
        }
        isResolvingHover = false
    }

    /// A click (a press and release that did not move) at `point`. On a node it pins or unpins it; on empty space it
    /// clears the pin. The page is asked again, instead of trusting the last hover, so a click right after a fast
    /// mouse move can't pin the wrong node.
    func click(at point: CGPoint) {
        guard graph.canHighlight else { return }
        Task {
            let id = await renderer.node(at: point)
            nodeUnderPointer = id
            var updated = selection
            updated.click(on: id)
            setSelection(updated)
        }
    }

    /// Tab and Shift-Tab move keyboard focus from node to node. Returns `false` if there is nothing to focus.
    func focusNextNode(backwards: Bool) -> Bool {
        guard let next = graph.node(after: selection.selected, backwards: backwards) else { return false }
        var updated = selection
        updated.focus(next)
        setSelection(updated)
        return true
    }

    /// VoiceOver activates a node: pin or unpin it.
    func pinNode(_ id: String) {
        var updated = selection
        updated.click(on: id)
        setSelection(updated)
    }

    /// VoiceOver moves to a node: highlight it, as Tab does.
    func focusNode(_ id: String) {
        var updated = selection
        updated.focus(id)
        setSelection(updated)
    }

    /// Enter or Space pins or unpins the focused node.
    func togglePinOfFocusedNode() {
        var updated = selection
        updated.togglePin()
        setSelection(updated)
    }

    /// Esc clears the pin, or the keyboard focus. Returns `true` if it did something.
    func escape() -> Bool {
        var updated = selection
        var didSomething = updated.clearPin()
        if updated.hoveredByKeyboard {
            updated.pointerLeft()
            didSomething = true
        }
        setSelection(updated)
        return didSomething
    }

    private func setSelection(_ newSelection: HighlightSelection) {
        guard newSelection != selection else { return }
        selection = newSelection
        applyHighlight()
    }

    private func applyHighlight() {
        let result = selection.result(in: graph, mode: highlightMode)
        let focus = selection.hoveredByKeyboard ? selection.hovered : nil
        renderer.setHighlight(result, focus: focus, animated: animatesChanges)
    }

    // MARK: Zoom and pan

    private var viewCenter: CGPoint { CGPoint(x: viewSize.width / 2, y: viewSize.height / 2) }

    func zoomIn() { zoom(by: 1.25, around: viewCenter, animated: true) }
    func zoomOut() { zoom(by: 0.8, around: viewCenter, animated: true) }

    func zoom(by factor: CGFloat, around anchor: CGPoint, animated: Bool = false) {
        set(transform.scaled(by: factor, around: anchor), animated: animated)
        viewChangedByUser()
    }

    func pan(by delta: CGSize) {
        set(transform.panned(by: delta), animated: false)
        viewChangedByUser()
    }

    func fit() {
        guard contentSize != .zero, viewSize != .zero else { return }
        set(.fit(content: contentSize, in: viewSize), animated: true)
        viewChangedByUser()
    }

    func actualSize() {
        guard contentSize != .zero, viewSize != .zero else { return }
        set(.actualSize(content: contentSize, in: viewSize), animated: true)
        viewChangedByUser()
    }

    private func viewChangedByUser() {
        userChangedView = true
        scheduleSave()
    }

    private func set(_ newTransform: CanvasTransform, animated: Bool) {
        transform = newTransform
        renderer.setView(newTransform, animated: animated && animatesChanges)
        refreshNodeFramesSoon()
    }

    /// Asks the page where the nodes are, 250 ms after the last change (a zoom animation takes 200 ms).
    private func refreshNodeFramesSoon() {
        guard graph.canHighlight else { return }
        frameRefreshTask?.cancel()
        frameRefreshTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled, let self else { return }
            nodeFrames = await renderer.nodeFrames()
        }
    }
}
