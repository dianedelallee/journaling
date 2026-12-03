import Foundation
import Combine
import LocalAuthentication

/// Locks the app behind Touch ID / Face ID or the device password (Journaling Plus).
/// It hides the app, it does not encrypt: the notes stay plain files in their folder.
@MainActor
final class AppLock: ObservableObject {
    static let shared = AppLock()

    @Published private(set) var enabled = UserDefaults.standard.bool(forKey: "lockEnabled")
    /// While true, nothing of the journal is drawn and no journal action runs.
    @Published private(set) var locked: Bool
    @Published private(set) var authenticating = false

    /// Coming back after this long in the background asks again.
    private static let grace: TimeInterval = 60
    private var leftAt: Date?
    private var watch: AnyCancellable?

    /// Touch ID / Face ID, or the password when there is no biometry.
    static var available: Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    }

    private init() {
        // Locked from launch on a stored choice; the purchase check below can only unlock.
        locked = UserDefaults.standard.bool(forKey: "lockEnabled")
        watch = Purchases.shared.$owned.combineLatest(Purchases.shared.$ready)
            .receive(on: RunLoop.main)
            .sink { [weak self] owned, ready in
                // A refunded purchase turns the lock off rather than shutting the person out.
                if ready, !owned.contains(.lock) { self?.turnOff() }
            }
        let center = NotificationCenter.default
        center.addObserver(forName: AppLifecycle.didResignActive, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.leftAt = Date() }
        }
        center.addObserver(forName: AppLifecycle.didBecomeActive, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let left = self.leftAt else { return }
                self.leftAt = nil
                if self.enabled, Date().timeIntervalSince(left) >= AppLock.grace { self.lock() }
            }
        }
    }

    func lock() {
        guard enabled else { return }
        Store.shared?.save()
        locked = true
    }

    func unlock() {
        guard locked, !authenticating else { return }
        authenticating = true
        LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: L10n.t(.unlockReason)) { success, _ in
            Task { @MainActor in
                self.authenticating = false
                if success { self.locked = false }
            }
        }
    }

    /// Turning the lock on asks once, so nobody locks themselves out with a setup that can't unlock.
    func setEnabled(_ on: Bool) {
        guard on else { return turnOff() }
        guard Purchases.shared.owns(.lock), AppLock.available else { return }
        LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: L10n.t(.lockReason)) { success, _ in
            Task { @MainActor in
                guard success else { return }
                self.enabled = true
                UserDefaults.standard.set(true, forKey: "lockEnabled")
            }
        }
    }

    private func turnOff() {
        enabled = false
        locked = false
        UserDefaults.standard.set(false, forKey: "lockEnabled")
    }
}
