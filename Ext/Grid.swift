import AppIntents
import SwiftUI
import UIKit
import WidgetKit

@main
struct ExtBundle: WidgetBundle {
    var body: some Widget {
        GridWidget()
    }
}

struct GridWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Grid", intent: GridConfig.self, provider: GridProvider()) { entry in
            GridView(entry: entry)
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

struct GridConfig: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Grid"

    @Parameter(title: "Start", default: 1)
    var start: Int
}

struct OpenIntent: AppIntent {
    static var title: LocalizedStringResource = "Open"

    @Parameter(title: "ID")
    var bundleID: String

    init() {}

    init(bundleID: String) {
        self.bundleID = bundleID
    }

    func perform() async throws -> some IntentResult {
        Store.openApp(bundleID: bundleID)
        return .result()
    }
}

struct GridIcon: Identifiable {
    let id: String
    let image: UIImage?
}

struct GridEntry: TimelineEntry {
    let date: Date
    let icons: [GridIcon]
}

struct GridProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> GridEntry {
        GridEntry(date: .now, icons: [])
    }

    func snapshot(for configuration: GridConfig, in context: Context) async -> GridEntry {
        readEntry(configuration: configuration, family: context.family)
    }

    func timeline(for configuration: GridConfig, in context: Context) async -> Timeline<GridEntry> {
        Timeline(entries: [readEntry(configuration: configuration, family: context.family)], policy: .never)
    }

    func readEntry(configuration: GridConfig, family: WidgetFamily) -> GridEntry {
        let prefs = Store.readPrefs()
        let count = family == .systemSmall ? 4 : (family == .systemMedium ? 8 : 16)
        let startIndex = max(configuration.start - 1, 0)
        var icons: [GridIcon] = []
        if startIndex < prefs.order.count {
            let endIndex = min(startIndex + count, prefs.order.count)
            for bundleID in prefs.order[startIndex..<endIndex] {
                var image: UIImage?
                if let iconURL = Store.readIconURL(theme: prefs.theme, bundleID: bundleID),
                   let fullImage = UIImage(contentsOfFile: iconURL.path) {
                    image = fullImage.preparingThumbnail(of: CGSize(width: 120, height: 120))
                }
                icons.append(GridIcon(id: bundleID, image: image))
            }
        }
        return GridEntry(date: .now, icons: icons)
    }
}

struct GridView: View {
    @Environment(\.widgetFamily) var family
    let entry: GridEntry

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
        if index < entry.icons.count {
            let icon = entry.icons[index]
            Button(intent: OpenIntent(bundleID: icon.id)) {
                if let image = icon.image {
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
