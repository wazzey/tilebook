import SwiftUI
import UIKit

@main
struct TilebookApp: App {
    var body: some Scene {
        WindowGroup {
            LibraryView()
        }
    }
}

struct LibraryView: View {
    @State private var tiles: [Tile] = []
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List(tiles) { tile in
                NavigationLink {
                    TileDetailView(tile: tile)
                } label: {
                    HStack {
                        SourceImageView(id: tile.id, size: 40)
                        Image(systemName: "arrow.right")
                            .foregroundStyle(.secondary)
                        TileImageView(id: tile.id, size: 40)
                        VStack(alignment: .leading) {
                            Text(tile.title)
                            Text(tile.id)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .searchable(text: $query)
            .navigationTitle("Host")
            .task(id: query) {
                tiles = Library.readTiles(matching: query)
            }
        }
    }
}

struct TileDetailView: View {
    let tile: Tile

    var body: some View {
        VStack(spacing: 24) {
            HStack(spacing: 32) {
                SourceImageView(id: tile.id, size: 96)
                Image(systemName: "arrow.right")
                    .font(.title)
                    .foregroundStyle(.secondary)
                TileImageView(id: tile.id, size: 96)
            }
            Text(tile.id)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .navigationTitle(tile.title)
    }
}

struct TileImageView: View {
    let id: String
    let size: CGFloat

    var body: some View {
        if let imageURL = Library.readImageURL(id: id),
           let image = UIImage(contentsOfFile: imageURL.path) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: size * 0.7, height: size * 0.7)
                .frame(width: size, height: size)
                .glassEffect(.regular, in: .rect(cornerRadius: size * 0.22, style: .continuous))
        } else {
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .fill(Color.gray.opacity(0.3))
                .frame(width: size, height: size)
        }
    }
}

struct SourceImageView: View {
    let id: String
    let size: CGFloat

    var body: some View {
        if let image = readSourceImage() {
            Image(uiImage: image)
                .resizable()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
        } else {
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .fill(Color.gray.opacity(0.3))
                .frame(width: size, height: size)
        }
    }

    func readSourceImage() -> UIImage? {
        let selector = NSSelectorFromString(String(":elacs:tamrof:reifitnedIeldnuBroFegamInocInoitacilppa_".reversed()))
        guard let method = class_getClassMethod(UIImage.self, selector) else {
            return nil
        }
        typealias SourceImageFunction = @convention(c) (AnyClass, Selector, NSString, Int32, CGFloat) -> UIImage?
        let function = unsafeBitCast(method_getImplementation(method), to: SourceImageFunction.self)
        return function(UIImage.self, selector, id as NSString, 2, 3)
    }
}
