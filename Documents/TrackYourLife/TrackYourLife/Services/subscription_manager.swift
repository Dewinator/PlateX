import Foundation
import StoreKit
import SwiftUI

// MARK: - Subscription Types
enum SubscriptionType: String, CaseIterable {
    case free = "free"
    case monthly = "premium_monthly"
    case yearly = "premium_yearly"
    
    var displayName: String {
        switch self {
        case .free: return "Kostenlos"
        case .monthly: return "Premium Monatlich"
        case .yearly: return "Premium Jährlich"
        }
    }
    
    var maxCategories: Int {
        switch self {
        case .free: return 6
        case .monthly, .yearly: return Int.max
        }
    }
    
    var price: String {
        switch self {
        case .free: return "Kostenlos"
        case .monthly: return "4,99€/Monat"
        case .yearly: return "49€/Jahr"
        }
    }
}

// MARK: - Subscription Manager
@MainActor
class SubscriptionManager: ObservableObject {
    static let shared = SubscriptionManager()
    
    @Published var currentSubscription: SubscriptionType = .free
    @Published var isLoading = false
    @Published var products: [Product] = []
    @Published var purchaseError: Error?
    
    private let productIds = ["premium_monthly", "premium_yearly"]
    
    init() {
        Task {
            await loadProducts()
            await checkSubscriptionStatus()
        }
    }
    
    // MARK: - Product Loading
    func loadProducts() async {
        do {
            products = try await Product.products(for: productIds)
        } catch {
            print("Failed to load products: \(error)")
        }
    }
    
    // MARK: - Purchase Management
    func purchase(_ product: Product) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let result = try await product.purchase()
            
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await handleSuccessfulPurchase(transaction)
                case .unverified:
                    print("Purchase verification failed")
                }
            case .userCancelled:
                print("User cancelled purchase")
            case .pending:
                print("Purchase pending")
            @unknown default:
                print("Unknown purchase result")
            }
        } catch {
            purchaseError = error
            print("Purchase failed: \(error)")
        }
    }
    
    private func handleSuccessfulPurchase(_ transaction: StoreKit.Transaction) async {
        // Update subscription status
        if transaction.productID == "premium_monthly" {
            currentSubscription = .monthly
        } else if transaction.productID == "premium_yearly" {
            currentSubscription = .yearly
        }
        
        // Finish transaction
        await transaction.finish()
        
        // Save to UserDefaults
        UserDefaults.standard.set(currentSubscription.rawValue, forKey: "current_subscription")
    }
    
    // MARK: - Subscription Status Check
    func checkSubscriptionStatus() async {
        // Check for active subscriptions
        for await result in StoreKit.Transaction.currentEntitlements {
            switch result {
            case .verified(let transaction):
                if transaction.productID == "premium_monthly" {
                    currentSubscription = .monthly
                } else if transaction.productID == "premium_yearly" {
                    currentSubscription = .yearly
                }
            case .unverified:
                continue
            }
        }
        
        // Load from UserDefaults as fallback
        if let savedSubscription = UserDefaults.standard.string(forKey: "current_subscription"),
           let subscription = SubscriptionType(rawValue: savedSubscription) {
            currentSubscription = subscription
        }
    }
    
    // MARK: - Restore Purchases
    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await AppStore.sync()
            await checkSubscriptionStatus()
        } catch {
            purchaseError = error
        }
    }
    
    // MARK: - Feature Access Control
    func canCreateCategory(totalCategoriesCount: Int) -> Bool {
        return totalCategoriesCount < currentSubscription.maxCategories
    }
    
    // MARK: - Synchrone Version für Extensions ohne Main Actor
    nonisolated func canCreateCategorySync(totalCategoriesCount: Int) -> Bool {
        // Verwende die gespeicherte Subscription aus UserDefaults für nonisolated Zugriff
        let savedSubscription = UserDefaults.standard.string(forKey: "current_subscription") ?? "free"
        let subscription = SubscriptionType(rawValue: savedSubscription) ?? .free
        return totalCategoriesCount < subscription.maxCategories
    }
    
    var isPremium: Bool {
        return currentSubscription == .monthly || currentSubscription == .yearly
    }
    
    var maxCategoriesReached: Bool {
        return currentSubscription == .free
    }
}

// MARK: - Category Limit Extension
extension DataManager {
    @MainActor
    func canAddCategory() -> Bool {
        let totalCount = getTotalCategoriesCount()
        return SubscriptionManager.shared.canCreateCategory(totalCategoriesCount: totalCount)
    }
    
    func getTotalCategoriesCount() -> Int {
        let projects = fetchProjects()
        return projects.reduce(0) { total, project in
            total + fetchCategories(for: project).count
        }
    }
}
