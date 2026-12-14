import SwiftUI

/// Settings on iPhone and iPad: the same cards as on the Mac, in a scrolling sheet.
struct SettingsSheet: View {
    @ObservedObject var store: Store
    @ObservedObject var purchases = Purchases.shared
    @ObservedObject var reminders = Reminders.shared
    @ObservedObject var lock = AppLock.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    section(L10n.t(.writing)) {
                        label(L10n.t(.font))
                        HStack(spacing: 10) {
                            ForEach(WritingFont.allCases) { font in
                                FontTile(font: font, selected: store.writingFont == font) { store.writingFont = font }
                            }
                        }
                        label(L10n.t(.textSize)).padding(.top, 14)
                        HStack(spacing: 10) {
                            ForEach(TextSize.allCases) { size in
                                SizeTile(size: size, font: store.writingFont, selected: store.textSize == size) { store.textSize = size }
                            }
                        }
                        label(L10n.t(.appearance)).padding(.top, 14)
                        HStack(spacing: 10) {
                            ForEach(Appearance.allCases) { choice in
                                AppearanceTile(appearance: choice, selected: store.appearance == choice) { store.appearance = choice }
                            }
                        }
                    }
                    divider
                    section(L10n.t(.general)) {
                        HStack {
                            label(L10n.t(.language))
                            Spacer()
                            Picker("", selection: $store.language) {
                                ForEach(Language.allCases) { Text($0.nativeName).tag($0) }
                            }
                            .labelsHidden()
                        }
                        Text(store.inCloud ? L10n.t(.syncFolder) : L10n.t(.notesOnDevice)).font(sans(12)).foregroundStyle(ink.opacity(0.6))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    divider
                    section(L10n.t(.plusTitle)) {
                        Color.clear.frame(height: 0).id("plus")
                        Text(L10n.t(.plusSubtitle)).font(sans(12)).foregroundStyle(ink.opacity(0.6))
                        VStack(spacing: 10) {
                            SyncCard(purchases: purchases)
                            PlusCard(feature: .reminders, icon: "bell", title: L10n.t(.remindersTitle),
                                     info: L10n.t(.remindersInfo), purchases: purchases,
                                     isOn: Binding(get: { reminders.enabled }, set: { reminders.setEnabled($0) })) {
                                if reminders.enabled {
                                    DatePicker(L10n.t(.reminderTime), selection: Binding(get: { reminders.time }, set: { reminders.time = $0 }),
                                               displayedComponents: .hourAndMinute)
                                        .font(sans(12)).foregroundStyle(ink.opacity(0.7))
                                }
                                if reminders.denied {
                                    Text(L10n.t(.notificationsOff)).font(sans(11)).foregroundStyle(ink.opacity(0.7))
                                }
                            }
                            PlusCard(feature: .lock, icon: "lock", title: L10n.t(.lockTitle),
                                     info: L10n.t(.lockInfo), purchases: purchases,
                                     isOn: Binding(get: { lock.enabled }, set: { lock.setEnabled($0) }),
                                     canTurnOn: AppLock.available) { EmptyView() }
                        }
                        .padding(.top, 4)
                        Button { Task { await purchases.restore() } } label: {
                            Text(L10n.t(.restorePurchases)).font(sans(13)).underline().foregroundStyle(ink.opacity(0.75))
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 6)
                        if let message = purchases.message {
                            Text(message).font(sans(11)).foregroundStyle(ink.opacity(0.7))
                        }
                    }
                }
                .padding(.bottom, 24)
            }
            .onAppear {
                // App Review screenshot of the in-app purchases.
                if ProcessInfo.processInfo.environment["JOURNAL_SCREEN"] == "plus" { proxy.scrollTo("plus", anchor: .top) }
            }
            }
            .background(paperColor.ignoresSafeArea())
            .navigationTitle(L10n.t(.settings))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(paperColor, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.t(.done)) { dismiss() }
                }
            }
            .task { if purchases.products.isEmpty { await purchases.loadProducts() } }
        }
        .tint(ink)
    }

    private var divider: some View {
        Rectangle().fill(rule).frame(height: hairline).padding(.horizontal, 20)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased()).font(sans(10)).tracking(1.5).foregroundStyle(ink.opacity(0.6))
            content()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
    }

    private func label(_ text: String) -> some View {
        Text(text).font(sans(14)).foregroundStyle(ink)
    }
}
