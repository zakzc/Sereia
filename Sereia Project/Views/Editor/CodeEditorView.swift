import SwiftUI
import AppKit

/// A request to put the cursor on a line. A new `id` makes it a new request, so asking for the same line twice works.
struct LineJump: Equatable {
    let line: Int
    let id = UUID()
}

/// A monospaced code editor with line numbers, undo/redo (⌘Z, ⇧⌘Z) and find/replace (⌘F).
struct CodeEditorView: NSViewRepresentable {
    @Binding var text: String
    var jump: LineJump?

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        // TextKit 1: the line number ruler measures lines with `NSLayoutManager`.
        let textView = NSTextView(usingTextLayoutManager: false)
        textView.delegate = context.coordinator
        textView.font = .monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        textView.textColor = .textColor
        textView.drawsBackground = false
        textView.isRichText = false
        textView.allowsUndo = true
        textView.usesFindBar = true
        textView.isIncrementalSearchingEnabled = true
        // Typographic substitutions would change quotes and dashes in the diagram code.
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.isContinuousSpellCheckingEnabled = false
        textView.isVerticallyResizable = true
        textView.autoresizingMask = .width
        textView.textContainerInset = NSSize(width: 4, height: 8)
        textView.string = text
        Coordinator.highlight(textView)

        let scrollView = NSScrollView()
        scrollView.documentView = textView
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        let ruler = LineNumberRulerView(textView: textView)
        scrollView.verticalRulerView = ruler
        scrollView.hasVerticalRuler = true
        scrollView.rulersVisible = true
        ruler.redrawOnScroll(of: scrollView.contentView)
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let textView = scrollView.documentView as? NSTextView else { return }
        // Only when the text changed from outside; typing already updates the binding.
        if textView.string != text {
            textView.string = text
            Coordinator.highlight(textView)
        }
        if let jump, jump.id != context.coordinator.lastJumpID {
            context.coordinator.lastJumpID = jump.id
            go(to: jump.line, in: textView)
        }
    }

    /// Selects the line (1-based) and scrolls to it. A line past the end goes to the last line.
    private func go(to line: Int, in textView: NSTextView) {
        let text = textView.string as NSString
        var location = 0
        var current = 1
        while current < max(line, 1), location < text.length {
            location = NSMaxRange(text.lineRange(for: NSRange(location: location, length: 0)))
            current += 1
        }
        let range = text.lineRange(for: NSRange(location: min(location, text.length), length: 0))
        textView.setSelectedRange(range)
        textView.scrollRangeToVisible(range)
        textView.window?.makeFirstResponder(textView)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: CodeEditorView
        var lastJumpID: UUID?

        init(_ parent: CodeEditorView) {
            self.parent = parent
            // A jump requested before the editor existed is stale; only new requests count.
            lastJumpID = parent.jump?.id
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            parent.text = textView.string
            Self.highlight(textView)
        }

        /// Colors the code with temporary attributes, which are not part of the text and not in the undo history.
        static func highlight(_ textView: NSTextView) {
            guard let layoutManager = textView.layoutManager else { return }
            let all = NSRange(location: 0, length: (textView.string as NSString).length)
            layoutManager.removeTemporaryAttribute(.foregroundColor, forCharacterRange: all)
            for token in MermaidSyntax.tokens(in: textView.string) {
                layoutManager.addTemporaryAttribute(.foregroundColor, value: token.kind.color, forCharacterRange: token.range)
            }
        }
    }
}

private extension MermaidTokenKind {
    /// System colors, so the text reads in light and dark mode.
    var color: NSColor {
        switch self {
        case .diagramType: return .systemPurple
        case .keyword: return .systemPink
        case .arrow: return .systemOrange
        case .string: return .systemGreen
        case .comment: return .systemGray
        case .directive: return .systemTeal
        case .frontmatterKey: return .systemIndigo
        }
    }
}

/// Draws the line numbers beside the text.
private final class LineNumberRulerView: NSRulerView {
    private weak var textView: NSTextView?
    private let numberAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.smallSystemFontSize, weight: .regular),
        .foregroundColor: NSColor.systemBlue
    ]

    init(textView: NSTextView) {
        self.textView = textView
        super.init(scrollView: nil, orientation: .verticalRuler)
        clientView = textView
        ruleThickness = 40
        // Redraw when the text changes or the editor scrolls.
        NotificationCenter.default.addObserver(self, selector: #selector(refresh),
                                               name: NSText.didChangeNotification, object: textView)
    }

    required init(coder: NSCoder) { fatalError("init(coder:) is not used") }

    @objc private func refresh() { needsDisplay = true }

    /// Redraws the numbers when the editor scrolls. Needs the scroll view's clip view, so the editor calls it after setup.
    func redrawOnScroll(of clip: NSClipView) {
        clip.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(self, selector: #selector(refresh),
                                               name: NSView.boundsDidChangeNotification, object: clip)
    }

    override func drawHashMarksAndLabels(in rect: NSRect) {
        guard let textView, let layoutManager = textView.layoutManager,
              let container = textView.textContainer
        else { return }

        let text = textView.string as NSString
        let origin = textView.textContainerOrigin
        // In text container coordinates, which start below and to the right of the text inset.
        let visible = textView.visibleRect.offsetBy(dx: -origin.x, dy: -origin.y)
        let glyphs = layoutManager.glyphRange(forBoundingRect: visible, in: container)
        let visibleChars = layoutManager.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)

        func draw(line: Int, fragment: NSRect) {
            let label = "\(line)" as NSString
            let size = label.size(withAttributes: numberAttributes)
            // The ruler is as tall as the visible part of the text, so a line sits where it is minus the scroll offset.
            let y = fragment.minY + origin.y - textView.visibleRect.minY
            label.draw(at: NSPoint(x: ruleThickness - size.width - 6,
                                   y: y + (fragment.height - size.height) / 2),
                       withAttributes: numberAttributes)
        }

        // The number of the first visible line: the lines before it, plus one.
        var index = text.lineRange(for: NSRange(location: min(visibleChars.location, text.length), length: 0)).location
        var line = text.substring(to: index).components(separatedBy: "\n").count

        while index < NSMaxRange(visibleChars), index < text.length {
            let lineRange = text.lineRange(for: NSRange(location: index, length: 0))
            let glyph = layoutManager.glyphIndexForCharacter(at: index)
            draw(line: line, fragment: layoutManager.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil))
            index = NSMaxRange(lineRange)
            line += 1
        }
        // An empty last line (the text is empty or ends with a line break) has no glyphs of its own.
        if index >= text.length, layoutManager.extraLineFragmentTextContainer != nil {
            draw(line: line, fragment: layoutManager.extraLineFragmentRect)
        }
    }
}
