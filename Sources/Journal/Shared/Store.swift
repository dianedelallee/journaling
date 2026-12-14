import Foundation
import Combine

enum Selection: Hashable {
    case tracker
    case tag(String)
    case page(Int)
}

/// What the sidebar and tag pages need to know about a note without opening it.
struct NoteInfo: Hashable {
    let key: String  // yyyy-MM-dd
    let page: Int
    let tags: [String]
    let title: String
    let hasWriting: Bool
    let characters: Int

    var date: Date { Store.keyFormatter.date(from: key) ?? Date() }
    var isDailyLife: Bool { tags.contains { Store.sameTag($0, Store.dailyLife) } }
}

@MainActor
final class Store: ObservableObject {
    nonisolated static let dailyLife = "Daily life"

    /// For the app delegate, which must not let the app quit while text is unsaved.
    static weak var shared: Store?

    /// The folder the person picked for their notes; nil until they pick one.
    @Published private(set) var folder: URL?
    /// Set when a save fails (folder moved, access lost); the unsaved text is kept until a folder is picked again.
    @Published private(set) var folderProblem = false
    /// True while the notes live in the iCloud Drive folder (Journaling Plus sync).
    @Published private(set) var inCloud = false
    /// Sync is on but iCloud can't be reached (signed out): nothing is written anywhere until it's back.
    @Published private(set) var cloudProblem = false
    /// Notes are being copied to or from iCloud: what is typed meanwhile is saved in the new folder.
    @Published private(set) var syncBusy = false
    /// Editing stops, and the text on screen stays, while the folder can't be written.
    var blocked: Bool { folderProblem || cloudProblem || syncBusy }

    @Published private(set) var selection: Selection = .page(1)
    @Published private(set) var day: Date = Store.today
    /// Page numbers of the current day, in order.
    @Published private(set) var pages: [Int] = [1]
    /// Every note on disk, keyed by "yyyy-MM-dd#page".
    @Published private(set) var index: [String: NoteInfo] = [:]
    @Published var trackerYear = Calendar.current.component(.year, from: Date())
    @Published var language = Language(rawValue: UserDefaults.standard.string(forKey: "language") ?? "") ?? .en {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: "language")
            L10n.current = language
        }
    }
    @Published var appearance = Appearance(rawValue: UserDefaults.standard.string(forKey: "appearance") ?? "") ?? .system {
        didSet { UserDefaults.standard.set(appearance.rawValue, forKey: "appearance") }
    }
    @Published var writingFont = WritingFont(rawValue: UserDefaults.standard.string(forKey: "writingFont") ?? "") ?? .modern {
        didSet {
            UserDefaults.standard.set(writingFont.rawValue, forKey: "writingFont")
            Theme.writingFont = writingFont
            // Restyle the open page in the new font; the text itself is unchanged.
            body = Markup.parse(Markup.serialize(body))
            revision += 1
        }
    }
    @Published var textSize = TextSize(rawValue: UserDefaults.standard.string(forKey: "textSize") ?? "") ?? .small {
        didSet {
            UserDefaults.standard.set(textSize.rawValue, forKey: "textSize")
            Theme.textSize = textSize
            body = Markup.parse(Markup.serialize(body))
            revision += 1
        }
    }
    @Published var tag1 = "" { didSet { scheduleSave() } }
    @Published var tag2 = "" { didSet { scheduleSave() } }
    /// Bumped whenever another page is loaded, so the text view replaces its content.
    @Published private(set) var characterCount = 0
    @Published private(set) var wordCount = 0
    @Published private(set) var revision = 0
    private(set) var body = NSAttributedString()

    private var page = 1
    /// The open page as last read from or written to disk, to tell another device's edit from our own save.
    private var shownOnDisk: String?
    private var loading = false
    private var dirty = false
    private var saveTask: Task<Void, Never>?
    private var lastSeenToday = Store.today

    static var today: Date { Calendar.current.startOfDay(for: Date()) }

    nonisolated static func sameTag(_ a: String, _ b: String) -> Bool {
        a.trimmingCharacters(in: .whitespaces).caseInsensitiveCompare(b.trimmingCharacters(in: .whitespaces)) == .orderedSame
    }

    nonisolated static let keyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static let displayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy . MM . dd"
        return f
    }()

    var displayDate: String { Store.displayFormatter.string(from: day) }
    var isToday: Bool { day == Store.today }

    // MARK: Derived from the index

    /// Days with a written "Daily life" note, for the tracker.
    var dailyLifeDays: Set<String> {
        Set(index.values.filter { $0.isDailyLife && $0.hasWriting }.map(\.key))
    }

    /// "Daily life" always first, then every other tag in use, most used first.
    var allTags: [String] {
        var counts: [String: (name: String, count: Int)] = [:]
        for note in index.values {
            for tag in note.tags {
                let key = tag.lowercased()
                counts[key, default: (tag, 0)].count += 1
            }
        }
        counts[Store.dailyLife.lowercased()] = nil
        let others = counts.values.sorted { $0.count != $1.count ? $0.count > $1.count : $0.name < $1.name }.map(\.name)
        return [Store.dailyLife] + others
    }

    func notes(tagged tag: String) -> [NoteInfo] {
        index.values
            .filter { $0.tags.contains { Store.sameTag($0, tag) } }
            .sorted { $0.key != $1.key ? $0.key > $1.key : $0.page < $1.page }
    }

    func title(of number: Int) -> String {
        index[Store.indexKey(Store.keyFormatter.string(from: day), number)]?.title ?? ""
    }

    // MARK: Lifecycle

    init() {
        L10n.current = language
        Theme.writingFont = writingFont
        Theme.textSize = textSize
        Store.shared = self
        if CloudSync.wasEnabled {
            // Never fall back to the local folder while sync is on: CloudSync confirms or reports a problem.
            folder = CloudSync.lastFolder
            inCloud = true
            cloudProblem = folder == nil
        } else {
            folder = Store.resolveFolder()
        }
        if folder != nil {
            scanIndex()
            openDay(Store.today)
        }
        let center = NotificationCenter.default
        for name in AppLifecycle.shouldSave {
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.save() }
            }
        }
        center.addObserver(forName: AppLifecycle.didBecomeActive, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.followRollover() }
        }
        center.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.followRollover() }
        }
    }

    // MARK: Navigation

    func openDay(_ date: Date, page target: Int? = nil) {
        guard !blocked else { return }  // keep unsaved text on screen until the folder is back
        save()
        day = Calendar.current.startOfDay(for: date)
        let found = existingPages(of: day)
        pages = found.isEmpty ? [1] : found
        openPage(target.flatMap { pages.contains($0) ? $0 : nil } ?? pages[0])
    }

    func open(_ note: NoteInfo) { openDay(note.date, page: note.page) }

    func openPage(_ number: Int) {
        guard !blocked else { return }
        save()
        loading = true
        defer { loading = false }
        page = number
        let stored = readEntry(day, number)
        shownOnDisk = stored?.serialized
        let entry = stored ?? Store.blankEntry(page: number)
        tag1 = entry.tag1
        tag2 = entry.tag2
        body = Markup.parse(entry.body)
        updateCounts()
        dirty = false
        selection = .page(number)
        revision += 1
    }

    func showTracker() {
        guard !blocked else { return }
        save()
        selection = .tracker
    }

    func showTag(_ tag: String) {
        guard !blocked else { return }
        save()
        selection = .tag(tag)
    }

    /// Adds a blank page to the day shown and opens it.
    func addPage() {
        guard folder != nil, !blocked else { return }
        save()
        // Persist the pages shown so far so numbering stays stable on disk.
        for number in pages where readEntry(day, number) == nil {
            write(Store.blankEntry(page: number), day, number)
        }
        let number = (pages.max() ?? 0) + 1
        write(Store.blankEntry(page: number), day, number)
        pages.append(number)
        openPage(number)
    }

    func shift(days: Int) {
        guard let target = Calendar.current.date(byAdding: .day, value: days, to: day) else { return }
        openDay(target)
    }

    func goToToday() { openDay(Store.today) }

    /// If the app stayed open past midnight on today's pages, move to the new day.
    private func followRollover() {
        let today = Store.today
        guard today != lastSeenToday else { return }
        if day == lastSeenToday, case .page = selection { openDay(today) }
        lastSeenToday = today
    }

    // MARK: Editing

    func bodyChanged(_ text: NSAttributedString) {
        body = text
        updateCounts()
        scheduleSave()
    }

    /// Line breaks don't count as characters.
    nonisolated static func countCharacters(_ text: String) -> Int {
        text.reduce(0) { $1.isNewline ? $0 : $0 + 1 }
    }

    /// Characters (line breaks excluded) and words of the open page.
    private func updateCounts() {
        let text = body.string
        characterCount = Store.countCharacters(text)
        var words = 0
        text.enumerateSubstrings(in: text.startIndex..., options: [.byWords, .substringNotRequired]) { _, _, _, _ in words += 1 }
        wordCount = words
    }

    private func scheduleSave() {
        guard !loading else { return }
        dirty = true
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled else { return }
            self?.save()
        }
    }

    func save() {
        saveTask?.cancel()
        guard dirty, folder != nil, !blocked else { return }
        dirty = false
        let entry = Entry(tag1: tag1, tag2: tag2, body: Markup.serialize(body))
        // Don't create files for pages where nothing was written.
        if !entry.hasWriting && entry.isBlank(page: page) && readEntry(day, page) == nil { return }
        write(entry, day, page)
    }

    // MARK: Files

    /// The first page of a day is the "Daily life" page; extra pages start untagged.
    private static func blankEntry(page: Int) -> Entry {
        let tags = blankEntryTags(page: page)
        return Entry(tag1: tags.0, tag2: tags.1)
    }

    private static func indexKey(_ key: String, _ page: Int) -> String { "\(key)#\(page)" }

    private func write(_ entry: Entry, _ day: Date, _ number: Int) {
        guard let folder else { return }
        let url = fileURL(day, number)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Store.writeText(entry.serialized, to: url, coordinated: inCloud)
            if day == self.day && number == page { shownOnDisk = entry.serialized }
            let key = Store.keyFormatter.string(from: day)
            index[Store.indexKey(key, number)] = entry.info(key: key, page: number)
        } catch {
            NSLog("Journal: failed to save \(url.path): \(error)")
            // Keep the text in memory and ask for the folder again rather than dropping it.
            dirty = true
            if inCloud { cloudProblem = true } else { folderProblem = true }
        }
    }

    // MARK: Notes folder

    private static let bookmarkKey = "notesFolderBookmark"

    private static func resolveFolder() -> URL? {
        if let override = ProcessInfo.processInfo.environment["JOURNAL_DIR"] {
            return URL(fileURLWithPath: override, isDirectory: true)
        }
        #if os(iOS)
        // On iPhone and iPad notes live in the app's own Documents folder (visible in the Files app).
        // iCloud sync between devices is the Journaling Plus sync feature, added later.
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
        return documents
        #else
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else { return nil }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, options: bookmarkResolution, relativeTo: nil, bookmarkDataIsStale: &stale)
        else { return nil }
        // Kept open for the app's lifetime. If access is refused, ask for the folder again
        // rather than showing an empty journal.
        guard url.startAccessingSecurityScopedResource(),
              (try? FileManager.default.contentsOfDirectory(atPath: url.path)) != nil,
              FileManager.default.isWritableFile(atPath: url.path)
        else { return nil }
        if stale { saveBookmark(for: url) }
        return url
        #endif
    }

    #if os(macOS)
    private static let bookmarkCreation: URL.BookmarkCreationOptions = .withSecurityScope
    private static let bookmarkResolution: URL.BookmarkResolutionOptions = .withSecurityScope
    #else
    private static let bookmarkCreation: URL.BookmarkCreationOptions = []
    private static let bookmarkResolution: URL.BookmarkResolutionOptions = []
    #endif

    private static func saveBookmark(for url: URL) {
        if let data = try? url.bookmarkData(options: bookmarkCreation, includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(data, forKey: bookmarkKey)
        }
    }

    /// Switches to a folder the person picked, then loads it. Unsaved text goes to the new folder.
    func useFolder(_ url: URL) {
        if !folderProblem { save() }  // flush the current page to the old folder first
        _ = url.startAccessingSecurityScopedResource()
        Store.saveBookmark(for: url)
        let hadFolder = folder != nil
        folder = url
        folderProblem = false
        save()  // pending text, if a save had failed
        scanIndex()
        openDay(hadFolder ? day : Store.today)
    }

    /// True when a save failed and the text on screen exists nowhere else.
    var hasUnsavedText: Bool { blocked && dirty }

    // MARK: PDF export

    /// The open note and the tracker can be exported; tag lists cannot.
    var canExportPDF: Bool {
        if case .tag = selection { return false }
        return folder != nil
    }

    private func readEntry(_ day: Date, _ number: Int) -> Entry? {
        guard var entry = Store.readText(fileURL(day, number), coordinated: inCloud).map(Entry.parse) else { return nil }
        // The day's first page is the Daily life page unless it was given its own tags.
        if number == 1 && entry.tags.isEmpty { entry.tag1 = Store.dailyLife }
        return entry
    }

    /// Page 1 is `yyyy-MM-dd.md`, later pages `yyyy-MM-dd-2.md`, `-3`, …
    private func fileURL(_ day: Date, _ number: Int) -> URL {
        let key = Store.keyFormatter.string(from: day)
        return (folder ?? URL(fileURLWithPath: "/nonexistent")).appendingPathComponent(number == 1 ? "\(key).md" : "\(key)-\(number).md")
    }

    private func journalFiles() -> [(key: String, page: Int)] {
        guard let folder else { return [] }
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return Array(Set(names.compactMap(Store.parseName))).map { (key: $0.key, page: $0.page) }
    }

    struct NoteName: Hashable {
        let key: String
        let page: Int
        var fileName: String { page == 1 ? "\(key).md" : "\(key)-\(page).md" }
    }

    /// `2026-12-03.md` → page 1, `2026-12-03-2.md` → page 2. iCloud placeholders
    /// (`.2026-12-03.md.icloud`, not downloaded yet) count as the note they stand for.
    nonisolated static func parseName(_ raw: String) -> NoteName? {
        var name = raw
        if name.hasPrefix("."), name.hasSuffix(".icloud") { name = String(name.dropFirst().dropLast(7)) }
        guard name.hasSuffix(".md") else { return nil }
        let stem = String(name.dropLast(3))
        let key = String(stem.prefix(10))
        guard key.count == 10, Store.keyFormatter.date(from: key) != nil else { return nil }
        if stem.count == 10 { return NoteName(key: key, page: 1) }
        guard stem.dropFirst(10).first == "-", let n = Int(stem.dropFirst(11)), n > 1 else { return nil }
        return NoteName(key: key, page: n)
    }

    private func existingPages(of day: Date) -> [Int] {
        let key = Store.keyFormatter.string(from: day)
        return journalFiles().filter { $0.key == key }.map(\.page).sorted()
    }

    private func scanIndex() {
        var result: [String: NoteInfo] = [:]
        for file in journalFiles() {
            guard let date = Store.keyFormatter.date(from: file.key) else { continue }
            // In iCloud, notes not downloaded yet are fetched in the background and indexed when they arrive.
            if inCloud, !Store.isDownloaded(fileURL(date, file.page)) {
                try? FileManager.default.startDownloadingUbiquitousItem(at: fileURL(date, file.page))
                continue
            }
            guard let entry = readEntry(date, file.page) else { continue }
            result[Store.indexKey(file.key, file.page)] = entry.info(key: file.key, page: file.page)
        }
        index = result
    }
}

// MARK: - iCloud folder

extension Store {
    /// Moves the journal to another folder (iCloud on, iCloud off). The open page is saved first.
    func switchFolder(_ url: URL, cloud: Bool) {
        if !blocked { save() }
        folder = url
        inCloud = cloud
        folderProblem = false
        cloudProblem = false
        syncBusy = false
        save()  // pending text, if saving had been blocked
        scanIndex()
        openDay(day)
    }

    /// Holds writes while notes are copied between folders.
    func beginSync() {
        save()
        syncBusy = true
    }

    /// Copying was cancelled: writing goes on in the same folder.
    func endSync() {
        guard syncBusy else { return }
        syncBusy = false
        save()
    }

    /// iCloud can't be reached while sync is on: stop writing, keep the text on screen.
    func cloudLost() {
        guard inCloud else { return }
        save()
        cloudProblem = true
    }

    /// Files changed in iCloud (another device, a download finished): refresh lists, and the open
    /// page only when it changed on disk and has nothing unsaved, so typing is never interrupted.
    func externalChange() {
        guard folder != nil, !blocked else { return }
        scanIndex()
        let found = existingPages(of: day)
        if !found.isEmpty { pages = Array(Set(found + pages)).sorted() }
        guard case .page(let number) = selection, !dirty else { return }
        let disk = readEntry(day, number)?.serialized
        if disk != nil, disk != shownOnDisk { openPage(number) }
    }

    /// The local folder used when sync is off: Documents on iPhone and iPad, the chosen folder on the Mac.
    static func localFolder() -> URL? { resolveFolder() }

    nonisolated static func isDownloaded(_ url: URL) -> Bool {
        guard let values = try? url.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey]),
              let status = values.ubiquitousItemDownloadingStatus else { return FileManager.default.fileExists(atPath: url.path) }
        return status == .current
    }

    /// Reads a note. In iCloud the read is coordinated, which also downloads it if needed.
    nonisolated static func readText(_ url: URL, coordinated: Bool) -> String? {
        guard coordinated else { return try? String(contentsOf: url, encoding: .utf8) }
        var text: String?
        var error: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &error) { url in
            text = try? String(contentsOf: url, encoding: .utf8)
        }
        if let error { print("[Sync] read failed \(url.lastPathComponent):", error.localizedDescription) }
        return text
    }

    /// Creates a note only if no file has that name yet (another device may have just added it).
    nonisolated static func writeNewText(_ text: String, to url: URL) -> Bool {
        var created = false
        var error: NSError?
        NSFileCoordinator().coordinate(writingItemAt: url, options: [], error: &error) { url in
            created = (try? Data(text.utf8).write(to: url, options: .withoutOverwriting)) != nil
        }
        return created
    }

    nonisolated static func writeText(_ text: String, to url: URL, coordinated: Bool) throws {
        guard coordinated else { return try text.write(to: url, atomically: true, encoding: .utf8) }
        var coordinationError: NSError?
        var writeError: Error?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &coordinationError) { url in
            do { try text.write(to: url, atomically: true, encoding: .utf8) } catch { writeError = error }
        }
        if let error = coordinationError ?? writeError { throw error }
    }
}

struct Entry {
    var tag1 = ""
    var tag2 = ""
    var body = ""

    var hasWriting: Bool { !body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    func isBlank(page: Int) -> Bool {
        let blank = Store.blankEntryTags(page: page)
        return tag1 == blank.0 && tag2 == blank.1
    }

    var tags: [String] {
        [tag1, tag2].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    /// Sidebar label: the first tag, otherwise the first line of text.
    var title: String {
        if !tag1.isEmpty { return tag1 }
        let firstLine = body.split(separator: "\n").first.map(String.init) ?? ""
        let plain = Markup.parse(firstLine).string.trimmingCharacters(in: .whitespaces)
        return String(plain.prefix(28))
    }

    func info(key: String, page: Int) -> NoteInfo {
        NoteInfo(key: key, page: page, tags: tags, title: title, hasWriting: hasWriting,
                 characters: Store.countCharacters(Markup.parse(body).string))
    }

    var serialized: String {
        "---\ntag1: \(tag1)\ntag2: \(tag2)\n---\n\n\(body)"
    }

    /// Lenient: a file without front matter is all body.
    static func parse(_ text: String) -> Entry {
        var entry = Entry()
        let lines = text.components(separatedBy: "\n")
        guard lines.first == "---", let end = lines.dropFirst().firstIndex(of: "---") else {
            entry.body = text
            return entry
        }
        for line in lines[1..<end] {
            if line.hasPrefix("tag1:") { entry.tag1 = line.dropFirst(5).trimmingCharacters(in: .whitespaces) }
            if line.hasPrefix("tag2:") { entry.tag2 = line.dropFirst(5).trimmingCharacters(in: .whitespaces) }
        }
        var bodyLines = Array(lines[(end + 1)...])
        if bodyLines.first == "" { bodyLines.removeFirst() }
        entry.body = bodyLines.joined(separator: "\n")
        return entry
    }
}

extension Store {
    nonisolated static func blankEntryTags(page: Int) -> (String, String) {
        (page == 1 ? dailyLife : "", "")
    }
}
