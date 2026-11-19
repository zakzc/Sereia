import SwiftUI
import SwiftData

/// The home screen: a sidebar of sections and a gallery of diagram cards, like Freeform's board browser.
struct GalleryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<MermaidDiagram> { $0.deletedAt == nil }) private var activeDiagrams: [MermaidDiagram]

    @AppStorage("gallery.sort") private var sort = DiagramSort.modified
    @AppStorage("gallery.layout") private var layout = GalleryLayout.grid

    @State private var section: LibrarySection? = .all
    @State private var searchText = ""
    @State private var openDiagram: MermaidDiagram?

    private var currentSection: LibrarySection { section ?? .all }

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            NavigationStack {
                DiagramCollectionView(section: currentSection,
                                      searchText: searchText,
                                      sort: $sort,
                                      layout: $layout,
                                      open: { openDiagram = $0 })
                    // A new query for each section, sort order and search text.
                    .id("\(currentSection)-\(sort.rawValue)-\(searchText)")
                    .navigationDestination(item: $openDiagram) { DiagramDetailView(diagram: $0) }
            }
            .searchable(text: $searchText, placement: .toolbar, prompt: "Search diagrams")
        }
        .frame(minWidth: 760, minHeight: 480)
        .onChange(of: section) { openDiagram = nil }
        .task {
            // Recently Deleted diagrams are removed after 30 days.
            try? DiagramStore(context: modelContext).purgeExpired()
        }
    }

    private var sidebar: some View {
        List(selection: $section) {
            ForEach([LibrarySection.all, .favorites, .recentlyDeleted], id: \.self) { section in
                Label(section.title, systemImage: section.systemImage).tag(section)
            }
        }
        .navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 280)
        .safeAreaInset(edge: .bottom) { counter }
    }

    /// "12 of 50", and a message when the library is full.
    private var counter: some View {
        let isFull = activeDiagrams.count >= DiagramStore.maxDiagrams
        return VStack(alignment: .leading, spacing: 2) {
            Text("\(activeDiagrams.count) of \(DiagramStore.maxDiagrams) diagrams")
                .font(.callout)
                .foregroundStyle(isFull ? .orange : .secondary)
            if isFull {
                Text(DiagramStoreError.libraryFull.localizedDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .accessibilityElement(children: .combine)
    }
}
