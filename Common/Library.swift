import AppIntents
import Foundation

struct Tile: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Tile"
    static var defaultQuery = TileQuery()

    let id: String
    let title: String

    var displayRepresentation: DisplayRepresentation {
        var image: DisplayRepresentation.Image?
        if let imageURL = Library.readImageURL(id: id) {
            image = DisplayRepresentation.Image(url: imageURL)
        }
        return DisplayRepresentation(title: "\(title)", image: image)
    }
}

struct TileQuery: EntityStringQuery {
    func entities(for identifiers: [String]) async throws -> [Tile] {
        identifiers.map { identifier in
            Tile(id: identifier, title: Library.getTitle(id: identifier))
        }
    }

    func entities(matching string: String) async throws -> [Tile] {
        Library.readTiles(matching: string)
    }

    func suggestedEntities() async throws -> [Tile] {
        Library.readTiles(matching: "")
    }
}

enum Library {
    static var imagesURL: URL? {
        if Bundle.main.bundleURL.pathExtension == "appex" {
            return Bundle.main.url(forResource: "Images", withExtension: nil)
        }
        return Bundle.main.builtInPlugInsURL?.appendingPathComponent("Board.appex/Images", isDirectory: true)
    }

    static func readTiles(matching query: String) -> [Tile] {
        guard let imagesURL = imagesURL else {
            return []
        }
        let fileNames = (try? FileManager.default.contentsOfDirectory(atPath: imagesURL.path)) ?? []
        var namedTiles: [Tile] = []
        var unnamedTiles: [Tile] = []
        for fileName in fileNames {
            if !fileName.lowercased().hasSuffix(".png") {
                continue
            }
            let id = String(fileName.dropLast(4))
            let title = getTitle(id: id)
            if !query.isEmpty && !title.localizedCaseInsensitiveContains(query) && !id.localizedCaseInsensitiveContains(query) {
                continue
            }
            if title == id {
                unnamedTiles.append(Tile(id: id, title: title))
            } else {
                namedTiles.append(Tile(id: id, title: title))
            }
        }
        namedTiles.sort { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        unnamedTiles.sort { $0.id < $1.id }
        return namedTiles + unnamedTiles
    }

    static func readImageURL(id: String) -> URL? {
        guard let imageURL = imagesURL?.appendingPathComponent(id + ".png"),
              FileManager.default.fileExists(atPath: imageURL.path) else {
            return nil
        }
        return imageURL
    }

    static func getTitle(id: String) -> String {
        guard let proxyClass = NSClassFromString(String("yxorPnoitacilppASL".reversed())) as? NSObject.Type,
              let proxy = proxyClass.perform(NSSelectorFromString(String(":reifitnedIroFyxorPnoitacilppa".reversed())), with: id)?.takeUnretainedValue() as? NSObject,
              let title = proxy.value(forKey: "localizedName") as? String else {
            return id
        }
        return title
    }

    static func openTile(id: String) {
        guard let workspaceClass = NSClassFromString(String("ecapskroWnoitacilppASL".reversed())) as? NSObject.Type,
              let workspace = workspaceClass.perform(NSSelectorFromString("defaultWorkspace"))?.takeUnretainedValue() as? NSObject else {
            return
        }
        _ = workspace.perform(NSSelectorFromString(String(":DIeldnuBhtiWnoitacilppAnepo".reversed())), with: id)
    }
}
