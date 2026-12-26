import Foundation
import Observation
import StoreKit
import SwiftUI

/// The tips on the "Buy me a coffee" page. They are in-app purchases that don't unlock anything.
enum Tip: String, CaseIterable, Identifiable {
    case small, medium, large, xl

    /// Has to be the same as the Product ID in App Store Connect.
    var id: String { "com.robloxgods.JetSpotter.tip.\(rawValue)" }

    var name: String {
        switch self {
        case .small: "Small".translated
        case .medium: "Medium".translated
        case .large: "Large".translated
        case .xl: "XL"
        }
    }

    /// Shown until the App Store gives the price for the player's country.
    var usualPrice: String {
        let dollars = switch self {
        case .small: 1
        case .medium: 2
        case .large: 5
        case .xl: 10
        }
        return dollars.formatted(.currency(code: "USD").precision(.fractionLength(2)).locale(Localizer.shared.locale))
    }
}

/// Sells the tips. Apple handles the payments, and nothing about them is saved.
@Observable
final class TipJar {
    static let shared = TipJar()

    enum Message {
        case thanks, error, noConnection
    }

    /// The popup to show on the tip page.
    var message: Message?
    /// The tip that is being bought right now. There is only one at a time.
    private(set) var buying: Tip?
    private var products: [String: Product] = [:]
    /// The tips that still have to be approved by a parent.
    private var waiting: Set<String> = []

    private init() {}

    func price(of tip: Tip) -> String { products[tip.id]?.displayPrice ?? tip.usualPrice }

    /// Tips that finish later, such as after a parent approved them. This never ends.
    func watchForLateTips() async {
        for await result in Transaction.updates {
            guard case .verified(let transaction) = result else { continue }
            await transaction.finish()
            // The App Store can also send a tip again after the app restarts, or when Apple gives the money back.
            if waiting.remove(transaction.productID) != nil, transaction.revocationDate == nil { message = .thanks }
        }
    }

    /// Asks the App Store for the prices. It doesn't matter if this fails, since buying a tip asks again.
    func loadPrices() async {
        guard Connection.shared.isOffline != true else { return }
        try? await loadProducts()
    }

    private func loadProducts() async throws {
        for product in try await Product.products(for: Tip.allCases.map(\.id)) { products[product.id] = product }
    }

    func buy(_ tip: Tip, using purchase: PurchaseAction) async {
        guard buying == nil else { return }
        guard Connection.shared.isOffline != true else {
            message = .noConnection
            return
        }
        buying = tip
        message = await result(of: tip, using: purchase)
        buying = nil
    }

    /// Nil if there is nothing to say.
    private func result(of tip: Tip, using purchase: PurchaseAction) async -> Message? {
        do {
            if products[tip.id] == nil { try await loadProducts() }
            guard let product = products[tip.id] else { return .error }
            switch try await purchase(product) {
            case .success(.verified(let transaction)):
                await transaction.finish()
                return .thanks
            case .success(.unverified): return .error
            // iOS already says that it waits for a parent.
            case .pending:
                waiting.insert(tip.id)
                return nil
            case .userCancelled: return nil
            @unknown default: return .error
            }
        } catch StoreKitError.userCancelled {
            return nil
        } catch StoreKitError.networkError {
            return .noConnection
        } catch {
            return .error
        }
    }
}
