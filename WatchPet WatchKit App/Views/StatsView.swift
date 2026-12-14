import SwiftUI

// MARK: - StatsView
// Four pages: stats, lifetime, compendium, themes. Pixel Console style.
struct StatsView: View {

    @EnvironmentObject var petVM: PetViewModel
    @ObservedObject private var cosmetics = CosmeticsManager.shared
    @ObservedObject private var store = StoreManager.shared

    var body: some View {
        TabView {
            statsPage
            lifetimePage
            compendiumPage
            themesPage
        }
        .tabViewStyle(.page)
        .background(Theme.bg.ignoresSafeArea())
    }

    // MARK: - Page 1: Wellness + Attributes
    private var statsPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                wellnessHeader

                if let s = petVM.currentSpecies {
                    Text(s.description)
                        .font(.label(9)).foregroundStyle(Theme.dim)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }

                SectionLabel(text: "ATTRIBUTES")

                AttributeBar(name: "ATHLETIC", value: petVM.pet.attributes.athleticism, color: Theme.green)
                AttributeBar(name: "COMBAT",   value: petVM.pet.attributes.combat,      color: Theme.red)
                AttributeBar(name: "CLEAN",    value: petVM.pet.attributes.cleanliness, color: Theme.cyan)
                AttributeBar(name: "CUTE",     value: petVM.pet.attributes.cuteness,    color: Theme.pink)
                AttributeBar(name: "WISDOM",   value: petVM.pet.attributes.wisdom,      color: Theme.purple)
            }
            .padding(10)
        }
    }

    // MARK: - Page 2: Lifetime
    private var lifetimePage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 5) {
                SectionLabel(text: "LIFETIME")

                DataRow(label: "STEPS",   value: "\(petVM.pet.totalSteps)",    icon: .shoe,  tint: Theme.green)
                DataRow(label: "BATTLES", value: "\(petVM.pet.battlesFought)", icon: .bolt,  tint: Theme.orange)
                DataRow(label: "WINS",    value: "\(petVM.pet.battleWins)",    icon: .star,  tint: Theme.gold)
                DataRow(label: "AGE",     value: ageString,                    icon: .paw,   tint: Theme.cyan)

                if let bpm = petVM.heartRate {
                    DataRow(label: "HEART", value: String(format: "%.0f BPM", bpm), icon: .heart, tint: Theme.red)
                }

                SectionLabel(text: "MOVES").padding(.top, 4)
                if let moves = petVM.currentSpecies?.moves {
                    ForEach(moves) { move in MoveRow(move: move) }
                }
            }
            .padding(10)
        }
    }

    // MARK: - Page 3: Compendium
    private var compendiumPage: some View {
        let allSpecies = petVM.evolutionTree.species.sorted {
            $0.stage == $1.stage ? $0.id < $1.id : $0.stage < $1.stage
        }
        let seen = Set(petVM.pet.seenSpeciesIDs)

        return ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                SectionLabel(text: "COMPENDIUM")
                Text("\(seen.count)/\(allSpecies.count) DISCOVERED")
                    .font(.label(9)).foregroundStyle(Theme.dim)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                          spacing: 6) {
                    ForEach(allSpecies) { sp in
                        CompendiumCell(species: sp, isDiscovered: seen.contains(sp.id))
                    }
                }
            }
            .padding(10)
        }
    }

    // MARK: - Page 4: Themes
    private var themesPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 5) {
                SectionLabel(text: "THEMES")
                Text("Tap to apply. Buy more in the shop.")
                    .font(.label(8)).foregroundStyle(Theme.dim)

                ForEach(CosmeticTheme.all, id: \.id) { theme in
                    themeRow(theme)
                }
            }
            .padding(10)
        }
    }

    private func themeRow(_ theme: CosmeticTheme) -> some View {
        let owned = store.isThemeOwned(theme.id)
        let active = cosmetics.activeTheme.id == theme.id
        return Button {
            guard owned else { return }
            cosmetics.applyTheme(theme.id)
            HapticManager.shared.playClick()
        } label: {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(LinearGradient(colors: [theme.bgTop, theme.bgBottom], startPoint: .top, endPoint: .bottom))
                    .overlay(RoundedRectangle(cornerRadius: 3).stroke(theme.accent, lineWidth: 2))
                    .frame(width: 18, height: 18)
                VStack(alignment: .leading, spacing: 1) {
                    Text(theme.name.uppercased()).font(.number(10))
                        .foregroundStyle(owned ? Theme.text : Theme.dim)
                    if active {
                        Text("ACTIVE").font(.number(8)).foregroundStyle(theme.accent)
                    }
                }
                Spacer()
                if !owned {
                    if let price = store.product(for: theme.id)?.displayPrice {
                        Text(price).font(.label(9)).foregroundStyle(Theme.dim)
                    } else {
                        PixelIconView(icon: .lock, size: 11, color: Theme.dim)
                    }
                } else if active {
                    PixelIconView(icon: .check, size: 12, color: theme.accent)
                }
            }
            .padding(.horizontal, 8).padding(.vertical, 5)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PixelButtonStyle(fill: active ? theme.accent.opacity(0.25) : Theme.panel))
        .disabled(!owned)
    }

    // MARK: - Wellness header
    private var wellnessHeader: some View {
        let wellness = petVM.pet.wellness
        let stages = ["BABY", "CHILD", "ADULT", "WILD"]
        return HStack(spacing: 10) {
            Text("\(wellness)").font(.number(22)).foregroundStyle(Theme.cyan)
                .frame(width: 46)

            VStack(alignment: .leading, spacing: 3) {
                Text(petVM.currentSpecies?.name ?? "???")
                    .font(.heading(12)).foregroundStyle(Theme.text).lineLimit(1)
                FillBar(fraction: Double(wellness) / 100, color: Theme.cyan, height: 6)
                HStack(spacing: 4) {
                    Text("WELLNESS").font(.label(8)).foregroundStyle(Theme.dim)
                    Text(stages[min(max(petVM.pet.stage, 0), 3)])
                        .font(.number(8)).foregroundStyle(Theme.ink)
                        .padding(.horizontal, 4)
                        .background(RoundedRectangle(cornerRadius: 2).fill(Theme.purple))
                }
            }
        }
        .padding(8)
        .pixelPanel(fill: Theme.panel, radius: 8)
    }

    private var ageString: String {
        let hours = Int(petVM.pet.age / 3600)
        return hours < 24 ? "\(hours)h" : "\(hours / 24)d"
    }
}

// MARK: - MoveRow
private struct MoveRow: View {
    let move: Move
    var body: some View {
        HStack {
            Text(move.name).font(.label(9)).foregroundStyle(Theme.text)
            Spacer()
            Text("PWR \(move.basePower)").font(.number(8)).foregroundStyle(Theme.orange)
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .pixelPanel(fill: Theme.panel, radius: 4)
    }
}

// MARK: - CompendiumCell
private struct CompendiumCell: View {
    let species: Species
    let isDiscovered: Bool
    @State private var showDetail = false

    var body: some View {
        Button { showDetail = true } label: {
            ZStack {
                if isDiscovered {
                    PixelSpriteView(spritePrefix: species.spritePrefix,
                                    frameCount: species.frameCount,
                                    pixelSize: 2)
                } else {
                    Text("?").font(.number(16)).foregroundStyle(Theme.dim)
                }
            }
            .frame(width: 44, height: 44)
        }
        .buttonStyle(PixelButtonStyle(fill: isDiscovered ? Theme.panelHi : Theme.panel))
        .sheet(isPresented: $showDetail) {
            CompendiumDetailView(species: species, isDiscovered: isDiscovered)
        }
    }
}

// MARK: - CompendiumDetailView
private struct CompendiumDetailView: View {
    let species: Species
    let isDiscovered: Bool

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 8) {
                    if isDiscovered {
                        PixelSpriteView(spritePrefix: species.spritePrefix,
                                        frameCount: species.frameCount,
                                        pixelSize: 4)
                            .padding(.top, 8)
                    } else {
                        Text("?").font(.number(40)).foregroundStyle(Theme.dim).padding(.top, 8)
                    }

                    Text(isDiscovered ? species.name : "???")
                        .font(.heading(13)).foregroundStyle(Theme.text)

                    let stages = ["BABY", "CHILD", "ADULT", "WILD"]
                    Text(stages[min(max(species.stage, 0), 3)])
                        .font(.number(8)).foregroundStyle(Theme.ink)
                        .padding(.horizontal, 5).padding(.vertical, 1)
                        .background(RoundedRectangle(cornerRadius: 2).fill(Theme.purple))

                    if isDiscovered {
                        Text(species.description)
                            .font(.label(9)).foregroundStyle(Theme.dim)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 6)

                        SectionLabel(text: "MOVES").padding(.horizontal, 6)
                        ForEach(species.moves) { move in
                            MoveRow(move: move).padding(.horizontal, 6)
                        }
                    }
                }
                .padding(.bottom, 8)
            }
        }
    }
}

// MARK: - AttributeBar
private struct AttributeBar: View {
    let name: String
    let value: Int
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Text(name).font(.label(8)).foregroundStyle(Theme.text)
                .frame(width: 54, alignment: .leading)
            PixelBar(value: value, color: color, segments: 10, height: 6)
            Text(String(format: "%02d", value)).font(.number(9)).foregroundStyle(color)
                .frame(width: 20, alignment: .trailing)
        }
    }
}

// MARK: - DataRow
private struct DataRow: View {
    let label: String
    let value: String
    let icon: PixelIcon
    let tint: Color

    var body: some View {
        HStack(spacing: 6) {
            PixelIconView(icon: icon, size: 11, color: tint).frame(width: 14)
            Text(label).font(.label(9)).foregroundStyle(Theme.dim)
            Spacer()
            Text(value).font(.number(10)).foregroundStyle(Theme.text)
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .pixelPanel(fill: Theme.panel, radius: 4)
    }
}

#Preview {
    StatsView().environmentObject(PetViewModel())
}
