import AppIntents
import Foundation
import WidgetKit

// MARK: - PetActions
// Applies a care action to the saved pet from outside the app (widget buttons, Shortcuts, Siri).
// The app notices on its next foreground via PetViewModel.syncFromStore().
enum PetActions {

    enum Failure: LocalizedError {
        case unavailable
        var errorDescription: String? { "Open the watch app and hatch a pet before using care." }
    }

    @MainActor
    static func apply(_ change: (inout VirtualPet) -> Void) throws {
        guard var pet = PersistenceManager.shared.load() else { throw Failure.unavailable }
        pet.applyDecay(since: Date())
        guard !pet.isEgg, !pet.isEvolutionEgg, !pet.hasRunAway else { throw Failure.unavailable }
        change(&pet)
        PersistenceManager.shared.save(pet)
        NotificationCenter.default.post(name: .externalPetCare, object: nil)
        WidgetCenter.shared.reloadAllTimelines()
    }

    extension Notification.Name {
        static let externalPetCare = Notification.Name("externalPetCare")
    }
}

// MARK: - Intents
struct FeedPetIntent: AppIntent {
    static var title: LocalizedStringResource = "Feed your pet"
    static var description = IntentDescription("Gives your pet a meal.")

    func perform() async throws -> some IntentResult {
        try await PetActions.apply { $0.feed() }
        return .result()
    }
}

struct CleanPetIntent: AppIntent {
    static var title: LocalizedStringResource = "Clean up after your pet"
    static var description = IntentDescription("Cleans your pet and its habitat.")

    func perform() async throws -> some IntentResult {
        try await PetActions.apply { $0.clean() }
        return .result()
    }
}

struct PlayWithPetIntent: AppIntent {
    static var title: LocalizedStringResource = "Play with your pet"
    static var description = IntentDescription("A quick play session with your pet.")

    func perform() async throws -> some IntentResult {
        try await PetActions.apply { $0.play() }
        return .result()
    }
}
