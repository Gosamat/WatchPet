import XCTest
@testable import WatchPetCore

final class SleepWindowTests: XCTestCase {
    func testOverlappingDevicesAndWindowEdges() {
        let start = Date(timeIntervalSince1970: 0)
        func interval(_ hour: Double, _ length: Double) -> DateInterval {
            DateInterval(start: start.addingTimeInterval(hour * 3600), duration: length * 3600)
        }
        let samples = [interval(2, 2), interval(-1, 4), interval(1, 1), interval(6, 5)]
        XCTAssertEqual(SleepWindow.duration(samples, within: interval(0, 8)), 6 * 3600)
    }
}
