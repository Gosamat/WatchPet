import SwiftUI
import StoreKit

// MARK: - PaywallView
// Shown when the pet is ready to evolve for the first time but the full game hasn't been purchased.
// The price always comes from StoreKit; while the product is loading the button says so instead of guessing.
struct PaywallView: View {

    @EnvironmentObject var petVM: PetViewModel
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store = StoreManager.shared

    @State private var isPurchasing = false
    @State private var purchaseSuccess = false

    private var unlockProduct: Product? {
        store.product(for: StoreManager.ProductID.fullGameUnlock)
    }

    private let features: [(PixelIcon, Color, String)] = [
        (.sparkle, Theme.gold,   "Unlock evolution beyond baby"),
        (.star,    Theme.purple, "Raise child and adult forms"),
        (.check,   Theme.green,  "One-time. No subscription."),
    ]

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 8) {
                    header
                    featureList
                    purchaseButton
                    HStack(spacing: 10) {
                        Button { Task { await store.restorePurchases() } } label: {
                            Text("RESTORE").font(.label(9)).foregroundStyle(Theme.dim)
                        }
                        Button { dismiss() } label: {
                            Text("LATER").font(.label(9)).foregroundStyle(Theme.dim)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 8).padding(.vertical, 6)
            }
        }
        .onChange(of: store.isFullGameUnlocked) { _, unlocked in
            if unlocked {
                purchaseSuccess = true
                petVM.onFullGamePurchased()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { dismiss() }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 4) {
            PixelIconView(icon: .sparkle, size: 30, color: Theme.gold)
                .modifier(Blink(active: true))
            Text("EVOLUTION READY").font(.number(10)).foregroundStyle(Theme.cyan)
            Text("\(petVM.currentSpecies?.name ?? "Your pet") is ready to evolve!")
                .font(.heading(12)).foregroundStyle(Theme.text)
                .multilineTextAlignment(.center)
        }
    }

    private var featureList: some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(features.indices, id: \.self) { i in
                HStack(spacing: 6) {
                    PixelIconView(icon: features[i].0, size: 11, color: features[i].1)
                    Text(features[i].2).font(.label(9)).foregroundStyle(Theme.text)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .pixelPanel(fill: Theme.panel, radius: 8)
    }

    @ViewBuilder
    private var purchaseButton: some View {
        if purchaseSuccess {
            HStack(spacing: 5) {
                PixelIconView(icon: .check, size: 14, color: Theme.green)
                Text("UNLOCKED").font(.heading(13)).foregroundStyle(Theme.green)
            }
        } else if unlockProduct == nil && !store.isLoadingProducts && !store.isFullGameUnlocked {
            Text("PRICE UNAVAILABLE").font(.label(10)).foregroundStyle(Theme.text)
            Button { Task { await store.loadProducts() } } label: {
                Text("RETRY").font(.number(11)).foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(PixelButtonStyle(fill: Theme.gold))
        } else {
            Button {
                guard !isPurchasing else { return }
                if store.isFullGameUnlocked {
                    petVM.onFullGamePurchased()
                    dismiss()
                } else if let product = unlockProduct {
                    isPurchasing = true
                    Task {
                        await store.purchase(product)
                        isPurchasing = false
                    }
                }
            } label: {
                Group {
                    if isPurchasing {
                        ProgressView().tint(Theme.ink)
                    } else {
                        VStack(spacing: 1) {
                            Text("UNLOCK FULL GAME").font(.number(11))
                            Text(unlockProduct.map { "\($0.displayPrice) · ONE-TIME" } ?? "LOADING PRICE...")
                                .font(.label(9)).opacity(0.8)
                        }
                    }
                }
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(PixelButtonStyle(fill: Theme.gold))
            .disabled(isPurchasing || (unlockProduct == nil && !store.isFullGameUnlocked))
        }

        if let error = store.lastPurchaseError {
            Text(error).font(.label(8)).foregroundStyle(Theme.red).multilineTextAlignment(.center)
        }
    }
}

#Preview {
    PaywallView().environmentObject(PetViewModel())
}
