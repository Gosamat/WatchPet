import Foundation

struct RingRally: Equatable {
    let multiplier: Int

    init(claims: [String]) {
        multiplier = Set(claims).intersection(["move", "exercise", "stand"]).count
    }

    var score: Int { 10 * multiplier * (multiplier + 1) / 2 }
    var complete: Bool { multiplier == 3 }
}
