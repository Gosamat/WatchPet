import UserNotifications
import Foundation
import Combine

// MARK: - NotificationManager
// Handles local notifications on the Watch:
//   • "New Discovery!" when a species is first seen
//   • Care reminders (hunger / happiness low)
//   • Evolution ready alert
@MainActor
final class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {

    static let shared = NotificationManager()
    @Published private(set) var enabled = UserDefaults.standard.bool(forKey: "petAlerts")
    @Published private(set) var requesting = false
    @Published private(set) var message: String?
    private let center = UNUserNotificationCenter.current()

    func register() {
        center.delegate = self
        let open = UNNotificationAction(identifier: "open", title: "Open pet", options: .foreground)
        let later = UNNotificationAction(identifier: "later", title: "In one hour", options: [])
        center.setNotificationCategories([
            UNNotificationCategory(identifier: "care", actions: [open, later], intentIdentifiers: [], options: [])
        ])
        if !enabled { center.removePendingNotificationRequests(withIdentifiers: ["care_reminder", "care_later"]) }
    }

    func setEnabled(_ value: Bool) async {
        guard !requesting else { return }
        requesting = true
        defer { requesting = false }
        message = nil
        if value {
            do {
                guard try await center.requestAuthorization(options: [.alert, .sound]) else {
                    message = "Allow notifications in Watch settings."
                    return
                }
                try await scheduleCareReminder()
            } catch {
                message = "Could not schedule reminders."
                print("[Notifications] \(error)")
                return
            }
        } else {
            center.removeAllPendingNotificationRequests()
        }
        enabled = value
        UserDefaults.standard.set(value, forKey: "petAlerts")
    }

    // MARK: - New Species Discovery
    func scheduleDiscoveryNotification(speciesName: String) {
        guard enabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "New discovery!"
        content.body = "You encountered \(speciesName) for the first time! Check your Compendium."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let id = "discovery_\(speciesName.lowercased().replacingOccurrences(of: " ", with: "_"))"
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Evolution Ready
    func scheduleEvolutionReadyNotification(petName: String) {
        guard enabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "Evolution ready!"
        content.body = "\(petName) is ready to evolve. Open the app to begin!"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        let request = UNNotificationRequest(identifier: "evolution_ready", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    private func scheduleCareReminder(later: Bool = false) async throws {
        let content = UNMutableNotificationContent()
        content.categoryIdentifier = "care"
        content.title = "Pet time"
        content.body = "Check in on your pet."
        content.sound = .default

        let trigger: UNNotificationTrigger = later
            ? UNTimeIntervalNotificationTrigger(timeInterval: 3600, repeats: false)
            : UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 18, minute: 0), repeats: true)
        try await center.add(UNNotificationRequest(identifier: later ? "care_later" : "care_reminder",
                                               content: content, trigger: trigger))
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        guard response.actionIdentifier == "later", await enabled else { return }
        do { try await scheduleCareReminder(later: true) }
        catch { print("[Notifications] Snooze failed: \(error)") }
    }
}
