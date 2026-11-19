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
        // Small enough to open fully inside a portrait 1080-point-wide display, so it never reaches onto the next one.
        .defaultSize(width: 1000, height: 680)
        .commands { CanvasCommands() }
    }
}
