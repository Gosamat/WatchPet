import Foundation
import WidgetKit

// MARK: - PersistenceManager
// Saves and loads VirtualPet state using UserDefaults.
// The watch and widget share the App Group. The phone gets a separate display snapshot.
final class PersistenceManager {

    static let shared = PersistenceManager()

    // Replace with your actual App Group ID after configuring it in Xcode Signing & Capabilities.
    private let appGroupID = "group.com.watchpet.app"
    private let petKey     = "virtualPet_v1"

    private var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    private var lastWidgetReload = Date.distantPast

    private init() {}

    // MARK: Save
    func save(_ pet: VirtualPet) {
        do {
            let data = try JSONEncoder().encode(pet)
            defaults.set(data, forKey: petKey)
        } catch {
            print("[PersistenceManager] Save failed: \(error)")
        }
        reloadWidgetsIfNeeded()
    }

    /// Complication budget is limited, so reload at most once a minute.
    private func reloadWidgetsIfNeeded() {
        guard Date().timeIntervalSince(lastWidgetReload) > 60 else { return }
        lastWidgetReload = Date()
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: Load
    var hasSave: Bool { defaults.object(forKey: petKey) != nil }

    func load() -> VirtualPet? {
        guard let data = defaults.data(forKey: petKey) else { return nil }
        do {
            return try JSONDecoder().decode(VirtualPet.self, from: data)
        } catch {
            print("[PersistenceManager] Load failed: \(error)")
            return nil
        }
    }

    // MARK: Reset (for testing / new game)
    func reset() {
        defaults.removeObject(forKey: petKey)
    }
}
