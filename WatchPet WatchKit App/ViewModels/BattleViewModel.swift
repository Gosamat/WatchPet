import SwiftUI
import Combine

// MARK: - Layout anchors
// Unit coordinates (0...1) of the battle screen. The view places sprites here and the
// view model aims floating numbers and particles at the same spots.
enum BattleLayout {
    static let enemyAnchor  = CGPoint(x: 0.68, y: 0.23)
    static let playerAnchor = CGPoint(x: 0.30, y: 0.43)
}

// MARK: - Banner (the chips x mult tally)
struct Banner: Equatable {
    var moveName: String
    var chips: Int?
    var mult: Double?
    var total: Int?
    var crit = false
    var advantage = 0
    var byPlayer = true
    var note: String?
}

struct ChestReward: Equatable {
    let coins: Int
    let itemName: String
    let itemEmoji: String
}

// MARK: - BattleViewModel
// Drives one three-wave run: waves, perk picks, chest. All timing lives here so the view is dumb.
@MainActor
final class BattleViewModel: ObservableObject {

    enum Phase { case intro, playerTurn, resolving, perkPick, chest, lost }

    let totalWaves = 3

    @Published var phase: Phase = .intro
    @Published var battle: BattleState?
    @Published var wave = 0
    @Published var perks: [Perk] = []
    @Published var offered: [Perk] = []
    @Published var coinsEarned = 0
    @Published var finalCoins = 0
    @Published var enemySpecies: Species?
    @Published var banner: Banner?
    @Published var reward: ChestReward?
    @Published private(set) var kills: [String] = []

    // Presentation triggers
    @Published var playerPose: SpritePose = .idle
    @Published var enemyPose: SpritePose = .idle
    @Published var playerLunge = 0
    @Published var enemyLunge = 0
    @Published var playerHurt = 0
    @Published var enemyHurt = 0
    @Published var playerFlash = false
    @Published var enemyFlash = false
    @Published var enemyDefeated = false

    private weak var petVM: PetViewModel?
    private let fx: FXCenter
    private var sheet: BattleParticipant?    // the player's state carried across waves
    private var started = false
    private var finished = false

    private let items = ItemManager.shared

    init(petVM: PetViewModel, fx: FXCenter) {
        self.petVM = petVM
        self.fx = fx
    }

    // MARK: - Run lifecycle
    func start() {
        guard !started, let petVM, let species = petVM.currentSpecies else { return }
        started = true
        sheet = BattleParticipant.player(pet: petVM.pet, species: species)
        Task { await beginWave(0) }
    }

    /// Backing out mid-run keeps the HP you have left and half the coins, no loss penalty.
    func abandon() {
        guard started, !finished else { return }
        finished = true
        let coins = coinsEarned / 2
        finalCoins = coins
        if coins > 0 { items.addCoins(coins) }
        if let hp = battle?.player.petHP { petVM?.applyRunHP(hp) }
    }

    private func pause(_ seconds: Double) async {
        try? await Task.sleep(for: .seconds(seconds))
    }

    private func pickEnemy(wave: Int) -> Species? {
        guard let petVM else { return nil }
        let tier = min(4, wave + 1 + (petVM.pet.stage == 2 ? 1 : 0))
        let wilds = petVM.evolutionTree.wilds
        let pool = wilds.filter { ($0.tier ?? 1) == tier }
        return pool.randomElement() ?? wilds.randomElement()
    }

    private func beginWave(_ index: Int) async {
        guard let petVM, var player = sheet, let enemy = pickEnemy(wave: index) else { return }
        wave = index
        enemySpecies = enemy
        enemyDefeated = false
        enemyPose = .idle
        playerPose = .idle
        banner = nil

        let foe = BattleParticipant.wild(species: enemy, playerStage: petVM.pet.stage, wave: index)
        petVM.discoverSpecies(enemy.id)
        if index > 0 {
            player.hp = min(player.maxHP, player.hp + max(1, Int(Double(player.maxHP) * 0.2)))
        }
        sheet = player
        battle = BattleState(player: player, opponent: foe)
        phase = .intro
        Haptics.rise()
        await pause(1.1)
        phase = .playerTurn
    }

    // MARK: - Player input
    func choose(_ move: Move) {
        guard phase == .playerTurn, let b = battle, b.turn == .player, b.player.canUse(move) else { return }
        phase = .resolving
        Task { await playerTurn(move) }
    }

    private func playerTurn(_ move: Move) async {
        guard var b = battle else { return }
        let ev = b.perform(move, byPlayer: true)
        await present(ev, after: b)
        guard !finished else { return }
        if b.isOver {
            await endWave(won: true)
            return
        }
        await pause(0.3)
        guard !finished else { return }
        let reply = b.aiMove()
        let ev2 = b.perform(reply, byPlayer: false)
        await present(ev2, after: b)
        guard !finished else { return }
        if b.isOver {
            await endWave(won: false)
            return
        }
        phase = .playerTurn
    }

    // MARK: - Presentation
    private func setPose(_ byPlayer: Bool, _ pose: SpritePose) {
        if byPlayer { playerPose = pose } else { enemyPose = pose }
    }

    private func present(_ ev: AttackEvent, after state: BattleState) async {
        let byPlayer = ev.attackerIsPlayer
        let target = byPlayer ? BattleLayout.enemyAnchor : BattleLayout.playerAnchor
        let source = byPlayer ? BattleLayout.playerAnchor : BattleLayout.enemyAnchor

        switch ev.move.kind {
        case .heal:
            var b = Banner(moveName: ev.move.name)
            b.byPlayer = byPlayer
            b.note = "HEAL"
            banner = b
            battle = state
            fx.float("+\(ev.healed)", at: source, color: Theme.green, size: 19)
            fx.burst(.hearts, at: source, count: 10)
            Haptics.good()
            await pause(0.75)

        case .shield:
            var b = Banner(moveName: ev.move.name)
            b.byPlayer = byPlayer
            b.note = "GUARD"
            banner = b
            battle = state
            fx.float("GUARD", at: source, color: Theme.cyan, size: 14)
            fx.burst(.sparkles, at: source, colors: [Theme.cyan, .white], count: 10)
            Haptics.tap()
            await pause(0.65)

        case .attack:
            setPose(byPlayer, .attack)
            if byPlayer { playerLunge += 1 } else { enemyLunge += 1 }
            var b = Banner(moveName: ev.move.name)
            b.byPlayer = byPlayer
            b.advantage = ev.advantage
            banner = b
            await pause(0.2)

            if !ev.hit {
                banner?.note = "MISS"
                fx.float("MISS", at: target, color: Theme.dim, size: 14)
                Haptics.tap()
                battle = state
                await pause(0.5)
                break
            }

            // Balatro tally: chips, then mult, then the total slams in
            banner?.chips = ev.chips
            ScoreCue.tick(1)
            await pause(0.26)
            guard !finished else { return }
            banner?.mult = ev.mult
            ScoreCue.tick(2)
            await pause(0.26)
            guard !finished else { return }
            banner?.crit = ev.crit
            banner?.total = ev.damage
            await pause(0.1)  // hit-stop: everything holds for a beat before the impact lands
            guard !finished else { return }

            battle = state
            if byPlayer { enemyFlash = true; enemyHurt += 1 } else { playerFlash = true; playerHurt += 1 }
            let big = ev.crit || ev.damage >= 40
            fx.shakeScreen()
            fx.burst(.impact, at: target, count: big ? 22 : 12, spread: big ? 1.4 : 1.0)
            fx.float("\(ev.damage)", at: target, color: ev.crit ? Theme.gold : .white, size: big ? 25 : 18)
            if ev.crit {
                fx.flash(Theme.gold, peak: 0.45)
                fx.float("CRIT!", at: CGPoint(x: target.x, y: max(0.08, target.y - 0.15)), color: Theme.gold, size: 15)
                ScoreCue.tick(3)
            } else if byPlayer {
                ScoreCue.tick(min(3, 2 + state.player.combo))
            } else {
                Haptics.thump()
            }
            if ev.advantage > 0 {
                fx.float("SUPER", at: CGPoint(x: target.x, y: target.y + 0.13), color: Theme.green, size: 12)
            }
            if ev.lifestolen > 0 {
                fx.float("+\(ev.lifestolen)", at: source, color: Theme.green, size: 14)
            }
            if ev.reflected > 0 {
                fx.float("-\(ev.reflected)", at: source, color: Theme.orange, size: 14)
            }
            if ev.savedByWind {
                fx.float("SURVIVED", at: target, color: Theme.cyan, size: 13)
            }
            await pause(0.14)
            enemyFlash = false
            playerFlash = false
            await pause(0.4)
        }

        banner = nil
        playerPose = .idle
        enemyPose = .idle
    }

    // MARK: - Wave end
    private func endWave(won: Bool) async {
        guard !finished else { return }
        if won {
            enemyDefeated = true
            fx.burst(.coins, at: BattleLayout.enemyAnchor, count: 18)
            Haptics.good()

            let tier = enemySpecies?.tier ?? 1
            let gain = 5 + tier * 4 + ((enemySpecies?.isBoss ?? false) ? 15 : 0)
            petVM?.recordBattleResult(won: true, remainingHP: battle?.player.petHP ?? 1)
            coinsEarned += gain
            fx.float("+\(gain)", at: CGPoint(x: 0.5, y: 0.36), color: Theme.gold, size: 21)
            if let s = enemySpecies { kills.append(s.id) }

            if var carried = battle?.player {
                carried.combo = 0
                carried.guarding = false
                carried.usesLeft = [:]
                sheet = carried
            }
            await pause(0.9)
            guard !finished else { return }
            if wave + 1 >= totalWaves {
                phase = .chest
            } else {
                offered = Perk.offer(excluding: perks)
                phase = .perkPick
            }
        } else {
            Haptics.bad()
            fx.flash(Theme.red, peak: 0.5)
            playerPose = .sleep
            await pause(1.0)
            guard !finished else { return }
            finishLoss()
            phase = .lost
        }
    }

    // MARK: - Perks
    func pick(_ perk: Perk) {
        guard phase == .perkPick, var s = sheet else { return }
        phase = .resolving
        perk.apply(to: &s)
        sheet = s
        perks.append(perk)
        Haptics.good()
        Task { await beginWave(wave + 1) }
    }

    // MARK: - Chest
    @discardableResult
    func openChest() -> ChestReward {
        if let r = reward { return r }
        let template = items.rollItemDrop(source: .battleWin)
            ?? ItemCatalog.all.filter { $0.rarity == .common }.randomElement()
            ?? ItemCatalog.all.first
        let bonus = 25 + Int.random(in: 0...15)
        coinsEarned += bonus
        let r = ChestReward(coins: bonus, itemName: template?.name ?? "Treat", itemEmoji: template?.emoji ?? "🎁")
        reward = r
        if let t = template { items.addItem(t.id) }
        finishWin()
        return r
    }

    private func finishWin() {
        guard !finished else { return }
        finished = true
        finalCoins = coinsEarned
        items.addCoins(coinsEarned)
    }

    private func finishLoss() {
        guard !finished else { return }
        finished = true
        let coins = coinsEarned / 2
        finalCoins = coins
        if coins > 0 { items.addCoins(coins) }
        petVM?.recordBattleResult(won: false, remainingHP: 0)
    }
}

// MARK: - PetViewModel hook
extension PetViewModel {
    /// Persists HP left over after leaving a run early.
    func applyRunHP(_ hp: Int) {
        let clamped = max(1, hp)
        pet.currentHP = clamped >= pet.maxHP ? nil : clamped
        save()
    }
}
