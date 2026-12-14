import XCTest
@testable import WatchPetCore

final class StepGainTests: XCTestCase {
    func testLegacySaveDoesNotUseLastSavedAsStepDate() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var legacy = VirtualPet()
        legacy.stepsToday = 9000
        legacy.totalSteps = 9000
        legacy.lastSaved = now
        var pet = try JSONDecoder().decode(VirtualPet.self, from: JSONEncoder().encode(legacy))
        XCTAssertEqual(pet.applyStepGain(210, at: now), 210)
        XCTAssertEqual(pet.applyStepGain(210, at: now), 0)
        XCTAssertEqual(pet.totalSteps, 9210)
        XCTAssertEqual(pet.attributes.athleticism, 1)
    }

    func testIncrementalSamplesCrossThresholdOnlyOnce() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var pet = VirtualPet()
        pet.applyStepGain(180, at: now)
        pet = try JSONDecoder().decode(VirtualPet.self, from: JSONEncoder().encode(pet))
        XCTAssertEqual(pet.applyStepGain(205, at: now), 25)
        XCTAssertEqual(pet.applyStepGain(0, at: now), 0)
        XCTAssertEqual(pet.applyStepGain(205, at: now), 0)
        XCTAssertEqual(pet.totalSteps, 205)
        XCTAssertEqual(pet.attributes.athleticism, 1)
    }

    func testMidnightAndDelayedSamples() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let day = Date(timeIntervalSince1970: 86_400)
        var pet = VirtualPet()
        pet.applyStepGain(990, at: day.addingTimeInterval(-1), calendar: calendar)
        XCTAssertEqual(pet.applyStepGain(12, at: day, calendar: calendar), 12)
        XCTAssertEqual(pet.applyStepGain(999, at: day.addingTimeInterval(-1), calendar: calendar), 0)
        XCTAssertEqual(pet.totalSteps, 1_002)
    }
}
