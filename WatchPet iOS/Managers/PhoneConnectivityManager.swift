import Foundation
import WatchConnectivity
import Combine

// MARK: - PhoneConnectivityManager (iPhone side)
// Receives pet state from the Watch and exposes it to SwiftUI views.
@MainActor
final class PhoneConnectivityManager: NSObject, ObservableObject {

    static let shared = PhoneConnectivityManager()

    @Published var petSnapshot: PetSnapshot? = nil
    @Published var isWatchReachable: Bool = false
    @Published var lastSyncDate: Date? = nil
    @Published private(set) var syncError: String?

    private override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    nonisolated private func receive(_ payload: [String: Any]) {
        guard let data = payload["pet"] as? Data, let sent = payload["timestamp"] as? Double else { return }
        Task { @MainActor in
            let date = Date(timeIntervalSince1970: sent)
            guard date > (lastSyncDate ?? .distantPast) else { return }
            do {
                petSnapshot = try JSONDecoder().decode(PetSnapshot.self, from: data)
                lastSyncDate = date
                syncError = nil
            } catch {
                syncError = "Could not read the latest pet update. Check both app versions."
            }
        }
    }
}

// MARK: - WCSessionDelegate
extension PhoneConnectivityManager: WCSessionDelegate {

    nonisolated func session(_ session: WCSession,
                             activationDidCompleteWith activationState: WCSessionActivationState,
                             error: Error?) {
        Task { @MainActor in
            self.isWatchReachable = session.isReachable
            if error != nil { self.syncError = "Watch connection failed. Reopen both apps." }
        }
        if activationState == .activated { receive(session.receivedApplicationContext) }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.isWatchReachable = session.isReachable
        }
    }

    nonisolated func session(_ session: WCSession,
                             didReceiveMessage message: [String: Any]) {
        receive(message)
    }

    nonisolated func session(_ session: WCSession,
                             didReceiveApplicationContext applicationContext: [String: Any]) {
        receive(applicationContext)
    }

    // Required on iOS only
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        Task { @MainActor in
            self.petSnapshot = nil
            self.lastSyncDate = nil
            self.syncError = nil
            self.isWatchReachable = false
            WCSession.default.activate()
        }
    }
}
