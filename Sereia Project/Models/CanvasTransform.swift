import CoreGraphics

/// The zoom and pan of the canvas. All the zoom and pan math lives here, so it can be tested.
///
/// `offset` is where the diagram's top-left corner sits in the canvas view, in points.
/// A diagram point `p` therefore appears at `offset + p * scale`.
struct CanvasTransform: Equatable {
    static let minScale: CGFloat = 0.1   // 10%
    static let maxScale: CGFloat = 10    // 1000%
    /// "Fit" never enlarges a diagram beyond 200%, so a tiny diagram doesn't fill the whole window.
    static let maxFitScale: CGFloat = 2
    static let fitPadding: CGFloat = 48

    var scale: CGFloat = 1
    var offset: CGPoint = .zero

    static func clamped(_ scale: CGFloat) -> CGFloat {
        min(max(scale, minScale), maxScale)
    }

    /// Zooms by `factor`, keeping the point under `anchor` (in view coordinates) where it is.
    func scaled(by factor: CGFloat, around anchor: CGPoint) -> CanvasTransform {
        let newScale = Self.clamped(scale * factor)
        let ratio = newScale / scale
        return CanvasTransform(
            scale: newScale,
            offset: CGPoint(x: anchor.x - (anchor.x - offset.x) * ratio,
                            y: anchor.y - (anchor.y - offset.y) * ratio)
        )
    }

    func panned(by delta: CGSize) -> CanvasTransform {
        CanvasTransform(scale: scale, offset: CGPoint(x: offset.x + delta.width, y: offset.y + delta.height))
    }

    /// The whole diagram, centered, with some space around it.
    static func fit(content: CGSize, in view: CGSize, padding: CGFloat = fitPadding) -> CanvasTransform {
        guard content.width > 0, content.height > 0, view.width > 0, view.height > 0 else { return CanvasTransform() }
        let availableWidth = max(view.width - 2 * padding, 1)
        let availableHeight = max(view.height - 2 * padding, 1)
        let fitted = min(availableWidth / content.width, availableHeight / content.height, maxFitScale)
        return centered(content: content, in: view, scale: clamped(fitted))
    }

    /// 100%, centered.
    static func actualSize(content: CGSize, in view: CGSize) -> CanvasTransform {
        centered(content: content, in: view, scale: 1)
    }

    private static func centered(content: CGSize, in view: CGSize, scale: CGFloat) -> CanvasTransform {
        CanvasTransform(
            scale: scale,
            offset: CGPoint(x: (view.width - content.width * scale) / 2,
                            y: (view.height - content.height * scale) / 2)
        )
    }

    /// The zoom as shown in the toolbar, for example 125.
    var percent: Int { Int((scale * 100).rounded()) }

    /// `true` for a transform that was never changed. A diagram with this view is fitted when it opens.
    var isUntouched: Bool { self == CanvasTransform() }
}
