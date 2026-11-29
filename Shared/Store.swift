import Foundation

struct Prefs: Codable {
    var theme: String = ""
    var order: [String] = []
}

enum StoreError: LocalizedError {
    case noGroup

    var errorDescription: String? {
        "App Group \(Store.groupID) is unavailable"
    }
}

enum Store {
    static var groupID: String {
        var bundleID = Bundle.main.bundleIdentifier ?? ""
        if Bundle.main.bundleURL.pathExtension == "appex" {
            bundleID = bundleID.components(separatedBy: ".").dropLast().joined(separator: ".")
        }
        return "group." + bundleID
    }

    static var rootURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
    }

    static var themesURL: URL? {
        rootURL?.appendingPathComponent("Themes", isDirectory: true)
    }

    static var prefsURL: URL? {
        rootURL?.appendingPathComponent("prefs.json")
    }

    static func readPrefs() -> Prefs {
        guard let prefsURL = prefsURL,
              let data = try? Data(contentsOf: prefsURL),
              let prefs = try? JSONDecoder().decode(Prefs.self, from: data) else {
            return Prefs()
        }
        return prefs
    }

    static func applyPrefs(_ prefs: Prefs) {
        guard let prefsURL = prefsURL, let data = try? JSONEncoder().encode(prefs) else {
            return
        }
        try? data.write(to: prefsURL, options: .atomic)
    }

    static func readThemeNames() -> [String] {
        guard let themesURL = themesURL else {
            return []
        }
        let names = (try? FileManager.default.contentsOfDirectory(atPath: themesURL.path)) ?? []
        return names.filter { !$0.hasPrefix(".") }.sorted()
    }

    static func importTheme(from pickedURL: URL) throws -> String {
        let isAccessing = pickedURL.startAccessingSecurityScopedResource()
        defer {
            if isAccessing {
                pickedURL.stopAccessingSecurityScopedResource()
            }
        }
        guard let themesURL = themesURL else {
            throw StoreError.noGroup
        }
        let fileManager = FileManager.default
        var sourceURL = pickedURL
        let enumerator = fileManager.enumerator(at: pickedURL, includingPropertiesForKeys: nil)
        while let candidateURL = enumerator?.nextObject() as? URL {
            if candidateURL.lastPathComponent == "IconBundles" {
                sourceURL = candidateURL
                break
            }
        }
        let name = pickedURL.deletingPathExtension().lastPathComponent
        let destinationURL = themesURL.appendingPathComponent(name, isDirectory: true)
        try? fileManager.removeItem(at: destinationURL)
        try fileManager.createDirectory(at: destinationURL, withIntermediateDirectories: true)
        for fileURL in try fileManager.contentsOfDirectory(at: sourceURL, includingPropertiesForKeys: nil) {
            if fileURL.pathExtension.lowercased() == "png" {
                try fileManager.copyItem(at: fileURL, to: destinationURL.appendingPathComponent(fileURL.lastPathComponent))
            }
        }
        return name
    }

    static func readBundleIDs(theme: String) -> [String] {
        guard let themesURL = themesURL, !theme.isEmpty else {
            return []
        }
        let themeURL = themesURL.appendingPathComponent(theme, isDirectory: true)
        let fileNames = (try? FileManager.default.contentsOfDirectory(atPath: themeURL.path)) ?? []
        var bundleIDs = Set<String>()
        for fileName in fileNames {
            if !fileName.lowercased().hasSuffix(".png") {
                continue
            }
            var bundleID = String(fileName.dropLast(4))
            var isTrimming = true
            while isTrimming {
                isTrimming = false
                for suffix in ["-large", "@3x", "@2x", "~ipad", "~iphone"] {
                    if bundleID.hasSuffix(suffix) {
                        bundleID = String(bundleID.dropLast(suffix.count))
                        isTrimming = true
                    }
                }
            }
            bundleIDs.insert(bundleID)
        }
        return bundleIDs.sorted()
    }

    static func readIconURL(theme: String, bundleID: String) -> URL? {
        guard let themesURL = themesURL, !theme.isEmpty else {
            return nil
        }
        let themeURL = themesURL.appendingPathComponent(theme, isDirectory: true)
        for suffix in ["-large.png", "@3x.png", "@2x.png", ".png"] {
            let iconURL = themeURL.appendingPathComponent(bundleID + suffix)
            if FileManager.default.fileExists(atPath: iconURL.path) {
                return iconURL
            }
        }
        return nil
    }

    static func getAppName(bundleID: String) -> String {
        guard let proxyClass = NSClassFromString("LSApplicationProxy") as? NSObject.Type,
              let proxy = proxyClass.perform(NSSelectorFromString("applicationProxyForIdentifier:"), with: bundleID)?.takeUnretainedValue() as? NSObject,
              let name = proxy.value(forKey: "localizedName") as? String else {
            return bundleID
        }
        return name
    }

    static func openApp(bundleID: String) {
        guard let workspaceClass = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type,
              let workspace = workspaceClass.perform(NSSelectorFromString("defaultWorkspace"))?.takeUnretainedValue() as? NSObject else {
            return
        }
        _ = workspace.perform(NSSelectorFromString("openApplicationWithBundleID:"), with: bundleID)
    }
}
