import SwiftUI

/// Tracker, tags and the notes of the day shown.
struct Sidebar: View {
    @ObservedObject var store: Store
    /// Called after any choice, so the iPhone menu can close (even when the choice is the page already open).
    var onSelect: () -> Void = {}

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
                Button { store.addPage(); onSelect() } label: {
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
        #if os(macOS)
        .padding(.top, 44)  // below the hidden title bar
        #else
        .padding(.top, 8)
        #endif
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
        .background(paperColor)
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
        Button { action(); onSelect() } label: {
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
