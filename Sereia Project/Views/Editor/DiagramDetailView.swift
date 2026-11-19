import SwiftUI

/// Temporary editor: the Mermaid code next to the rendered diagram.
/// The canvas (M3) and the code panel (M4) replace it.
struct DiagramDetailView: View {
    @Bindable var diagram: MermaidDiagram

    @State private var renderer = MermaidRenderer()
    @State private var status = "Rendering…"

    var body: some View {
        HSplitView {
            VStack(spacing: 0) {
                TextEditor(text: $diagram.code)
                    .font(.system(.body, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .padding(8)
                Divider()
                Text(status)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
            }
            .frame(minWidth: 260, idealWidth: 340)

            MermaidWebView(renderer: renderer)
                .frame(minWidth: 320)
        }
        .navigationTitle($diagram.title)
        .onChange(of: diagram.code) { diagram.modifiedAt = .now }
        // Runs on open, and again 400 ms after the last edit.
        .task(id: diagram.code) {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            await render()
        }
    }

    private func render() async {
        switch await renderer.render(diagram.code) {
        case .success:
            status = "Rendered"
            if let png = await renderer.thumbnailPNG() {
                diagram.thumbnail = png
            }
        case .failure(let message, let line):
            status = "Error\(line.map { " on line \($0)" } ?? ""): \(message)"
        }
    }
}
