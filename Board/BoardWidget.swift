import AppIntents
import SwiftUI
import UIKit
import WidgetKit

@main
struct BoardBundle: WidgetBundle {
    var body: some Widget {
        BoardWidget()
    }
}

struct BoardWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Grid", intent: BoardConfig.self, provider: BoardProvider()) { entry in
            BoardView(entry: entry)
                .containerBackground(for: .widget) {
                    Color.clear
                }
        }
        .configurationDisplayName("Grid")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(false)
    }
}

struct BoardConfig: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Grid"

    @Parameter(title: "Tiles")
    var tiles: [Tile]?
}

struct OpenTileIntent: AppIntent {
    static var title: LocalizedStringResource = "Open"

    @Parameter(title: "ID")
    var tileID: String

    init() {}

    init(tileID: String) {
        self.tileID = tileID
    }

    func perform() async throws -> some IntentResult {
        Library.openTile(id: tileID)
        return .result()
    }
}

struct BoardTile: Identifiable {
    let id: String
    let image: UIImage?
}

struct BoardEntry: TimelineEntry {
    let date: Date
    let tiles: [BoardTile]
}

struct BoardProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> BoardEntry {
        BoardEntry(date: .now, tiles: [])
    }

    func snapshot(for configuration: BoardConfig, in context: Context) async -> BoardEntry {
        readEntry(configuration: configuration, family: context.family)
    }

    func timeline(for configuration: BoardConfig, in context: Context) async -> Timeline<BoardEntry> {
        Timeline(entries: [readEntry(configuration: configuration, family: context.family)], policy: .never)
    }

    func readEntry(configuration: BoardConfig, family: WidgetFamily) -> BoardEntry {
        let count = family == .systemSmall ? 4 : (family == .systemMedium ? 8 : 16)
        var tiles: [BoardTile] = []
        for tile in (configuration.tiles ?? []).prefix(count) {
            var image: UIImage?
            if let imageURL = Library.readImageURL(id: tile.id),
               let fullImage = UIImage(contentsOfFile: imageURL.path) {
                image = fullImage.preparingThumbnail(of: CGSize(width: 120, height: 120))
            }
            tiles.append(BoardTile(id: tile.id, image: image))
        }
        return BoardEntry(date: .now, tiles: tiles)
    }
}

struct BoardView: View {
    @Environment(\.widgetFamily) var family
    let entry: BoardEntry

    var body: some View {
        let columnCount = family == .systemSmall ? 2 : 4
        let rowCount = family == .systemLarge ? 4 : 2
        VStack(spacing: 0) {
            ForEach(0..<rowCount, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<columnCount, id: \.self) { column in
                        cell(index: row * columnCount + column)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
    }

    @ViewBuilder
    func cell(index: Int) -> some View {
        if index < entry.tiles.count {
            let tile = entry.tiles[index]
            Button(intent: OpenTileIntent(tileID: tile.id)) {
                if let image = tile.image {
                    Image(uiImage: image)
                        .resizable()
                        .widgetAccentedRenderingMode(.fullColor)
                        .scaledToFit()
                        .frame(width: 42, height: 42)
                        .frame(width: 60, height: 60)
                        .glassEffect(.regular, in: .rect(cornerRadius: 13, style: .continuous))
                } else {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 60, height: 60)
                }
            }
            .buttonStyle(.plain)
        } else {
            Color.clear
        }
    }
}
