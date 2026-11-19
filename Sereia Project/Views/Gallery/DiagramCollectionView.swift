import SwiftUI
import SwiftData

/// The cards (or rows) for one sidebar section, plus the toolbar and the dialogs that go with them.
struct DiagramCollectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var diagrams: [MermaidDiagram]

    private let section: LibrarySection
    private let searchText: String
    @Binding private var sort: DiagramSort
    @Binding private var layout: GalleryLayout
    private let open: (MermaidDiagram) -> Void

    @State private var renameTarget: MermaidDiagram?
    @State private var renameText = ""
    @State private var trashTarget: MermaidDiagram?
    @State private var permanentDeleteTarget: MermaidDiagram?
    @State private var showEmptyTrashConfirmation = false
    @State private var errorMessage: String?

    init(section: LibrarySection,
         searchText: String,
         sort: Binding<DiagramSort>,
         layout: Binding<GalleryLayout>,
         open: @escaping (MermaidDiagram) -> Void) {
        self.section = section
        self.searchText = searchText
        self._sort = sort
        self._layout = layout
        self.open = open

        // The search matches the title or the Mermaid code.
        let search = searchText
        let predicate: Predicate<MermaidDiagram>
        switch section {
        case .all:
            predicate = #Predicate {
                $0.deletedAt == nil
                    && (search.isEmpty || $0.title.localizedStandardContains(search) || $0.code.localizedStandardContains(search))
            }
        case .favorites:
            predicate = #Predicate {
                $0.deletedAt == nil && $0.isFavorite
                    && (search.isEmpty || $0.title.localizedStandardContains(search) || $0.code.localizedStandardContains(search))
            }
        case .recentlyDeleted:
            predicate = #Predicate {
                $0.deletedAt != nil
                    && (search.isEmpty || $0.title.localizedStandardContains(search) || $0.code.localizedStandardContains(search))
            }
        }
        _diagrams = Query(filter: predicate, sort: sort.wrappedValue.sortDescriptors)
    }

    private var store: DiagramStore { DiagramStore(context: modelContext) }
    private var isFull: Bool { store.isFull }
    private var isTrash: Bool { section == .recentlyDeleted }

    var body: some View {
        Group {
            if diagrams.isEmpty {
                emptyState
            } else {
                switch layout {
                case .grid: grid
                case .list: list
                }
            }
        }
        .navigationTitle(section.title)
        .toolbar { toolbarContent }
        .alert("Rename Diagram", isPresented: isPresented($renameTarget)) {
            TextField("Title", text: $renameText)
            Button("Rename") {
                if let diagram = renameTarget { perform { try store.rename(diagram, to: renameText) } }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Move this diagram to Recently Deleted?",
                            isPresented: isPresented($trashTarget),
                            titleVisibility: .visible,
                            presenting: trashTarget) { diagram in
            Button("Move “\(diagram.title)” to Recently Deleted", role: .destructive) {
                perform { try store.moveToTrash(diagram) }
            }
        } message: { _ in
            Text("You can restore it for 30 days.")
        }
        .confirmationDialog("Delete this diagram permanently?",
                            isPresented: isPresented($permanentDeleteTarget),
                            titleVisibility: .visible,
                            presenting: permanentDeleteTarget) { diagram in
            Button("Delete “\(diagram.title)” Permanently", role: .destructive) {
                perform { try store.deletePermanently(diagram) }
            }
        } message: { _ in
            Text("This can’t be undone.")
        }
        .confirmationDialog("Delete everything in Recently Deleted?",
                            isPresented: $showEmptyTrashConfirmation,
                            titleVisibility: .visible) {
            Button("Delete All Permanently", role: .destructive) {
                perform { try store.emptyTrash() }
            }
        } message: {
            Text("This can’t be undone.")
        }
        .alert("Something went wrong", isPresented: isPresented($errorMessage)) {
            Button("OK") {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: Layouts

    private var grid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 200, maximum: 300), spacing: 24)], spacing: 28) {
                ForEach(diagrams) { diagram in
                    Button { openIfActive(diagram) } label: { DiagramCard(diagram: diagram) }
                        .buttonStyle(.plain)
                        .contextMenu { contextMenu(for: diagram) }
                }
            }
            .padding(28)
        }
    }

    private var list: some View {
        List(diagrams) { diagram in
            Button { openIfActive(diagram) } label: { DiagramRow(diagram: diagram) }
                .buttonStyle(.plain)
                .contextMenu { contextMenu(for: diagram) }
        }
    }

    // MARK: Empty states

    @ViewBuilder private var emptyState: some View {
        if !searchText.isEmpty {
            ContentUnavailableView.search(text: searchText)
        } else {
            switch section {
            case .all:
                ContentUnavailableView {
                    Label("No Diagrams Yet", systemImage: "point.3.connected.trianglepath.dotted")
                } description: {
                    Text("Write Mermaid code and see it as a diagram.")
                } actions: {
                    Button("Create Your First Diagram") { create() }
                        .buttonStyle(.borderedProminent)
                    Menu("Start from a Template") { templateButtons }
                }
            case .favorites:
                ContentUnavailableView("No Favorites", systemImage: "star",
                                       description: Text("Mark a diagram as a favorite to find it here."))
            case .recentlyDeleted:
                ContentUnavailableView("Nothing Deleted", systemImage: "trash",
                                       description: Text("Deleted diagrams stay here for 30 days."))
            }
        }
    }

    // MARK: Toolbar

    @ToolbarContentBuilder private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .secondaryAction) {
            Picker("Layout", selection: $layout) {
                ForEach(GalleryLayout.allCases) { Label($0.title, systemImage: $0.systemImage).tag($0) }
            }
            .pickerStyle(.segmented)

            Menu("Sort", systemImage: "arrow.up.arrow.down") {
                Picker("Sort By", selection: $sort) {
                    ForEach(DiagramSort.allCases) { Text($0.title).tag($0) }
                }
            }
        }

        ToolbarItem(placement: .primaryAction) {
            if isTrash {
                Button("Delete All", systemImage: "trash") { showEmptyTrashConfirmation = true }
                    .disabled(diagrams.isEmpty)
            } else {
                Menu("New Diagram", systemImage: "plus") {
                    templateButtons
                } primaryAction: {
                    create()
                }
                .disabled(isFull)
                .help(isFull ? DiagramStoreError.libraryFull.localizedDescription : "New Diagram")
            }
        }
    }

    @ViewBuilder private var templateButtons: some View {
        ForEach(DiagramTemplate.allCases) { template in
            Button(template.name, systemImage: template.systemImage) { create(template) }
        }
    }

    // MARK: Context menu

    @ViewBuilder private func contextMenu(for diagram: MermaidDiagram) -> some View {
        if diagram.isInTrash {
            Button("Restore", systemImage: "arrow.uturn.backward") {
                perform { try store.restore(diagram) }
            }
            .disabled(isFull)
            Divider()
            Button("Delete Permanently…", systemImage: "trash", role: .destructive) {
                permanentDeleteTarget = diagram
            }
        } else {
            Button("Open", systemImage: "arrow.up.forward.app") { open(diagram) }
            Button("Rename…", systemImage: "pencil") {
                renameText = diagram.title
                renameTarget = diagram
            }
            Button("Duplicate", systemImage: "plus.square.on.square") {
                perform { try store.duplicate(diagram) }
            }
            .disabled(isFull)
            Button(diagram.isFavorite ? "Remove from Favorites" : "Add to Favorites",
                   systemImage: diagram.isFavorite ? "star.slash" : "star") {
                perform { try store.toggleFavorite(diagram) }
            }
            Divider()
            Button("Delete…", systemImage: "trash", role: .destructive) { trashTarget = diagram }
        }
    }

    // MARK: Actions

    private func openIfActive(_ diagram: MermaidDiagram) {
        if !diagram.isInTrash { open(diagram) }
    }

    private func create(_ template: DiagramTemplate = .flowchart) {
        perform {
            let diagram = try store.create(title: template.name, code: template.code)
            open(diagram)
        }
    }

    private func perform(_ work: () throws -> Void) {
        do {
            try work()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// A binding that is `true` while `item` is set, for alerts and dialogs.
    private func isPresented<Item>(_ item: Binding<Item?>) -> Binding<Bool> {
        Binding(get: { item.wrappedValue != nil }, set: { if !$0 { item.wrappedValue = nil } })
    }
}
