import SwiftUI
import WatchKit

// MARK: - WatchPetApp
@main
struct WatchPetApp: App {

    @WKApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var petVM = PetViewModel()
    @StateObject private var fx = FXCenter()

    var body: some Scene {
        WindowGroup {
            if petVM.loadFailed {
                Text("Could not load pet data. Your save was not replaced. Check for an app update.")
                    .font(.body).padding()
            } else {
                MainPetView()
                    .environmentObject(petVM)
                    .environmentObject(fx)
                    .environment(\.fx, fx)
                    .onAppear { appDelegate.petVM = petVM }
            }
        }
    }
}

// MARK: - AppDelegate
// Handles background task callbacks and app lifecycle.
@MainActor
final class AppDelegate: NSObject, WKApplicationDelegate {

    // Injected by the app so background tasks can update pet state.
    var petVM: PetViewModel?

    func applicationDidFinishLaunching() {
        NotificationManager.shared.register()
        BackgroundTaskManager.shared.scheduleNextRefresh()
    }

    func applicationWillResignActive() {
        // Stop motion monitoring when the app moves to background to conserve battery.
        Task { @MainActor in
            ShakeManager.shared.stopMonitoring()
        }
    }

    func applicationDidBecomeActive() {
        // Resume monitoring when the app returns to foreground if pet needs shaking.
        Task { @MainActor in
            guard let petVM else { return }
            if petVM.pet.isEgg || petVM.pet.isEvolutionEgg {
                ShakeManager.shared.startMonitoring()
            }
        }
    }

    func handle(_ backgroundTasks: Set<WKRefreshBackgroundTask>) {
        guard let petVM else {
            for task in backgroundTasks { task.setTaskCompletedWithSnapshot(false) }
            return
        }
        BackgroundTaskManager.shared.handle(backgroundTasks, petViewModel: petVM)
    }
}
