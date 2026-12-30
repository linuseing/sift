import AppKit
import Observation
import SiftBridge

@Observable
final class SearchModel {
    static let maxResults = 9

    var query = "" {
        didSet { if query != oldValue { queryChanged() } }
    }
    private(set) var results: [SearchResult] = []
    /// Group titles by the index of the result they stand above. Empty if
    /// there is only one group, which needs none.
    private(set) var headers: [Int: String] = [:]
    private(set) var favorites: Set<String> = []
    var selection = 0
    /// More results may follow.
    private(set) var isSearching = false
    /// The selected action while the menu with all of them is open.
    private(set) var selectedAction: Int? {
        didSet { onLayoutChanged() }
    }

    /// Whether the selected result is shown in place of the list.
    private(set) var isPreviewing = false {
        didSet { if isPreviewing != oldValue { onLayoutChanged() } }
    }

    @ObservationIgnored var onCommand: (LauncherCommand) -> Void = { _ in }
    @ObservationIgnored var onLayoutChanged: () -> Void = {}
    @ObservationIgnored private let engine: SiftEngine
    @ObservationIgnored private let indexer: FileIndexer
    @ObservationIgnored private let fileSearch: FileSearch
    @ObservationIgnored private let plugins: PluginLibrary
    @ObservationIgnored private var files: [Item] = []
    /// Concurrent, so a slow disk only holds up its own folders.
    @ObservationIgnored private let pathQueue = DispatchQueue(
        label: "dev.sift.Sift.paths", qos: .userInitiated, attributes: .concurrent
    )

    init(engine: SiftEngine, indexer: FileIndexer, plugins: PluginLibrary) {
        self.engine = engine
        self.indexer = indexer
        fileSearch = FileSearch(engine: engine, indexer: indexer)
        self.plugins = plugins
    }

    func reset() {
        fileSearch.cancel()
        isSearching = false
        files = []
        plugins.reload()
        engine.setCommands(commands: BuiltInCommand.all + plugins.searchable)
        favorites = Set(engine.favorites())
        engine.setOffersWebSearch(offers: WebSearch.isAvailable)  // The settings may have changed.
        selectedAction = nil
        isPreviewing = false
        query = ""
        updateResults()
        selection = 0
    }

    var isIndexing: Bool { indexer.isReading }

    var selectedResult: SearchResult? {
        results.indices.contains(selection) ? results[selection] : nil
    }

    /// For the selected result.
    var actions: [SearchAction] {
        guard let selectedResult, let id = selectedResult.id else { return [] }
        let files: [SearchAction] = selectedResult.pathInFinder == nil ? [] : [.preview, .showInFinder, .copyPath]
        return [.open] + files + [favorites.contains(id) ? .removeFavorite : .addFavorite]
    }

    func toggleActions() {
        selectedAction = selectedAction == nil && !actions.isEmpty ? 0 : nil
    }

    /// Returns false if there is nothing to preview.
    func togglePreview() -> Bool {
        guard isPreviewing || selectedResult?.pathInFinder != nil else { return false }
        isPreviewing.toggle()
        return true
    }

    func closePreview() {
        isPreviewing = false
    }

    func moveActionSelection(by offset: Int) {
        guard let selectedAction else { return }
        self.selectedAction = (selectedAction + offset + actions.count) % actions.count
    }

    func command(id: String) -> LauncherCommand? {
        LauncherCommand(id: id, plugins: plugins)
    }

    func moveSelection(by offset: Int) {
        guard !results.isEmpty else { return }
        selection = (selection + offset + results.count) % results.count
    }

    /// Runs the selected result. Returns false if there is none.
    func activateSelection() -> Bool {
        guard let selectedResult else { return false }
        switch selectedResult {
        case .calculation(let value):
            NSPasteboard.general.replaceContents(with: value)
        case .app(_, let path), .folder(_, let path, _), .file(_, let path, _):
            open(path)
        case .setting(_, let path):
            if SettingsPages.open(path) { recordUse(path, query: query) }
        case .command(_, let id):
            guard let command = command(id: id) else {
                logger.error("Unknown command: \(id, privacy: .public)")
                return false
            }
            recordUse(id, query: query)
            onCommand(command)
        case .webSearch:
            return WebSearch.open(query)
        }
        return true
    }

    /// Makes the selected result a favorite, or no longer one. Returns false
    /// if that isn't possible.
    func toggleFavorite() -> Bool {
        guard let id = selectedResult?.id else { return false }
        do {
            guard try engine.toggleFavorite(id: id) else { return false }
        } catch {
            logger.error("Could not save a favorite: \(error.localizedDescription)")
            return false
        }
        favorites = Set(engine.favorites())
        if isStart { keepSelection { updateResults() } }
        return true
    }

    /// Selects the item in a Finder window. Returns false if the selected
    /// result isn't one Finder can show.
    func revealSelection() -> Bool {
        guard let path = selectedResult?.pathInFinder else { return false }
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
        recordUse(path, query: query)
        return true
    }

    /// Returns false if the selected result has no path.
    func copySelectionPath() -> Bool {
        guard let path = selectedResult?.pathInFinder else { return false }
        NSPasteboard.general.replaceContents(with: path)
        recordUse(path, query: query)
        return true
    }

    /// Fills in the selected name while a path is being typed. Returns false
    /// if there is nothing to fill in.
    func completeSelection() -> Bool {
        guard TypedPath.expand(query) != nil, let selectedResult else { return false }
        switch selectedResult {
        case .folder(_, let path, _): query = TypedPath.complete(query, with: path, isFolder: true)
        case .file(_, let path, _): query = TypedPath.complete(query, with: path, isFolder: false)
        case .calculation, .app, .command, .setting, .webSearch: return false
        }
        return true
    }

    private func open(_ path: String) {
        NSWorkspace.shared.open(URL(fileURLWithPath: path), configuration: .init()) { [weak self, query] _, error in
            if let error {
                logger.error("Could not open an item: \(error.localizedDescription)")
                return
            }
            self?.recordUse(path, query: query)
        }
    }

    private func recordUse(_ path: String, query: String) {
        do {
            try engine.recordUse(path: path, query: query)
        } catch {
            logger.error("Could not save usage: \(error.localizedDescription)")
        }
    }

    /// Nothing is typed yet.
    var isStart: Bool {
        query.allSatisfy(\.isWhitespace)
    }

    private func queryChanged() {
        isPreviewing = false
        fileSearch.cancel()
        if let path = TypedPath.expand(query) {
            files = []
            list(path)
            return
        }
        // Files from the previous query stay as candidates until new ones
        // arrive, so the list doesn't flicker while typing.
        updateResults()
        selection = 0
        isSearching = FileSearchSetting.isOn && fileSearch.search(query) { [weak self] in self?.show($0, isComplete: $1) }
    }

    private func show(_ newFiles: [Item], isComplete: Bool) {
        files = newFiles
        isSearching = !isComplete
        keepSelection { updateResults() }
    }

    private func list(_ path: String) {
        // Until the disk answers, only keep what still matches, so that Return
        // never opens something else.
        setResults(results.filter { result in
            guard let shown = result.pathInFinder,
                  let typed = shown.range(of: path, options: [.anchored, .caseInsensitive, .diacriticInsensitive])
            else { return false }
            return !shown[typed.upperBound...].contains("/")
        })
        selection = 0
        isSearching = true
        pathQueue.async { [weak self, query] in
            let found = listPath(path: path, limit: UInt32(Self.maxResults))
            DispatchQueue.main.async {
                guard let self, self.query == query else { return }
                self.isSearching = false
                self.keepSelection { self.setResults(found) }
            }
        }
    }

    /// Keeps a selection the user has moved, opened the menu for, or is previewing,
    /// on the same item.
    private func keepSelection(during update: () -> Void) {
        let selected = selection > 0 || selectedAction != nil || isPreviewing ? selectedResult : nil
        update()
        let newSelection = selected.flatMap { results.firstIndex(of: $0) }
        selection = newSelection ?? 0
        if newSelection == nil {
            selectedAction = nil
            isPreviewing = false
        }
    }

    private func setResults(_ newResults: [SearchResult], headers newHeaders: [Int: String]? = nil) {
        results = newResults
        headers = newHeaders ?? Self.headers(for: results)
        onLayoutChanged()
    }

    private func showStart() {
        guard StartSetting.isOn else {
            setResults([])
            return
        }
        let start = engine.start(limit: UInt32(Self.maxResults))
        let titles: [String?] = start.favorites.map { _ in "Favorites" } + start.recent.map { _ in "Recent" }
        setResults(start.favorites + start.recent, headers: titles.groupStarts)
    }

    private static func headers(for results: [SearchResult]) -> [Int: String] {
        let titles = results.map(\.groupTitle)
        return Set(titles).count > 1 ? titles.groupStarts : [:]
    }

    // Runs on the main thread: ranking what is already in memory is fast.
    private func updateResults() {
        if isStart {
            showStart()
            return
        }
        let started = ContinuousClock.now
        let limit = UInt32(Self.maxResults)
        let ranked = engine.search(query: query, files: files, limit: limit)
        logger.debug("Ranking took \(String(describing: ContinuousClock.now - started))")
        setResults(ranked)
    }
}

extension SearchResult {
    /// Nil for what isn't a file, folder, or app.
    var pathInFinder: String? {
        switch self {
        case .app(_, let path), .folder(_, let path, _), .file(_, let path, _): path
        case .calculation, .command, .setting, .webSearch: nil
        }
    }

    /// What the engine knows it by. Nil for a calculation and a web search.
    var id: String? {
        switch self {
        case .app(_, let path), .setting(_, let path), .folder(_, let path, _), .file(_, let path, _): path
        case .command(_, let id): id
        case .calculation, .webSearch: nil
        }
    }
}

private extension SearchResult {
    /// Nil for a calculation, which speaks for itself.
    var groupTitle: String? {
        switch self {
        case .calculation: nil
        case .app: "Apps"
        case .command: "Commands"
        case .setting: "Settings"
        case .folder: "Folders"
        case .file: "Files"
        case .webSearch: "Web"
        }
    }
}
