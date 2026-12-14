import SwiftUI
import StoreKit

// MARK: - ShopView
/// In-app store in the Pixel Console style: daily claims, coin purchases and real-money packs.
struct ShopView: View {

    @EnvironmentObject var petVM: PetViewModel
    @ObservedObject private var itemManager  = ItemManager.shared
    @ObservedObject private var storeManager = StoreManager.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.fx) private var fx

    @State private var selectedSection: ShopSection = .daily
    @State private var purchaseInProgress = false
    @State private var feedbackMessage: String?

    enum ShopSection: String, CaseIterable {
        case daily = "Daily"
        case coins = "Coins"
        case iap   = "Packs"
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Theme.bg.ignoresSafeArea()

                VStack(spacing: 6) {
                    PixelTabs(options: ShopSection.allCases, title: \.rawValue, selection: $selectedSection)
                        .padding(.horizontal, 6)

                    switch selectedSection {
                    case .daily: dailySection
                    case .coins: coinShopSection
                    case .iap:   iapSection
                    }
                }

                if let msg = feedbackMessage {
                    PixelBanner(text: msg)
                        .padding(.top, 4)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                FXOverlay()
            }
            .navigationTitle("Shop")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    CoinChip(amount: itemManager.coins)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: feedbackMessage)
        }
    }

    // MARK: - Daily
    private var dailySection: some View {
        ScrollView {
            VStack(spacing: 8) {
                dailyFoodCard
                dailyCheckInCard
            }
            .padding(.horizontal, 6).padding(.bottom, 10)
        }
    }

    private var dailyFoodCard: some View {
        let food = itemManager.foodInventory
        let remaining = food.remainingToday()
        let canClaim = remaining > 0
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                PixelIconView(icon: .apple, size: 14, color: Theme.orange)
                Text("DAILY FOOD").font(.heading(12)).foregroundStyle(Theme.text)
                Spacer()
                if food.hasUnlimitedFood {
                    Text("UNLIMITED").font(.number(8)).foregroundStyle(Theme.ink)
                        .padding(.horizontal, 4).padding(.vertical, 1)
                        .background(RoundedRectangle(cornerRadius: 2).fill(Theme.gold))
                }
            }

            if food.hasUnlimitedFood {
                Text("Unlimited food unlocked.").font(.label(10)).foregroundStyle(Theme.dim)
            } else {
                Text("\(remaining)/\(FoodInventory.dailyFreeFood) left today")
                    .font(.label(10)).foregroundStyle(Theme.dim)
                if remaining == 0 {
                    Text("Resets in \(food.timeUntilRefresh)").font(.label(9)).foregroundStyle(Theme.orange)
                }
            }

            Button { claimFreeFood() } label: {
                Text(canClaim || food.hasUnlimitedFood ? "CLAIM FOOD" : "COME BACK TOMORROW")
                    .font(.number(10)).foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: 28)
            }
            .buttonStyle(PixelButtonStyle(fill: canClaim || food.hasUnlimitedFood ? Theme.orange : Theme.panelHi))
            .disabled(!(canClaim || food.hasUnlimitedFood))
        }
        .padding(8)
        .pixelPanel(fill: Theme.panel, radius: 8)
    }

    private var dailyCheckInCard: some View {
        let canClaim = itemManager.canClaimDailyCheckIn
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                PixelIconView(icon: .star, size: 14, color: Theme.purple)
                Text("DAILY CHECK-IN").font(.heading(12)).foregroundStyle(Theme.text)
            }
            Text("One random item drop per day.")
                .font(.label(9)).foregroundStyle(Theme.dim)
                .fixedSize(horizontal: false, vertical: true)

            Button { claimDailyCheckIn() } label: {
                Text(canClaim ? "CLAIM ITEM" : "COME BACK TOMORROW")
                    .font(.number(10)).foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: 28)
            }
            .buttonStyle(PixelButtonStyle(fill: canClaim ? Theme.purple : Theme.panelHi))
            .disabled(!canClaim)
        }
        .padding(8)
        .pixelPanel(fill: Theme.panel, radius: 8)
    }

    // MARK: - Coin shop
    private var coinShopSection: some View {
        ScrollView {
            LazyVStack(spacing: 5) {
                ForEach(ItemCatalog.all.filter { $0.shopPriceCoins > 0 }) { template in
                    coinShopRow(template)
                }
            }
            .padding(.horizontal, 6).padding(.bottom, 10)
        }
    }

    private func coinShopRow(_ template: ItemTemplate) -> some View {
        let affordable = itemManager.coins >= template.shopPriceCoins
        return HStack(spacing: 7) {
            PixelIconView(icon: template.pixelIcon, size: 20, color: template.rarity.tint)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text(template.name).font(.heading(11)).foregroundStyle(Theme.text).lineLimit(1)
                Text(template.description).font(.label(9)).foregroundStyle(Theme.dim).lineLimit(1)
            }
            Spacer(minLength: 2)
            Button { buyCoinItem(template) } label: {
                HStack(spacing: 3) {
                    PixelIconView(icon: .coin, size: 10, color: Theme.ink)
                    Text("\(template.shopPriceCoins)").font(.number(10)).foregroundStyle(Theme.ink)
                }
                .padding(.horizontal, 6).frame(minHeight: 22)
            }
            .buttonStyle(PixelButtonStyle(fill: affordable ? Theme.gold : Theme.panelHi))
            .disabled(!affordable)
        }
        .padding(6)
        .pixelPanel(fill: Theme.panel, radius: 6)
    }

    // MARK: - IAP
    @ViewBuilder
    private var iapSection: some View {
        if storeManager.products.isEmpty {
            VStack(spacing: 8) {
                Spacer()
                if storeManager.isLoadingProducts {
                    ProgressView()
                } else {
                    Text("STORE UNAVAILABLE").font(.heading(12)).foregroundStyle(Theme.text)
                    Button { Task { await storeManager.loadProducts() } } label: {
                        Text("RETRY").font(.number(10)).foregroundStyle(Theme.ink)
                            .padding(.horizontal, 12).frame(minHeight: 26)
                    }
                    .buttonStyle(PixelButtonStyle(fill: Theme.gold))
                    restoreButton
                }
                Spacer()
            }
            .frame(maxWidth: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 5) {
                    ForEach(storeManager.products) { product in iapRow(product) }
                    restoreButton
                }
                .padding(.horizontal, 6).padding(.bottom, 10)
            }
        }
    }

    private var restoreButton: some View {
        Button {
            Task {
                await storeManager.restorePurchases()
                showFeedback(storeManager.lastPurchaseError ?? "PURCHASES RESTORED")
            }
        } label: {
            Text("RESTORE PURCHASES").font(.label(9)).foregroundStyle(Theme.dim)
                .frame(maxWidth: .infinity, minHeight: 30)
        }
        .buttonStyle(.plain)
    }

    private func iapRow(_ product: Product) -> some View {
        let isPurchased = storeManager.purchasedProductIDs.contains(product.id)
        let (icon, color) = iapStyle(for: product.id)
        return HStack(spacing: 7) {
            PixelIconView(icon: icon, size: 20, color: color).frame(width: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text(product.displayName).font(.heading(11)).foregroundStyle(Theme.text).lineLimit(1)
                Text(product.description).font(.label(9)).foregroundStyle(Theme.dim).lineLimit(2)
            }
            Spacer(minLength: 2)
            if isPurchased {
                PixelIconView(icon: .check, size: 16, color: Theme.green)
            } else {
                Button { Task { await buyIAPProduct(product) } } label: {
                    Text(product.displayPrice).font(.number(10)).foregroundStyle(Theme.ink)
                        .padding(.horizontal, 6).frame(minHeight: 22)
                }
                .buttonStyle(PixelButtonStyle(fill: Theme.gold))
                .disabled(purchaseInProgress)
            }
        }
        .padding(6)
        .pixelPanel(fill: Theme.panel, radius: 6)
    }

    private func iapStyle(for productID: String) -> (PixelIcon, Color) {
        switch productID {
        case StoreManager.ProductID.fullGameUnlock:   return (.paw, Theme.cyan)
        case StoreManager.ProductID.themeGameboy:     return (.pulse, Theme.green)
        case StoreManager.ProductID.themeVirtualBoy:  return (.pulse, Theme.red)
        case StoreManager.ProductID.themeOLED:        return (.pulse, Theme.text)
        case StoreManager.ProductID.themeSakura:      return (.sparkle, Theme.pink)
        case StoreManager.ProductID.themeHalloween:   return (.flame, Theme.orange)
        case StoreManager.ProductID.themeWinter:      return (.sparkle, Theme.blue)
        default:                                      return (.bag, Theme.dim)
        }
    }

    // MARK: - Actions
    private func claimFreeFood() {
        if itemManager.claimDailyFreeFood() { showFeedback("Kibble added to bag") }
    }

    private func claimDailyCheckIn() {
        guard let drop = itemManager.claimDailyCheckIn() else { return }
        fx?.burst(.confetti, at: CGPoint(x: 0.5, y: 0.45), count: 22, spread: 1.3, life: 1.0)
        HapticManager.shared.playSuccess()
        showFeedback("Got \(drop.name)")
    }

    private func buyCoinItem(_ template: ItemTemplate) {
        guard itemManager.coins >= template.shopPriceCoins else { return }
        itemManager.coins -= template.shopPriceCoins
        itemManager.addItem(template.id)
        fx?.burst(.coins, at: CGPoint(x: 0.5, y: 0.5), count: 16, spread: 1.2)
        fx?.float("-\(template.shopPriceCoins)", at: CGPoint(x: 0.8, y: 0.15), color: Theme.gold, size: 14)
        HapticManager.shared.playSuccess()
        showFeedback("Bought \(template.name)")
    }

    private func buyIAPProduct(_ product: Product) async {
        purchaseInProgress = true
        defer { purchaseInProgress = false }
        if await storeManager.purchase(product) {
            showFeedback("Purchase complete")
        } else if let err = storeManager.lastPurchaseError {
            showFeedback(err)
        }
    }

    private func showFeedback(_ message: String) {
        feedbackMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { feedbackMessage = nil }
    }
}

#Preview {
    ShopView()
        .environmentObject(PetViewModel())
}
