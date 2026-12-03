import Foundation
import StoreKit

/// Journaling Plus: optional one-time purchases. Writing itself is always free.
enum PlusFeature: String, CaseIterable, Identifiable {
    case sync, reminders, lock

    var id: String { rawValue }
    var productID: String { "com.dianedelallee.journaling.\(rawValue)" }

    /// Only what works today is sold; sync arrives with the iPhone and iPad app.
    static let onSale: [PlusFeature] = [.reminders, .lock]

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
        defer { busy = nil }
        do {
            if case .success(let verification) = try await product.purchase(),
               case .verified(let transaction) = verification {
                await transaction.finish()
                await refresh()
            }
        } catch {
            message = error.localizedDescription
        }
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
