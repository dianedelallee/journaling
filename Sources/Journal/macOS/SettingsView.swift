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
                                    Image(systemName: "folder").foregroundStyle(ink.opacity(0.6))
                                    Text(store.folder.map { ($0.path as NSString).abbreviatingWithTildeInPath } ?? "—")
                                        .font(sans(13)).foregroundStyle(ink)
                                        .lineLimit(1).truncationMode(.middle)
                                }
                                HStack(spacing: 8) {
                                    Button(L10n.t(.change)) { store.chooseFolder() }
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

/// A small card that writes a line in the font it stands for.
private struct FontTile: View {
    let font: WritingFont
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Aa").font(Font(font.font(26) as CTFont)).foregroundStyle(ink)
                Text(L10n.t(.fontSample)).font(Font(font.font(12) as CTFont)).foregroundStyle(ink.opacity(0.75))
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Text(font.label).font(sans(11)).foregroundStyle(ink.opacity(0.6))
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
            .background(DotGrid().opacity(0.6))
            .background(paperColor)
            .overlay(Rectangle().stroke(selected ? ink : rule, lineWidth: selected ? 1.5 : hairline))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A tiny page in day, night or half-and-half (system) colors.
private struct AppearanceTile: View {
    let appearance: Appearance
    let selected: Bool
    let action: () -> Void

    private static let day = (paper: Color(platform: PlatformColor(hex: 0xF6F1E4)), ink: Color(platform: PlatformColor(hex: 0x34302B)))
    private static let night = (paper: Color.black, ink: Color(platform: PlatformColor(hex: 0xEFE7D4)))

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    switch appearance {
                    case .light: MiniPage(paper: Self.day.paper, ink: Self.day.ink)
                    case .dark: MiniPage(paper: Self.night.paper, ink: Self.night.ink)
                    case .system:
                        MiniPage(paper: Self.day.paper, ink: Self.day.ink)
                        MiniPage(paper: Self.night.paper, ink: Self.night.ink)
                            .mask(HStack(spacing: 0) { Color.clear; Color.black })
                    }
                }
                .frame(height: 66)
                .overlay(Rectangle().stroke(selected ? ink : rule, lineWidth: selected ? 1.5 : hairline))
                Text(appearance.label).font(sans(12)).foregroundStyle(ink)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct MiniPage: View {
    let paper: Color
    let ink: Color

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(paper))
            let frame = CGRect(origin: .zero, size: size).insetBy(dx: 10, dy: 8)
            var lines = Path()
            lines.addRect(frame)
            lines.move(to: CGPoint(x: frame.minX, y: frame.minY + 10)); lines.addLine(to: CGPoint(x: frame.maxX, y: frame.minY + 10))
            for split in [0.37, 0.72] {
                let x = frame.minX + frame.width * split
                lines.move(to: CGPoint(x: x, y: frame.minY)); lines.addLine(to: CGPoint(x: x, y: frame.minY + 10))
            }
            context.stroke(lines, with: .color(ink.opacity(0.45)), lineWidth: 0.6)
            var y = frame.minY + 17
            for width in [0.8, 0.6, 0.7] {
                context.fill(Path(CGRect(x: frame.minX + 5, y: y, width: (frame.width - 10) * width, height: 2.2)), with: .color(ink.opacity(0.7)))
                y += 8
            }
        }
    }
}

/// One Journaling Plus feature: buy it, or turn it on once bought.
private struct PlusCard<Extra: View>: View {
    let feature: PlusFeature
    let icon: String
    let title: String
    let info: String
    @ObservedObject var purchases: Purchases
    let isOn: Binding<Bool>
    var canTurnOn = true
    @ViewBuilder let extra: () -> Extra

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon).font(.system(size: 16, weight: .light)).foregroundStyle(ink)
                .frame(width: 22).padding(.top, 1)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(sans(13, bold: true)).foregroundStyle(ink)
                Text(info).font(sans(12)).foregroundStyle(ink.opacity(0.65))
                    .fixedSize(horizontal: false, vertical: true)
                if purchases.owns(feature) { extra().padding(.top, 4) }
            }
            Spacer(minLength: 12)
            if purchases.owns(feature) {
                Toggle("", isOn: isOn).toggleStyle(.switch).labelsHidden().disabled(!canTurnOn && !isOn.wrappedValue)
            } else if purchases.busy == feature {
                ProgressView().controlSize(.small)
            } else {
                Button { Task { await purchases.buy(feature) } } label: {
                    Text(purchases.products[feature]?.displayPrice ?? "—")
                        .font(sans(12, bold: true))
                        .foregroundStyle(paperColor)
                        .padding(.horizontal, 12).padding(.vertical, 5)
                        .background(ink, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(purchases.products[feature] == nil)
            }
        }
        .padding(14)
        .background(paperColor)
        .overlay(Rectangle().stroke(rule, lineWidth: hairline))
    }
}
