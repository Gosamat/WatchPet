import Foundation

// MARK: - Attributes
struct Attributes: Codable, Equatable {
    var athleticism: Int = 0
    var combat:      Int = 0
    var cleanliness: Int = 0
    var cuteness:    Int = 0
    var wisdom:      Int = 0

    var dominant: String {
        let map: [(String, Int)] = [
            ("athleticism", athleticism),
            ("combat",      combat),
            ("cleanliness", cleanliness),
            ("cuteness",    cuteness),
            ("wisdom",      wisdom)
        ]
        return map.max(by: { $0.1 < $1.1 })?.0 ?? "cuteness"
    }

    mutating func clamp() {
        athleticism = min(100, max(0, athleticism))
        combat      = min(100, max(0, combat))
        cleanliness = min(100, max(0, cleanliness))
        cuteness    = min(100, max(0, cuteness))
        wisdom      = min(100, max(0, wisdom))
    }
}

// MARK: - DecayCarry
/// Fractions of a point (and of an hour) that decay has not paid out yet.
/// Without it, every short `applyDecay` call rounds down to zero and then moves `lastSaved` forward,
/// so a pet that is checked every few minutes would never get hungry.
struct DecayCarry: Codable, Equatable {
    var hunger = 0.0
    var happiness = 0.0
    var cleanliness = 0.0
    var health = 0.0
    var sickHours = 0.0
    var hp = 0.0
}

// MARK: - VirtualPet
struct VirtualPet: Codable {
    // Identity
    var id: UUID = UUID()
    var speciesID: String = "baby_flame"
    var stage: Int = 0

    // Core stats (0–100)
    var hunger:           Int = 80
    var happiness:        Int = 80
    var cleanlinessScore: Int = 80
    var health:           Int = 100

    // Battle HP — nil means full HP (for backward-compatible saves)
    var currentHP: Int? = nil

    // Attributes
    var attributes: Attributes = Attributes()

    // Lifetime tracking
    var totalSteps:     Int = 0
    var battleWins:     Int = 0
    var battlesFought:  Int = 0
    var stepsToday:     Int = 0
    var stepSampleDate: Date?

    // Time tracking
    var lastSaved:    Date = Date()
    var birthDate:    Date = Date()
    var stageStarted: Date = Date()

    // MARK: - Egg / Hatching state
    /// True while the pet hasn't hatched from its initial egg yet.
    var isEgg: Bool = false
    /// Counts shakes accumulated toward the hatch threshold.
    var shakeCount: Int = 0
    /// Number of shakes required to hatch the initial egg.
    var hatchThreshold: Int = 2
    /// True when an evolution has been triggered and the pet is in its between-stage egg form.
    var isEvolutionEgg: Bool = false
    /// Progress toward cracking the evolution egg via shake or tap.
    var evolutionEggShakeCount: Int = 0
    /// The speciesID to apply once the evolution egg cracks.
    var pendingEvolutionSpeciesID: String? = nil

    // MARK: - Compendium
    /// IDs of species the player has encountered (their own pet + battled opponents).
    var seenSpeciesIDs: [String] = []

    // MARK: - Sickness
    /// True when the pet is diseased. Stat gains halved; decay 1.5× faster.
    var isSick: Bool = false
    /// Increments every decay cycle when cleanliness is low. Triggers sickness at threshold.
    var sickCounter: Int = 0
    // Threshold is a constant — not persisted, defined here for clarity
    private var sickCounterThreshold: Int { 5 }

    // MARK: Battle HP helpers
    var maxHP: Int { 50 + [20, 35, 60][min(max(stage, 0), 2)] + attributes.combat / 2 }
    /// Current battle HP, defaulting to full when nil.
    var effectiveHP: Int { min(currentHP ?? maxHP, maxHP) }

    // MARK: - Run-away state (anti-cheat + neglect)
    /// True when the pet detected a suspicious time jump (> 7 days) or was fatally neglected.
    var hasRunAway: Bool = false

    /// Optional so saves written before this field existed still decode.
    var decayCarry: DecayCarry? = nil

    /// A fresh pet that still has to be hatched by shaking the watch.
    static func newEgg(speciesID: String, seenSpeciesIDs: [String] = [], now: Date = Date()) -> VirtualPet {
        var pet = VirtualPet()
        pet.speciesID = speciesID
        pet.isEgg = true
        pet.seenSpeciesIDs = seenSpeciesIDs
        pet.lastSaved = now
        pet.birthDate = now
        pet.stageStarted = now
        return pet
    }

    // MARK: - Stat decay
    mutating func applyDecay(since date: Date) {
        let rawDelta = date.timeIntervalSince(lastSaved)
        let hours = max(0, rawDelta) / 3600

        // ── Anti-cheat / extreme-neglect guard ──────────────────────────────
        // If the clock jumped forward more than 7 days (168 h), the pet ran away.
        // This prevents clock-skipping exploits and handles true extreme neglect.
        if hours > 168 {
            hasRunAway = true
            health = 0
            lastSaved = date
            return
        }

        // Base decay multiplier when sick
        let sickMult: Double = isSick ? 1.5 : 1.0

        var carry = decayCarry ?? DecayCarry()
        Self.drain(&hunger,           rate: 5.0 * sickMult, hours: hours, carry: &carry.hunger)
        Self.drain(&happiness,        rate: 3.0 * sickMult, hours: hours, carry: &carry.happiness)
        Self.drain(&cleanlinessScore, rate: 2.0,            hours: hours, carry: &carry.cleanliness)

        // Health decays faster when both hungry AND unhealthy
        let healthDecayRate: Double
        if hunger < 20 && health < 50 {
            healthDecayRate = 6.0 * sickMult   // 3× base (2.0) when critically hungry + low health
        } else if hunger < 20 {
            healthDecayRate = 2.0 * sickMult
        } else {
            healthDecayRate = isSick ? 1.0 : 0.0
        }
        Self.drain(&health, rate: healthDecayRate, hours: hours, carry: &carry.health)

        // Dirty pet sickness progression: one step per whole hour spent dirty, not per call
        carry.sickHours += hours
        let wholeHours = Int(carry.sickHours)
        carry.sickHours -= Double(wholeHours)
        if wholeHours > 0 {
            if cleanlinessScore < 20 {
                sickCounter += wholeHours
                if sickCounter >= sickCounterThreshold && !isSick {
                    isSick = true
                    sickCounter = 0
                }
            } else {
                // Slowly recover counter when clean
                sickCounter = max(0, sickCounter - wholeHours)
            }
        }

        // Passive HP regen: 2 HP per hour while not at full
        if let hp = currentHP {
            carry.hp += 2.0 * hours
            let regenAmount = Int(carry.hp)
            carry.hp -= Double(regenAmount)
            let newHP = min(maxHP, hp + regenAmount)
            currentHP = newHP >= maxHP ? nil : newHP
        } else {
            carry.hp = 0
        }

        decayCarry = carry
        lastSaved = date
    }

    /// Subtracts `rate * hours` from a 0...100 stat, banking the fractional part in `carry`.
    private static func drain(_ stat: inout Int, rate: Double, hours: Double, carry: inout Double) {
        let total = rate * hours + carry
        let whole = (total + 1e-6).rounded(.down)   // epsilon absorbs floating-point drift
        carry = total - whole
        stat = max(0, stat - Int(whole))
    }

    // MARK: - Care actions
    mutating func feed() {
        let gainMult: Int = isSick ? 1 : 2   // halved when sick
        hunger           = min(100, hunger + 25 * gainMult / 2)
        cleanlinessScore = max(0, cleanlinessScore - 10)
        attributes.cuteness = min(100, attributes.cuteness + (isSick ? 1 : 2))
    }

    mutating func play() {
        let gainMult: Double = isSick ? 0.5 : 1.0
        happiness          = min(100, happiness + Int(20.0 * gainMult))
        hunger             = max(0, hunger - 10)
        attributes.cuteness    = min(100, attributes.cuteness + Int(3.0 * gainMult))
        attributes.athleticism = min(100, attributes.athleticism + Int(1.0 * gainMult))
    }

    mutating func clean() {
        // 50% chance to cure sickness when cleaned while sick
        if isSick, Double.random(in: 0..<1) < 0.5 {
            isSick = false
            sickCounter = 0
        }
        cleanlinessScore       = min(100, cleanlinessScore + 40)
        attributes.cleanliness = min(100, attributes.cleanliness + 5)
    }

    mutating func sleep() {
        let gainMult: Double = isSick ? 0.5 : 1.0
        health    = min(100, health + Int(20.0 * gainMult))
        happiness = min(100, happiness + Int(10.0 * gainMult))
        attributes.wisdom = min(100, attributes.wisdom + Int(4.0 * gainMult))
        // Amplified HP regen from sleep (+20 HP)
        let hp = currentHP ?? maxHP
        let newHP = min(maxHP, hp + 20)
        currentHP = newHP >= maxHP ? nil : newHP
    }

    /// Administer medicine — cures sickness at the cost of a temporary health dip.
    mutating func medicine() {
        guard isSick else { return }
        isSick = false
        sickCounter = 0
        health = max(1, health - 10)    // the cure stings a little
    }

    // MARK: HealthKit update
    @discardableResult
    mutating func applyStepGain(_ newSteps: Int, at date: Date = Date(), calendar: Calendar = .current) -> Int {
        guard !hasRunAway, newSteps >= 0, date >= (stepSampleDate ?? .distantPast) else { return 0 }
        // Legacy saves can advance lastSaved without sampling steps.
        if stepSampleDate.map({ calendar.isDate($0, inSameDayAs: date) }) != true {
            stepsToday = 0
        }
        stepSampleDate = date
        // A temporarily empty Health query must not pay the same steps twice.
        guard newSteps > stepsToday else { return 0 }
        let delta = newSteps - stepsToday
        let threshold = isSick ? 400 : 200
        let gain = newSteps / threshold - stepsToday / threshold
        stepsToday = newSteps
        totalSteps += delta
        attributes.athleticism = min(100, attributes.athleticism + gain)
        happiness = min(100, happiness + 1)
        return delta
    }

    // MARK: Battle outcome
    mutating func recordBattle(won: Bool) {
        battlesFought += 1
        // Combat gains halved when pet is unhappy
        let combatGain: Int
        if happiness < 20 {
            combatGain = won ? 2 : 1
        } else {
            combatGain = won ? 5 : 2
        }
        attributes.combat = min(100, attributes.combat + combatGain)
        if won {
            battleWins += 1
            happiness = min(100, happiness + 10)
        }
    }

    // MARK: Helpers
    var isAlive: Bool { health > 0 }
    var age: TimeInterval { Date().timeIntervalSince(birthDate) }
    var timeInStage: TimeInterval { Date().timeIntervalSince(stageStarted) }

    var wellness: Int {
        (hunger + happiness + cleanlinessScore + health) / 4
    }
}
