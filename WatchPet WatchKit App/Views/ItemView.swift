import SwiftUI

// MARK: - ItemView
/// Inventory screen in the Pixel Console style. Tabs for Food, Medicine, Boosters and Gear.
/// Consumables are used on the pet; equipment is equipped or removed.
struct ItemView: View {

    @EnvironmentObject var petVM: PetViewModel
    @ObservedObject  private var itemManager = ItemManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTab: ItemTab = .food
    @State private var confirmUseItem: Item?
    @State private var bannerText: String?

    enum ItemTab: String, CaseIterable {
        case food = "Food"
        case medicine = "Med"
        case boost = "Boost"
        case equipment = "Gear"
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Theme.bg.ignoresSafeArea()

                VStack(spacing: 6) {
                    PixelTabs(options: ItemTab.allCases, title: \.rawValue, selection: $selectedTab)
                        .padding(.horizontal, 6)
                    itemList
                }

                if let text = bannerText {
                    PixelBanner(text: text)
                        .padding(.top, 4)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .navigationTitle("Items")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog(
                "Use \(confirmUseItem.flatMap { ItemCatalog.template(for: $0.templateID)?.name } ?? "item")?",
                isPresented: Binding(get: { confirmUseItem != nil }, set: { if !$0 { confirmUseItem = nil } }),
                titleVisibility: .visible
            ) {
                if let item = confirmUseItem {
                    Button("Use") { useItem(item) }
                    Button("Cancel", role: .cancel) { confirmUseItem = nil }
                }
            }
            .animation(.easeInOut(duration: 0.25), value: bannerText)
        }
    }

    // MARK: - List
    @ViewBuilder
    private var itemList: some View {
        let items = currentTabItems
        if items.isEmpty {
            VStack(spacing: 6) {
                Spacer()
                PixelIconView(icon: .bag, size: 28, color: Theme.dim)
                Text("NO ITEMS").font(.heading(13)).foregroundStyle(Theme.text)
                Text("Visit the shop for more.").font(.label(10)).foregroundStyle(Theme.dim)
                    .multilineTextAlignment(.center)
                Spacer()
            }
            .frame(maxWidth: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 5) {
                    ForEach(items) { item in
                        if let template = ItemCatalog.template(for: item.templateID) {
                            itemRow(item, template)
                        }
                    }
                }
                .padding(.horizontal, 6).padding(.bottom, 8)
            }
        }
    }

    private var currentTabItems: [Item] {
        switch selectedTab {
        case .food:      return itemManager.foodItems
        case .medicine:  return itemManager.medicineItems
        case .boost:     return itemManager.statBoostItems
        case .equipment: return itemManager.equipmentItems
        }
    }

    private func itemRow(_ item: Item, _ template: ItemTemplate) -> some View {
        HStack(spacing: 7) {
            PixelIconView(icon: template.pixelIcon, size: 20, color: template.rarity.tint)
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text(template.name).font(.heading(11)).foregroundStyle(Theme.text).lineLimit(1)
                    if item.isEquipped {
                        Text("ON").font(.number(8)).foregroundStyle(Theme.ink)
                            .padding(.horizontal, 3)
                            .background(RoundedRectangle(cornerRadius: 2).fill(Theme.green))
                    }
                }
                Text(template.description).font(.label(9)).foregroundStyle(Theme.dim).lineLimit(1)
            }
            Spacer(minLength: 2)

            actionButton(item, template)
        }
        .padding(6)
        .pixelPanel(fill: Theme.panel, radius: 6)
        .foil(active: [.rare, .epic, .legendary].contains(template.rarity))
    }

    @ViewBuilder
    private func actionButton(_ item: Item, _ template: ItemTemplate) -> some View {
        if template.isConsumable {
            Button { confirmUseItem = item } label: {
                Text("USE").font(.number(10)).foregroundStyle(Theme.ink)
                    .padding(.horizontal, 6).frame(minHeight: 22)
            }
            .buttonStyle(PixelButtonStyle(fill: Theme.cyan))
        } else {
            Button {
                if item.isEquipped { itemManager.unequipItem(item) } else { itemManager.equipItem(item) }
            } label: {
                Text(item.isEquipped ? "TAKE OFF" : "WEAR").font(.number(9)).foregroundStyle(Theme.ink)
                    .padding(.horizontal, 5).frame(minHeight: 22)
            }
            .buttonStyle(PixelButtonStyle(fill: item.isEquipped ? Theme.orange : Theme.purple))
        }
    }

    // MARK: - Actions
    private func useItem(_ item: Item) {
        confirmUseItem = nil
        guard itemManager.useItem(item, on: &petVM.pet) else { return }
        let name = ItemCatalog.template(for: item.templateID)?.name ?? "Item"
        bannerText = "\(name) used"
        petVM.save()
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { bannerText = nil }
    }
}

#Preview {
    ItemView()
        .environmentObject(PetViewModel())
}
