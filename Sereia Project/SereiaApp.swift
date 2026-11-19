import SwiftUI
import SwiftData

@main struct SereiaApp: App {
    /// The library lives in a local store only. There is no iCloud or other sync.
    private let container: ModelContainer = {
        let configuration = ModelConfiguration(cloudKitDatabase: .none)
        do {
            return try ModelContainer(for: MermaidDiagram.self, configurations: configuration)
        } catch {
            fatalError("Could not open the diagram library: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            GalleryView()
        }
        .modelContainer(container)
        .defaultSize(width: 1100, height: 720)
        .commands { CanvasCommands() }
    }
}
