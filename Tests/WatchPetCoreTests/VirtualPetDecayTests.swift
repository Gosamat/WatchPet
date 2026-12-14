import XCTest
@testable import WatchPetCore

final class VirtualPetDecayTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    private func pet() -> VirtualPet {
        var p = VirtualPet()
        p.lastSaved = t0
        return p
    }

    func testFrequentShortCallsStillDecay() {
        var p = pet()
        // 60 calls, one minute apart = one hour. The old code rounded each call down to 0 points.
        for minute in 1...60 {
            p.applyDecay(since: t0.addingTimeInterval(Double(minute) * 60))
        }
        XCTAssertEqual(p.hunger, 80 - 5)
        XCTAssertEqual(p.happiness, 80 - 3)
        XCTAssertEqual(p.cleanlinessScore, 80 - 2)
    }

    func testOneBigCallMatchesManySmallCalls() {
        var a = pet(), b = pet()
        a.applyDecay(since: t0.addingTimeInterval(7 * 3600))
        for step in 1...84 { b.applyDecay(since: t0.addingTimeInterval(Double(step) * 300)) }
        XCTAssertEqual(a.hunger, b.hunger)
        XCTAssertEqual(a.happiness, b.happiness)
        XCTAssertEqual(a.cleanlinessScore, b.cleanlinessScore)
    }

    func testStatsNeverGoBelowZero() {
        var p = pet()
        p.applyDecay(since: t0.addingTimeInterval(100 * 3600))
        XCTAssertEqual(p.hunger, 0)
        XCTAssertEqual(p.happiness, 0)
        XCTAssertGreaterThanOrEqual(p.health, 0)
        XCTAssertFalse(p.hasRunAway)
    }

    func testRunsAwayAfterSevenDays() {
        var p = pet()
        p.applyDecay(since: t0.addingTimeInterval(169 * 3600))
        XCTAssertTrue(p.hasRunAway)
        XCTAssertEqual(p.health, 0)
    }

    func testClockGoingBackwardsChangesNothing() {
        var p = pet()
        p.applyDecay(since: t0.addingTimeInterval(-3600))
        XCTAssertEqual(p.hunger, 80)
        XCTAssertFalse(p.hasRunAway)
    }

    func testSicknessNeedsHoursNotAppOpens() {
        var p = pet()
        p.cleanlinessScore = 5
        // Ten quick opens within ten minutes must not make the pet sick.
        for minute in 1...10 { p.applyDecay(since: t0.addingTimeInterval(Double(minute) * 60)) }
        XCTAssertFalse(p.isSick)
        // Five hours of staying dirty does.
        p.applyDecay(since: t0.addingTimeInterval(6 * 3600))
        XCTAssertTrue(p.isSick)
    }

    func testHPRegenGivesNoFreePointPerCall() {
        var p = pet()
        p.currentHP = 10
        for minute in 1...10 { p.applyDecay(since: t0.addingTimeInterval(Double(minute) * 60)) }
        XCTAssertEqual(p.currentHP, 10)
        p.applyDecay(since: t0.addingTimeInterval(3600))
        XCTAssertEqual(p.currentHP, 12)
    }

    func testRegenClearsCurrentHPWhenFull() {
        var p = pet()
        p.currentHP = p.maxHP - 1
        p.applyDecay(since: t0.addingTimeInterval(2 * 3600))
        XCTAssertNil(p.currentHP)
    }

    func testSaveWithoutDecayCarryStillDecodes() throws {
        let data = try JSONEncoder().encode(pet())
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        json.removeValue(forKey: "decayCarry")
        let old = try JSONSerialization.data(withJSONObject: json)
        let decoded = try JSONDecoder().decode(VirtualPet.self, from: old)
        XCTAssertNil(decoded.decayCarry)
    }

    func testCarrySurvivesSaveRoundTrip() throws {
        var p = pet()
        p.applyDecay(since: t0.addingTimeInterval(60))
        let decoded = try JSONDecoder().decode(VirtualPet.self, from: JSONEncoder().encode(p))
        XCTAssertEqual(decoded.decayCarry, p.decayCarry)
    }

    func testNewEggKeepsCompendium() {
        let egg = VirtualPet.newEgg(speciesID: "baby_spark", seenSpeciesIDs: ["baby_flame"], now: t0)
        XCTAssertTrue(egg.isEgg)
        XCTAssertEqual(egg.speciesID, "baby_spark")
        XCTAssertEqual(egg.seenSpeciesIDs, ["baby_flame"])
        XCTAssertEqual(egg.lastSaved, t0)
        XCTAssertEqual(egg.hunger, 80)
    }
}
