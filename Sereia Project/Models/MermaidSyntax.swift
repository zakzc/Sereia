import Foundation

/// What a piece of Mermaid code is, for coloring.
enum MermaidTokenKind: Equatable {
    case diagramType, keyword, arrow, string, comment, directive, frontmatterKey
}

struct MermaidToken: Equatable {
    let range: NSRange
    let kind: MermaidTokenKind
}

/// Finds the parts of Mermaid code to color. A later token wins over an earlier one where they overlap,
/// so apply them in order.
enum MermaidSyntax {
    private static let diagramTypes = [
        "flowchart", "graph", "sequenceDiagram", "classDiagram", "stateDiagram-v2", "stateDiagram", "erDiagram",
        "journey", "gantt", "pie", "quadrantChart", "requirementDiagram", "gitGraph", "mindmap", "timeline",
        "sankey-beta", "xychart-beta", "block-beta", "packet-beta", "architecture-beta", "kanban", "zenuml",
        "C4Context", "C4Container", "C4Component", "C4Dynamic", "C4Deployment"
    ]

    /// Words that start a line in a flowchart, sequence, class, state, or gantt diagram.
    private static let keywords = [
        "subgraph", "end", "direction", "classDef", "class", "style", "linkStyle", "click", "participant", "actor",
        "autonumber", "loop", "alt", "else", "opt", "par", "rect", "activate", "deactivate", "section", "title",
        "state", "note"
    ]

    private static let frontmatter = regex(#"\A---[ \t]*\n[\s\S]*?\n---[ \t]*(?:\n|\z)"#)
    private static let frontmatterKey = regex(#"^[ \t]*[\w.-]+(?=:)"#, lines: true)
    private static let diagramType = regex(#"^[ \t]*(?:"# + diagramTypes.joined(separator: "|") + #")(?![\w-])"#, lines: true)
    private static let keyword = regex(#"^[ \t]*(?:"# + keywords.joined(separator: "|") + #")\b"#, lines: true, ignoreCase: true)
    // Links such as -->, ---, ==>, -.->, --o, --x, ->>, -->>, <-->, and sequence ends -x and -).
    private static let arrow = regex(#"<?(?:-{1,2}>>?|-{2,}(?:>|[xo](?!\w))?|={2,}>?|-\.+->?|\.{2,}>?|-[x)](?=\s|$))"#, lines: true)
    private static let string = regex(#""[^"\n]*""#)
    private static let directive = regex(#"%%\{[\s\S]*?\}%%"#)
    private static let comment = regex(#"(?<!\})%%(?!\{).*"#)

    private static func regex(_ pattern: String, lines: Bool = false, ignoreCase: Bool = false) -> NSRegularExpression? {
        var options: NSRegularExpression.Options = []
        if lines { options.insert(.anchorsMatchLines) }
        if ignoreCase { options.insert(.caseInsensitive) }
        return try? NSRegularExpression(pattern: pattern, options: options)
    }

    static func tokens(in text: String) -> [MermaidToken] {
        let all = NSRange(text.startIndex..., in: text)
        var tokens: [MermaidToken] = []

        func add(_ expression: NSRegularExpression?, _ kind: MermaidTokenKind, in range: NSRange, firstOnly: Bool = false) {
            guard let expression else { return }
            let matches = firstOnly
                ? expression.firstMatch(in: text, range: range).map { [$0] } ?? []
                : expression.matches(in: text, range: range)
            for match in matches where match.range.length > 0 {
                tokens.append(MermaidToken(range: match.range, kind: kind))
            }
        }

        // The frontmatter is colored on its own; the diagram starts after it.
        let front = frontmatter?.firstMatch(in: text, range: all)?.range
        let body = front.map { NSRange(location: NSMaxRange($0), length: all.length - NSMaxRange($0)) } ?? all
        if let front {
            add(frontmatter, .directive, in: all, firstOnly: true)
            add(frontmatterKey, .frontmatterKey, in: front)
        }

        add(diagramType, .diagramType, in: body, firstOnly: true)
        add(keyword, .keyword, in: body)
        add(arrow, .arrow, in: body)
        add(string, .string, in: body)
        add(directive, .directive, in: body)
        add(comment, .comment, in: body)
        return tokens
    }
}
