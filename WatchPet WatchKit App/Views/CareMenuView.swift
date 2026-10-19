import SwiftUI

// MARK: - CareMenuView
// Four actions, each showing the stat it fixes. The lowest stat is highlighted so the
// right choice is obvious at a glance. Every action pays off with particles and a "+N".
struct CareMenuView: View {

    @EnvironmentObject var petVM: PetViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.fx) private var fx

    @State private var lastAction: String? = nil
    @State private var neediest: Int?      = nil

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            VStack(spacing: 8) {
                HStack {
                    Text("CARE").font(.heading(15)).foregroundStyle(Theme.text)
                    Spacer()
                    if petVM.pet.isSick {
                        HStack(spacing: 3) {
                            PixelIconView(icon: .cross, size: 10, color: Theme.green)
                            Text("SICK").font(.number(10)).foregroundStyle(Theme.green)
                        }
                        .modifier(Blink(active: true))
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                    CareActionCard(icon: .apple, tint: Theme.orange, label: "FEED",
                                   value: petVM.pet.hunger, isNeediest: neediest == 0) {
                        care(.crumbs, \.hunger, Theme.orange, "Yum!") { petVM.feed() }
                    }
                    CareActionCard(icon: .star, tint: Theme.gold, label: "PLAY",
                                   value: petVM.pet.happiness, isNeediest: neediest == 1) {
                        care(.sparkles, \.happiness, Theme.gold, "Wheee!") { petVM.play() }
                    }
                    CareActionCard(icon: .drop, tint: Theme.cyan, label: "CLEAN",
                                   value: petVM.pet.cleanlinessScore, isNeediest: neediest == 2) {
                        care(.bubbles, \.cleanlinessScore, Theme.cyan, "Squeaky!") { petVM.clean() }
                    }
                    CareActionCard(icon: .moon, tint: Theme.purple, label: "SLEEP",
                                   value: petVM.pet.health, isNeediest: neediest == 3) {
                        care(.dust, \.health, Theme.purple, "Zzz...") { petVM.sleep() }
                    }
                }

                if petVM.pet.isSick {
                    Button {
                        petVM.giveMedicine()
                        fx?.burst(.sparkles, at: CGPoint(x: 0.5, y: 0.5), colors: [Theme.green, .white], count: 16)
                        flash("Cured!")
                    } label: {
                        HStack(spacing: 5) {
                            PixelIconView(icon: .cross, size: 12, color: Theme.green)
                            Text("GIVE MEDICINE").font(.number(11)).foregroundStyle(Theme.text)
                        }
                        .frame(maxWidth: .infinity, minHeight: 30)
                    }
                    .buttonStyle(PixelButtonStyle(fill: Theme.green.opacity(0.3)))
                }

                Text(lastAction ?? " ")
                    .font(.heading(13))
                    .foregroundStyle(Theme.gold)
                    .frame(height: 16)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            .padding(8)
            .watchFit()

            FXOverlay()
        }
        .onAppear { computeNeediest() }
    }

    // MARK: - Helpers
    /// Runs a care action and plays its payoff: particles, a floating "+N", a stat-coloured pop.
    private func care(_ burst: BurstKind, _ stat: KeyPath<VirtualPet, Int>, _ color: Color,
                      _ message: String, _ action: () -> Void) {
        let before = petVM.pet[keyPath: stat]
        action()
        let delta = petVM.pet[keyPath: stat] - before
        fx?.burst(burst, at: CGPoint(x: 0.5, y: 0.45), count: 18, spread: 1.2)
        if delta > 0 {
            fx?.float("+\(delta)", at: CGPoint(x: 0.5, y: 0.30), color: color, size: 22)
        }
        fx?.flash(color, peak: 0.18, duration: 0.3)
        flash(message)
    }

    private func flash(_ message: String) {
        withAnimation(.spring(response: 0.3)) { lastAction = message }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            dismiss()
        }
    }

    /// Highlight the card whose stat is lowest.
    private func computeNeediest() {
        let values = [petVM.pet.hunger, petVM.pet.happiness, petVM.pet.cleanlinessScore, petVM.pet.health]
        if let minVal = values.min(), minVal < 70, let idx = values.firstIndex(of: minVal) {
            neediest = idx
        }
    }
}

// MARK: - CareActionCard
private struct CareActionCard: View {
    let icon: PixelIcon
    let tint: Color
    let label: String
    let value: Int
    let isNeediest: Bool
    let action: () -> Void

    @State private var taps = 0

    var body: some View {
        Button(action: { taps += 1; action() }) {
            VStack(spacing: 4) {
                PixelIconView(icon: icon, size: 26, color: tint)
                Text(label).font(.number(12)).foregroundStyle(Theme.text)
                PixelBar(value: value, color: tint, segments: 5, height: 5)
                    .padding(.horizontal, 10)
            }
            .frame(maxWidth: .infinity, minHeight: 74)
        }
        .buttonStyle(PixelButtonStyle(fill: isNeediest ? tint.opacity(0.35) : Theme.panel))
        .overlay(alignment: .topTrailing) {
            if isNeediest {
                Text("!")
                    .font(.number(10))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 14, height: 14)
                    .background(Circle().fill(Theme.red))
                    .offset(x: 4, y: -4)
                    .modifier(Blink(active: true))
            }
        }
        .juice(trigger: taps, scale: 1.14, tilt: 4)
    }
}
