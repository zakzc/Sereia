import SwiftUI

/// The canvas: a background and dotted grid, with the diagram (drawn by the web page) on top, a layer that
/// handles mouse and trackpad, and floating controls.
struct CanvasView: View {
    @Bindable var model: CanvasViewModel
    @Binding var background: CanvasBackground
    @Binding var showsGrid: Bool
    /// `false` in presentation mode, which hides all controls.
    let showsControls: Bool
    /// Called with the line when the user clicks the error in the status pill.
    var onJumpToError: ((Int) -> Void)?

    var body: some View {
        ZStack {
            MermaidWebView(renderer: model.renderer)
            CanvasInteractionView(model: model)
        }
        .background {
            // Behind everything, and under the window toolbar too.
            ZStack {
                background.backgroundColor
                if showsGrid {
                    GridDots(transform: model.transform, color: background.gridDotColor)
                }
            }
            .ignoresSafeArea()
        }
        .overlay {
            if showsControls { controls }
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { model.viewSize = $0 }
    }

    private var controls: some View {
        GlassEffectContainer(spacing: 24) {
            VStack {
                BackgroundPicker(background: $background,
                                 showsGrid: $showsGrid,
                                 highlightMode: $model.highlightMode,
                                 showsHighlightMode: model.graph.canHighlight)
                Spacer()
                HStack(alignment: .bottom) {
                    StatusPill(status: model.status, highlight: model.highlightStatus, onJumpToError: onJumpToError)
                    Spacer()
                    ZoomControls(model: model)
                }
            }
            .padding(16)
        }
    }
}
