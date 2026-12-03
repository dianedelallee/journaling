import SwiftUI

@main
struct JournalApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            RootView(store: store)
                .onAppear {
                    store.applyAppearance()
                    _ = Reminders.shared  // reschedules the daily reminder at launch
                    CloudSync.shared.start(store: store)
                }
                .onChange(of: store.appearance) { store.applyAppearance() }
        }
    }
}

/// Screen state that isn't part of the journal itself.
@MainActor
final class RootModel: ObservableObject {
    @Published var showMenu = false
    @Published var showSettings = false
    /// Settings opened from the iPhone list, shown over it.
    @Published var showMenuSettings = false
    @Published var share: ShareItem?
}

struct ShareItem: Identifiable {
    let url: URL
    var id: URL { url }
}

struct RootView: View {
    @ObservedObject var store: Store
    @ObservedObject var lock = AppLock.shared
    @StateObject private var model = RootModel()
    @Environment(\.scenePhase) private var phase
    /// iPhone: one page at a time, the list in a menu. iPad: the list stays beside the page.
    private let phone = UIDevice.current.userInterfaceIdiom == .phone

    var body: some View {
        Group {
            if phone {
                NavigationStack { page }
                    .sheet(isPresented: $model.showMenu) { menuSheet }
            } else {
                NavigationSplitView {
                    Sidebar(store: store)
                        .background(paperColor)
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) { settingsButton { model.showSettings = true } }
                        }
                        .toolbarBackground(paperColor, for: .navigationBar)
                } detail: {
                    NavigationStack { page }
                }
            }
        }
        .tint(ink)
        .sheet(isPresented: $model.showSettings) { SettingsSheet(store: store) }
        .sheet(item: $model.share) { item in ShareSheet(url: item.url) }
        .overlay {
            // Nothing of the journal shows while locked, nor in the app switcher when the lock is on.
            if lock.locked {
                LockScreen(lock: lock).background(paperColor).ignoresSafeArea()
            } else if lock.enabled && phase != .active {
                paperColor.ignoresSafeArea()
            }
        }
        .onAppear(perform: openRequestedScreen)
    }

    private var page: some View {
        content
            .toolbar { toolbar }
            .toolbarBackground(paperColor, for: .navigationBar)
            .navigationBarTitleDisplayMode(.inline)
    }

    /// iPhone list: tracker, tags, notes of the day. Any choice closes it, even the page already open.
    private var menuSheet: some View {
        NavigationStack {
            Sidebar(store: store) { model.showMenu = false }
                .background(paperColor.ignoresSafeArea())
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { settingsButton { model.showMenuSettings = true } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(L10n.t(.done)) { model.showMenu = false }
                    }
                }
                .toolbarBackground(paperColor, for: .navigationBar)
                .navigationBarTitleDisplayMode(.inline)
                // Settings open over the list, so closing them comes back here.
                .sheet(isPresented: $model.showMenuSettings) { SettingsSheet(store: store) }
        }
        .tint(ink)
    }

    private func settingsButton(_ open: @escaping () -> Void) -> some View {
        Button(action: open) { Image(systemName: "gearshape") }
            .accessibilityLabel(L10n.t(.settings))
    }

    private var content: some View {
        VStack(spacing: 8) {
            if store.cloudProblem {
                Text(L10n.t(.syncNoAccount)).font(sans(12)).foregroundStyle(paperColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(ink)
            }
            switch store.selection {
            case .tracker: TrackerPage(store: store)
            case .tag(let tag): TagPage(store: store, tag: tag)
            case .page: JournalPage(store: store)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(paperColor.ignoresSafeArea())
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        if phone {
            ToolbarItem(placement: .topBarLeading) {
                Button { model.showMenu = true } label: { Image(systemName: "sidebar.left") }
                    .accessibilityLabel(L10n.t(.tags))
            }
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            if case .page = store.selection {
                Button { store.shift(days: -1) } label: { Image(systemName: "arrow.left") }
                    .accessibilityLabel(L10n.t(.previousDay))
                Button { store.shift(days: 1) } label: { Image(systemName: "arrow.right") }
                    .accessibilityLabel(L10n.t(.nextDay))
            }
            Menu {
                Button { store.addPage() } label: { Label(L10n.t(.newNote), systemImage: "plus") }
                Button { store.goToToday() } label: { Label(L10n.t(.today), systemImage: "calendar") }
                if store.canExportPDF {
                    Button {
                        if let url = store.exportPDFFile() { model.share = ShareItem(url: url) }
                    } label: { Label(L10n.t(.exportPDF), systemImage: "arrow.down.doc") }
                }
                Divider()
                Button { model.showSettings = true } label: { Label(L10n.t(.settings), systemImage: "gearshape") }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
    }

    /// App preview video: walks through the app by itself while the simulator records.
    private func playDemo() {
        Task { @MainActor in
            func wait(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
            await wait(3.5)
            store.shift(days: -1); await wait(2)
            store.goToToday(); await wait(1.5)
            model.showMenu = true; await wait(2.5)
            model.showMenu = false; store.showTracker(); await wait(3.5)
            store.showTag(Store.dailyLife); await wait(3)
            store.goToToday(); await wait(1)
            store.appearance = .dark; await wait(3)
            store.appearance = .light; await wait(2)
        }
    }

    /// `JOURNAL_SCREEN=tracker|tag|settings|plus|sidebar|edit|pdf|sync-on|sync-off|demo` opens a screen directly (screenshots).
    private func openRequestedScreen() {
        switch ProcessInfo.processInfo.environment["JOURNAL_SCREEN"] {
        case "tracker": store.showTracker()
        case "tag": store.showTag(Store.dailyLife)
        case "settings", "plus": DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { model.showSettings = true }
        case "demo": playDemo()
        case "sync-on": Task { await CloudSync.shared.setEnabled(true) }  // with JOURNAL_CLOUD_DIR, for tests
        case "sync-off": Task { await CloudSync.shared.setEnabled(false) }
        case "sidebar": DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { model.showMenu = true }
        case "pdf":  // writes today's note and the tracker as PDFs into Library/Caches, to check the export
            let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            for (name, show) in [("note.pdf", { store.goToToday() }), ("tracker.pdf", { store.showTracker() })] {
                show()
                if let url = store.exportPDFFile() {
                    try? FileManager.default.removeItem(at: caches.appendingPathComponent(name))
                    try? FileManager.default.copyItem(at: url, to: caches.appendingPathComponent(name))
                }
            }
        default: break
        }
    }
}

/// The system share sheet, for exported PDFs.
struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
