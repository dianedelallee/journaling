import SwiftUI

let ink = Color(nsColor: Theme.ink)
let rule = Color(nsColor: Theme.rule)
let dotColor = Color(nsColor: Theme.dot)
let hairline: CGFloat = 0.75

func sans(_ size: CGFloat, bold: Bool = false) -> Font {
    .custom(bold ? "HelveticaNeue-Bold" : "HelveticaNeue", size: size)
}

struct ContentView: View {
    @ObservedObject var store: Store

    var body: some View {
        Group {
            if store.folder == nil {
                WelcomePage(store: store)
            } else {
                journal
            }
        }
        .background(Color(nsColor: Theme.paper))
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
            Text(L10n.t(.saveFailed)).font(sans(12)).foregroundStyle(Color(nsColor: Theme.paper))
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
        .background(Color(nsColor: Theme.paper))
        .overlay(Rectangle().stroke(rule, lineWidth: hairline))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DotGrid())
    }
}

/// Midori-style frame: a thin border with a three-box header row.
struct PageFrame<Left: View, Middle: View, Right: View, Content: View>: View {
    @ViewBuilder var left: Left
    @ViewBuilder var middle: Middle
    @ViewBuilder var right: Right
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            BoxRow(left: { left }, middle: { middle }, right: { right })
            Rectangle().fill(rule).frame(height: hairline)
            content
        }
        .overlay(Rectangle().stroke(rule, lineWidth: hairline))
    }
}

/// Three boxes separated by hairlines, in the Midori header proportions.
struct BoxRow<Left: View, Middle: View, Right: View>: View {
    @ViewBuilder var left: Left
    @ViewBuilder var middle: Middle
    @ViewBuilder var right: Right
    var rightAlignment: Alignment = .trailing

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                left.padding(.horizontal, 10).frame(width: geo.size.width * 0.37, alignment: .leading)
                Rectangle().fill(rule).frame(width: hairline)
                middle.padding(.horizontal, 10).frame(width: geo.size.width * 0.35, alignment: .leading)
                Rectangle().fill(rule).frame(width: hairline)
                right.padding(.horizontal, 10).frame(maxWidth: .infinity, alignment: rightAlignment)
            }
            .frame(maxHeight: .infinity)
        }
        .frame(height: 30)
    }
}

struct JournalPage: View {
    @ObservedObject var store: Store

    var body: some View {
        PageFrame {
            tagField(text: $store.tag1)
        } middle: {
            tagField(text: $store.tag2)
        } right: {
            Text(store.displayDate).font(sans(12)).foregroundStyle(ink)
        } content: {
            PaperTextView(store: store).padding(.top, 14)
        }
    }

    private func tagField(text: Binding<String>) -> some View {
        TextField("", text: text)
            .textFieldStyle(.plain)
            .font(sans(12))
            .foregroundStyle(ink)
    }
}

struct Sidebar: View {
    @ObservedObject var store: Store

    var body: some View {
        ScrollView {
        VStack(alignment: .leading, spacing: 2) {
            row(L10n.t(.tracker), selected: store.selection == .tracker) { store.showTracker() }

            let tags = store.allTags
            if !tags.isEmpty {
                sectionTitle(L10n.t(.tags)).padding(.top, 14)
                ForEach(tags, id: \.self) { tag in
                    row(tag, selected: store.selection == .tag(tag)) { store.showTag(tag) }
                }
            }

            Rectangle().fill(rule).frame(height: hairline).padding(.vertical, 12)

            HStack(alignment: .firstTextBaseline) {
                sectionTitle(dayLabel)
                Spacer()
                Button(action: store.addPage) {
                    Image(systemName: "plus").font(.system(size: 11, weight: .regular))
                        .foregroundStyle(ink.opacity(0.75))
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(L10n.t(.newNote) + " (⌘N)")
            }

            ForEach(store.pages, id: \.self) { number in
                let title = store.title(of: number)
                row(number == 1 ? Store.dailyLife : (title.isEmpty ? "\(L10n.t(.note)) \(number)" : title), selected: store.selection == .page(number)) {
                    store.openPage(number)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 44)
        .padding(.bottom, 16)
        }
        .scrollIndicators(.never)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if case .page = store.selection { stats }
        }
    }

    /// Fixed at the bottom while a page is open.
    private var stats: some View {
        VStack(alignment: .leading, spacing: 6) {
            Rectangle().fill(rule).frame(height: hairline).padding(.bottom, 8)
            sectionTitle(L10n.t(.statistics))
            statLine(store.characterCount, one: .character, many: .characters)
            statLine(store.wordCount, one: .word, many: .words)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 18)
        .background(Color(nsColor: Theme.paper))
    }

    private func statLine(_ value: Int, one: L10n.Key, many: L10n.Key) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(value.formatted()).font(sans(13)).foregroundStyle(ink).monospacedDigit()
            Text(L10n.plural(value, one, many)).font(sans(12)).foregroundStyle(ink.opacity(0.6))
        }
        .padding(.leading, 8)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text.uppercased())
            .font(sans(10))
            .tracking(1.5)
            .foregroundStyle(ink.opacity(0.6))
            .padding(.leading, sectionInset)
            .padding(.bottom, 4)
    }

    private var sectionInset: CGFloat { 8 }

    private var dayLabel: String {
        store.isToday ? L10n.t(.today) : store.day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(store.language.locale))
    }

    private func row(_ label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(sans(13))
                .foregroundStyle(ink)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(selected ? rule.opacity(0.35) : .clear)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
