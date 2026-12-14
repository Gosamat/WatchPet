import Foundation
import WatchConnectivity

// MARK: - WatchConnectivityManager (Watch side)
// Pushes only the companion's display fields, never the entire save.
// Uses two channels:
//   • applicationContext  – fires even when phone is not reachable (best-effort)
//   • sendMessage        – fires immediately when phone IS reachable
final class WatchConnectivityManager: NSObject, WCSessionDelegate {

    static let shared = WatchConnectivityManager()

    private override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    // MARK: - Send pet snapshot to iPhone

    /// Call after every save so the phone always has up-to-date data.
    @MainActor
    func syncPet(_ pet: VirtualPet) {
        guard WCSession.default.activationState == .activated else { return }
        let snapshot = PetSnapshot(hunger: pet.hunger, happiness: pet.happiness,
                                   cleanlinessScore: pet.cleanlinessScore, health: pet.health,
                                   seenSpeciesIDs: pet.seenSpeciesIDs, isEgg: pet.isEgg || pet.isEvolutionEgg,
                                   hasRunAway: pet.hasRunAway, birthDate: pet.birthDate)
        do {
            let data = try JSONEncoder().encode(snapshot)
            let payload: [String: Any] = ["pet": data, "timestamp": Date().timeIntervalSince1970]
            try WCSession.default.updateApplicationContext(payload)
            if WCSession.default.isReachable {
                WCSession.default.sendMessage(payload, replyHandler: nil) { error in
                    print("[Sync] Live update failed, context queued: \(error.localizedDescription)")
                }
            }
        } catch {
            print("[Sync] Snapshot failed: \(error.localizedDescription)")
        }
    }

    func session(_ session: WCSession,
                 activationDidCompleteWith activationState: WCSessionActivationState,
                 error: Error?) {
        if let error { print("[Sync] Activation failed: \(error.localizedDescription)") }
        guard activationState == .activated else { return }
        Task { @MainActor in
            if let pet = PersistenceManager.shared.load() { self.syncPet(pet) }
        }
    }
}
