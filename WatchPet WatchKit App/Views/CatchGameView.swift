import SwiftUI

// MARK: - CatchGame
// Tilt your wrist to run the pet under falling treats. Dodge the rocks.
@MainActor
final class CatchGame: ObservableObject {

    enum Kind { case food, coin, rock }

    struct Item: Identifiable {
        let id = UUID()
        var x: CGFloat          // 0...1
        var y: CGFloat          // 0...1.1
        let kind: Kind
        let speed: CGFloat      // screens per second
    }

    enum Phase { case ready, playing, over }

    @Published private(set) var items: [Item] = []
    @Published private(set) var phase: Phase = .ready
    @Published private(set) var petX: CGFloat = 0.5
    @Published private(set) var food = 0
    @Published private(set) var coins = 0
    @Published private(set) var lives = 3
    @Published private(set) var timeLeft: Double = 30

    /// Called with (kind, x, y) when something is caught, so the view can add effects.
    var onCatch: ((Kind, CGFloat, CGFloat) -> Void)?

    private var lastTick = Date()
    private var spawnClock: Double = 0
    private var crownOffset: CGFloat = 0

    func start() {
        items = []; food = 0; coins = 0; lives = 3; timeLeft = 30
        petX = 0.5; spawnClock = 0; crownOffset = 0
        lastTick = Date()
        phase = .playing
    }

    func nudge(_ delta: CGFloat) {
        crownOffset = max(-0.5, min(0.5, crownOffset + delta))
    }

    func tick(tilt: Double) {
        guard phase == .playing else { return }
        let now = Date()
        let dt = min(0.1, now.timeIntervalSince(lastTick))
        lastTick = now

        // Smoothly follow the wrist
        let target = max(0.08, min(0.92, 0.5 + CGFloat(tilt) * 0.5 + crownOffset))
        petX += (target - petX) * 0.28

        timeLeft -= dt
        spawnClock -= dt
        if spawnClock <= 0 {
            spawnClock = Double.random(in: 0.45...0.85) * max(0.55, timeLeft / 30 + 0.4)
            let roll = Int.random(in: 0..<10)
            let kind: Kind = roll < 5 ? .food : (roll < 8 ? .coin : .rock)
            items.append(Item(x: CGFloat.random(in: 0.1...0.9), y: -0.05, kind: kind,
                              speed: CGFloat.random(in: 0.38...0.6) * CGFloat(1 + (30 - timeLeft) / 60)))
        }

        var remaining: [Item] = []
        for var item in items {
            item.y += item.speed * CGFloat(dt)
            if item.y > 0.78, item.y < 0.98, abs(item.x - petX) < 0.14 {
                switch item.kind {
                case .food: food += 1
                case .coin: coins += 2
                case .rock: lives -= 1
                }
                onCatch?(item.kind, item.x, item.y)
                continue
            }
            if item.y < 1.1 { remaining.append(item) }
        }
        items = remaining

        if lives <= 0 || timeLeft <= 0 {
            phase = .over
        }
    }
}

// MARK: - CatchGameView
struct CatchGameView: View {

    @EnvironmentObject var petVM: PetViewModel
    @Environment(\.fx) private var fx
    @StateObject private var game = CatchGame()
    @ObservedObject private var motion = MotionManager.shared

    @State private var crown: Double = 0
    @State private var paid = false

    var body: some View {
        Responsive { m in
            ZStack {
                switch game.phase {
                case .ready:   readyView(m)
                case .playing: playView(m)
                case .over:    overView(m)
                }
                FXOverlay()
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Catch")
        .navigationBarTitleDisplayMode(.inline)
        .digitalCrownRotation($crown)
        .onChange(of: crown) { old, new in game.nudge(CGFloat(new - old) * 0.05) }
        .onAppear {
            motion.startTilt()
            game.onCatch = { kind, x, y in react(kind, x, y) }
        }
        .onDisappear { motion.stopTilt() }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 33_000_000)
                game.tick(tilt: motion.tilt)
            }
        }
        .onChange(of: game.phase) { _, p in if p == .over { payOut() } }
    }

    // MARK: Ready
    private func readyView(_ m: Metrics) -> some View {
        VStack(spacing: m.s(8)) {
            if let s = petVM.currentSpecies {
                SpriteBox(species: s, pose: .happy, side: m.h * 0.3)
            }
            Text("TILT TO CATCH").font(.heading(14)).foregroundStyle(Theme.gold)
            Text("Roll your wrist to run under treats.\nDodge the rocks. 30 seconds.")
                .font(.label(10)).foregroundStyle(Theme.dim)
                .multilineTextAlignment(.center)
            Button {
                paid = false
                game.start()
                HapticManager.shared.playDirectionUp()
            } label: {
                Text("START").font(.number(13)).foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: m.s(34))
            }
            .buttonStyle(PixelButtonStyle(fill: Theme.gold))
            .doubleTapAction()
            .padding(.horizontal, m.s(14))
        }
    }

    // MARK: Play
    private func playView(_ m: Metrics) -> some View {
        ZStack {
            ForEach(game.items) { item in
                itemView(item.kind)
                    .position(x: item.x * m.w, y: item.y * m.h)
            }

            if let s = petVM.currentSpecies {
                SpriteBox(species: s, pose: .happy, side: m.h * 0.2, animated: true)
                    .position(x: game.petX * m.w, y: m.h * 0.86)
            }

            VStack {
                HStack {
                    HStack(spacing: 2) {
                        ForEach(0..<3, id: \.self) { i in
                            PixelIconView(icon: .heart, size: 11, color: i < game.lives ? Theme.red : Theme.ink)
                        }
                    }
                    Spacer()
                    Text("\(Int(max(0, game.timeLeft)))")
                        .font(.number(14)).foregroundStyle(Theme.text)
                    Spacer()
                    HStack(spacing: 3) {
                        PixelIconView(icon: .apple, size: 11, color: Theme.orange)
                        Text("\(game.food)").font(.number(12)).foregroundStyle(Theme.text)
                    }
                }
                .padding(.horizontal, m.s(8))
                Spacer()
            }
        }
    }

    @ViewBuilder
    private func itemView(_ kind: CatchGame.Kind) -> some View {
        switch kind {
        case .food: PixelIconView(icon: .apple, size: 16, color: Theme.orange)
        case .coin: PixelIconView(icon: .coin, size: 16, color: Theme.gold)
        case .rock: PixelIconView(icon: .mountain, size: 16, color: Color(red: 0.55, green: 0.55, blue: 0.62))
        }
    }

    // MARK: Over
    private func overView(_ m: Metrics) -> some View {
        VStack(spacing: m.s(6)) {
            Text(game.lives > 0 ? "TIME!" : "OUCH!").font(.heading(16)).foregroundStyle(Theme.gold).popIn()
            VStack(alignment: .leading, spacing: m.s(3)) {
                line(.apple, Theme.orange, "\(game.food) treats eaten", m)
                line(.coin, Theme.gold, "+\(game.coins) coins", m)
                line(.heart, Theme.pink, "+\(min(20, game.food * 2)) happy", m)
            }
            .padding(m.s(8))
            .frame(maxWidth: .infinity, alignment: .leading)
            .pixelPanel(fill: Theme.panel, radius: 8)

            Button { game.start(); paid = false } label: {
                Text("AGAIN").font(.number(12)).foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: m.s(32))
            }
            .buttonStyle(PixelButtonStyle(fill: Theme.gold))
        }
        .padding(.horizontal, m.s(12))
    }

    private func line(_ icon: PixelIcon, _ color: Color, _ text: String, _ m: Metrics) -> some View {
        HStack(spacing: 6) {
            PixelIconView(icon: icon, size: 12, color: color)
            Text(text).font(.label(11)).foregroundStyle(Theme.text)
        }
    }

    // MARK: Effects and rewards
    private func react(_ kind: CatchGame.Kind, _ x: CGFloat, _ y: CGFloat) {
        let p = CGPoint(x: x, y: y)
        switch kind {
        case .food:
            fx?.burst(.crumbs, at: p, count: 10)
            fx?.float("+1", at: CGPoint(x: x, y: y - 0.08), color: Theme.orange, size: 13)
            HapticManager.shared.playClick()
        case .coin:
            fx?.burst(.coins, at: p, count: 10)
            fx?.float("+2", at: CGPoint(x: x, y: y - 0.08), color: Theme.gold, size: 13)
            HapticManager.shared.playClick()
        case .rock:
            fx?.burst(.impact, at: p, count: 12)
            fx?.shakeScreen()
            fx?.flash(Theme.red, peak: 0.3, duration: 0.3)
            HapticManager.shared.playNotification()
        }
    }

    private func payOut() {
        guard !paid else { return }
        paid = true
        ItemManager.shared.addCoins(game.coins)
        petVM.pet.happiness = min(100, petVM.pet.happiness + min(20, game.food * 2))
        petVM.pet.hunger = min(100, petVM.pet.hunger + min(15, game.food * 2))
        petVM.pet.attributes.add("athleticism", 1)
        petVM.save()
        fx?.burst(.confetti, at: CGPoint(x: 0.5, y: 0.4), count: 24, spread: 1.3, life: 1.0)
        HapticManager.shared.playSuccess()
    }
}
