import SwiftUI

@main
struct JournalApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = Store()

    var body: some Scene {
        Window("Journal", id: "journal") {
            ContentView(store: store)
                .frame(minWidth: 620, minHeight: 600)
        }
        .defaultSize(width: 760, height: 790)
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button(L10n.t(.newNote)) { store.addPage() }
                    .keyboardShortcut("n", modifiers: .command)
            }
            CommandGroup(after: .newItem) {
                Button(L10n.t(.exportPDF)) { store.exportPDF() }
                    .keyboardShortcut("e", modifiers: .command)
                    .disabled(!store.canExportPDF)
            }
            CommandMenu(L10n.t(.format)) {
                Button(L10n.t(.bold)) { NSApp.sendAction(Selector(("toggleJournalBold:")), to: nil, from: nil) }
                    .keyboardShortcut("b", modifiers: .command)
                Button(L10n.t(.italic)) { NSApp.sendAction(Selector(("toggleJournalItalic:")), to: nil, from: nil) }
                    .keyboardShortcut("i", modifiers: .command)
                Button(L10n.t(.underline)) { NSApp.sendAction(Selector(("toggleJournalUnderline:")), to: nil, from: nil) }
                    .keyboardShortcut("u", modifiers: .command)
                Button(L10n.t(.strikethrough)) { NSApp.sendAction(Selector(("toggleJournalStrikethrough:")), to: nil, from: nil) }
                    .keyboardShortcut("x", modifiers: [.command, .shift])
            }
            CommandMenu(L10n.t(.dayMenu)) {
                Button(L10n.t(.tracker)) { store.showTracker() }
                    .keyboardShortcut("0", modifiers: .command)
                Divider()
                Button(L10n.t(.previousDay)) { store.shift(days: -1) }
                    .keyboardShortcut("[", modifiers: .command)
                Button(L10n.t(.nextDay)) { store.shift(days: 1) }
                    .keyboardShortcut("]", modifiers: .command)
                Button(L10n.t(.today)) { store.goToToday() }
                    .keyboardShortcut("t", modifiers: .command)
            }
        }

        Settings {
            SettingsView(store: store)
        }
    }
}

struct SettingsView: View {
    @ObservedObject var store: Store

    var body: some View {
        Form {
            Picker(L10n.t(.language), selection: $store.language) {
                ForEach(Language.allCases) { Text($0.nativeName).tag($0) }
            }
            LabeledContent(L10n.t(.notesFolder)) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(store.folder.map { ($0.path as NSString).abbreviatingWithTildeInPath } ?? "—")
                        .lineLimit(1).truncationMode(.middle)
                    HStack {
                        Button(L10n.t(.change)) { store.chooseFolder() }
                        Button(L10n.t(.showInFinder)) { store.showFolderInFinder() }
                            .disabled(store.folder == nil)
                    }
                }
            }
        }
        .padding(24)
        .frame(width: 420)
    }
}

/// Single-window app: closing the page quits, so there is never a running app with no window.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    // After a failed save the text only exists on screen: stay open until a folder is picked again.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        MainActor.assumeIsolated {
            guard let store = Store.shared, store.hasUnsavedText else { return .terminateNow }
            NSSound.beep()
            store.chooseFolder()
            return store.hasUnsavedText ? .terminateCancel : .terminateNow
        }
    }
}
