import Foundation
import Observation
import StoreKit

/// The one purchase in the game: a permanent unlock with no subscription.
@MainActor
@Observable
final class Store {
    static let productID = "com.alechalpin.dawnsong.fullflock"

    enum Phase: Equatable { case idle, loading, buying, pending, unavailable, failed }

    private(set) var product: Product?
    private(set) var isUnlocked: Bool
    private(set) var phase = Phase.idle
    @ObservationIgnored private var updates: Task<Void, Never>?
    /// Avoids a flash of locked content while StoreKit starts. StoreKit remains the source of truth.
    private static let cacheKey = "fullFlockUnlocked"

    init() {
        isUnlocked = UserDefaults.standard.bool(forKey: Store.cacheKey)
        #if DEBUG
        if Demo.forcesUnlock { isUnlocked = true }
        #endif
    }

    func start() async {
        if updates == nil {
            updates = Task { [weak self] in
                for await result in Transaction.updates {
                    if case let .verified(t) = result { await t.finish() }
                    await self?.refresh()
                }
            }
        }
        await refresh()
        await loadProduct()
    }

    func loadProduct() async {
        guard product == nil else { return }
        phase = .loading
        product = try? await Product.products(for: [Store.productID]).first
        phase = product == nil ? .unavailable : .idle
    }

    func refresh() async {
        #if DEBUG
        if Demo.forcesUnlock { return }
        #endif
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case let .verified(t) = result, t.productID == Store.productID, t.revocationDate == nil { owned = true }
        }
        isUnlocked = owned
        UserDefaults.standard.set(owned, forKey: Store.cacheKey)
        if owned, phase == .pending { phase = .idle }
    }

    func buy() async {
        await loadProduct()
        guard let product else { return }
        phase = .buying
        do {
            switch try await product.purchase() {
            case let .success(.verified(t)):
                await t.finish()
                await refresh()
                phase = .idle
            case .success(.unverified): phase = .failed
            case .pending: phase = .pending
            case .userCancelled: phase = .idle
            @unknown default: phase = .idle
            }
        } catch {
            phase = .failed
        }
    }

    /// Returns true when a past purchase was found.
    func restore() async -> Bool {
        try? await AppStore.sync()
        await refresh()
        return isUnlocked
    }
}
