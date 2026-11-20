import Foundation

/// The nodes and edges of the diagram that is drawn, read from the page after each render.
/// Used for highlighting. Only Flowchart, Class, and Entity Relationship diagrams have one for now.
struct DiagramGraph: Equatable, Decodable {
    struct Node: Equatable, Decodable, Identifiable {
        let id: String
        let label: String
    }

    /// `from` and `to` are the ends as written in the Mermaid code, source first.
    struct Edge: Equatable, Decodable, Identifiable {
        let id: String
        let from: String
        let to: String
    }

    var kind: String
    var nodes: [Node]
    var edges: [Edge]

    static let empty = DiagramGraph(kind: "unsupported", nodes: [], edges: [])

    /// `true` if this diagram can be highlighted.
    var canHighlight: Bool { !nodes.isEmpty }

    func contains(node id: String) -> Bool {
        nodes.contains { $0.id == id }
    }

    func label(of id: String) -> String {
        nodes.first { $0.id == id }?.label ?? id
    }

    /// The node after (or before) `id` in drawing order, wrapping around. For keyboard navigation with Tab.
    func node(after id: String?, backwards: Bool = false) -> String? {
        guard !nodes.isEmpty else { return nil }
        guard let id, let index = nodes.firstIndex(where: { $0.id == id }) else {
            return backwards ? nodes.last?.id : nodes.first?.id
        }
        let step = backwards ? nodes.count - 1 : 1
        return nodes[(index + step) % nodes.count].id
    }
}
