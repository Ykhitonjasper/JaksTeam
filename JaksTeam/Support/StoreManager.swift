import Foundation
import StoreKit

@MainActor
final class StoreManager: ObservableObject {
    @Published private(set) var isProUnlocked = false
    @Published private(set) var proProduct: Product?
    @Published private(set) var isLoadingProduct = false
    @Published var purchaseError: String?

    let activeBreadcrumbsLimit = 3
    private let proUnlockProductId = "com.jaksteam.pro.unlock"
    private let cacheKey = "isProUnlocked"

    var proDisplayPrice: String? {
        proProduct?.displayPrice
    }

    var proDisplayName: String {
        proProduct?.displayName ?? "JaksTeam Pro"
    }

    var isProductAvailable: Bool {
        proProduct != nil
    }

    init() {
        loadCachedProStatus()
    }

    func loadCachedProStatus() {
        isProUnlocked = UserDefaults.standard.bool(forKey: cacheKey)
    }

    func loadProducts() async {
        isLoadingProduct = true
        defer { isLoadingProduct = false }

        do {
            let products = try await Product.products(for: [proUnlockProductId])
            proProduct = products.first
        } catch {
            proProduct = nil
        }
    }

    func canCreateBreadcrumb(activeCount: Int) -> Bool {
        isProUnlocked || activeCount < activeBreadcrumbsLimit
    }

    func purchaseProUnlock() async {
        purchaseError = nil

        if proProduct == nil {
            await loadProducts()
        }

        guard let product = proProduct else {
            purchaseError = "Pro upgrade is unavailable right now. Check your connection and try again."
            return
        }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified:
                    setProUnlocked(true)
                case .unverified:
                    purchaseError = "Purchase could not be verified."
                }
            case .pending:
                purchaseError = "Purchase is pending approval."
            case .userCancelled:
                break
            @unknown default:
                purchaseError = "Pro upgrade is unavailable right now."
            }
        } catch {
            purchaseError = "Pro upgrade is unavailable right now."
        }
    }

    func restorePurchases() async {
        purchaseError = nil
        do {
            try await AppStore.sync()
            for await result in Transaction.currentEntitlements {
                if case .verified(let transaction) = result,
                   transaction.productID == proUnlockProductId {
                    setProUnlocked(true)
                    return
                }
            }
            purchaseError = "No previous purchase found on this Apple ID."
        } catch {
            purchaseError = "No previous purchase found on this Apple ID."
        }
    }

    private func setProUnlocked(_ unlocked: Bool) {
        isProUnlocked = unlocked
        UserDefaults.standard.set(unlocked, forKey: cacheKey)
    }
}
