import SwiftUI

/// Every note carrying a tag, grouped by day, newest first.
struct TagPage: View {
    @ObservedObject var store: Store
    let tag: String

    var body: some View {
        let notes = store.notes(tagged: tag)
        let days = Dictionary(grouping: notes, by: \.key).sorted { $0.key > $1.key }
        PageFrame {
            Text(tag).font(sans(12)).foregroundStyle(ink).lineLimit(1)
        } middle: {
            Text("\(notes.count) \(L10n.plural(notes.count, .noteCount, .notesCount))")
                .font(sans(12)).foregroundStyle(ink.opacity(0.7))
        } right: {
            Color.clear
        } content: {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(days, id: \.key) { day in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(label(for: day.value[0].date).uppercased())
                                .font(sans(10)).tracking(1.5)
                                .foregroundStyle(ink.opacity(0.6))
                                .padding(.bottom, 4)
                            ForEach(day.value.sorted { $0.page < $1.page }, id: \.self) { note in
                                Button { store.open(note) } label: {
                                    HStack(spacing: 10) {
                                        Text(note.page == 1 ? Store.dailyLife : (note.title.isEmpty ? "\(L10n.t(.note)) \(note.page)" : note.title))
                                            .font(sans(14)).foregroundStyle(ink)
                                        Text(note.tags.filter { !Store.sameTag($0, tag) }.joined(separator: " · "))
                                            .font(sans(12)).foregroundStyle(ink.opacity(0.5))
                                        Spacer()
                                    }
                                    .padding(.vertical, 4)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func label(for date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).day().month(.wide).year().locale(store.language.locale))
    }
}
