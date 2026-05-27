import Foundation

struct WindowBounds: Codable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double
}

struct RecentFileEntry: Codable, Equatable {
    var filePath: String
    var bookmark: Data?
}

struct OpenFileEntry: Codable {
    var filePath: String
    var bookmark: Data?
    var bounds: WindowBounds?
}

struct AppStateData: Codable {
    var recentFiles: [RecentFileEntry] = []
    var openFiles: [OpenFileEntry] = []
    var reopenLastFiles: Bool = false
    var autoRefresh: Bool = true
    var lastWindowBounds: WindowBounds?

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        // Support both old [String] and new [RecentFileEntry] formats
        if let entries = try? container.decode([RecentFileEntry].self, forKey: .recentFiles) {
            recentFiles = entries
        } else if let paths = try? container.decode([String].self, forKey: .recentFiles) {
            recentFiles = paths.map { RecentFileEntry(filePath: $0) }
        }

        openFiles = (try? container.decode([OpenFileEntry].self, forKey: .openFiles)) ?? []
        reopenLastFiles = (try? container.decode(Bool.self, forKey: .reopenLastFiles)) ?? false
        autoRefresh = (try? container.decode(Bool.self, forKey: .autoRefresh)) ?? true
        lastWindowBounds = try? container.decode(WindowBounds?.self, forKey: .lastWindowBounds)
    }
}

final class AppState {
    static let shared = AppState()
    static let maxRecent = 10

    private let stateFileURL: URL

    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appDir = appSupport.appendingPathComponent("MD View")
        try? FileManager.default.createDirectory(at: appDir, withIntermediateDirectories: true)
        stateFileURL = appDir.appendingPathComponent("state.json")
    }

    func load() -> AppStateData {
        guard let data = try? Data(contentsOf: stateFileURL),
              let state = try? JSONDecoder().decode(AppStateData.self, from: data) else {
            return AppStateData()
        }
        return state
    }

    func save(_ state: AppStateData) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: stateFileURL, options: .atomic)
    }

    func update(_ block: (inout AppStateData) -> Void) {
        var state = load()
        block(&state)
        save(state)
    }

    func addRecentFile(_ path: String, bookmark: Data? = nil) {
        update { state in
            let entry = RecentFileEntry(filePath: path, bookmark: bookmark)
            state.recentFiles = [entry] + state.recentFiles.filter { $0.filePath != path }
            if state.recentFiles.count > AppState.maxRecent {
                state.recentFiles = Array(state.recentFiles.prefix(AppState.maxRecent))
            }
        }
    }

    // MARK: - Bookmark helpers

    static func createBookmark(for path: String) -> Data? {
        let url = URL(fileURLWithPath: path)
        return try? url.bookmarkData(
            options: [],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
    }

    static func resolveBookmark(_ data: Data) -> (path: String, isStale: Bool)? {
        var isStale = false
        guard let url = try? URL(
            resolvingBookmarkData: data,
            options: [],
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        ) else {
            return nil
        }
        return (url.path, isStale)
    }
}
