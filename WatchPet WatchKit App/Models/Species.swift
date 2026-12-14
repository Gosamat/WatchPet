import Foundation

// MARK: - Species
// Describes a single creature form. Sprite names correspond to PNG assets
// inside the Sprites/ folder (e.g. "baby_blob_idle_0.png").
struct Species: Codable, Identifiable, Hashable {
    let id: String            // e.g. "child_fighter"
    let name: String          // display name, e.g. "Knucklox"
    let stage: Int            // 0 / 1 / 2
    let spritePrefix: String  // base name for sprite frames, e.g. "child_fighter"
    let frameCount: Int       // number of idle animation frames
    let description: String   // shown on the stats screen

    /// Move pool available to this species in battles.
    let moves: [Move]

    // Battle-ring data. All optional so older JSON keeps decoding.
    var affinity: String?     // athleticism / combat / cuteness / wisdom
    var color: String?        // hex tint for UI accents
    var hp: Int?              // wild monsters only
    var power: Int?           // wild monsters only: main attribute value
    var tier: Int?            // wild monsters only, 1...4
    var boss: Bool?           // wild monsters only

    static func == (lhs: Species, rhs: Species) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    var isWild: Bool { stage == Stage.wild.rawValue }
    var isBoss: Bool { boss ?? false }

    /// Explicit affinity if tagged, otherwise the one its moves lean on most.
    var affinityValue: Affinity {
        if let a = affinity, let v = Affinity(rawValue: a) { return v }
        var counts: [Affinity: Int] = [:]
        for m in moves where m.kind == .attack { counts[m.affinity, default: 0] += 1 }
        return counts.max(by: { $0.value < $1.value })?.key ?? .combat
    }
}

// MARK: - Stage
// 0 baby, 1 child/adult, 2 adult/elder, 3 wild (fight-only, never in the evolution tree).
enum Stage: Int {
    case baby = 0, child, adult, wild

    var title: String {
        switch self {
        case .baby:  return "BABY"
        case .child: return "CHILD"
        case .adult: return "ADULT"
        case .wild:  return "WILD"
        }
    }

    static func title(for stage: Int) -> String {
        (Stage(rawValue: min(max(stage, 0), 3)) ?? .baby).title
    }
}

// MARK: - Affinity
// Rock-paper-scissors ring: athleticism > combat > wisdom > cuteness > athleticism.
enum Affinity: String, CaseIterable, Codable {
    case athleticism, combat, cuteness, wisdom

    var title: String {
        switch self {
        case .athleticism: return "SPEED"
        case .combat:      return "POWER"
        case .cuteness:    return "CHARM"
        case .wisdom:      return "MIND"
        }
    }

    /// The affinity this one deals bonus damage to.
    var beats: Affinity {
        switch self {
        case .athleticism: return .combat
        case .combat:      return .wisdom
        case .wisdom:      return .cuteness
        case .cuteness:    return .athleticism
        }
    }
}

// MARK: - MoveKind
enum MoveKind { case attack, heal, shield }

// MARK: - Move
struct Move: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let basePower: Int      // raw damage before attribute scaling
    let accuracy: Int       // 0–100 hit chance
    let attributeBoost: String  // which attribute the attacker's stat scales from
    var effect: String?         // nil = attack, "heal", "guard"

    var affinity: Affinity { Affinity(rawValue: attributeBoost) ?? .combat }
    var kind: MoveKind {
        switch effect ?? "" {
        case "heal":  return .heal
        case "guard": return .shield
        default:      return .attack
        }
    }
    /// Support moves are limited per fight so they stay a decision.
    var maxUses: Int { kind == .attack ? 99 : 2 }
}

// MARK: - Convenience default moves
extension Move {
    static let tackle  = Move(id: "tackle",  name: "Tackle",   basePower: 20, accuracy: 95, attributeBoost: "combat")
    static let scratch = Move(id: "scratch", name: "Scratch",  basePower: 18, accuracy: 100, attributeBoost: "combat")
    static let sprint  = Move(id: "sprint",  name: "Sprint",   basePower: 22, accuracy: 90, attributeBoost: "athleticism")
    static let charm   = Move(id: "charm",   name: "Charm",    basePower: 15, accuracy: 100, attributeBoost: "cuteness")
    static let bite    = Move(id: "bite",    name: "Bite",     basePower: 30, accuracy: 85, attributeBoost: "combat")
    static let blazing = Move(id: "blazing", name: "Blazing Fist", basePower: 40, accuracy: 80, attributeBoost: "combat")
    static let swiftKick = Move(id: "swift_kick", name: "Swift Kick", basePower: 35, accuracy: 90, attributeBoost: "athleticism")
    static let cute_eyes = Move(id: "cute_eyes", name: "Cute Eyes", basePower: 28, accuracy: 95, attributeBoost: "cuteness")
    static let insight   = Move(id: "insight",   name: "Insight",   basePower: 32, accuracy: 88, attributeBoost: "wisdom")
}
