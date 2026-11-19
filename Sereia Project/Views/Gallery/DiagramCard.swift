import SwiftUI
import AppKit

/// The thumbnail, or a placeholder if the diagram has none yet.
private struct DiagramThumbnail: View {
    let diagram: MermaidDiagram

    var body: some View {
        ZStack {
            Rectangle().fill(.quaternary)
            if let data = diagram.thumbnail, let image = NSImage(data: data) {
                // The thumbnail already has the diagram's background, so it fills the card.
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "point.3.connected.trianglepath.dotted")
                    .font(.largeTitle)
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

/// A gallery card, like a board in Freeform: a thumbnail with the title and date underneath.
struct DiagramCard: View {
    let diagram: MermaidDiagram

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            DiagramThumbnail(diagram: diagram)
                .aspectRatio(4 / 3, contentMode: .fit)
                .clipShape(.rect(cornerRadius: 14))
                .overlay(alignment: .topTrailing) {
                    if diagram.isFavorite {
                        Image(systemName: "star.fill")
                            .foregroundStyle(.yellow)
                            .padding(8)
                            .accessibilityHidden(true)
                    }
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(diagram.title)
                    .font(.headline)
                    .lineLimit(1)
                Text(diagram.modifiedAt, format: .dateTime.day().month().year())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// A row for the list layout.
struct DiagramRow: View {
    let diagram: MermaidDiagram

    var body: some View {
        HStack(spacing: 12) {
            DiagramThumbnail(diagram: diagram)
                .frame(width: 64, height: 48)
                .clipShape(.rect(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                Text(diagram.title)
                    .font(.headline)
                    .lineLimit(1)
                Text(diagram.modifiedAt, format: .dateTime.day().month().year().hour().minute())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if diagram.isFavorite {
                Image(systemName: "star.fill")
                    .foregroundStyle(.yellow)
                    .accessibilityLabel("Favorite")
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
