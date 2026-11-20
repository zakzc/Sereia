import Foundation

/// How far a highlight reaches.
enum HighlightMode: String, CaseIterable, Identifiable {
    /// Only the nodes directly connected to the selected node.
    case direct
    /// Everything the selected node reaches, and everything that reaches it, through any number of connections.
    case chain

    var id: String { rawValue }

    var title: String {
        switch self {
        case .direct: "Direct"
        case .chain: "Chain"
        }
    }
}

/// What the page needs to draw a highlight. Everything not listed here is dimmed.
struct HighlightResult: Equatable {
    let selected: String
    /// Nodes that stay at full opacity, including the selected node.
    let connected: Set<String>
    /// Edges drawn blue: they go out of the selected node (or, in Chain mode, further along the path).
    let outgoing: Set<String>
    /// Edges drawn orange: they come into the selected node (or, in Chain mode, further back along the path).
    let incoming: Set<String>
    let outgoingCount: Int
    let incomingCount: Int

    /// For example "Start: 2 outgoing (blue), 1 incoming (orange)".
    func statusText(label: String) -> String {
        "\(label): \(outgoingCount) outgoing (blue), \(incomingCount) incoming (orange)"
    }
}

/// Which node is hovered and which is pinned, and the highlight that follows from them.
///
/// This is the whole selection state. It is not saved and not shared: it lives with the open diagram.
/// Everything else (the connected nodes, the edge colors, the status text) is worked out from it
/// and the graph each time, and never stored.
struct HighlightSelection: Equatable {
    static let idleHint = "Hover or click a node to explore"

    /// The node under the pointer, or the node with keyboard focus.
    private(set) var hovered: String?
    /// The node that stays highlighted after the pointer leaves.
    private(set) var pinned: String?
    /// `true` when `hovered` came from the keyboard (Tab), so the node gets a focus ring.
    private(set) var hoveredByKeyboard = false

    /// Hover previews, so it wins over the pin.
    var selected: String? { hovered ?? pinned }

    // MARK: Changes

    mutating func pointerEntered(_ id: String) {
        hovered = id
        hoveredByKeyboard = false
    }

    mutating func pointerLeft() {
        hovered = nil
        hoveredByKeyboard = false
    }

    /// Keyboard focus moves to a node (Tab).
    mutating func focus(_ id: String) {
        hovered = id
        hoveredByKeyboard = true
    }

    /// A click on a node pins it, and a click on the pinned node unpins it. A click on empty space (`nil`) clears the pin.
    mutating func click(on id: String?) {
        guard let id else {
            pinned = nil
            return
        }
        if pinned == id {
            pinned = nil
        } else {
            pinned = id
        }
    }

    /// Enter or Space on the focused node.
    mutating func togglePin() {
        guard let hovered else { return }
        click(on: hovered)
    }

    /// Esc. Returns `true` if there was a pin to clear.
    @discardableResult
    mutating func clearPin() -> Bool {
        guard pinned != nil else { return false }
        pinned = nil
        return true
    }

    /// After a redraw, nodes that no longer exist can't stay selected.
    mutating func keepOnlyNodes(in graph: DiagramGraph) {
        if let hovered, !graph.contains(node: hovered) { pointerLeft() }
        if let pinned, !graph.contains(node: pinned) { self.pinned = nil }
    }

    // MARK: What is highlighted

    func result(in graph: DiagramGraph, mode: HighlightMode) -> HighlightResult? {
        guard let selected, graph.contains(node: selected) else { return nil }
        switch mode {
        case .direct: return Self.direct(selected, in: graph)
        case .chain: return Self.chain(selected, in: graph)
        }
    }

    /// What VoiceOver reads for a node: its label and its direct connections, for example "Start, 2 outgoing, 1 incoming".
    static func accessibilityLabel(for id: String, in graph: DiagramGraph) -> String {
        let result = direct(id, in: graph)
        return "\(graph.label(of: id)), \(result.outgoingCount) outgoing, \(result.incomingCount) incoming"
    }

    static func direct(_ selected: String, in graph: DiagramGraph) -> HighlightResult {
        var targets = Set<String>()
        var sources = Set<String>()
        var outgoing = Set<String>()
        var incoming = Set<String>()

        for edge in graph.edges {
            if edge.from == selected {
                outgoing.insert(edge.id)
                targets.insert(edge.to)
            }
            if edge.to == selected {
                // A self-loop is drawn once, as outgoing, but it counts once on each side.
                if edge.from != selected { incoming.insert(edge.id) }
                sources.insert(edge.from)
            }
        }
        return HighlightResult(selected: selected,
                               connected: targets.union(sources).union([selected]),
                               outgoing: outgoing,
                               incoming: incoming,
                               outgoingCount: targets.count,
                               incomingCount: sources.count)
    }

    private static func chain(_ selected: String, in graph: DiagramGraph) -> HighlightResult {
        var successors: [String: [String]] = [:]
        var predecessors: [String: [String]] = [:]
        for edge in graph.edges {
            successors[edge.from, default: []].append(edge.to)
            predecessors[edge.to, default: []].append(edge.from)
        }
        let down = reach(from: selected, along: successors)
        let up = reach(from: selected, along: predecessors)

        let downOrSelf = down.union([selected])
        let upOrSelf = up.union([selected])
        var outgoing = Set<String>()
        var incoming = Set<String>()
        for edge in graph.edges {
            if downOrSelf.contains(edge.from) && down.contains(edge.to) {
                outgoing.insert(edge.id)
            } else if upOrSelf.contains(edge.to) && up.contains(edge.from) {
                incoming.insert(edge.id)
            }
        }
        // The selected node itself is not counted, even when a cycle leads back to it.
        return HighlightResult(selected: selected,
                               connected: down.union(up).union([selected]),
                               outgoing: outgoing,
                               incoming: incoming,
                               outgoingCount: down.subtracting([selected]).count,
                               incomingCount: up.subtracting([selected]).count)
    }

    /// Every node that can be reached from `start`. A visited set keeps cycles from looping forever.
    static func reach(from start: String, along next: [String: [String]]) -> Set<String> {
        var seen = Set<String>()
        var stack = [start]
        while let current = stack.popLast() {
            for id in next[current] ?? [] where !seen.contains(id) {
                seen.insert(id)
                stack.append(id)
            }
        }
        return seen
    }
}
