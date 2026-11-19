import Foundation
import SwiftData
import Testing
@testable import Sereia

@MainActor
struct DiagramStoreTests {
    /// A store backed by a throwaway in-memory database.
    private func makeStore() throws -> DiagramStore {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let container = try ModelContainer(for: MermaidDiagram.self, configurations: configuration)
        return DiagramStore(context: ModelContext(container))
    }

    private func fill(_ store: DiagramStore, count: Int) throws {
        for number in 1...count {
            try store.create(title: "Diagram \(number)")
        }
    }

    @Test func createsUpToTheLimit() throws {
        let store = try makeStore()
        try fill(store, count: DiagramStore.maxDiagrams)
        #expect(store.activeCount == 50)
        #expect(store.isFull)
    }

    @Test func createFailsWhenFull() throws {
        let store = try makeStore()
        try fill(store, count: DiagramStore.maxDiagrams)
        #expect(throws: DiagramStoreError.self) { try store.create() }
        #expect(store.activeCount == 50)
    }

    @Test func duplicateFailsWhenFull() throws {
        let store = try makeStore()
        let first = try store.create(title: "First")
        try fill(store, count: DiagramStore.maxDiagrams - 1)
        #expect(store.isFull)
        #expect(throws: DiagramStoreError.self) { try store.duplicate(first) }
    }

    @Test func duplicateCopiesCodeAndRenames() throws {
        let store = try makeStore()
        let original = try store.create(title: "Original", code: "pie\n  \"A\" : 1")
        let copy = try store.duplicate(original)
        #expect(copy.title == "Original copy")
        #expect(copy.code == original.code)
        #expect(copy.id != original.id)
    }

    @Test func deletedDiagramsDoNotCountTowardTheLimit() throws {
        let store = try makeStore()
        let first = try store.create(title: "First")
        try fill(store, count: DiagramStore.maxDiagrams - 1)
        #expect(store.isFull)

        try store.moveToTrash(first)
        #expect(store.activeCount == 49)
        #expect(!store.isFull)
        try store.create(title: "Replacement")
        #expect(store.isFull)
    }

    @Test func restoreNeedsAFreeSlot() throws {
        let store = try makeStore()
        let first = try store.create(title: "First")
        try store.moveToTrash(first)
        try fill(store, count: DiagramStore.maxDiagrams)
        #expect(store.isFull)

        #expect(throws: DiagramStoreError.self) { try store.restore(first) }
        #expect(first.isInTrash)
    }

    @Test func restoreWorksWhenThereIsRoom() throws {
        let store = try makeStore()
        let diagram = try store.create(title: "Diagram")
        try store.moveToTrash(diagram)
        #expect(store.activeCount == 0)
        try store.restore(diagram)
        #expect(store.activeCount == 1)
        #expect(!diagram.isInTrash)
    }

    @Test func purgeRemovesOnlyExpiredDiagrams() throws {
        let store = try makeStore()
        let now = Date.now
        let old = try store.create(title: "Old")
        let recent = try store.create(title: "Recent")
        let active = try store.create(title: "Active")

        try store.moveToTrash(old, now: now.addingTimeInterval(-31 * 24 * 60 * 60))
        try store.moveToTrash(recent, now: now.addingTimeInterval(-29 * 24 * 60 * 60))
        try store.purgeExpired(now: now)

        let remaining = try store.context.fetch(FetchDescriptor<MermaidDiagram>())
        let titles = Set(remaining.map(\.title))
        #expect(titles == ["Recent", "Active"])
        #expect(active.deletedAt == nil)
    }

    @Test func emptyTrashKeepsActiveDiagrams() throws {
        let store = try makeStore()
        let keep = try store.create(title: "Keep")
        let drop = try store.create(title: "Drop")
        try store.moveToTrash(drop)
        try store.emptyTrash()

        let remaining = try store.context.fetch(FetchDescriptor<MermaidDiagram>())
        #expect(remaining.map(\.title) == ["Keep"])
        #expect(!keep.isInTrash)
    }

    @Test func renameIgnoresBlankTitles() throws {
        let store = try makeStore()
        let diagram = try store.create(title: "Name")
        try store.rename(diagram, to: "   ")
        #expect(diagram.title == "Name")
        try store.rename(diagram, to: "  New name ")
        #expect(diagram.title == "New name")
    }
}
