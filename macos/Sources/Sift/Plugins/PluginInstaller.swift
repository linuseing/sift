import Foundation
import Observation

/// Adds, updates, and removes plugins. Goes online only when the user asks, and
/// uses new code only after they agreed to it.
@Observable
final class PluginInstaller {
    enum Activity {
        case downloading, checking, applying
    }

    var address = ""
    /// What the user is asked about right now.
    var proposal: PluginProposal?
    /// The plugin the user is asked about removing.
    var removal: String?
    private(set) var activity: Activity?
    private(set) var addressError: String?
    /// By plugin.
    private(set) var updates: [String: PluginProposal] = [:]
    private(set) var problems: [String: String] = [:]
    private(set) var hasChecked = false

    @ObservationIgnored private let library: PluginLibrary
    @ObservationIgnored private var process: ConfinedProcess?

    init(library: PluginLibrary) {
        self.library = library
    }

    /// Downloads the plugin at `address` and then asks whether to add it.
    func download() {
        guard activity == nil else { return }
        addressError = nil
        let target: PluginAddress
        do {
            target = try PluginAddress(address)
            try Self.checkIsNew(target.folderName)
        } catch {
            addressError = error.localizedDescription
            return
        }
        start(.downloading) { process in
            try Self.download(target, with: process)
        } onFinish: { [weak self] result in
            switch result {
            case .success(let proposal): self?.proposal = proposal
            case .failure(let error): self?.addressError = error.localizedDescription
            }
        }
    }

    func checkForUpdates() {
        guard activity == nil else { return }
        updates = [:]
        problems = [:]
        hasChecked = false
        let plugins = library.plugins.filter(\.hasRepository)
        start(.checking) { process in
            plugins.map { plugin in (plugin.id, Result { try Self.findUpdate(of: plugin, with: process) }) }
        } onFinish: { [weak self] result in
            guard let self, case .success(let results) = result else { return }
            for (id, result) in results {
                switch result {
                case .success(let update): updates[id] = update
                case .failure(let error): problems[id] = error.localizedDescription
                }
            }
            hasChecked = true
        }
    }

    /// The user agreed to what `proposal` shows.
    func accept() {
        guard let proposal, activity == nil else { return }
        self.proposal = nil
        // Left from a plugin that was removed in the Finder.
        if case .installation = proposal.kind { library.turnOffWidgets(of: proposal.pluginID) }
        start(.applying) { process in
            try Self.apply(proposal, with: process)
        } onFinish: { [weak self] result in
            guard let self else { return }
            switch (result, proposal.kind) {
            case (.success, .installation): address = ""
            case (.success, .update): updates[proposal.pluginID] = nil
            case (.failure(let error), .installation): addressError = error.localizedDescription
            case (.failure(let error), .update): problems[proposal.pluginID] = error.localizedDescription
            }
            library.reload()
        }
    }

    func decline() {
        if case .installation(_, let download) = proposal?.kind { Self.delete(download) }
        proposal = nil
    }

    /// Moves the plugin and its data to the Trash.
    func remove(_ plugin: InstalledPlugin) {
        guard activity == nil else { return }
        do {
            try FileManager.default.trashItem(at: plugin.folder, resultingItemURL: nil)
            library.turnOffWidgets(of: plugin.id)
            updates[plugin.id] = nil
            problems[plugin.id] = nil
            let data = try PluginEnvironment.dataFolder(of: plugin.id)
            if FileManager.default.fileExists(atPath: data.path) {
                try FileManager.default.trashItem(at: data, resultingItemURL: nil)
            }
        } catch {
            problems[plugin.id] = error.localizedDescription
        }
        library.reload()
    }

    func windowClosed() {
        // An update or a new plugin may be halfway through.
        if activity != .applying { process?.cancel() }
        addressError = nil
        hasChecked = false
    }

    private func start<Value>(
        _ newActivity: Activity, work: @escaping (ConfinedProcess) throws -> Value,
        onFinish: @escaping (Result<Value, Error>) -> Void
    ) {
        let process = ConfinedProcess()
        self.process = process
        activity = newActivity
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = Result { try work(process) }
            DispatchQueue.main.async {
                self?.activity = nil
                if !process.isCancelled {
                    onFinish(result)
                } else if case .success(let proposal as PluginProposal) = result,
                          case .installation(_, let download) = proposal.kind {
                    Self.delete(download)
                }
            }
        }
    }

    private static func checkIsNew(_ folderName: String) throws {
        let folder = PluginLibrary.folder.appendingPathComponent(folderName)
        guard !FileManager.default.fileExists(atPath: folder.path) else {
            throw PluginError("There is already a plugin in the folder “\(folderName)”.")
        }
    }

    private static func download(_ address: PluginAddress, with process: ConfinedProcess) throws -> PluginProposal {
        // Outside the plugin folder, so that nothing in it can run yet.
        let parent = FileManager.default.temporaryDirectory.appendingPathComponent("sift-plugin-\(UUID().uuidString)")
        try FileManager.default.createDirectory(
            at: parent, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]
        )
        let folder = parent.appendingPathComponent(address.folderName)
        do {
            let repository = try PluginRepository.clone(address, to: folder, with: process)
            let commit = try repository.currentCommit()
            return PluginProposal(
                pluginID: address.folderName, manifest: try repository.manifest(at: commit), commit: commit,
                address: address.repository, download: folder
            )
        } catch {
            delete(folder)
            throw error
        }
    }

    private static func findUpdate(of plugin: InstalledPlugin, with process: ConfinedProcess) throws -> PluginProposal? {
        let repository = PluginRepository(folder: plugin.folder, process: process)
        guard let commit = try repository.fetchNewerCommit() else { return nil }
        return PluginProposal(
            pluginID: plugin.id, current: try? repository.manifest(at: "HEAD"),
            manifest: try repository.manifest(at: commit), commit: commit, changes: try repository.changes(to: commit)
        )
    }

    private static func apply(_ proposal: PluginProposal, with process: ConfinedProcess) throws {
        let folder = PluginLibrary.folder.appendingPathComponent(proposal.pluginID)
        switch proposal.kind {
        case .installation(_, let download):
            defer { delete(download) }
            try checkIsNew(proposal.pluginID)
            try PluginLibrary.createFolder()
            try FileManager.default.moveItem(at: download, to: folder)
        case .update:
            try PluginRepository(folder: folder, process: process).update(to: proposal.commit)
        }
    }

    /// With the folder made for it.
    private static func delete(_ download: URL) {
        let folder = download.deletingLastPathComponent()
        do {
            try FileManager.default.removeItem(at: folder)
        } catch {
            // Programs Git started may still write for a moment after it was cancelled.
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 3) {
                try? FileManager.default.removeItem(at: folder)
            }
        }
    }
}
