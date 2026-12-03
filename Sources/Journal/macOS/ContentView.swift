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
                if store.cloudProblem { cloudBanner }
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

    private var cloudBanner: some View {
        Text(L10n.t(.syncNoAccount)).font(sans(12)).foregroundStyle(paperColor)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(ink)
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
