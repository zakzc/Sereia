import SwiftUI
import AppKit

/// A diagram open on the canvas, with a temporary code panel on the left.
/// The real code panel (M4) replaces the temporary one.
struct DiagramDetailView: View {
    @Bindable var diagram: MermaidDiagram

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model = CanvasViewModel()
    @State private var showCode = true
    @State private var isPresenting = false

    /// Everything that changes how the gallery thumbnail looks.
    private struct ThumbnailKey: Hashable {
        let code: String
        let background: CanvasBackground
        let showsGrid: Bool
    }

    var body: some View {
        HStack(spacing: 0) {
            if showCode && !isPresenting {
                codePanel
                Divider()
            }
            CanvasView(model: model,
                       background: $diagram.canvasBackground,
                       showsGrid: $diagram.showsGrid,
                       showsControls: !isPresenting)
        }
        .navigationTitle($diagram.title)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Code", systemImage: "sidebar.left") { showCode.toggle() }
                    .help("Show or Hide Code (⌥⌘I)")
                Button("Present", systemImage: "play.rectangle") { setPresenting(true) }
                    .help("Present (⇧⌘F)")
            }
        }
        // The canvas runs under the toolbar, so the toolbar has no background of its own.
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .toolbarColorScheme(diagram.canvasBackground.isDark ? .dark : .light, for: .windowToolbar)
        .toolbarVisibility(isPresenting ? .hidden : .automatic, for: .windowToolbar)
        .overlay {
            if isPresenting {
                // Esc clears a pinned node first. If there is nothing to clear, it leaves presentation mode.
                Button("Exit Presentation") {
                    if !model.escape() { setPresenting(false) }
                }
                    .keyboardShortcut(.escape, modifiers: [])
                    .opacity(0)
                    .accessibilityHidden(true)
            }
        }
        .focusedSceneValue(\.canvasActions, canvasActions)
        .onChange(of: reduceMotion, initial: true) { model.animatesChanges = !reduceMotion }
        .onChange(of: diagram.canvasBackground) { model.palette = diagram.canvasBackground }
        .onChange(of: diagram.code) { diagram.modifiedAt = .now }
        // Left full screen with the system shortcut? Then leave presentation mode too.
        .task {
            for await _ in NotificationCenter.default.notifications(named: NSWindow.didExitFullScreenNotification) {
                isPresenting = false
            }
        }
        // Draws the diagram when it opens, and again 400 ms after the last edit.
        .task(id: diagram.code) {
            model.configure(savedView: diagram.savedView, palette: diagram.canvasBackground) { view in
                diagram.savedView = view
            }
            if model.hasRendered {
                try? await Task.sleep(for: .milliseconds(400))
                guard !Task.isCancelled else { return }
            }
            await model.render(diagram.code)
        }
        // The gallery thumbnail: the whole diagram, fitted, on the diagram's background.
        .task(id: ThumbnailKey(code: diagram.code, background: diagram.canvasBackground, showsGrid: diagram.showsGrid)) {
            try? await Task.sleep(for: .milliseconds(900))
            guard !Task.isCancelled else { return }
            if let png = await ThumbnailService.shared.makeThumbnail(code: diagram.code,
                                                                     background: diagram.canvasBackground,
                                                                     showsGrid: diagram.showsGrid) {
                diagram.thumbnail = png
            }
        }
    }

    // MARK: Code panel

    private var codePanel: some View {
        TextEditor(text: $diagram.code)
            .font(.system(.body, design: .monospaced))
            .scrollContentBackground(.hidden)
            .padding(8)
            .frame(minWidth: 240, idealWidth: 340, maxWidth: 420)
            .background(.background)
    }

    // MARK: Actions

    private var canvasActions: CanvasActions {
        CanvasActions(
            zoomIn: { model.zoomIn() },
            zoomOut: { model.zoomOut() },
            actualSize: { model.actualSize() },
            fit: { model.fit() },
            toggleCode: { showCode.toggle() },
            present: { setPresenting(true) }
        )
    }

    /// Presentation mode hides everything except the canvas and goes full screen.
    private func setPresenting(_ presenting: Bool) {
        isPresenting = presenting
        if let window = NSApp.keyWindow, window.styleMask.contains(.fullScreen) != presenting {
            window.toggleFullScreen(nil)
        }
    }
}
