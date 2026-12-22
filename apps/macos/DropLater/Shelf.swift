import Foundation
import Combine

enum ShelfColor: String, CaseIterable {
    case neutral, blue, purple, pink, orange, green, teal
}

@MainActor
final class Shelf: ObservableObject {
    @Published var name: String
    @Published var color: ShelfColor
    @Published var pinned = false
    @Published var dock: DockEdge?

    init(name: String = "Shelf", color: ShelfColor = .neutral) {
        self.name = name
        self.color = color
    }

    var menuTitle: String {
        let detail = files.isEmpty ? "Empty" : files.count == 1 ? files[0].lastPathComponent : "\(files.count) files"
        return "\(name)  ·  \(detail)"
    }

    @Published private(set) var files: [URL] = []
    @Published private(set) var selection: Set<URL> = []
    @Published var hovering = false
    @Published var notice: String?

    @Published var expanded = false
    @Published var progress: CGFloat?
    private var anchor: URL?

    var payload: [URL] { selection.isEmpty ? files : files.filter(selection.contains) }

    var count: Int { selection.isEmpty ? files.count : selection.count }

    func append(_ urls: [URL]) {
        notice = nil
        var known = Set(files)
        for url in urls where url.isFileURL {
            let path = url.standardizedFileURL
            if known.insert(path).inserted { files.append(path) }
        }
    }

    func toggle(_ url: URL) {
        guard files.contains(url) else { return }
        anchor = url
        if !selection.insert(url).inserted { selection.remove(url) }
        notice = nil
    }

    func select(_ url: URL, extending: Bool, range: Bool) {
        guard let index = files.firstIndex(of: url) else { return }
        if range, let anchor, let start = files.firstIndex(of: anchor) {
            let span = files[min(start, index)...max(start, index)]
            selection = extending ? selection.union(span) : Set(span)
        } else if extending {
            toggle(url)
        } else {
            anchor = url
            selection = [url]
        }
        notice = nil
    }

    func selectAll() {
        selection = Set(files)
        anchor = files.first
        notice = nil
    }

    func remove(_ urls: Set<URL>) {
        files.removeAll { urls.contains($0) }
        selection.subtract(urls)
        if let anchor, urls.contains(anchor) { self.anchor = nil }
        if files.isEmpty { expanded = false }
        notice = nil
    }

    func clearSelection() {
        anchor = nil
        selection.removeAll()
        notice = nil
    }

    // Value semantics keep the session independent of subsequent changes to the shelf.
    func snapshot(dragging file: URL? = nil) -> [URL]? {
        let items: [URL]
        if let file, !selection.contains(file) {
            guard files.contains(file) else { return nil }
            items = [file]
        } else {
            items = payload
        }
        guard !items.isEmpty else { return nil }
        for item in items {
            var directory: ObjCBool = false
            let manager = FileManager.default
            guard manager.fileExists(atPath: item.path, isDirectory: &directory),
                  !directory.boolValue, manager.isReadableFile(atPath: item.path) else {
                notice = "Unavailable: \(item.lastPathComponent)"
                return nil
            }
        }
        notice = nil
        return items
    }
}
