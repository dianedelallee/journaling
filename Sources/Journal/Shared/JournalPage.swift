import SwiftUI

/// The writing page: two tag boxes, the date, and the dotted editor.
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
            .autocorrectionDisabled()
            .font(sans(12))
            .foregroundStyle(ink)
    }
}
