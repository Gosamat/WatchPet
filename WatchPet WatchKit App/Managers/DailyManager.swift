import Foundation
import Combine

// MARK: - DailyReward
struct DailyReward {
    var title: String
    var coins = 0
    var lines: [String] = []
    var itemName: String? = nil
    var itemEmoji: String? = nil
}

// MARK: - DailyManager
// Once-a-day payoffs for living your day with the watch: ring rewards, a rested pet after a good
// night, floors climbed. State resets at local midnight and survives relaunches.
@MainActor
final class DailyManager: ObservableObject {

    static let shared = DailyManager()

    struct Day: Codable, Equatable {
        var key = ""
        var claimed: [String] = []      // "move", "exercise", "stand", "sleep"
        var floorsPaid = 0
        var workouts = 0
    }

    @Published private(set) var day = Day()
    var rally: RingRally { RingRally(claims: day.claimed) }

    private let defaults = UserDefaults(suiteName: "group.com.watchpet.app") ?? .standard
    private let storeKey = "dailyProgress_v1"

    private init() {
        load()
        rollover()
    }

    // MARK: Day handling
    private static func todayKey() -> String {
        let f = DateFormatter()
        f.calendar = Calendar.current
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    func rollover() {
        let key = Self.todayKey()
        if day.key != key {
            day = Day(key: key)
            save()
        }
    }

    func hasClaimed(_ id: String) -> Bool { day.claimed.contains(id) }

    // MARK: Claims
    func claimMove(petVM: PetViewModel) -> DailyReward? {
        guard !hasClaimed("move") else { return nil }
        markClaimed("move")
        var r = DailyReward(title: "MOVE RING", coins: 15)
        r.lines = ["+15 coins"]
        if let t = ItemManager.shared.rollItemDrop(source: .walking) ?? ItemCatalog.all.first {
            ItemManager.shared.addItem(t.id)
            r.itemName = t.name
            r.itemEmoji = t.emoji
        }
        ItemManager.shared.addCoins(r.coins)
        return r
    }

    func claimExercise(petVM: PetViewModel) -> DailyReward? {
        guard !hasClaimed("exercise") else { return nil }
        markClaimed("exercise")
        petVM.pet.attributes.add("athleticism", 5)
        petVM.pet.attributes.add("combat", 3)
        petVM.save()
        ItemManager.shared.addCoins(10)
        return DailyReward(title: "EXERCISE RING", coins: 10, lines: ["+10 coins", "+5 speed", "+3 power"])
    }

    func claimStand(petVM: PetViewModel) -> DailyReward? {
        guard !hasClaimed("stand") else { return nil }
        markClaimed("stand")
        petVM.pet.happiness = min(100, petVM.pet.happiness + 15)
        petVM.pet.health = min(100, petVM.pet.health + 10)
        petVM.save()
        ItemManager.shared.addCoins(5)
        return DailyReward(title: "STAND RING", coins: 5, lines: ["+5 coins", "+15 happy", "+10 health"])
    }

    /// A pet sleeps as long as you do: 6h earns a rested bonus, 7.5h a better one.
    func claimSleep(hours: Double, petVM: PetViewModel) -> DailyReward? {
        guard !hasClaimed("sleep"), hours >= 6 else { return nil }
        markClaimed("sleep")
        let great = hours >= 7.5
        petVM.pet.happiness = min(100, petVM.pet.happiness + (great ? 20 : 10))
        petVM.pet.health = min(100, petVM.pet.health + (great ? 20 : 10))
        petVM.pet.attributes.add("wisdom", great ? 6 : 3)
        petVM.save()
        ItemManager.shared.addCoins(great ? 10 : 5)
        var r = DailyReward(title: great ? "WELL RESTED" : "RESTED", coins: great ? 10 : 5)
        r.lines = ["+\(r.coins) coins", "+\(great ? 20 : 10) happy", "+\(great ? 6 : 3) mind"]
        return r
    }

    /// Pays +1 speed and 2 coins for each new floor climbed today (capped at 15 floors).
    /// Returns how many floors were paid this call.
    @discardableResult
    func payFloors(total: Int, petVM: PetViewModel) -> Int {
        rollover()
        let payable = min(total, 15)
        let fresh = payable - day.floorsPaid
        guard fresh > 0 else { return 0 }
        day.floorsPaid = payable
        save()
        petVM.pet.attributes.add("athleticism", fresh)
        petVM.save()
        ItemManager.shared.addCoins(fresh * 2)
        return fresh
    }

    func recordWorkout() {
        rollover()
        day.workouts += 1
        save()
    }

    // MARK: Persistence
    private func markClaimed(_ id: String) {
        day.claimed.append(id)
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(day) { defaults.set(data, forKey: storeKey) }
    }

    private func load() {
        guard let data = defaults.data(forKey: storeKey),
              let d = try? JSONDecoder().decode(Day.self, from: data) else { return }
        day = d
    }
}
