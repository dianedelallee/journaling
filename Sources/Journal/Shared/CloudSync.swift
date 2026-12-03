import Foundation
import Combine

/// Journaling Plus sync: the notes move to the app's iCloud Drive folder ("Journaling"),
/// shared by the Mac, iPhone and iPad. iCloud moves the files; this class picks the folder,
/// copies notes in and out without losing any, and tells the store when files change.
@MainActor
final class CloudSync: ObservableObject {
    static let shared = CloudSync()
    nonisolated static let containerID = "iCloud.com.dianedelallee.journaling"

    private static let enabledKey = "syncEnabled"
    private static let folderKey = "syncFolderPath"

    @Published private(set) var enabled = UserDefaults.standard.bool(forKey: enabledKey)
    /// Copying notes in or out; the switch waits.
    @Published private(set) var working = false
    @Published var message: String?

    /// Read by the store at launch, before this class exists.
    static var wasEnabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) }
    /// The iCloud folder found on the last launch; its path doesn't change.
    static var lastFolder: URL? {
        if let dir = testFolder { return dir }
        return UserDefaults.standard.string(forKey: folderKey).map { URL(fileURLWithPath: $0, isDirectory: true) }
    }

    /// `JOURNAL_CLOUD_DIR` stands in for iCloud in tests (no account, no metadata query).
    nonisolated private static let testFolder = ProcessInfo.processInfo.environment["JOURNAL_CLOUD_DIR"]
        .map { URL(fileURLWithPath: $0, isDirectory: true) }

    /// Signed in to iCloud on this device.
    static var accountAvailable: Bool { testFolder != nil || FileManager.default.ubiquityIdentityToken != nil }

    private var query: NSMetadataQuery?
    private var queryObservers: [NSObjectProtocol] = []
    private var listComplete = false
    private var gathered: CheckedContinuation<Void, Never>?
    private var refreshTask: Task<Void, Never>?
    private var watch: AnyCancellable?
    private weak var store: Store?

    private init() {
        watch = Purchases.shared.$owned.combineLatest(Purchases.shared.$ready)
            .receive(on: RunLoop.main)
            .sink { [weak self] owned, ready in
                // A refund turns sync off; the notes are copied back first. Only once StoreKit has answered.
                guard let self, ready, !owned.contains(.sync), self.enabled, !self.working,
                      Store.shared?.cloudProblem != true else { return }
                print("[Sync] not owned any more, turning off")
                Task { await self.setEnabled(false) }
            }
        NotificationCenter.default.addObserver(forName: .NSUbiquityIdentityDidChange, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.accountChanged() }
        }
    }

    /// At launch: confirm the iCloud folder and start watching it.
    func start(store: Store) {
        self.store = store
        guard enabled else { return }
        Task { await reconnect() }
    }

    private func reconnect() async {
        guard let store else { return }
        guard CloudSync.accountAvailable, let cloud = await CloudSync.resolveContainer() else {
            print("[Sync] iCloud folder unavailable (signed out?)")
            message = L10n.t(.syncNoAccount)
            store.cloudLost()
            return
        }
        UserDefaults.standard.set(cloud.path, forKey: CloudSync.folderKey)
        message = nil
        if store.folder != cloud || store.cloudProblem { store.switchFolder(cloud, cloud: true) }
        await startQuery()
        store.externalChange()
        print("[Sync] watching", cloud.path)
    }

    private func accountChanged() {
        guard enabled, let store else { return }
        print("[Sync] iCloud account changed, signed in:", CloudSync.accountAvailable)
        if CloudSync.accountAvailable {
            Task { await reconnect() }
        } else {
            stopQuery()
            message = L10n.t(.syncNoAccount)
            store.cloudLost()
        }
    }

    // MARK: On / off

    func setEnabled(_ on: Bool) async {
        guard let store = store ?? Store.shared, on != enabled, !working else { return }
        working = true
        message = nil
        store.beginSync()
        defer {
            working = false
            store.endSync()  // only when the folder didn't change
        }
        if on {
            await turnOn(store)
        } else {
            await turnOff(store)
        }
    }

    /// Copies the notes of this device into iCloud (nothing is moved or deleted), then writes there.
    private func turnOn(_ store: Store) async {
        guard Purchases.shared.owns(.sync) else { return }
        guard CloudSync.accountAvailable, let cloud = await CloudSync.resolveContainer() else {
            message = L10n.t(.syncNoAccount)
            return
        }
        // What iCloud already holds, downloaded or not, from the other devices. Without the full
        // list, a note could land on one that isn't listed yet: try again later instead.
        guard await startQuery() else {
            stopQuery()
            message = L10n.t(.syncTryAgain)
            return
        }
        let known = cloudNames()
        if let local = store.folder, !store.inCloud {
            let result = await Task.detached { CloudSync.mergeIntoCloud(from: local, to: cloud, known: known) }.value
            print("[Sync] turned on: \(result.copied) copied, \(result.extra) kept as extra pages, \(result.skipped) already there")
        }
        UserDefaults.standard.set(cloud.path, forKey: CloudSync.folderKey)
        UserDefaults.standard.set(true, forKey: CloudSync.enabledKey)
        enabled = true
        store.switchFolder(cloud, cloud: true)
    }

    /// Copies every note from iCloud back to this device's folder (iCloud's copy wins), then writes there.
    private func turnOff(_ store: Store) async {
        guard let local = Store.localFolder() else {
            // Mac without a folder of its own: keep sync on rather than leave the notes nowhere.
            message = L10n.t(.syncNeedsFolder)
            return
        }
        // The local copies are older than iCloud's: only leave iCloud once every note came back.
        guard !store.cloudProblem, let cloud = store.inCloud ? store.folder : CloudSync.lastFolder else {
            message = L10n.t(.syncNoAccount)
            return
        }
        let known = cloudNames()
        let result = await Task.detached { CloudSync.copyBack(from: cloud, to: local, known: known) }.value
        print("[Sync] turning off: \(result.copied) notes copied back to \(local.path), \(result.failed) failed")
        guard result.failed == 0 else {
            message = L10n.t(.syncTryAgain)
            return
        }
        stopQuery()
        UserDefaults.standard.set(false, forKey: CloudSync.enabledKey)
        enabled = false
        message = nil
        store.switchFolder(local, cloud: false)
    }

    // MARK: Watching iCloud

    /// Starts watching iCloud; true once the first full list of files has arrived.
    @discardableResult
    private func startQuery() async -> Bool {
        guard CloudSync.testFolder == nil else { return true }
        if query != nil { return listComplete }
        listComplete = false
        let query = NSMetadataQuery()
        query.searchScopes = [NSMetadataQueryUbiquitousDocumentsScope]
        query.predicate = NSPredicate(format: "%K LIKE '*.md'", NSMetadataItemFSNameKey)
        let center = NotificationCenter.default
        queryObservers = []
        queryObservers.append(center.addObserver(forName: .NSMetadataQueryDidFinishGathering, object: query, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.listComplete = true
                self?.filesChanged()
                self?.gathered?.resume()
                self?.gathered = nil
            }
        })
        queryObservers.append(center.addObserver(forName: .NSMetadataQueryDidUpdate, object: query, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.filesChanged() }
        })
        self.query = query
        await withCheckedContinuation { continuation in
            gathered = continuation
            query.start()
            // Don't wait forever if iCloud is slow to list its files.
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(20))
                if let pending = self?.gathered {
                    print("[Sync] file list still incomplete after 20 s")
                    self?.gathered = nil
                    pending.resume()
                }
            }
        }
        return listComplete
    }

    private func stopQuery() {
        guard let query else { return }
        query.stop()
        queryObservers.forEach(NotificationCenter.default.removeObserver)
        queryObservers = []
        self.query = nil
    }

    /// Names of every note iCloud knows about, downloaded or not.
    private func cloudNames() -> Set<String> {
        guard let query else { return [] }
        query.disableUpdates()
        defer { query.enableUpdates() }
        return Set(query.results.compactMap { ($0 as? NSMetadataItem)?.value(forAttribute: NSMetadataItemFSNameKey) as? String })
    }

    /// Downloads what is missing, resolves conflicts, then refreshes the store (batched).
    private func filesChanged() {
        guard let query else { return }
        query.disableUpdates()
        var urls: [URL] = []
        for case let item as NSMetadataItem in query.results {
            guard let url = item.value(forAttribute: NSMetadataItemURLKey) as? URL else { continue }
            urls.append(url)
            let status = item.value(forAttribute: NSMetadataUbiquitousItemDownloadingStatusKey) as? String
            if status != NSMetadataUbiquitousItemDownloadingStatusCurrent {
                try? FileManager.default.startDownloadingUbiquitousItem(at: url)
            }
        }
        query.enableUpdates()
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled, let self, let folder = self.store?.folder else { return }
            let kept = await Task.detached { CloudSync.resolveConflicts(urls, in: folder) }.value
            if kept > 0 { print("[Sync] \(kept) conflicting versions kept as extra pages") }
            self.store?.externalChange()
        }
    }

    // MARK: Files (off the main thread)

    nonisolated private static func resolveContainer() async -> URL? {
        if let testFolder {
            try? FileManager.default.createDirectory(at: testFolder, withIntermediateDirectories: true)
            return testFolder
        }
        return await Task.detached {
            guard let root = FileManager.default.url(forUbiquityContainerIdentifier: containerID) else { return nil }
            let documents = root.appendingPathComponent("Documents", isDirectory: true)
            try? FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
            return documents
        }.value
    }

    nonisolated private static func noteNames(in folder: URL) -> Set<Store.NoteName> {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return Set(names.compactMap(Store.parseName))
    }

    /// The next page number free on that day, in either list of names.
    nonisolated private static func nextPage(_ key: String, taken: Set<Store.NoteName>) -> Int {
        (taken.filter { $0.key == key }.map(\.page).max() ?? 0) + 1
    }

    /// Local notes into iCloud. Same note on both sides: identical is skipped, the one with writing
    /// wins over a blank one, and two different written notes are both kept (the local one as an extra page).
    nonisolated static func mergeIntoCloud(from local: URL, to cloud: URL, known: Set<String>) -> (copied: Int, extra: Int, skipped: Int) {
        var taken = noteNames(in: cloud).union(known.compactMap(Store.parseName))
        var copied = 0, extra = 0, skipped = 0
        for name in noteNames(in: local).sorted(by: { ($0.key, $0.page) < ($1.key, $1.page) }) {
            guard let text = Store.readText(local.appendingPathComponent(name.fileName), coordinated: false) else { continue }
            let target = cloud.appendingPathComponent(name.fileName)
            if !taken.contains(name) {
                taken.insert(name)
                if Store.writeNewText(text, to: target) { copied += 1; continue }
                // The name appeared meanwhile: compare like any other collision.
            }
            let mine = Entry.parse(text)
            if !mine.hasWriting && mine.isBlank(page: name.page) { skipped += 1; continue }
            // Present in iCloud: the coordinated read downloads it before comparing.
            // If it can't be read, it is never replaced: the local note is kept beside it.
            let existing = Store.readText(target, coordinated: true)
            let theirs = Entry.parse(existing ?? "")
            if existing == text {
                skipped += 1
            } else if existing != nil, !theirs.hasWriting && theirs.isBlank(page: name.page) {
                if (try? Store.writeText(text, to: target, coordinated: true)) != nil { copied += 1 }
            } else {
                let page = nextPage(name.key, taken: taken)
                let newName = Store.NoteName(key: name.key, page: page)
                if Store.writeNewText(extraPage(text), to: cloud.appendingPathComponent(newName.fileName)) {
                    extra += 1
                    taken.insert(newName)
                }
            }
        }
        return (copied, extra, skipped)
    }

    /// iCloud notes back to the device. iCloud's copy is the latest, so it replaces the local one.
    nonisolated static func copyBack(from cloud: URL, to local: URL, known: Set<String>) -> (copied: Int, failed: Int) {
        let names = noteNames(in: cloud).union(known.compactMap(Store.parseName))
        try? FileManager.default.createDirectory(at: local, withIntermediateDirectories: true)
        var copied = 0, failed = 0
        for name in names {
            guard let text = Store.readText(cloud.appendingPathComponent(name.fileName), coordinated: true),
                  (try? Store.writeText(text, to: local.appendingPathComponent(name.fileName), coordinated: false)) != nil else {
                print("[Sync] could not copy \(name.fileName) back from iCloud")
                failed += 1
                continue
            }
            copied += 1
        }
        return (copied, failed)
    }

    /// The same note edited on two devices before they synced: iCloud keeps one and lists the
    /// others as conflict versions. Each different, written version becomes an extra page of that day.
    nonisolated static func resolveConflicts(_ urls: [URL], in folder: URL) -> Int {
        var kept = 0
        for url in urls {
            guard let versions = NSFileVersion.unresolvedConflictVersionsOfItem(at: url), !versions.isEmpty,
                  let name = Store.parseName(url.lastPathComponent) else { continue }
            let current = Store.readText(url, coordinated: true) ?? ""
            for version in versions {
                if let text = try? String(contentsOf: version.url, encoding: .utf8), text != current, Entry.parse(text).hasWriting {
                    let page = nextPage(name.key, taken: noteNames(in: folder))
                    let target = folder.appendingPathComponent(Store.NoteName(key: name.key, page: page).fileName)
                    if (try? Store.writeText(extraPage(text), to: target, coordinated: true)) != nil { kept += 1 }
                }
                version.isResolved = true
            }
            var error: NSError?
            NSFileCoordinator().coordinate(writingItemAt: url, options: .forDeleting, error: &error) { url in
                try? NSFileVersion.removeOtherVersionsOfItem(at: url)
            }
        }
        return kept
    }

    /// A day's first page is Daily life even without tags; once it is a later page, it says so in writing.
    nonisolated private static func extraPage(_ text: String) -> String {
        var entry = Entry.parse(text)
        guard entry.tags.isEmpty else { return text }
        entry.tag1 = Store.dailyLife
        return entry.serialized
    }
}
