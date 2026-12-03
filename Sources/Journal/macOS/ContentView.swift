import SwiftUI

struct ContentView: View {
    @ObservedObject var store: Store
    @ObservedObject var lock = AppLock.shared

    var body: some View {
        Group {
            if lock.locked {
                LockScreen(lock: lock)
            } else if store.folder == nil {
                WelcomePage(store: store)
            } else {
                journal
            }
        }
        .background(paperColor)
        .ignoresSafeArea()
    }

    private var journal: some View {
        HStack(spacing: 0) {
            Sidebar(store: store)
                .frame(width: 190)
            Rectangle().fill(rule).frame(width: hairline)
            VStack(spacing: 12) {
                if store.folderProblem { folderBanner }
                Group {
                    switch store.selection {
                    case .tracker: TrackerPage(store: store)
                    case .tag(let tag): TagPage(store: store, tag: tag)
                    case .page: JournalPage(store: store)
                    }
                }
            }
            .padding(.horizontal, 26)
            .padding(.top, 34)
            .padding(.bottom, 26)
            .overlay(alignment: .topTrailing) {
                if store.canExportPDF {
                    Button(action: store.exportPDF) {
                        Image(systemName: "arrow.down.doc").font(.system(size: 12))
                            .foregroundStyle(ink.opacity(0.6))
                            .frame(width: 24, height: 22)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(L10n.t(.exportPDF) + " (⌘E)")
                    .padding(.top, 7)
                    .padding(.trailing, 22)
                }
            }
        }
    }

    private var folderBanner: some View {
        HStack(spacing: 12) {
            Text(L10n.t(.saveFailed)).font(sans(12)).foregroundStyle(paperColor)
            Spacer()
            Button(L10n.t(.chooseFolder)) { store.chooseFolder() }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(ink)
    }
}

/// First launch: the notes folder has to be picked before anything can be saved.
struct WelcomePage: View {
    @ObservedObject var store: Store

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(L10n.t(.welcomeTitle)).font(sans(22)).foregroundStyle(ink)
            Text(L10n.t(.welcomeBody)).font(sans(14)).foregroundStyle(ink.opacity(0.75))
                .fixedSize(horizontal: false, vertical: true)
            Button(L10n.t(.chooseFolder)) { store.chooseFolder() }
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
        }
        .frame(maxWidth: 380, alignment: .leading)
        .padding(40)
        .background(paperColor)
        .overlay(Rectangle().stroke(rule, lineWidth: hairline))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DotGrid())
    }
}

struct JournalPage: View {
    @ObservedObject var store: Store
    @ObservedObject var purchases = Purchases.shared

    /// Question of the day on today's empty Daily life page (Journaling Plus).
    private var prompt: String? {
        guard purchases.owns(.reminders), store.isToday, store.selection == .page(1) else { return nil }
        return Prompts.of(store.day, in: store.language)
    }

    var body: some View {
        PageFrame {
            tagField(text: $store.tag1)
        } middle: {
            tagField(text: $store.tag2)
        } right: {
            Text(store.displayDate).font(sans(12)).foregroundStyle(ink)
        } content: {
            PaperTextView(store: store, placeholder: prompt).padding(.top, 14)
        }
    }

    private func tagField(text: Binding<String>) -> some View {
        TextField("", text: text)
            .textFieldStyle(.plain)
            .font(sans(12))
            .foregroundStyle(ink)
    }
}
