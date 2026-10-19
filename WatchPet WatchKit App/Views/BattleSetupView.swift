import SwiftUI

// MARK: - BattleSetupView
// Run hub: fight three waves of wild monsters, pick a perk between waves, open a chest.
// A run is paid for in HP (your pet's real, persisted HP), so resting before the next one matters.
struct BattleSetupView: View {

    @EnvironmentObject var petVM: PetViewModel
    @EnvironmentObject var fx: FXCenter

    @State private var battleVM: BattleViewModel?
    @State private var showBattle = false

    private var blocker: String? {
        if petVM.pet.isEgg || petVM.pet.isEvolutionEgg { return "Hatch first" }
        if petVM.pet.hasRunAway { return "Your pet ran away" }
        if petVM.pet.effectiveHP * 100 / max(1, petVM.pet.maxHP) < 25 { return "Too hurt: sleep first" }
        return nil
    }

    var body: some View {
        Responsive { m in
            FitScroll {
                VStack(spacing: m.s(7)) {
                    Text("BATTLE RUN")
                        .font(m.font(13))
                        .foregroundStyle(Theme.gold)

                    if let s = petVM.currentSpecies {
                        SpriteBox(species: s, pose: blocker == nil ? .attack : .sleep, side: m.h * 0.26)
                    }

                    hpRow(m)

                    Text("3 WAVES  /  PERKS  /  CHEST")
                        .font(m.font(10, .regular))
                        .foregroundStyle(Theme.dim)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)

                    startButton(m)

                    Text("HP regenerates over time and while sleeping")
                        .font(m.font(10, .regular))
                        .foregroundStyle(Theme.dim.opacity(0.7))
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, m.s(8))
                .padding(.vertical, m.s(4))
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Fight")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showBattle) {
            if let vm = battleVM {
                BattleView(vm: vm)
            }
        }
    }

    private func hpRow(_ m: Metrics) -> some View {
        let hp = petVM.pet.effectiveHP
        let maxHP = petVM.pet.maxHP
        return VStack(spacing: m.s(2)) {
            FillBar(fraction: Double(hp) / Double(max(1, maxHP)), color: Theme.green, height: m.s(8))
            Text("HP \(hp)/\(maxHP)")
                .font(m.font(10, .regular))
                .foregroundStyle(Theme.dim)
        }
        .padding(.horizontal, m.s(10))
    }

    private func startButton(_ m: Metrics) -> some View {
        let reason = blocker
        return Button { start() } label: {
            Text(reason ?? "START RUN")
                .font(m.font(13))
                .foregroundStyle(Theme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, minHeight: m.s(40))
        }
        .buttonStyle(PixelButtonStyle(fill: reason == nil ? Theme.red.opacity(0.7) : Theme.panel))
        .disabled(reason != nil)
        .opacity(reason == nil ? 1 : 0.6)
    }

    private func start() {
        guard blocker == nil else { return }
        battleVM = BattleViewModel(petVM: petVM, fx: fx)
        showBattle = true
    }
}
