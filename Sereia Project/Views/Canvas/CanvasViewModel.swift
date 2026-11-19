import SwiftUI

/// What the status pill shows.
enum RenderStatus: Equatable {
    case rendering
    case rendered
    case failed(message: String, line: Int?)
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
        let result = await renderer.render(code)
        hasRendered = true
        switch result {
        case .success(let size):
            status = .rendered
            contentSize = size
            applyInitialViewIfNeeded()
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
    }
}
