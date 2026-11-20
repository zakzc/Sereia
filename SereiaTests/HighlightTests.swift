import Foundation
import Testing
@testable import Sereia

struct HighlightTests {
    /// A → B, A → C, B → D, C → D, D → E, E → B (a cycle: B, D, E), F → F (a self-loop), and G alone.
    private let graph = DiagramGraph(
        kind: "flowchart-v2",
        nodes: ["A", "B", "C", "D", "E", "F", "G"].map { DiagramGraph.Node(id: $0, label: "Node \($0)") },
        edges: [
            DiagramGraph.Edge(id: "AB", from: "A", to: "B"),
            DiagramGraph.Edge(id: "AC", from: "A", to: "C"),
            DiagramGraph.Edge(id: "BD", from: "B", to: "D"),
            DiagramGraph.Edge(id: "CD", from: "C", to: "D"),
            DiagramGraph.Edge(id: "DE", from: "D", to: "E"),
            DiagramGraph.Edge(id: "EB", from: "E", to: "B"),
            DiagramGraph.Edge(id: "FF", from: "F", to: "F"),
        ]
    )

    private func selection(hovered: String? = nil, pinned: String? = nil) -> HighlightSelection {
        var selection = HighlightSelection()
        selection.click(on: pinned)
        if let hovered { selection.pointerEntered(hovered) }
        return selection
    }

    // MARK: Selection state

    @Test func nothingIsSelectedAtFirst() {
        let selection = HighlightSelection()
        #expect(selection.selected == nil)
        #expect(selection.result(in: graph, mode: .direct) == nil)
    }

    @Test func hoverWinsOverPin() {
        let selection = selection(hovered: "C", pinned: "A")
        #expect(selection.selected == "C")
    }

    @Test func pinStaysAfterThePointerLeaves() {
        var selection = selection(hovered: "C", pinned: "A")
        selection.pointerLeft()
        #expect(selection.selected == "A")
    }

    @Test func clickPinsAndClickAgainUnpins() {
        var selection = HighlightSelection()
        selection.click(on: "B")
        #expect(selection.pinned == "B")
        selection.click(on: "B")
        #expect(selection.pinned == nil)
    }

    @Test func clickingAnotherNodeMovesThePin() {
        var selection = HighlightSelection()
        selection.click(on: "B")
        selection.click(on: "C")
        #expect(selection.pinned == "C")
    }

    @Test func clickOnEmptySpaceClearsThePin() {
        var selection = HighlightSelection()
        selection.click(on: "B")
        selection.click(on: nil)
        #expect(selection.pinned == nil)
    }

    @Test func clearPinReportsWhetherItDidAnything() {
        var selection = HighlightSelection()
        #expect(!selection.clearPin())
        selection.click(on: "B")
        #expect(selection.clearPin())
        #expect(selection.pinned == nil)
    }

    @Test func enterOnTheFocusedNodeTogglesItsPin() {
        var selection = HighlightSelection()
        selection.focus("D")
        #expect(selection.hoveredByKeyboard)
        selection.togglePin()
        #expect(selection.pinned == "D")
        selection.togglePin()
        #expect(selection.pinned == nil)
    }

    @Test func pointerHoverIsNotKeyboardFocus() {
        var selection = HighlightSelection()
        selection.focus("D")
        selection.pointerEntered("C")
        #expect(!selection.hoveredByKeyboard)
    }

    @Test func nodesThatDisappearAreDropped() {
        var selection = selection(hovered: "B", pinned: "G")
        let smaller = DiagramGraph(kind: "flowchart-v2",
                                   nodes: [DiagramGraph.Node(id: "A", label: "A")],
                                   edges: [])
        selection.keepOnlyNodes(in: smaller)
        #expect(selection.hovered == nil)
        #expect(selection.pinned == nil)
    }

    // MARK: Direct

    @Test func directHighlightsOnlyTheConnections() throws {
        let result = try #require(selection(hovered: "B").result(in: graph, mode: .direct))
        #expect(result.connected == ["B", "A", "D", "E"])
        #expect(result.outgoing == ["BD"])
        #expect(result.incoming == ["AB", "EB"])
        #expect(result.outgoingCount == 1)
        #expect(result.incomingCount == 2)
    }

    @Test func directLeavesUnconnectedNodesOut() throws {
        let result = try #require(selection(hovered: "G").result(in: graph, mode: .direct))
        #expect(result.connected == ["G"])
        #expect(result.outgoing.isEmpty)
        #expect(result.incoming.isEmpty)
    }

    @Test func aSelfLoopCountsOnceOnEachSideAndIsDrawnOutgoing() throws {
        let result = try #require(selection(hovered: "F").result(in: graph, mode: .direct))
        #expect(result.connected == ["F"])
        #expect(result.outgoing == ["FF"])
        #expect(result.incoming.isEmpty)
        #expect(result.outgoingCount == 1)
        #expect(result.incomingCount == 1)
    }

    // MARK: Chain

    @Test func chainFollowsEverythingTheNodeReaches() throws {
        let result = try #require(selection(hovered: "A").result(in: graph, mode: .chain))
        #expect(result.connected == ["A", "B", "C", "D", "E"])
        #expect(result.outgoing == ["AB", "AC", "BD", "CD", "DE", "EB"])
        #expect(result.incoming.isEmpty)
        #expect(result.outgoingCount == 4)
        #expect(result.incomingCount == 0)
    }

    @Test func chainFollowsEverythingThatReachesTheNode() throws {
        let result = try #require(selection(hovered: "C").result(in: graph, mode: .chain))
        // C reaches D, E, B, and back to D. Only A reaches C.
        #expect(result.connected == ["A", "B", "C", "D", "E"])
        #expect(result.incoming == ["AC"])
        #expect(result.outgoingCount == 3)
        #expect(result.incomingCount == 1)
    }

    @Test func chainIsSafeInACycleAndDoesNotCountTheSelectedNode() throws {
        // B → D → E → B is a cycle, so B reaches itself. It is not counted as one of its own connections.
        let result = try #require(selection(hovered: "B").result(in: graph, mode: .chain))
        #expect(result.outgoingCount == 2)   // D, E
        #expect(result.incomingCount == 4)   // A, C, D, E
        #expect(result.outgoing.contains("BD"))
        #expect(result.outgoing.contains("EB"))
    }

    @Test func reachStopsAtVisitedNodes() {
        let next = ["X": ["Y"], "Y": ["Z"], "Z": ["X"]]
        #expect(HighlightSelection.reach(from: "X", along: next) == ["X", "Y", "Z"])
    }

    @Test func chainReachesFurtherThanDirect() throws {
        let direct = try #require(selection(hovered: "A").result(in: graph, mode: .direct))
        let chain = try #require(selection(hovered: "A").result(in: graph, mode: .chain))
        #expect(direct.connected == ["A", "B", "C"])
        #expect(direct.connected.isSubset(of: chain.connected))
        #expect(chain.connected.count > direct.connected.count)
    }

    // MARK: Text

    @Test func statusTextNamesBothDirections() throws {
        let result = try #require(selection(hovered: "B").result(in: graph, mode: .direct))
        #expect(result.statusText(label: "Node B") == "Node B: 1 outgoing (blue), 2 incoming (orange)")
    }

    @Test func idleHintIsTheOneInTheSpec() {
        #expect(HighlightSelection.idleHint == "Hover or click a node to explore")
    }

    // MARK: Graph helpers

    @Test func tabMovesThroughNodesAndWrapsAround() {
        #expect(graph.node(after: nil) == "A")
        #expect(graph.node(after: "A") == "B")
        #expect(graph.node(after: "G") == "A")
        #expect(graph.node(after: nil, backwards: true) == "G")
        #expect(graph.node(after: "A", backwards: true) == "G")
    }

    @Test func anEmptyGraphCanNotBeHighlighted() {
        #expect(!DiagramGraph.empty.canHighlight)
        #expect(DiagramGraph.empty.node(after: nil) == nil)
    }

    // MARK: Colors

    @Test(arguments: CanvasBackground.allCases)
    func highlightColorsKeepAtLeast3To1Contrast(background: CanvasBackground) {
        #expect(background.contrast(with: background.highlightOutHex) >= 3)
        #expect(background.contrast(with: background.highlightInHex) >= 3)
    }
}
