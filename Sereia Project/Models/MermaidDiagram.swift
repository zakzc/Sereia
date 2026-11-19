import Foundation
import SwiftData

/// A saved Mermaid diagram. Stored locally with SwiftData.
@Model
final class MermaidDiagram {
    var id: UUID = UUID()
    var title: String
    /// The Mermaid source, including any frontmatter.
    var code: String
    var createdAt: Date
    var modifiedAt: Date
    var isFavorite: Bool = false
    /// Set when the diagram is moved to Recently Deleted. `nil` means the diagram is active.
    var deletedAt: Date?

    /// Zoom and pan are remembered per diagram (used by the canvas in M3).
    var zoom: Double = 1
    var panX: Double = 0
    var panY: Double = 0

    /// A small PNG shown on the gallery card.
    @Attribute(.externalStorage) var thumbnail: Data?

    init(title: String, code: String, now: Date = .now) {
        self.title = title
        self.code = code
        self.createdAt = now
        self.modifiedAt = now
    }

    /// `true` while the diagram is in Recently Deleted. (`isDeleted` is already taken by SwiftData.)
    var isInTrash: Bool { deletedAt != nil }
}
