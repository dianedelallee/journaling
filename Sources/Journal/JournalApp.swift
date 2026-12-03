import SwiftUI

@main
struct JournalApp: App {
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
        }
        .padding(24)
        .frame(width: 320)
    }
}
