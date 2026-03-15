//
//  PremiumStoreView.swift
//  study-timer
//
//  Focus Study Timer – In-app purchase screen using StoreKit 2.
//

import SwiftUI
import StoreKit
import Combine

// MARK: - Product identifiers

enum PremiumProduct: String, CaseIterable {
    case premium = "com.focusstudytimer.premium"

    var displayName: String { "Focus Timer Premium" }
    var description: String { "Unlock advanced stats, unlimited customization & extra widgets." }
}

// MARK: - Store Manager

@MainActor
final class StoreManager: ObservableObject {
    @Published var products: [Product] = []
    @Published var isPremium: Bool = false
    @Published var isLoading: Bool = false

    init() {
        // Check previously purchased entitlements on launch.
        Task { await checkEntitlements() }
    }

    /// Fetch products from the App Store.
    func loadProducts() async {
        isLoading = true
        do {
            let ids = PremiumProduct.allCases.map(\.rawValue)
            products = try await Product.products(for: ids)
        } catch {
            print("Failed to load products: \(error.localizedDescription)")
        }
        isLoading = false
    }

    /// Purchase the given product.
    func purchase(_ product: Product) async {
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                isPremium = true
                await transaction.finish()
            case .userCancelled:
                break
            case .pending:
                break
            @unknown default:
                break
            }
        } catch {
            print("Purchase failed: \(error.localizedDescription)")
        }
    }

    /// Restore purchases.
    func restorePurchases() async {
        await checkEntitlements()
    }

    // MARK: - Verification

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreError.verificationFailed
        case .verified(let value):
            return value
        }
    }

    private func checkEntitlements() async {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result {
                if transaction.productID == PremiumProduct.premium.rawValue {
                    isPremium = true
                    return
                }
            }
        }
        isPremium = false
    }

    enum StoreError: Error {
        case verificationFailed
    }
}

// MARK: - Premium Store View

struct PremiumStoreView: View {
    @StateObject private var store = StoreManager()

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 12) {
                    Image(systemName: "star.circle.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(.yellow)

                    Text("Focus Timer Premium")
                        .font(.title)
                        .fontWeight(.bold)

                    Text("Supercharge your study sessions")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.5))
                }
                .padding(.top, 24)

                // Features list
                VStack(alignment: .leading, spacing: 16) {
                    featureRow(icon: "chart.bar.fill", title: "Advanced Statistics", description: "Detailed weekly & monthly analytics")
                    featureRow(icon: "slider.horizontal.3", title: "Unlimited Customization", description: "Custom durations, sounds & themes")
                    featureRow(icon: "widget.small", title: "Extra Widgets", description: "Additional Home Screen & Lock Screen widgets")
                    featureRow(icon: "sparkles", title: "Priority Support", description: "Get help when you need it")
                }
                .padding(.horizontal, 24)

                // Purchase button
                if store.isPremium {
                    Label("Premium Active", systemImage: "checkmark.seal.fill")
                        .font(.headline)
                        .foregroundStyle(.green)
                        .padding()
                } else if store.isLoading {
                    ProgressView()
                        .padding()
                } else {
                    ForEach(store.products, id: \.id) { product in
                        Button(action: {
                            Task { await store.purchase(product) }
                        }) {
                            Text("Upgrade – \(product.displayPrice)")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .foregroundColor(.white)
                                .background(Color.blue)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .padding(.horizontal, 24)
                    }

                    if store.products.isEmpty {
                        Text("Products unavailable. Try again later.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.5))
                    }

                    Button("Restore Purchases") {
                        Task { await store.restorePurchases() }
                    }
                    .font(.subheadline)
                    .padding(.top, 4)
                }

                Spacer()
            }
        }
        .navigationTitle("Premium")
        .navigationBarTitleDisplayMode(.inline)
        .background(
            LinearGradient(colors: [Color(red: 0.06, green: 0.07, blue: 0.14), Color(red: 0.08, green: 0.09, blue: 0.18)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        )
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task { await store.loadProducts() }
    }

    private func featureRow(icon: String, title: String, description: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.blue)
                .frame(width: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline).fontWeight(.semibold)
                Text(description).font(.caption).foregroundStyle(.white.opacity(0.5))
            }
        }
    }
}

#Preview {
    NavigationStack {
        PremiumStoreView()
    }
}
