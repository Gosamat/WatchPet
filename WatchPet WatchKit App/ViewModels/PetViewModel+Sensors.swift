import Foundation

// MARK: - WorkoutReward
struct WorkoutReward {
    var coins = 0
    var speed = 0
    var power = 0
    var bond = 0
    var happiness = 0
    var itemName: String? = nil
    var itemEmoji: String? = nil
}

// MARK: - PetViewModel + sensors
extension PetViewModel {

    /// Turns a finished workout into pet growth. The harder you push (zones 3+), the more POWER;
    /// time on your feet builds SPEED; training together makes the pet happier and hungrier.
    @discardableResult
    func completeWorkout(_ s: WorkoutSummary) -> WorkoutReward {
        var r = WorkoutReward()
        let minutes = s.minutes
        guard minutes >= 1 else { return r }

        r.speed = min(15, Int(minutes / 2.0) + 1)
        r.power = min(12, Int(s.hardMinutes / 2.0))
        r.bond = min(6, Int(minutes / 5.0))
        r.happiness = min(30, 5 + Int(minutes))
        r.coins = Int(minutes * 2.0) + Int(s.hardMinutes)

        pet.attributes.add("athleticism", r.speed)
        pet.attributes.add("combat", r.power)
        pet.attributes.add("cuteness", r.bond)
        pet.happiness = min(100, pet.happiness + r.happiness)
        pet.hunger = max(0, pet.hunger - min(25, Int(minutes)))
        ItemManager.shared.addCoins(r.coins)

        if let drop = ItemManager.shared.rollItemDrop(source: .walking) {
            ItemManager.shared.addItem(drop.id)
            r.itemName = drop.name
            r.itemEmoji = drop.emoji
        }
        DailyManager.shared.recordWorkout()
        save()
        return r
    }

    /// Called whenever the pedometer reports new floors. Returns floors paid this time.
    @discardableResult
    func rewardFloors(total: Int) -> Int {
        DailyManager.shared.payFloors(total: total, petVM: self)
    }
}


// MARK: - Widget sync
extension PetViewModel {
    /// Widget buttons (feed / play / clean) edit the saved pet while the app is not running.
    /// Pull those changes in when the app comes back, otherwise the next save would overwrite them.
    func syncFromStore() {
        guard let stored = PersistenceManager.shared.load(), stored.lastSaved > pet.lastSaved else { return }
        pet = stored
        WatchConnectivityManager.shared.syncPet(stored)
    }
}
