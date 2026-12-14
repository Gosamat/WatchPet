import SwiftUI

// MARK: - BattleView
// Diagonal arena (enemy top-right, your pet bottom-left), chips x mult tally, move buttons below.
// Perk picks, the chest and the defeat screen swap in over the arena between waves.
struct BattleView: View {

    @ObservedObject var vm: BattleViewModel
    @EnvironmentObject var petVM: PetViewModel
    @EnvironmentObject var fx: FXCenter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isLuminanceReduced) private var dimmed

    var body: some View {
        Responsive { m in
            ZStack {
                switch vm.phase {
                case .perkPick: PerkPickView(vm: vm)
                case .chest:    ChestView(vm: vm) { dismiss() }
                case .lost:     LostView(vm: vm) { dismiss() }
                default:        arena(m)
                }
            }
            .modifier(ShakeEffect(amount: reduceMotion || dimmed ? 0 : m.s(5), animatableData: fx.shake))
        }
        .background(ArenaBackground().ignoresSafeArea())
        .overlay { FXLayer(fx: fx) }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { vm.start() }
        .onDisappear { vm.abandon() }
    }

    // MARK: Arena
    @ViewBuilder
    private func arena(_ m: Metrics) -> some View {
        if let b = vm.battle, let enemy = vm.enemySpecies, let me = petVM.currentSpecies {
            let eSide = min(m.w * 0.30, m.h * 0.24)
            let pSide = min(m.w * 0.32, m.h * 0.26)
            let movesTop = m.h - m.s(76)
            ZStack {
                // Enemy
                SpriteBox(species: enemy, pose: vm.enemyPose, side: eSide)
                    .brightness(vm.enemyFlash ? 1 : 0)
                    .juice(trigger: vm.enemyHurt, scale: 0.88, tilt: 8)
                    .lunge(trigger: vm.enemyLunge, dx: -m.s(16), dy: m.s(8))
                    .opacity(vm.enemyDefeated ? 0 : 1)
                    .scaleEffect(vm.enemyDefeated ? 0.2 : 1)
                    .animation(.easeIn(duration: 0.45), value: vm.enemyDefeated)
                    .position(x: BattleLayout.enemyAnchor.x * m.w, y: BattleLayout.enemyAnchor.y * m.h)

                // Player
                SpriteBox(species: me, pose: vm.playerPose, side: pSide)
                    .brightness(vm.playerFlash ? 1 : 0)
                    .juice(trigger: vm.playerHurt, scale: 0.88, tilt: 8)
                    .lunge(trigger: vm.playerLunge, dx: m.s(16), dy: -m.s(8))
                    .position(x: BattleLayout.playerAnchor.x * m.w, y: BattleLayout.playerAnchor.y * m.h)

                enemyHeader(b, enemy, m)
                playerHeader(b, me, m, y: min(0.50 * m.h, movesTop - m.s(14)))
                bannerView(m)

                if vm.phase == .intro {
                    VStack(spacing: m.s(2)) {
                        Text("WAVE \(vm.wave + 1)")
                            .font(m.font(20))
                            .foregroundStyle(Theme.gold)
                        Text(enemy.isBoss ? "BOSS: \(enemy.name)" : enemy.name)
                            .font(m.font(12))
                            .foregroundStyle(enemy.isBoss ? Theme.red : Theme.text)
                    }
                    .padding(.horizontal, m.s(12))
                    .padding(.vertical, m.s(6))
                    .pixelPanel(fill: Theme.bg.opacity(0.95), radius: 8)
                    .popIn()
                    .position(x: m.w / 2, y: m.h * 0.32)
                }

                VStack {
                    Spacer()
                    movesGrid(b, m)
                }
            }
        } else {
            ProgressView().tint(Theme.gold)
        }
    }

    // MARK: Headers
    private func enemyHeader(_ b: BattleState, _ enemy: Species, _ m: Metrics) -> some View {
        let w = m.w * 0.5
        return VStack(alignment: .leading, spacing: m.s(1)) {
            HStack(spacing: m.s(3)) {
                Image(systemName: enemy.affinityValue.icon)
                    .font(.system(size: max(10, m.s(10))))
                    .foregroundStyle(enemy.affinityValue.color)
                Text(enemy.name)
                    .font(m.font(10))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            FillBar(fraction: Double(b.opponent.hp) / Double(max(1, b.opponent.maxHP)),
                    color: Theme.red, height: m.s(6))
        }
        .frame(width: w)
        .foil(active: enemy.isBoss || (enemy.tier ?? 0) >= 3)
        .position(x: w / 2 + m.s(5), y: m.s(14))
        .overlay(alignment: .topTrailing) {
            Text("W\(vm.wave + 1)/\(vm.totalWaves)")
                .font(m.font(10))
                .foregroundStyle(Theme.gold)
                .padding(.horizontal, m.s(5))
                .padding(.vertical, m.s(1))
                .pixelPanel(fill: Theme.bg.opacity(0.9), radius: 5)
                .padding(.trailing, m.s(4))
                .padding(.top, m.s(2))
        }
    }

    private func playerHeader(_ b: BattleState, _ me: Species, _ m: Metrics, y: CGFloat) -> some View {
        let w = m.w * 0.5
        return VStack(alignment: .trailing, spacing: m.s(1)) {
            HStack(spacing: m.s(3)) {
                if b.player.combo > 0 {
                    Text("x\(b.player.combo)")
                        .font(m.font(10))
                        .foregroundStyle(Theme.gold)
                        .juice(trigger: b.player.combo, scale: 1.5, tilt: 0)
                }
                Text(me.name)
                    .font(m.font(10))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Image(systemName: me.affinityValue.icon)
                    .font(.system(size: max(10, m.s(10))))
                    .foregroundStyle(me.affinityValue.color)
            }
            FillBar(fraction: Double(b.player.hp) / Double(max(1, b.player.maxHP)),
                    color: Theme.green, height: m.s(6))
            Text("\(b.player.hp)/\(b.player.maxHP)")
                .font(m.font(10, .regular))
                .foregroundStyle(Theme.dim)
                .contentTransition(.numericText())
                .animation(.snappy, value: b.player.hp)
        }
        .frame(width: w)
        .position(x: m.w - w / 2 - m.s(5), y: y)
    }

    // MARK: Banner (chips x mult = damage)
    @ViewBuilder
    private func bannerView(_ m: Metrics) -> some View {
        if let bn = vm.banner {
            VStack(spacing: m.s(2)) {
                Text(bn.moveName.uppercased())
                    .font(m.font(10))
                    .foregroundStyle(bn.byPlayer ? Theme.text : Theme.orange)
                if let note = bn.note {
                    Text(note)
                        .font(m.font(14))
                        .foregroundStyle(note == "MISS" ? Theme.dim : Theme.cyan)
                } else {
                    HStack(spacing: m.s(3)) {
                        if let c = bn.chips {
                            tallyBox("\(c)", Theme.blue, m).transition(.scale)
                        }
                        if bn.mult != nil {
                            Text("x").font(m.font(12)).foregroundStyle(Theme.dim)
                        }
                        if let mu = bn.mult {
                            tallyBox(String(format: "%.1f", mu), Theme.red, m).transition(.scale)
                        }
                        if let t = bn.total {
                            Text("=").font(m.font(12)).foregroundStyle(Theme.dim)
                            Text("\(t)")
                                .font(m.font(bn.crit ? 22 : 18))
                                .foregroundStyle(bn.crit ? Theme.gold : Theme.text)
                                .juice(trigger: t, scale: 1.6, tilt: 5)
                                .transition(.scale)
                        }
                    }
                }
            }
            .padding(.horizontal, m.s(8))
            .padding(.vertical, m.s(4))
            .pixelPanel(fill: Theme.bg.opacity(0.92), radius: 8)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: bn)
            .position(x: m.w * 0.5, y: m.h * 0.34)
        }
    }

    private func tallyBox(_ text: String, _ color: Color, _ m: Metrics) -> some View {
        Text(text)
            .font(m.font(14))
            .foregroundStyle(.white)
            .padding(.horizontal, m.s(5))
            .padding(.vertical, m.s(1))
            .background(RoundedRectangle(cornerRadius: 4).fill(color))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.ink, lineWidth: 1.5))
    }

    // MARK: Moves
    private func movesGrid(_ b: BattleState, _ m: Metrics) -> some View {
        let moves = b.player.moves
        let rows: [[Move]] = stride(from: 0, to: moves.count, by: 2).map {
            Array(moves[$0..<min($0 + 2, moves.count)])
        }
        let active = vm.phase == .playerTurn
        return VStack(spacing: m.s(5)) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: m.s(5)) {
                    ForEach(row) { mv in
                        moveButton(mv, b, active, m)
                    }
                    if row.count == 1 {
                        Spacer().frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(.horizontal, m.s(5))
        .padding(.bottom, m.s(3))
    }

    private func moveButton(_ mv: Move, _ b: BattleState, _ active: Bool, _ m: Metrics) -> some View {
        let usable = b.player.canUse(mv)
        var adv = 0
        if mv.kind == .attack {
            if mv.affinity.beats == b.opponent.affinity { adv = 1 }
            else if b.opponent.affinity.beats == mv.affinity { adv = -1 }
        }
        let detail: String
        switch mv.kind {
        case .attack: detail = "PWR \(mv.basePower)"
        case .heal:   detail = "HEAL x\(b.player.usesRemaining(mv))"
        case .shield: detail = "GUARD x\(b.player.usesRemaining(mv))"
        }
        return Button { vm.choose(mv) } label: {
            VStack(spacing: 0) {
                HStack(spacing: m.s(3)) {
                    Image(systemName: mv.affinity.icon)
                        .font(.system(size: max(10, m.s(10))))
                        .foregroundStyle(mv.affinity.color)
                    Text(mv.name)
                        .font(m.font(10))
                        .foregroundStyle(Theme.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                HStack(spacing: m.s(2)) {
                    Text(detail)
                        .font(m.font(10, .regular))
                        .foregroundStyle(Theme.dim)
                    if adv != 0 {
                        Image(systemName: adv > 0 ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                            .font(.system(size: max(8, m.s(8))))
                            .foregroundStyle(adv > 0 ? Theme.green : Theme.red)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: m.s(33))
        }
        .buttonStyle(PixelButtonStyle(fill: mv.affinity.color.opacity(0.3), radius: 7))
        .disabled(!active || !usable)
        .opacity(active && usable ? 1 : 0.4)
    }
}

// MARK: - ArenaBackground
private struct ArenaBackground: View {
    @Environment(\.isLuminanceReduced) private var dimmed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    var body: some View {
        ZStack {
            Theme.bg
            TimelineView(.animation(minimumInterval: 0.1, paused: reduceMotion || dimmed || phase != .active)) { tl in
                Canvas { ctx, size in
                    let t = tl.date.timeIntervalSinceReferenceDate
                    for y in stride(from: 0, to: size.height, by: 5) {
                        let x = round(sin(t * 1.5 + Double(y) / 25) * 4) * 3
                        ctx.fill(Path(CGRect(x: size.width / 2 + x, y: y, width: size.width, height: 4)),
                                 with: .color(Theme.purple.opacity(0.12)))
                        ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)),
                                 with: .color(Theme.purple.opacity(0.09)))
                    }
                }
            }
        }
    }
}

// MARK: - PerkPickView
// Three tilted cards, pick one. Vampire Survivors level-up with Balatro joker presentation.
struct PerkPickView: View {

    @ObservedObject var vm: BattleViewModel
    @Environment(\.metrics) private var m
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selection = 0.0

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(spacing: m.s(6)) {
                    Text("CHOOSE A PERK")
                        .font(m.font(12))
                        .foregroundStyle(Theme.gold)
                    ForEach(Array(vm.offered.enumerated()), id: \.element.id) { i, perk in
                        Button { vm.pick(perk) } label: { card(perk) }
                            .buttonStyle(PixelButtonStyle(fill: perk.color.opacity(0.28)))
                            .foil(active: i == Int(selection))
                            .rotationEffect(.degrees(reduceMotion ? 0 : (Double(i) - selection) * 1.5))
                            .sway(phase: Double(i) * 2.1)
                            .popIn(delay: Double(i) * 0.12)
                            .id(i)
                    }
                }
                .padding(.horizontal, m.s(8))
                .padding(.vertical, m.s(4))
            }
            .focusable()
            .digitalCrownRotation($selection, from: 0, through: Double(max(1, vm.offered.count - 1)),
                                  by: 1, sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
            .onChange(of: selection) { _, value in
                withAnimation(reduceMotion ? nil : .snappy) {
                    scroll.scrollTo(Int(value), anchor: .center)
                }
            }
        }
    }

    private func card(_ perk: Perk) -> some View {
        HStack(spacing: m.s(8)) {
            Image(systemName: perk.icon)
                .font(.system(size: max(12, m.s(18))))
                .foregroundStyle(perk.color)
                .frame(width: m.s(26))
            VStack(alignment: .leading, spacing: 0) {
                Text(perk.name)
                    .font(m.font(12))
                    .foregroundStyle(Theme.text)
                Text(perk.desc)
                    .font(m.font(10, .regular))
                    .foregroundStyle(Theme.dim)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, m.s(8))
        .frame(maxWidth: .infinity, minHeight: m.s(44))
    }
}

// MARK: - ChestView
struct ChestView: View {

    @ObservedObject var vm: BattleViewModel
    @EnvironmentObject var fx: FXCenter
    @Environment(\.metrics) private var m
    let onDone: () -> Void

    @State private var shakes = 0
    @State private var opening = false
    @State private var step = 0

    var body: some View {
        FitScroll {
            VStack(spacing: m.s(8)) {
                Text("RUN CLEARED!")
                    .font(m.font(14))
                    .foregroundStyle(Theme.gold)
                if let r = vm.reward {
                    rewardView(r)
                } else {
                    chest
                }
            }
            .padding(.horizontal, m.s(8))
            .padding(.vertical, m.s(4))
        }
    }

    private var chest: some View {
        Button { open() } label: {
            VStack(spacing: m.s(6)) {
                Image(systemName: "shippingbox.fill")
                    .font(.system(size: max(30, m.s(58))))
                    .foregroundStyle(Theme.gold)
                    .shadow(color: Theme.gold.opacity(0.6), radius: 8)
                    .juice(trigger: shakes, scale: 1.12, tilt: 10)
                Text(opening ? "..." : "TAP TO OPEN")
                    .font(m.font(12))
                    .foregroundStyle(Theme.text)
                    .modifier(Blink(active: !opening))
            }
        }
        .buttonStyle(.plain)
    }

    private func rewardView(_ r: ChestReward) -> some View {
        VStack(spacing: m.s(6)) {
            if step >= 1 {
                HStack(spacing: m.s(6)) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Theme.gold)
                        .frame(width: m.s(14), height: m.s(14))
                        .overlay(RoundedRectangle(cornerRadius: 3).stroke(Theme.ink, lineWidth: 2))
                    Text("+\(r.coins)")
                        .font(m.font(22))
                        .foregroundStyle(Theme.gold)
                }
                .popIn()
            }
            if step >= 2 {
                HStack(spacing: m.s(6)) {
                    Text(r.itemEmoji)
                        .font(.system(size: max(14, m.s(22))))
                    Text(r.itemName)
                        .font(m.font(13))
                        .foregroundStyle(Theme.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .popIn()
            }
            if step >= 3 {
                Text("RUN TOTAL +\(vm.finalCoins)")
                    .font(m.font(10, .regular))
                    .foregroundStyle(Theme.dim)
                    .popIn()
                Button { onDone() } label: {
                    Text("DONE")
                        .font(m.font(13))
                        .foregroundStyle(Theme.text)
                        .frame(maxWidth: .infinity, minHeight: m.s(36))
                }
                .buttonStyle(PixelButtonStyle(fill: Theme.green.opacity(0.4)))
                .popIn(delay: 0.1)
            }
        }
    }

    private func open() {
        guard !opening else { return }
        opening = true
        Task { @MainActor in
            for i in 0..<8 {
                shakes += 1
                Haptics.tap()
                try? await Task.sleep(for: .milliseconds(max(60, 300 - i * 35)))
            }
            fx.flash(.white, peak: 1.0, duration: 0.5)
            fx.burst(.coins, at: CGPoint(x: 0.5, y: 0.5), count: 26, spread: 1.4, life: 1.0)
            fx.burst(.confetti, at: CGPoint(x: 0.5, y: 0.45), count: 20, spread: 1.2, life: 1.1)
            Haptics.fanfare()
            vm.openChest()
            for s in 1...3 {
                try? await Task.sleep(for: .milliseconds(450))
                step = s
                Haptics.tap()
            }
        }
    }
}

// MARK: - LostView
struct LostView: View {

    @ObservedObject var vm: BattleViewModel
    @EnvironmentObject var petVM: PetViewModel
    @Environment(\.metrics) private var m
    let onDone: () -> Void

    var body: some View {
        FitScroll {
            VStack(spacing: m.s(7)) {
                Text("DEFEATED")
                    .font(m.font(16))
                    .foregroundStyle(Theme.red)
                    .popIn()
                if let s = petVM.currentSpecies {
                    SpriteBox(species: s, pose: .sleep, side: m.h * 0.28)
                }
                Text("Kept +\(vm.finalCoins) coins")
                    .font(m.font(11, .regular))
                    .foregroundStyle(Theme.dim)
                Text("Wave \(vm.wave + 1) of \(vm.totalWaves)")
                    .font(m.font(10, .regular))
                    .foregroundStyle(Theme.dim)
                Button { onDone() } label: {
                    Text("DONE")
                        .font(m.font(13))
                        .foregroundStyle(Theme.text)
                        .frame(maxWidth: .infinity, minHeight: m.s(36))
                }
                .buttonStyle(PixelButtonStyle())
            }
            .padding(.horizontal, m.s(8))
            .padding(.vertical, m.s(4))
        }
    }
}
