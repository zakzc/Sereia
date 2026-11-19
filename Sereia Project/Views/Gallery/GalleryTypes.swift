import Foundation

/// The sections in the gallery sidebar.
enum LibrarySection: Hashable {
    case all, favorites, recentlyDeleted

    var title: String {
        switch self {
        case .all: "All Diagrams"
        case .favorites: "Favorites"
        case .recentlyDeleted: "Recently Deleted"
        }
    }

    var systemImage: String {
        switch self {
        case .all: "square.grid.2x2"
        case .favorites: "star"
        case .recentlyDeleted: "trash"
        }
    }
}

enum DiagramSort: String, CaseIterable, Identifiable {
    case modified, created, name

    var id: String { rawValue }

    var title: String {
        switch self {
        case .modified: "Date Modified"
        case .created: "Date Created"
        case .name: "Name"
        }
    }

    var sortDescriptors: [SortDescriptor<MermaidDiagram>] {
        switch self {
        case .modified: [SortDescriptor(\.modifiedAt, order: .reverse)]
        case .created: [SortDescriptor(\.createdAt, order: .reverse)]
        case .name: [SortDescriptor(\.title, comparator: .localizedStandard)]
        }
    }
}

enum GalleryLayout: String, CaseIterable, Identifiable {
    case grid, list

    var id: String { rawValue }

    var title: String {
        switch self {
        case .grid: "Grid"
        case .list: "List"
        }
    }

    var systemImage: String {
        switch self {
        case .grid: "square.grid.2x2"
        case .list: "list.bullet"
        }
    }
}
