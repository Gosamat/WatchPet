import SwiftUI

// MARK: - Perk
// Run-only upgrades, offered 1-of-3 between waves (Balatro joker / Vampire Survivors level-up).
struct Perk: Identifiable, Equatable {
    let id: String
    let name: String
    let desc: String
    let icon: String       // SF Symbol
    let hex: UInt32

    var color: Color { Color(hex: hex) }

    func apply(to p: inout BattleParticipant) {
        switch id {
        case "claws":  p.extraChips += 6
        case "fury":   p.extraMult += 0.35
        case "hide":
            p.maxHP += 40
            p.hp += 40
        case "leech":  p.lifesteal += 0.2
        case "lucky":  p.critChance += 0.15
        case "combo":  p.comboStep = 0.30
        case "thorns": p.thorns += 10
        case "wind":   p.secondWind = true
        case "focus":  p.accuracyBonus += 12
        case "snack":  p.hp = min(p.maxHP, p.hp + Int(Double(p.maxHP) * 0.4))
        default: break
        }
    }

    static let all: [Perk] = [
        Perk(id: "claws",  name: "Sharp Claws",  desc: "+6 chips on every attack", icon: "scissors",            hex: 0x4DA3FF),
        Perk(id: "fury",   name: "Fury",         desc: "+0.35 mult",                icon: "flame.fill",          hex: 0xFF4D5E),
        Perk(id: "hide",   name: "Thick Hide",   desc: "+40 max HP, heal 40",       icon: "shield.fill",         hex: 0x5EE08A),
        Perk(id: "leech",  name: "Leech",        desc: "Heal 20% of damage dealt",  icon: "drop.fill",           hex: 0xFF7AC8),
        Perk(id: "lucky",  name: "Lucky Star",   desc: "+15% crit chance",          icon: "star.fill",           hex: 0xFFC94A),
        Perk(id: "combo",  name: "Combo King",   desc: "Combo gives double mult",   icon: "bolt.fill",           hex: 0xA77BFF),
        Perk(id: "thorns", name: "Thorns",       desc: "Reflect 10 damage",          icon: "arrow.uturn.left",    hex: 0xFF9A3C),
        Perk(id: "wind",   name: "Second Wind",  desc: "Survive one lethal hit",    icon: "wind",                hex: 0x4DE3E3),
        Perk(id: "focus",  name: "Focus",        desc: "+12% accuracy",             icon: "scope",               hex: 0x4DA3FF),
        Perk(id: "snack",  name: "Snack Pack",   desc: "Heal 40% HP now",           icon: "fork.knife",          hex: 0x5EE08A),
    ]

    static func offer(excluding owned: [Perk], count: Int = 3) -> [Perk] {
        let pool = all.filter { p in !owned.contains(where: { $0.id == p.id }) }
        return Array(pool.shuffled().prefix(count))
    }
}
