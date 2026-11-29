import SwiftUI
import UIKit
import UniformTypeIdentifiers
import WidgetKit

@main
struct Main: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
        }
    }
}

struct HomeView: View {
    @State private var prefs = Store.readPrefs()
    @State private var themeNames = Store.readThemeNames()
    @State private var isImporting = false
    @State private var message = ""

    var body: some View {
        NavigationStack {
            List {
                if Store.rootURL == nil {
                    Section {
                        Text("App Group \(Store.groupID) is unavailable")
                            .foregroundStyle(.red)
                    }
                }
                Section("Theme") {
                    ForEach(themeNames, id: \.self) { name in
                        Button {
                            prefs.theme = name
                            applyChanges()
                        } label: {
                            HStack {
                                Text(name)
                                Spacer()
                                if prefs.theme == name {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                        .foregroundStyle(.primary)
                    }
                    Button("Import folder") {
                        isImporting = true
                    }
                }
                Section("Order") {
                    ForEach(Array(prefs.order.enumerated()), id: \.element) { index, bundleID in
                        HStack {
                            Text("\(index + 1)")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                            IconView(theme: prefs.theme, bundleID: bundleID, size: 36)
                            Text(Store.getAppName(bundleID: bundleID))
                        }
                    }
                    .onMove { source, destination in
                        prefs.order.move(fromOffsets: source, toOffset: destination)
                        applyChanges()
                    }
                    .onDelete { offsets in
                        prefs.order.remove(atOffsets: offsets)
                        applyChanges()
                    }
                    NavigationLink("Add apps") {
                        PickerView(prefs: $prefs, onChange: applyChanges)
                    }
                }
                if !message.isEmpty {
                    Section {
                        Text(message)
                    }
                }
            }
            .navigationTitle("Host")
            .toolbar {
                EditButton()
            }
            .fileImporter(isPresented: $isImporting, allowedContentTypes: [.folder]) { result in
                do {
                    let name = try Store.importTheme(from: result.get())
                    themeNames = Store.readThemeNames()
                    prefs.theme = name
                    applyChanges()
                    message = "Imported \(name)"
                } catch {
                    message = error.localizedDescription
                }
            }
        }
    }

    func applyChanges() {
        Store.applyPrefs(prefs)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

struct AppItem: Identifiable {
    let id: String
    let name: String
}

struct PickerView: View {
    @Binding var prefs: Prefs
    let onChange: () -> Void
    @State private var items: [AppItem] = []
    @State private var query = ""

    var body: some View {
        List(getFilteredItems()) { item in
            Button {
                applyToggle(bundleID: item.id)
            } label: {
                HStack {
                    IconView(theme: prefs.theme, bundleID: item.id, size: 40)
                    VStack(alignment: .leading) {
                        Text(item.name)
                        Text(item.id)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if prefs.order.contains(item.id) {
                        Image(systemName: "checkmark")
                    }
                }
            }
            .foregroundStyle(.primary)
        }
        .searchable(text: $query)
        .navigationTitle("Apps")
        .task {
            populateItems()
        }
    }

    func getFilteredItems() -> [AppItem] {
        if query.isEmpty {
            return items
        }
        return items.filter { item in
            item.name.localizedCaseInsensitiveContains(query) || item.id.localizedCaseInsensitiveContains(query)
        }
    }

    func applyToggle(bundleID: String) {
        if let index = prefs.order.firstIndex(of: bundleID) {
            prefs.order.remove(at: index)
        } else {
            prefs.order.append(bundleID)
        }
        onChange()
    }

    func populateItems() {
        var namedItems: [AppItem] = []
        var unnamedItems: [AppItem] = []
        for bundleID in Store.readBundleIDs(theme: prefs.theme) {
            let name = Store.getAppName(bundleID: bundleID)
            if name == bundleID {
                unnamedItems.append(AppItem(id: bundleID, name: name))
            } else {
                namedItems.append(AppItem(id: bundleID, name: name))
            }
        }
        namedItems.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        items = namedItems + unnamedItems
    }
}

struct IconView: View {
    let theme: String
    let bundleID: String
    let size: CGFloat

    var body: some View {
        if let iconURL = Store.readIconURL(theme: theme, bundleID: bundleID),
           let image = UIImage(contentsOfFile: iconURL.path) {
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
}
