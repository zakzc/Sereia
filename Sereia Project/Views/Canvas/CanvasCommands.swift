import SwiftUI

/// What the View menu can do to the canvas that is in front.
struct CanvasActions {
    let zoomIn: () -> Void
    let zoomOut: () -> Void
    let actualSize: () -> Void
    let fit: () -> Void
    let toggleCode: () -> Void
    let present: () -> Void
}

extension FocusedValues {
    @Entry var canvasActions: CanvasActions?
}

/// View menu items and shortcuts for the canvas. They are disabled when no diagram is open.
struct CanvasCommands: Commands {
    @FocusedValue(\.canvasActions) private var actions

    var body: some Commands {
        CommandGroup(after: .toolbar) {
            Divider()
            Button("Zoom In") { actions?.zoomIn() }
                .keyboardShortcut("+", modifiers: .command)
                .disabled(actions == nil)
            Button("Zoom Out") { actions?.zoomOut() }
                .keyboardShortcut("-", modifiers: .command)
                .disabled(actions == nil)
            Button("Actual Size") { actions?.actualSize() }
                .keyboardShortcut("0", modifiers: .command)
                .disabled(actions == nil)
            Button("Fit to Window") { actions?.fit() }
                .keyboardShortcut("9", modifiers: .command)
                .disabled(actions == nil)
            Divider()
            Button("Show or Hide Code") { actions?.toggleCode() }
                .keyboardShortcut("i", modifiers: [.command, .option])
                .disabled(actions == nil)
            Button("Present") { actions?.present() }
                .keyboardShortcut("f", modifiers: [.command, .shift])
                .disabled(actions == nil)
        }
    }
}
