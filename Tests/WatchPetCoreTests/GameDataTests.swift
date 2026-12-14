import XCTest
@testable import WatchPetCore

final class GameDataTests: XCTestCase {

    private func loadTree() throws -> EvolutionTree {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("WatchPet WatchKit App/Assets/EvolutionData.json")
        return try JSONDecoder().decode(EvolutionTree.self, from: Data(contentsOf: url))
    }

    func testRosterShape() throws {
        let tree = try loadTree()
        let byStage = Dictionary(grouping: tree.species, by: \.stage).mapValues(\.count)
        XCTAssertEqual(byStage[0], 4)
        XCTAssertEqual(byStage[1], 8)
        XCTAssertEqual(byStage[2], 16)
        XCTAssertEqual(byStage[3], 10)
    }

    func testIDsAreUniqueAndPathsPointAtRealSpecies() throws {
        let tree = try loadTree()
        XCTAssertEqual(Set(tree.species.map(\.id)).count, tree.species.count)
        for p in tree.paths {
            let from = try XCTUnwrap(tree.species(for: p.fromSpeciesID), p.fromSpeciesID)
            let to = try XCTUnwrap(tree.species(for: p.toSpeciesID), p.toSpeciesID)
            XCTAssertEqual(to.stage, from.stage + 1, "\(p.fromSpeciesID) -> \(p.toSpeciesID)")
            XCTAssertFalse(to.isWild)
        }
    }

    func testEveryPlayableFormIsReachableFromABaby() throws {
        let tree = try loadTree()
        var reached = Set(tree.species.filter { $0.stage == 0 }.map(\.id))
        var frontier = reached
        while !frontier.isEmpty {
            let next = Set(tree.paths.filter { frontier.contains($0.fromSpeciesID) }.map(\.toSpeciesID))
            frontier = next.subtracting(reached)
            reached.formUnion(next)
        }
        for s in tree.playable { XCTAssertTrue(reached.contains(s.id), "\(s.id) unreachable") }
    }

    func testEveryNonFinalPlayableFormCanEvolve() throws {
        let tree = try loadTree()
        for s in tree.playable where s.stage < 2 {
            XCTAssertTrue(tree.paths.contains { $0.fromSpeciesID == s.id }, "\(s.id) is a dead end")
        }
    }

    func testAttributeKeysInConditionsAreKnown() throws {
        let tree = try loadTree()
        let known = Set(["athleticism", "combat", "cleanliness", "cuteness", "wisdom"])
        for p in tree.paths {
            XCTAssertTrue(Set(p.condition.attributeThresholds.keys).isSubset(of: known), p.toSpeciesID)
        }
    }

    func testSpeciesHaveMovesAndKnownAffinities() throws {
        let tree = try loadTree()
        for s in tree.species {
            XCTAssertFalse(s.moves.isEmpty, s.id)
            if let a = s.affinity { XCTAssertNotNil(Affinity(rawValue: a), s.id) }
            for m in s.moves { XCTAssertNotNil(Affinity(rawValue: m.attributeBoost), "\(s.id)/\(m.id)") }
        }
        for w in tree.wilds { XCTAssertNotNil(w.hp, w.id) }
    }

    func testAffinityRingIsACycleOfFour() {
        for a in Affinity.allCases { XCTAssertNotEqual(a, a.beats) }
        var a = Affinity.athleticism
        for _ in 0..<4 { a = a.beats }
        XCTAssertEqual(a, .athleticism)
        XCTAssertEqual(Set(Affinity.allCases.map(\.beats)).count, 4)
    }

    func testEvolutionPicksHighestPrioritySatisfiedPath() {
        let low = EvolutionPath(fromSpeciesID: "a", toSpeciesID: "low",
                                condition: EvolutionCondition(minTimeInStageHours: 0), priority: 1)
        let high = EvolutionPath(fromSpeciesID: "a", toSpeciesID: "high",
                                 condition: EvolutionCondition(minTimeInStageHours: 0,
                                                               attributeThresholds: ["combat": 10]), priority: 5)
        let tree = EvolutionTree(species: [], paths: [low, high])
        var pet = VirtualPet()
        pet.speciesID = "a"
        pet.stageStarted = .distantPast
        XCTAssertEqual(tree.availableEvolution(for: pet)?.toSpeciesID, "low")
        pet.attributes.combat = 10
        XCTAssertEqual(tree.availableEvolution(for: pet)?.toSpeciesID, "high")
    }
}

final class ItemCatalogTests: XCTestCase {
    func testIDsUniqueAndLookupWorks() {
        let ids = ItemCatalog.all.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count)
        for id in ids { XCTAssertEqual(ItemCatalog.template(for: id)?.id, id) }
    }

    func testEquipmentHasVisualAndConsumablesDoNot() {
        for t in ItemCatalog.all {
            XCTAssertEqual(t.category == .equipment, !t.isConsumable, t.id)
            XCTAssertEqual(t.visual != nil, t.category == .equipment, t.id)
        }
    }

    func testEverythingInTheCoinShopHasAPrice() {
        XCTAssertFalse(ItemCatalog.all.filter { $0.shopPriceCoins > 0 }.isEmpty)
        XCTAssertNotNil(ItemCatalog.template(for: "food_basic"))   // claimed by the daily free food
    }
}

final class BattleStateTests: XCTestCase {
    private func participant(hp: Int, isPlayer: Bool, affinity: Affinity = .combat) -> BattleParticipant {
        BattleParticipant(speciesID: "x", name: "X", affinity: affinity, hp: hp, maxHP: hp,
                          moves: [Move.tackle], attributes: Attributes(), isPlayer: isPlayer)
    }

    func testPetHPNeverRoundsALivingFighterToZero() {
        var p = participant(hp: 1, isPlayer: true)
        XCTAssertEqual(p.petHP, 1)
        p.hp = 0
        XCTAssertEqual(p.petHP, 0)
        p.hp = 3
        XCTAssertEqual(p.petHP, 2)
    }

    func testAttackAlwaysDealsAtLeastOneAndEndsOnKO() {
        let sure = Move(id: "sure", name: "Sure", basePower: 1, accuracy: 100, attributeBoost: "combat")
        var state = BattleState(player: participant(hp: 1, isPlayer: true),
                                opponent: participant(hp: 1, isPlayer: false))
        let ev = state.perform(sure, byPlayer: true)
        XCTAssertTrue(ev.hit)
        XCTAssertGreaterThanOrEqual(ev.damage, 1)
        XCTAssertTrue(ev.ko)
        XCTAssertEqual(state.result, .playerWon)
    }

    func testSecondWindSavesOnceFromKO() {
        let sure = Move(id: "sure", name: "Sure", basePower: 99, accuracy: 100, attributeBoost: "combat")
        var foe = participant(hp: 5, isPlayer: false)
        foe.secondWind = true
        var state = BattleState(player: participant(hp: 50, isPlayer: true), opponent: foe)
        let ev = state.perform(sure, byPlayer: true)
        XCTAssertTrue(ev.savedByWind)
        XCTAssertEqual(state.opponent.hp, 1)
        XCTAssertFalse(state.isOver)
    }

    func testHealIsCappedAndLimitedUses() {
        let heal = Move(id: "heal", name: "Heal", basePower: 0, accuracy: 100, attributeBoost: "wisdom", effect: "heal")
        var state = BattleState(player: participant(hp: 100, isPlayer: true),
                                opponent: participant(hp: 100, isPlayer: false))
        state.player.hp = 90
        let ev = state.perform(heal, byPlayer: true)
        XCTAssertEqual(state.player.hp, 100)
        XCTAssertEqual(ev.healed, 10)
        XCTAssertEqual(state.player.usesRemaining(heal), 1)
    }

    func testGuardReducesNextHitAndClears() {
        let sure = Move(id: "sure", name: "Sure", basePower: 50, accuracy: 100, attributeBoost: "combat")
        let guardMove = Move(id: "guard", name: "Guard", basePower: 0, accuracy: 100, attributeBoost: "combat", effect: "guard")
        var state = BattleState(player: participant(hp: 500, isPlayer: true),
                                opponent: participant(hp: 500, isPlayer: false))
        state.opponent.critChance = 0
        state.player.critChance = 0
        _ = state.perform(guardMove, byPlayer: false)
        let ev = state.perform(sure, byPlayer: true)
        XCTAssertTrue(ev.guarded)
        XCTAssertFalse(state.opponent.guarding)
        XCTAssertEqual(ev.damage, 20)   // 50 chips x 1.0, cut to 40%
    }
}
