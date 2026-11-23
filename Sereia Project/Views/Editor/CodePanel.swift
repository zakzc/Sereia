import SwiftUI

/// The code panel: the editor, with Mermaid's error (and its line) below it.
struct CodePanel: View {
    @Binding var code: String
    let status: RenderStatus
    let jump: LineJump?

    var body: some View {
        VStack(spacing: 0) {
            CodeEditorView(text: $code, jump: jump)
            if case .failed(let message, let line) = status {
                Divider()
                errorRow(message: message, line: line)
            }
        }
        .background(.background)
    }

    private func errorRow(message: String, line: Int?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                if let line {
                    Text("Line \(line)").font(.callout.bold())
                }
                Text(message)
                    .font(.callout.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxHeight: 120)
        .accessibilityElement(children: .combine)
    }
}
