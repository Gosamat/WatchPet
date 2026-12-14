import Foundation

// MARK: - Attributes helpers
extension Attributes {
    func value(_ key: String) -> Int {
        switch key {
        case "athleticism": return athleticism
        case "combat":      return combat
        case "cleanliness": return cleanliness
        case "cuteness":    return cuteness
        case "wisdom":      return wisdom
        default:            return 0
        }
    }

    mutating func add(_ key: String, _ delta: Int) {
        switch key {
        case "athleticism": athleticism += delta
        case "combat":      combat += delta
        case "cleanliness": cleanliness += delta
        case "cuteness":    cuteness += delta
        case "wisdom":      wisdom += delta
        default: break
        }
        clamp()
    }
}

// MARK: - BattleParticipant
struct BattleParticipant {
    let speciesID: String
    let name: String
    let affinity: Affinity
    var hp: Int
    var maxHP: Int
    let moves: [Move]
    let attributes: Attributes
    let isPlayer: Bool

    // Fight state
    var combo = 0
    var guarding = false
    var usesLeft: [String: Int] = [:]

    // Perk-driven modifiers
    var extraChips = 0
    var extraMult = 0.0
    var comboStep = 0.15
    var critChance = 0.10
    var lifesteal = 0.0
    var thorns = 0
    var accuracyBonus = 0
    var secondWind = false

    /// Battle HP is stored at 2x so fights last a few turns; the pet's own HP is hp / hpScale.
    static let hpScale = 2

    /// HP translated back to the pet's persisted scale (never rounds a living fighter to 0).
    var petHP: Int { hp <= 0 ? 0 : max(1, (hp + Self.hpScale - 1) / Self.hpScale) }

    func canUse(_ move: Move) -> Bool {
        move.kind == .attack || (usesLeft[move.id] ?? move.maxUses) > 0
    }

    func usesRemaining(_ move: Move) -> Int {
        usesLeft[move.id] ?? move.maxUses
    }
}

// MARK: - AttackEvent
// Everything the UI needs to animate one action as a chips x mult tally.
struct AttackEvent {
    let attackerIsPlayer: Bool
    let move: Move
    var hit = true
    var chips = 0
    var mult = 1.0
    var damage = 0
    var crit = false
    var advantage = 0        // 1 super effective, -1 resisted
    var guarded = false
    var healed = 0
    var lifestolen = 0
    var reflected = 0
    var combo = 0
    var savedByWind = false
    var ko = false
}

enum BattleTurn { case player, opponent }
enum BattleResult { case playerWon, opponentWon }

// MARK: - BattleState
// Pure value type: no side effects. The view model drives it and plays the animation.
struct BattleState {
    var player:   BattleParticipant
    var opponent: BattleParticipant
    var turn:     BattleTurn = .player
    var result:   BattleResult?

    var isOver: Bool { result != nil }

    // MARK: Perform a move
    mutating func perform(_ move: Move, byPlayer: Bool) -> AttackEvent {
        var atk = byPlayer ? player : opponent
        var def = byPlayer ? opponent : player
        var ev = AttackEvent(attackerIsPlayer: byPlayer, move: move)

        switch move.kind {
        case .heal:
            let before = atk.hp
            atk.hp = min(atk.maxHP, atk.hp + max(1, Int(Double(atk.maxHP) * 0.30)))
            ev.healed = atk.hp - before
            atk.usesLeft[move.id] = atk.usesRemaining(move) - 1

        case .shield:
            atk.guarding = true
            atk.usesLeft[move.id] = atk.usesRemaining(move) - 1

        case .attack:
            let chance = min(100, move.accuracy + atk.accuracyBonus)
            if Int.random(in: 1...100) <= chance {
                // Same stat scaling the game always had: power x (1 + stat/100)
                let stat = atk.attributes.value(move.attributeBoost)
                let chips = max(1, Int((Double(move.basePower) * (1.0 + Double(stat) / 100.0)).rounded())) + atk.extraChips
                var mult = 1.0 + atk.extraMult + Double(atk.combo) * atk.comboStep

                if move.affinity.beats == def.affinity {
                    mult += 0.5
                    ev.advantage = 1
                } else if def.affinity.beats == move.affinity {
                    mult -= 0.25
                    ev.advantage = -1
                }
                if Double.random(in: 0..<1) < atk.critChance {
                    mult += 1.0
                    ev.crit = true
                }
                mult = max(0.4, mult)

                var dmg = Double(chips) * mult
                if def.guarding {
                    dmg *= 0.4
                    def.guarding = false
                    ev.guarded = true
                }
                let dealt = max(1, Int(dmg.rounded()))
                def.hp = max(0, def.hp - dealt)
                if def.hp == 0 && def.secondWind {
                    def.hp = 1
                    def.secondWind = false
                    ev.savedByWind = true
                }

                ev.chips = chips
                ev.mult = mult
                ev.damage = dealt
                ev.combo = atk.combo

                atk.combo = min(5, atk.combo + 1)
                def.combo = 0

                if atk.lifesteal > 0 {
                    let steal = Int(Double(dealt) * atk.lifesteal)
                    let before = atk.hp
                    atk.hp = min(atk.maxHP, atk.hp + steal)
                    ev.lifestolen = atk.hp - before
                }
                if def.thorns > 0 && def.hp > 0 {
                    atk.hp = max(1, atk.hp - def.thorns)
                    ev.reflected = def.thorns
                }
            } else {
                ev.hit = false
                atk.combo = 0
            }
        }

        ev.ko = def.hp == 0
        if byPlayer { player = atk; opponent = def } else { opponent = atk; player = def }

        if ev.ko {
            result = byPlayer ? .playerWon : .opponentWon
        } else {
            turn = byPlayer ? .opponent : .player
        }
        return ev
    }

    // MARK: AI
    func aiMove() -> Move {
        let ai = opponent
        let usable = ai.moves.filter { ai.canUse($0) }
        if usable.isEmpty { return Move.tackle }

        if ai.hp * 100 / max(1, ai.maxHP) < 35,
           let heal = usable.first(where: { $0.kind == .heal }),
           Int.random(in: 0..<100) < 70 {
            return heal
        }
        if !ai.guarding, player.combo >= 3,
           let shield = usable.first(where: { $0.kind == .shield }),
           Int.random(in: 0..<100) < 60 {
            return shield
        }

        let attacks = usable.filter { $0.kind == .attack }
        if attacks.isEmpty { return usable[0] }

        func score(_ m: Move) -> Double {
            var s = Double(m.basePower) * (1.0 + Double(ai.attributes.value(m.attributeBoost)) / 100.0)
            if m.affinity.beats == player.affinity { s *= 1.5 }
            else if player.affinity.beats == m.affinity { s *= 0.75 }
            return s * Double(m.accuracy) / 100.0
        }
        let ranked = attacks.sorted { score($0) > score($1) }
        // Mostly the best move, sometimes a surprise
        if ranked.count > 1 && Int.random(in: 0..<100) < 25 { return ranked[1] }
        return ranked[0]
    }
}

// MARK: - Participant factories
extension BattleParticipant {

    /// Your pet. HP is the real persisted HP, so a run is paid for in health.
    static func player(pet: VirtualPet, species: Species) -> BattleParticipant {
        BattleParticipant(
            speciesID:  species.id,
            name:       species.name,
            affinity:   species.affinityValue,
            hp:         pet.effectiveHP * hpScale,
            maxHP:      pet.maxHP * hpScale,
            moves:      species.moves,
            attributes: pet.attributes,
            isPlayer:   true
        )
    }

    /// A wild monster scaled to the player's stage and the wave number.
    static func wild(species: Species, playerStage: Int, wave: Int) -> BattleParticipant {
        let st = min(max(playerStage, 0), 2)
        let hpMult   = [1.5, 2.0, 2.4][st] * (1.0 + 0.12 * Double(wave))
        let statMult = [0.45, 0.7, 0.8][st]
        let baseHP = species.hp ?? 40
        let hp = max(20, Int(Double(baseHP) * hpMult))
        let main = Int(Double(species.power ?? 20) * statMult)
        var attrs = Attributes(athleticism: main / 3, combat: main / 3, cleanliness: 0,
                               cuteness: main / 3, wisdom: main / 3)
        attrs.add(species.affinityValue.rawValue, main - main / 3)
        var foe = BattleParticipant(
            speciesID:  species.id,
            name:       species.name,
            affinity:   species.affinityValue,
            hp:         hp,
            maxHP:      hp,
            moves:      species.moves,
            attributes: attrs,
            isPlayer:   false
        )
        foe.extraMult = -0.2   // wild monsters hit a little softer than a cared-for pet
        return foe
    }
}
