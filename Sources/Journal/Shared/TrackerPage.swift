import SwiftUI

/// Year-at-a-glance grid: one column per month, one row per day; a cell fills once something was written that day.
struct TrackerPage: View {
    @ObservedObject var store: Store
    /// PDF export: no year arrows.
    var printing = false
    #if os(iOS)
    private var narrow: Bool { UIDevice.current.userInterfaceIdiom == .phone && !printing }
    #else
    private let narrow = false
    #endif

    private var months: [String] {
        // CJK short month names ("1月") are too wide for a cell; plain numbers read naturally.
        if store.language == .ja || store.language == .zh { return (1...12).map(String.init) }
        let formatter = DateFormatter()
        formatter.locale = store.language.locale
        return formatter.veryShortStandaloneMonthSymbols
    }

    var body: some View {
        PageFrame {
            Text("\(L10n.t(.tracker)) · \(Store.dailyLife)").font(sans(12)).foregroundStyle(ink)
        } middle: {
            Color.clear
        } right: {
            HStack(spacing: 8) {
                if !printing { yearButton("chevron.left") { store.trackerYear -= 1 } }
                Text(String(store.trackerYear)).font(sans(12)).foregroundStyle(ink)
                if !printing { yearButton("chevron.right") { store.trackerYear += 1 } }
            }
        } content: {
            GeometryReader { geo in
                let labelWidth: CGFloat = 22
                let cell = min((geo.size.width - labelWidth - 40) / 12, (geo.size.height - 50) / 32).rounded(.down)
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        Color.clear.frame(width: labelWidth, height: cell)
                        ForEach(0..<12, id: \.self) { m in
                            Text(months[m]).font(sans(10)).foregroundStyle(ink).frame(width: cell, height: cell)
                        }
                    }
                    ForEach(1...31, id: \.self) { d in
                        HStack(spacing: 0) {
                            Text("\(d)").font(sans(9)).foregroundStyle(ink.opacity(0.7))
                                .frame(width: labelWidth, height: cell, alignment: .trailing)
                                .padding(.trailing, 0)
                            ForEach(1...12, id: \.self) { m in
                                dayCell(month: m, day: d, size: cell)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(DotGrid())

            Rectangle().fill(rule).frame(height: hairline)
            BoxRow(left: {
                stat(writtenDays, one: .dayWritten, many: .daysWritten)
            }, middle: {
                stat(averageCharacters, one: .charAverage, many: .charsAverage)
            }, right: {
                stat(currentStreak, one: .dayInARow, many: .daysInARow)
            }, rightAlignment: .leading)
        }
    }

    private func stat(_ value: Int, one: L10n.Key, many: L10n.Key) -> some View {
        Group {
            if narrow {
                // iPhone: the number above its label, so the label isn't cut.
                VStack(alignment: .leading, spacing: 0) {
                    Text(value.formatted()).font(sans(11)).foregroundStyle(ink).monospacedDigit()
                    Text(L10n.plural(value, one, many)).font(sans(9)).foregroundStyle(ink.opacity(0.6))
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(value.formatted()).font(sans(13)).foregroundStyle(ink).monospacedDigit()
                    Text(L10n.plural(value, one, many)).font(sans(11)).foregroundStyle(ink.opacity(0.6)).lineLimit(1)
                }
            }
        }
    }

    private var yearKeys: [String] {
        store.dailyLifeDays.filter { $0.hasPrefix("\(store.trackerYear)-") }.sorted()
    }

    private var writtenDays: Int { yearKeys.count }

    /// Average length of the year's written Daily life notes.
    private var averageCharacters: Int {
        let notes = store.index.values.filter {
            $0.isDailyLife && $0.hasWriting && $0.key.hasPrefix("\(store.trackerYear)-")
        }
        return notes.isEmpty ? 0 : notes.reduce(0) { $0 + $1.characters } / notes.count
    }

    /// Consecutive written days ending today (or yesterday, if today isn't written yet).
    private var currentStreak: Int {
        let days = store.dailyLifeDays
        let calendar = Calendar.current
        var date = Store.today
        if !days.contains(Store.keyFormatter.string(from: date)) {
            date = calendar.date(byAdding: .day, value: -1, to: date)!
        }
        var streak = 0
        while days.contains(Store.keyFormatter.string(from: date)) {
            streak += 1
            date = calendar.date(byAdding: .day, value: -1, to: date)!
        }
        return streak
    }

    @ViewBuilder
    private func dayCell(month: Int, day: Int, size: CGFloat) -> some View {
        if let date = Calendar.current.date(from: DateComponents(year: store.trackerYear, month: month, day: day)),
           Calendar.current.component(.month, from: date) == month {
            let key = Store.keyFormatter.string(from: date)
            let written = store.dailyLifeDays.contains(key)
            let isToday = Calendar.current.isDateInToday(date)
            Rectangle()
                .fill(written ? ink.opacity(0.85) : paperColor)
                .overlay(Rectangle().stroke(ink.opacity(isToday ? 0.9 : 0.35), lineWidth: isToday ? 1.5 : hairline))
                .padding(1.5)
                .frame(width: size, height: size)
                .contentShape(Rectangle())
                .onTapGesture { store.openDay(date) }
                .help(date.formatted(.dateTime.weekday(.wide).day().month(.wide).year().locale(store.language.locale)))
        } else {
            Color.clear.frame(width: size, height: size)
        }
    }

    private func yearButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 9)).foregroundStyle(ink.opacity(0.7))
        }
        .buttonStyle(.plain)
    }
}

struct DotGrid: View {
    var body: some View {
        Canvas { context, size in
            let step = Theme.lineHeight
            var y = step / 2
            while y < size.height {
                var x = step / 2
                while x < size.width {
                    context.fill(Path(ellipseIn: CGRect(x: x - 0.9, y: y - 0.9, width: 1.8, height: 1.8)), with: .color(dotColor))
                    x += step
                }
                y += step
            }
        }
    }
}
