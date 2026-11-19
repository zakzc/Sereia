import Foundation
import SwiftData

enum DiagramStoreError: LocalizedError {
    case libraryFull

    var errorDescription: String? {
        switch self {
        case .libraryFull:
            "Library full (\(DiagramStore.maxDiagrams)/\(DiagramStore.maxDiagrams)). Delete a diagram to add another."
        }
    }
}

/// All changes to the library go through here, so the 50-diagram limit is enforced in one place
/// (not just in the UI).
///
/// Only active diagrams count toward the limit. Diagrams in Recently Deleted do not.
@MainActor
struct DiagramStore {
    static let maxDiagrams = 50
    /// How long a deleted diagram stays in Recently Deleted.
    static let trashRetention: TimeInterval = 30 * 24 * 60 * 60

    let context: ModelContext

    // MARK: Counting

    /// The number of active (not deleted) diagrams.
    var activeCount: Int {
        let descriptor = FetchDescriptor<MermaidDiagram>(predicate: #Predicate { $0.deletedAt == nil })
        return (try? context.fetchCount(descriptor)) ?? 0
    }

    var isFull: Bool { activeCount >= Self.maxDiagrams }

    // MARK: Creating

    @discardableResult
    func create(title: String = "Untitled",
                code: String = DiagramTemplate.flowchart.code,
                background: CanvasBackground = .systemDefault) throws -> MermaidDiagram {
        guard !isFull else { throw DiagramStoreError.libraryFull }
        let diagram = MermaidDiagram(title: title, code: code, background: background)
        context.insert(diagram)
        try context.save()
        return diagram
    }

    @discardableResult
    func duplicate(_ diagram: MermaidDiagram) throws -> MermaidDiagram {
        guard !isFull else { throw DiagramStoreError.libraryFull }
        let copy = MermaidDiagram(title: "\(diagram.title) copy", code: diagram.code, background: diagram.canvasBackground)
        copy.showsGrid = diagram.showsGrid
        copy.thumbnail = diagram.thumbnail
        context.insert(copy)
        try context.save()
        return copy
    }

    // MARK: Editing

    func rename(_ diagram: MermaidDiagram, to title: String) throws {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        diagram.title = trimmed
        diagram.modifiedAt = .now
        try context.save()
    }

    func toggleFavorite(_ diagram: MermaidDiagram) throws {
        diagram.isFavorite.toggle()
        try context.save()
    }

    // MARK: Deleting and restoring

    func moveToTrash(_ diagram: MermaidDiagram, now: Date = .now) throws {
        diagram.deletedAt = now
        try context.save()
    }

    /// Restoring needs a free slot, otherwise the limit could be bypassed.
    func restore(_ diagram: MermaidDiagram) throws {
        guard !isFull else { throw DiagramStoreError.libraryFull }
        diagram.deletedAt = nil
        try context.save()
    }

    func deletePermanently(_ diagram: MermaidDiagram) throws {
        context.delete(diagram)
        try context.save()
    }

    func emptyTrash() throws {
        try context.delete(model: MermaidDiagram.self, where: #Predicate { $0.deletedAt != nil })
        try context.save()
    }

    /// Removes diagrams that have been in Recently Deleted for longer than the retention period.
    /// Called at launch.
    func purgeExpired(now: Date = .now) throws {
        let cutoff = now.addingTimeInterval(-Self.trashRetention)
        try context.delete(model: MermaidDiagram.self, where: #Predicate {
            if let deletedAt = $0.deletedAt { deletedAt < cutoff } else { false }
        })
        try context.save()
    }
}
