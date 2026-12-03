import AppKit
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
    static let folder = ProcessInfo.processInfo.environment["JOURNAL_DIR"].map { URL(fileURLWithPath: $0, isDirectory: true) }
        ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("journaling", isDirectory: true)
    nonisolated static let dailyLife = "Daily life"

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
    @Published var tag1 = "" { didSet { scheduleSave() } }
    @Published var tag2 = "" { didSet { scheduleSave() } }
    /// Bumped whenever another page is loaded, so the text view replaces its content.
    @Published private(set) var characterCount = 0
    @Published private(set) var wordCount = 0
    @Published private(set) var revision = 0
    private(set) var body = NSAttributedString()

    private var page = 1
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
        scanIndex()
        openDay(Store.today)
        let center = NotificationCenter.default
        center.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.save() }
        }
        center.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.followRollover() }
        }
        center.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.followRollover() }
        }
    }

    // MARK: Navigation

    func openDay(_ date: Date, page target: Int? = nil) {
        save()
        day = Calendar.current.startOfDay(for: date)
        let found = existingPages(of: day)
        pages = found.isEmpty ? [1] : found
        openPage(target.flatMap { pages.contains($0) ? $0 : nil } ?? pages[0])
    }

    func open(_ note: NoteInfo) { openDay(note.date, page: note.page) }

    func openPage(_ number: Int) {
        save()
        loading = true
        defer { loading = false }
        page = number
        let entry = readEntry(day, number) ?? Store.blankEntry(page: number)
        tag1 = entry.tag1
        tag2 = entry.tag2
        body = Markup.parse(entry.body)
        updateCounts()
        dirty = false
        selection = .page(number)
        revision += 1
    }

    func showTracker() {
        save()
        selection = .tracker
    }

    func showTag(_ tag: String) {
        save()
        selection = .tag(tag)
    }

    /// Adds a blank page to the day shown and opens it.
    func addPage() {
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
        guard dirty else { return }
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
        let url = fileURL(day, number)
        do {
            try FileManager.default.createDirectory(at: Store.folder, withIntermediateDirectories: true)
            try entry.serialized.write(to: url, atomically: true, encoding: .utf8)
            let key = Store.keyFormatter.string(from: day)
            index[Store.indexKey(key, number)] = entry.info(key: key, page: number)
        } catch {
            NSLog("Journal: failed to save \(url.path): \(error)")
        }
    }

    private func readEntry(_ day: Date, _ number: Int) -> Entry? {
        guard var entry = (try? String(contentsOf: fileURL(day, number), encoding: .utf8)).map(Entry.parse) else { return nil }
        // The day's first page is the Daily life page unless it was given its own tags.
        if number == 1 && entry.tags.isEmpty { entry.tag1 = Store.dailyLife }
        return entry
    }

    /// Page 1 is `yyyy-MM-dd.md`, later pages `yyyy-MM-dd-2.md`, `-3`, …
    private func fileURL(_ day: Date, _ number: Int) -> URL {
        let key = Store.keyFormatter.string(from: day)
        return Store.folder.appendingPathComponent(number == 1 ? "\(key).md" : "\(key)-\(number).md")
    }

    private func journalFiles() -> [(key: String, page: Int)] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: Store.folder.path)) ?? []
        return names.compactMap { name in
            guard name.hasSuffix(".md") else { return nil }
            let stem = String(name.dropLast(3))
            let key = String(stem.prefix(10))
            guard Store.keyFormatter.date(from: key) != nil else { return nil }
            if stem.count == 10 { return (key, 1) }
            guard stem.dropFirst(10).first == "-", let n = Int(stem.dropFirst(11)), n > 1 else { return nil }
            return (key, n)
        }
    }

    private func existingPages(of day: Date) -> [Int] {
        let key = Store.keyFormatter.string(from: day)
        return journalFiles().filter { $0.key == key }.map(\.page).sorted()
    }

    private func scanIndex() {
        var result: [String: NoteInfo] = [:]
        for file in journalFiles() {
            guard let date = Store.keyFormatter.date(from: file.key), let entry = readEntry(date, file.page) else { continue }
            result[Store.indexKey(file.key, file.page)] = entry.info(key: file.key, page: file.page)
        }
        index = result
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
