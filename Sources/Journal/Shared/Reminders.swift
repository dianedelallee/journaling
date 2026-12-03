import Foundation
import Combine
import UserNotifications

/// Daily reminder with the question of the day (Journaling Plus).
@MainActor
final class Reminders: ObservableObject {
    static let shared = Reminders()

    @Published private(set) var enabled = UserDefaults.standard.bool(forKey: "reminderEnabled")
    /// Minutes after midnight; 21:00 by default.
    @Published var minutes = UserDefaults.standard.object(forKey: "reminderMinutes") as? Int ?? 21 * 60 {
        didSet {
            UserDefaults.standard.set(minutes, forKey: "reminderMinutes")
            reschedule()
        }
    }
    @Published private(set) var denied = false

    private static let prefix = "journal.reminder."
    /// Each day gets its own question, so the next two weeks are scheduled one by one.
    private static let daysAhead = 14
    private var watch: AnyCancellable?

    private init() {
        // Stop reminding if the purchase goes away (refund); reschedule once it's known.
        watch = Purchases.shared.$owned.combineLatest(Purchases.shared.$ready)
            .receive(on: RunLoop.main)
            .sink { [weak self] owned, ready in
                guard ready else { return }
                if !owned.contains(.reminders) { self?.enabled = false }
                self?.reschedule()
            }
        NotificationCenter.default.addObserver(forName: AppLifecycle.didBecomeActive, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reschedule() }
        }
    }

    /// Notification access is only asked for when reminders are turned on.
    func setEnabled(_ on: Bool) {
        guard on else {
            enabled = false
            UserDefaults.standard.set(false, forKey: "reminderEnabled")
            reschedule()
            return
        }
        guard let center = Reminders.center else { return }
        Task {
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            denied = !granted
            enabled = granted
            UserDefaults.standard.set(granted, forKey: "reminderEnabled")
            reschedule()
        }
    }

    var time: Date {
        get { Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date() }
        set {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            minutes = (parts.hour ?? 21) * 60 + (parts.minute ?? 0)
        }
    }

    private func reschedule() {
        guard let center = Reminders.center else { return }
        let ids = (0..<Reminders.daysAhead).map { Reminders.prefix + String($0) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        guard enabled, Purchases.shared.owns(.reminders) else { return }
        let calendar = Calendar.current
        for offset in 0..<Reminders.daysAhead {
            guard let day = calendar.date(byAdding: .day, value: offset, to: Store.today),
                  let fire = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day),
                  fire > Date() else { continue }
            let content = UNMutableNotificationContent()
            content.title = L10n.t(.reminderTitle)
            content.body = Prompts.of(day, in: L10n.current)
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire), repeats: false)
            center.add(UNNotificationRequest(identifier: Reminders.prefix + String(offset), content: content, trigger: trigger))
        }
    }

    /// Unavailable outside an app bundle (render harness), where it would crash.
    private static var center: UNUserNotificationCenter? {
        Bundle.main.bundleIdentifier == nil ? nil : UNUserNotificationCenter.current()
    }
}
