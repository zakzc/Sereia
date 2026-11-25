import SwiftUI
import AppKit

/// A diagram open on the canvas, with the code panel beside it.
struct DiagramDetailView: View {
    @Bindable var diagram: MermaidDiagram

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model = CanvasViewModel()
    @State private var showCode = true
    @State private var jump: LineJump?
    @State private var isPresenting = false

    /// Everything that changes how the gallery thumbnail looks.
    private struct ThumbnailKey: Hashable {
        let code: String
        let background: CanvasBackground
        let showsGrid: Bool
    }

    var body: some View {
        // The panel is on the left, resizable by dragging the divider, and hidden in presentation mode.
        HSplitView {
            if showCode && !isPresenting {
                CodePanel(code: $diagram.code, status: model.status, jump: jump)
                    .frame(minWidth: 240, idealWidth: 360, maxWidth: 700)
            }
            CanvasView(model: model,
                       background: $diagram.canvasBackground,
                       showsGrid: $diagram.showsGrid,
                       showsControls: !isPresenting,
                       onJumpToError: jumpToLine)
        }
        .navigationTitle($diagram.title)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Menu("Style", systemImage: "paintbrush") {
                    Picker("Look", selection: style("look", default: "classic")) {
                        Text("Classic").tag("classic")
                        Text("Hand-Drawn").tag("handDrawn")
                    }
                    .pickerStyle(.inline)
                    Picker("Layout", selection: style("layout", default: "dagre")) {
                        Text("Dagre").tag("dagre")
                        Text("ELK").tag("elk")
                    }
                    .pickerStyle(.inline)
                }
                .help("Look and Layout")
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

    // MARK: Actions

    /// A frontmatter `config` key as a picker choice. The default value is stored as no key at all.
    private func style(_ key: String, default fallback: String) -> Binding<String> {
        Binding(get: { DiagramStyle.value(of: key, in: diagram.code) ?? fallback },
                set: { diagram.code = DiagramStyle.set(key, to: $0 == fallback ? nil : $0, in: diagram.code) })
    }

    /// Opens the code panel and puts the cursor on the line with the error.
    private func jumpToLine(_ line: Int) {
        showCode = true
        jump = LineJump(line: line)
    }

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
