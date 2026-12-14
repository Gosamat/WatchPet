import Foundation

// MARK: - DailyCheckIn
/// Once-per-calendar-day gate for the Shop's guaranteed item drop.
struct DailyCheckIn: Codable, Equatable {
    var lastClaimDate: Date? = nil

    func canClaim(now: Date = Date(), calendar: Calendar = .current) -> Bool {
        guard let last = lastClaimDate else { return true }
        return !calendar.isDate(last, inSameDayAs: now)
    }

    /// Marks today as claimed. Returns `false` (and changes nothing) if it was already claimed today.
    @discardableResult
    mutating func claim(now: Date = Date(), calendar: Calendar = .current) -> Bool {
        guard canClaim(now: now, calendar: calendar) else { return false }
        lastClaimDate = now
        return true
    }
}
