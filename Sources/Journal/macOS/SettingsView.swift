import AppKit
import SwiftUI

/// Settings in the notebook style: writing (font, day / night), general (language, folder), Journaling Plus.
struct SettingsView: View {
    @ObservedObject var store: Store
    @ObservedObject var purchases = Purchases.shared
    @ObservedObject var reminders = Reminders.shared
    @ObservedObject var lock = AppLock.shared

    var body: some View {
        Group {
            if lock.locked {
                LockScreen(lock: lock).frame(height: 320)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    section(L10n.t(.writing)) {
                        label(L10n.t(.font))
                        HStack(spacing: 12) {
                            ForEach(WritingFont.allCases) { font in
                                FontTile(font: font, selected: store.writingFont == font) { store.writingFont = font }
                            }
                        }
                        label(L10n.t(.textSize)).padding(.top, 18)
                        HStack(spacing: 12) {
                            ForEach(TextSize.allCases) { size in
                                SizeTile(size: size, font: store.writingFont, selected: store.textSize == size) { store.textSize = size }
                            }
                        }
                        label(L10n.t(.appearance)).padding(.top, 18)
                        HStack(spacing: 12) {
                            ForEach(Appearance.allCases) { choice in
                                AppearanceTile(appearance: choice, selected: store.appearance == choice) { store.appearance = choice }
                            }
                        }
                    }
                    divider
                    section(L10n.t(.general)) {
                        row(L10n.t(.language)) {
                            Picker("", selection: $store.language) {
                                ForEach(Language.allCases) { Text($0.nativeName).tag($0) }
                            }
                            .labelsHidden()
                            .fixedSize()
                        }
                        row(L10n.t(.notesFolder)) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 8) {
                                    Image(systemName: store.inCloud ? "icloud" : "folder").foregroundStyle(ink.opacity(0.6))
                                    Text(store.inCloud ? L10n.t(.syncFolder) : store.folder.map { ($0.path as NSString).abbreviatingWithTildeInPath } ?? "—")
                                        .font(sans(13)).foregroundStyle(ink)
                                        .lineLimit(1).truncationMode(.middle)
                                }
                                HStack(spacing: 8) {
                                    Button(L10n.t(.change)) { store.chooseFolder() }
                                        .disabled(store.inCloud)  // sync decides the folder while it is on
                                    Button(L10n.t(.showInFinder)) { store.showFolderInFinder() }
                                        .disabled(store.folder == nil)
                                }
                            }
                        }
                        .padding(.top, 10)
                    }
                    divider
                    section(L10n.t(.plusTitle)) {
                        Text(L10n.t(.plusSubtitle)).font(sans(12)).foregroundStyle(ink.opacity(0.6))
                            .padding(.top, -4)
                        VStack(spacing: 10) {
                            SyncCard(purchases: purchases)
                            PlusCard(feature: .reminders, icon: "bell", title: L10n.t(.remindersTitle),
                                     info: L10n.t(.remindersInfo), purchases: purchases,
                                     isOn: Binding(get: { reminders.enabled }, set: { reminders.setEnabled($0) })) {
                                if reminders.enabled {
                                    HStack {
                                        Text(L10n.t(.reminderTime)).font(sans(12)).foregroundStyle(ink.opacity(0.7))
                                        DatePicker("", selection: Binding(get: { reminders.time }, set: { reminders.time = $0 }),
                                                   displayedComponents: .hourAndMinute)
                                            .labelsHidden().fixedSize()
                                    }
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
                        .padding(.top, 6)
                        HStack {
                            Button { Task { await purchases.restore() } } label: {
                                Text(L10n.t(.restorePurchases)).font(sans(12)).underline().foregroundStyle(ink.opacity(0.75))
                            }
                            .buttonStyle(.plain)
                            Spacer()
                            if let message = purchases.message {
                                Text(message).font(sans(11)).foregroundStyle(ink.opacity(0.7)).lineLimit(2)
                            }
                        }
                        .padding(.top, 8)
                    }
                }
                .padding(.vertical, 10)
            }
        }
        .frame(width: 580)
        .background(paperColor)
        .tint(ink)
        // Products may not have loaded at launch (offline, StoreKit test session starting): try again here.
        .task { if purchases.products.isEmpty { await purchases.loadProducts() } }
    }

    private var divider: some View {
        Rectangle().fill(rule).frame(height: hairline).padding(.horizontal, 28)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased()).font(sans(10)).tracking(1.5).foregroundStyle(ink.opacity(0.6))
            content()
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 20)
    }

    private func label(_ text: String) -> some View {
        Text(text).font(sans(13)).foregroundStyle(ink)
    }

    private func row<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title).font(sans(13)).foregroundStyle(ink).frame(width: 130, alignment: .leading)
            content()
        }
    }
}
