import XCTest
@testable import WatchPetCore

final class RingRallyTests: XCTestCase {
    func testDuplicateAndNonRingRewardsNeverAdvanceStreak() {
        let claims = ["sleep", "stand", "stand", "floors", "move", "exercise"]
        XCTAssertEqual((0...claims.count).map { RingRally(claims: Array(claims.prefix($0))).score },
                       [0, 0, 10, 10, 10, 30, 60])
        XCTAssertTrue(RingRally(claims: claims).complete)
    }

    func testRestoredClaimsAreOrderIndependentAndNewDayClearsHand() {
        let restored = RingRally(claims: ["exercise", "move"])
        XCTAssertEqual(restored, RingRally(claims: ["move", "exercise"]))
        XCTAssertFalse(restored.complete)
        XCTAssertEqual(RingRally(claims: []).score, 0)
    }
}
