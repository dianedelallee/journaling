import SwiftUI

/// A small card that writes a line in the font it stands for.
struct FontTile: View {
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

/// "Aa" at one of the text sizes, in the chosen font.
struct SizeTile: View {
    let size: TextSize
    let font: WritingFont
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text("Aa").font(Font(font.font(size.bodySize * 1.5) as CTFont)).foregroundStyle(ink)
                    .frame(maxWidth: .infinity, minHeight: 66)
                    .background(DotGrid().opacity(0.6))
                    .background(paperColor)
                    .overlay(Rectangle().stroke(selected ? ink : rule, lineWidth: selected ? 1.5 : hairline))
                Text(size.label).font(sans(12)).foregroundStyle(ink)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A tiny page in day, night or half-and-half (system) colors.
struct AppearanceTile: View {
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

struct MiniPage: View {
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
struct PlusCard<Extra: View>: View {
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
                    Text(purchases.price(feature) ?? "—")
                        .font(sans(12, bold: true))
                        .foregroundStyle(paperColor)
                        .padding(.horizontal, 12).padding(.vertical, 5)
                        .background(ink, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(purchases.price(feature) == nil)
            }
        }
        .padding(14)
        .background(paperColor)
        .overlay(Rectangle().stroke(rule, lineWidth: hairline))
    }
}

/// Journaling Plus sync: buy, then turn on to move the notes to iCloud Drive (copied, never moved).
struct SyncCard: View {
    @ObservedObject var purchases: Purchases
    @ObservedObject var sync = CloudSync.shared

    var body: some View {
        PlusCard(feature: .sync, icon: "icloud", title: L10n.t(.syncTitle), info: L10n.t(.syncInfo),
                 purchases: purchases,
                 isOn: Binding(get: { sync.enabled }, set: { on in Task { await sync.setEnabled(on) } }),
                 canTurnOn: !sync.working) {
            if sync.working {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text(L10n.t(.syncWorking)).font(sans(11)).foregroundStyle(ink.opacity(0.7))
                }
            }
            if let message = sync.message {
                Text(message).font(sans(11)).foregroundStyle(ink.opacity(0.7)).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
