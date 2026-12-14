import XCTest
@testable import WatchPetCore

final class DailyLimitsTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 0)!
        return c
    }()
    private let morning = Date(timeIntervalSince1970: 1_800_000_000)          // fixed instant
    private var evening: Date { morning.addingTimeInterval(3 * 3600) }
    private var tomorrow: Date { morning.addingTimeInterval(24 * 3600) }

    // MARK: DailyCheckIn
    func testCheckInClaimsOncePerDay() {
        var c = DailyCheckIn()
        XCTAssertTrue(c.claim(now: morning, calendar: cal))
        XCTAssertFalse(c.claim(now: morning, calendar: cal))
        XCTAssertFalse(c.canClaim(now: evening, calendar: cal))
    }

    func testCheckInReopensNextDay() {
        var c = DailyCheckIn()
        c.claim(now: morning, calendar: cal)
        XCTAssertTrue(c.canClaim(now: tomorrow, calendar: cal))
    }

    func testCheckInSurvivesEncoding() throws {
        var c = DailyCheckIn()
        c.claim(now: morning, calendar: cal)
        let back = try JSONDecoder().decode(DailyCheckIn.self, from: JSONEncoder().encode(c))
        XCTAssertFalse(back.canClaim(now: morning, calendar: cal))
    }

    // MARK: FoodInventory
    func testFreeFoodRunsOutThenResetsNextDay() {
        var f = FoodInventory()
        for _ in 0..<FoodInventory.dailyFreeFood { XCTAssertTrue(f.claimFreeFood(now: morning, calendar: cal)) }
        XCTAssertFalse(f.claimFreeFood(now: evening, calendar: cal))
        XCTAssertEqual(f.remainingToday(now: evening, calendar: cal), 0)
        XCTAssertEqual(f.remainingToday(now: tomorrow, calendar: cal), FoodInventory.dailyFreeFood)
        XCTAssertTrue(f.claimFreeFood(now: tomorrow, calendar: cal))
    }

    func testUnlimitedFoodNeverRunsOut() {
        var f = FoodInventory()
        f.hasUnlimitedFood = true
        for _ in 0..<20 { XCTAssertTrue(f.claimFreeFood(now: morning, calendar: cal)) }
        XCTAssertTrue(f.canClaim)
    }
}
