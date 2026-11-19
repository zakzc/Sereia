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

    /// Zoom and pan are remembered per diagram. `offset` is where the diagram's top-left corner sits in the canvas.
    var zoom: Double = 1
    var panX: Double = 0
    var panY: Double = 0

    /// The canvas background (Dark, Light, Solarized, or Sepia), stored as its raw value.
    var canvasBackgroundRaw: String = CanvasBackground.light.rawValue
    /// Whether the dotted grid is shown on the canvas.
    var showsGrid: Bool = true

    /// A small PNG shown on the gallery card.
    @Attribute(.externalStorage) var thumbnail: Data?

    init(title: String, code: String, background: CanvasBackground = .light, now: Date = .now) {
        self.title = title
        self.code = code
        self.createdAt = now
        self.modifiedAt = now
        self.canvasBackgroundRaw = background.rawValue
    }

    /// `true` while the diagram is in Recently Deleted. (`isDeleted` is already taken by SwiftData.)
    var isInTrash: Bool { deletedAt != nil }

    var canvasBackground: CanvasBackground {
        get { CanvasBackground(rawValue: canvasBackgroundRaw) ?? .light }
        set { canvasBackgroundRaw = newValue.rawValue }
    }

    /// The saved zoom and pan.
    var savedView: CanvasTransform {
        get { CanvasTransform(scale: CGFloat(zoom), offset: CGPoint(x: panX, y: panY)) }
        set {
            zoom = Double(newValue.scale)
            panX = Double(newValue.offset.x)
            panY = Double(newValue.offset.y)
        }
    }
}
