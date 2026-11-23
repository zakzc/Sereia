import SwiftUI

// MARK: - Glass

/// Liquid Glass for the controls that float over the canvas. With Reduce Transparency on, they use a plain
/// solid background with a thin outline instead.
private struct FloatingGlass: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(.background, in: .capsule)
                .overlay(Capsule().strokeBorder(.separator))
        } else {
            content.glassEffect(.regular, in: .capsule)
        }
    }
}

extension View {
    func floatingGlass() -> some View {
        modifier(FloatingGlass())
    }
}

// MARK: - Background and grid buttons

/// Four background buttons (Dark, Light, Solarized, Sepia) and the grid toggle.
struct BackgroundPicker: View {
    @Binding var background: CanvasBackground
    @Binding var showsGrid: Bool
    @Binding var highlightMode: HighlightMode
    /// `true` for diagrams that can be highlighted (the Direct | Chain control is only useful for those).
    let showsHighlightMode: Bool

    var body: some View {
        HStack(spacing: 4) {
            ForEach(CanvasBackground.allCases) { option in
                BackgroundButton(option: option, isSelected: option == background) {
                    background = option
                }
            }

            Divider().frame(height: 22).padding(.horizontal, 4)

            Toggle("Grid", systemImage: "circle.grid.3x3", isOn: $showsGrid)
                .toggleStyle(.button)
                .labelStyle(.iconOnly)
                .help(showsGrid ? "Hide Grid" : "Show Grid")

            if showsHighlightMode {
                Divider().frame(height: 22).padding(.horizontal, 4)

                Picker("Highlight", selection: $highlightMode) {
                    ForEach(HighlightMode.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 120)
                .help("Direct: only the connections of a node. Chain: everything it reaches and everything that reaches it.")
                .accessibilityLabel("Highlight mode")
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .floatingGlass()
    }
}

private struct BackgroundButton: View {
    let option: CanvasBackground
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                swatch
                Text(option.title)
                    .font(.callout.weight(isSelected ? .semibold : .regular))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .help("\(option.title) background")
        .accessibilityLabel("\(option.title) background")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// A small preview: the background color with an arrow in its arrow color.
    private var swatch: some View {
        ZStack {
            Circle().fill(option.backgroundColor)
            Circle().strokeBorder(Color.secondary.opacity(0.5), lineWidth: 1)
            Image(systemName: "arrow.right")
                .font(.system(size: 9, weight: .heavy))
                .foregroundStyle(option.arrowColor)
        }
        .frame(width: 22, height: 22)
        .overlay {
            // A ring shows the selected one. It is a shape, not only a color, so it doesn't rely on color alone.
            if isSelected {
                Circle().strokeBorder(Color.accentColor, lineWidth: 2).padding(-3)
            }
        }
    }
}

// MARK: - Zoom controls

/// −, the zoom percentage, +, Fit, and 100%.
struct ZoomControls: View {
    let model: CanvasViewModel

    var body: some View {
        HStack(spacing: 2) {
            Button("Zoom Out", systemImage: "minus") { model.zoomOut() }
                .disabled(model.transform.scale <= CanvasTransform.minScale)
                .help("Zoom Out (⌘−)")

            Text("\(model.transform.percent)%")
                .monospacedDigit()
                .frame(minWidth: 52)
                .accessibilityLabel("Zoom")
                .accessibilityValue("\(model.transform.percent) percent")

            Button("Zoom In", systemImage: "plus") { model.zoomIn() }
                .disabled(model.transform.scale >= CanvasTransform.maxScale)
                .help("Zoom In (⌘+)")

            Divider().frame(height: 20).padding(.horizontal, 4)

            Button("Fit to Window", systemImage: "arrow.up.left.and.arrow.down.right") { model.fit() }
                .help("Fit to Window (⌘9)")

            Button("100%") { model.actualSize() }
                .help("Actual Size (⌘0)")
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .floatingGlass()
    }
}

// MARK: - Status

/// The status pill. It shows, in this order:
/// 1. an error ("Error on line 4"), whatever else is going on;
/// 2. the highlight text while a node is selected ("Start: 2 outgoing (blue), 1 incoming (orange)"),
///    or the hint "Hover or click a node to explore" when nothing is;
/// 3. otherwise the render status ("Rendered").
/// Hover for the full text.
struct StatusPill: View {
    let status: RenderStatus
    /// `nil` for diagrams that can't be highlighted.
    let highlight: HighlightStatus?
    /// Clicking an error that has a line calls this with the line.
    var onJumpToError: ((Int) -> Void)?

    /// What the pill shows right now.
    private enum Content {
        case render(RenderStatus)
        case hint
        case selection(text: String, isPinned: Bool)
    }

    private var content: Content {
        if case .failed = status { return .render(status) }
        switch highlight {
        case .hint: return .hint
        case .selection(let text, let isPinned): return .selection(text: text, isPinned: isPinned)
        case nil: return .render(status)
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .foregroundStyle(tint)
            Text(text)
                .lineLimit(1)
        }
        .font(.callout)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .floatingGlass()
        .help(details)
        .accessibilityElement(children: .combine)
        .onTapGesture {
            if let errorLine { onJumpToError?(errorLine) }
        }
        .accessibilityAddTraits(errorLine == nil ? [] : .isButton)
    }

    /// The line of the error, if the pill shows one that can be jumped to.
    private var errorLine: Int? {
        guard case .failed(_, let line) = status, onJumpToError != nil else { return nil }
        return line
    }

    private var symbol: String {
        switch content {
        case .hint: return "cursorarrow.motionlines"
        case .selection(_, let isPinned): return isPinned ? "pin.fill" : "eye"
        case .render(let status):
            switch status {
            case .rendering: return "ellipsis.circle"
            case .rendered: return "checkmark.circle.fill"
            case .failed: return "exclamationmark.triangle.fill"
            }
        }
    }

    private var tint: Color {
        switch content {
        case .hint, .selection: return .secondary
        case .render(let status):
            switch status {
            case .rendering: return .secondary
            case .rendered: return .green
            case .failed: return .orange
            }
        }
    }

    private var text: String {
        switch content {
        case .hint: return HighlightSelection.idleHint
        case .selection(let text, _): return text
        case .render(let status):
            switch status {
            case .rendering: return "Rendering…"
            case .rendered: return "Rendered"
            case .failed(_, let line): return line.map { "Error on line \($0)" } ?? "Error"
            }
        }
    }

    private var details: String {
        if case .failed(let message, _) = status { return message }
        return text
    }
}
