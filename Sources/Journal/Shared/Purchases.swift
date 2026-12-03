import Foundation
import StoreKit
#if os(iOS)
import UIKit
#endif

/// Journaling Plus: optional one-time purchases. Writing itself is always free.
enum PlusFeature: String, CaseIterable, Identifiable {
    case sync, reminders, lock

    var id: String { rawValue }
    var productID: String { "com.dianedelallee.journaling.\(rawValue)" }

    static let onSale: [PlusFeature] = [.sync, .reminders, .lock]

    init?(productID: String) {
        guard let feature = PlusFeature.allCases.first(where: { $0.productID == productID }) else { return nil }
        self = feature
    }
}

@MainActor
final class Purchases: ObservableObject {
    static let shared = Purchases()

    @Published private(set) var products: [PlusFeature: Product] = [:]
    @Published private(set) var owned: Set<PlusFeature> = []
    /// False until entitlements have been read once, so nothing is locked or unlocked on a guess.
    @Published private(set) var ready = false
    @Published private(set) var busy: PlusFeature?
    @Published var message: String?

    /// `JOURNAL_PLUS=reminders,lock` (or empty) skips the App Store, for renders and tests.
    private let override: Set<PlusFeature>?
    private var updates: Task<Void, Never>?

    private init() {
        if let list = ProcessInfo.processInfo.environment["JOURNAL_PLUS"] {
            override = Set(list.split(separator: ",").compactMap { PlusFeature(rawValue: String($0)) })
            owned = override ?? []
            ready = true
            return
        }
        override = nil
        // Purchases made elsewhere (other device, Ask to Buy, refunds) arrive here.
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refresh()
            }
        }
        Task { await loadProducts() }
        Task { await refresh() }
        // Say so when the App Store never answers, instead of showing empty prices forever.
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(10))
            guard let self, self.products.isEmpty, self.message == nil else { return }
            self.message = "App Store did not answer. Check your connection."
            print("[Plus] products still empty after 10 s")
        }
    }

    func owns(_ feature: PlusFeature) -> Bool { owned.contains(feature) }

    /// The App Store price; `JOURNAL_PRICES=CHF 5.00,CHF 2.00,CHF 2.00` (sync, reminders, lock) stands in for renders.
    func price(_ feature: PlusFeature) -> String? {
        if let product = products[feature] { return product.displayPrice }
        guard let list = ProcessInfo.processInfo.environment["JOURNAL_PRICES"]?.split(separator: ","),
              let index = PlusFeature.onSale.firstIndex(of: feature), index < list.count else { return nil }
        return String(list[index])
    }

    func loadProducts() async {
        guard override == nil else { return }
        print("[Plus] loading products", PlusFeature.onSale.map(\.productID))
        do {
            let list = try await Product.products(for: PlusFeature.onSale.map(\.productID))
            print("[Plus] App Store returned", list.map { "\($0.id) \($0.displayPrice)" })
            if list.isEmpty { message = "App Store: no products found." }
            products = Dictionary(uniqueKeysWithValues: list.compactMap { product in
                PlusFeature(productID: product.id).map { ($0, product) }
            })
        } catch {
            print("[Plus] loading failed:", error)
            message = error.localizedDescription
        }
    }

    func refresh() async {
        guard override == nil else { return }
        var result = Set<PlusFeature>()
        for await entitlement in Transaction.currentEntitlements {
            guard case .verified(let transaction) = entitlement, transaction.revocationDate == nil,
                  let feature = PlusFeature(productID: transaction.productID) else { continue }
            result.insert(feature)
        }
        owned = result
        ready = true
    }

    func buy(_ feature: PlusFeature) async {
        guard let product = products[feature], busy == nil else { return }
        busy = feature
        message = nil
        defer { busy = nil }
        do {
            let result = try await purchase(product)
            print("[Plus] purchase \(product.id):", result)
            switch result {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refresh()
                if !owns(feature) {  // the entitlement list can lag a moment behind the purchase
                    owned.insert(feature)
                }
            case .success(.unverified(_, let error)):
                message = error.localizedDescription
            case .pending:
                message = "Purchase pending approval."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            print("[Plus] purchase failed:", error)
            message = error.localizedDescription
        }
    }

    /// iPhone and iPad need the scene the payment sheet appears on.
    private func purchase(_ product: Product) async throws -> Product.PurchaseResult {
        #if os(iOS)
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        if let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first {
            return try await product.purchase(confirmIn: scene)
        }
        #endif
        return try await product.purchase()
    }

    func restore() async {
        guard override == nil else { return }
        do {
            try await AppStore.sync()
        } catch {
            message = error.localizedDescription
        }
        await refresh()
    }
}
