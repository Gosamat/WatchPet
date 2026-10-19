import AppIntents
import WidgetKit

// MARK: - PetActions
// Applies a care action to the saved pet from outside the app (widget buttons, Shortcuts, Siri).
// The app notices on its next foreground via PetViewModel.syncFromStore().
enum PetActions {

    @discardableResult
    static func apply(_ change: (inout VirtualPet) -> Void) -> Bool {
        guard var pet = PersistenceManager.shared.load(),
              !pet.isEgg, !pet.isEvolutionEgg, !pet.hasRunAway else { return false }
        pet.applyDecay(since: Date())
        change(&pet)
        PersistenceManager.shared.save(pet)
        WidgetCenter.shared.reloadAllTimelines()
        return true
    }
}

// MARK: - Intents
struct FeedPetIntent: AppIntent {
    static var title: LocalizedStringResource = "Feed your pet"
    static var description = IntentDescription("Gives your WatchPet a meal.")

    func perform() async throws -> some IntentResult {
        PetActions.apply { $0.feed() }
        return .result()
    }
}

struct CleanPetIntent: AppIntent {
    static var title: LocalizedStringResource = "Clean up after your pet"
    static var description = IntentDescription("Cleans your WatchPet and its habitat.")

    func perform() async throws -> some IntentResult {
        PetActions.apply { $0.clean() }
        return .result()
    }
}

struct PlayWithPetIntent: AppIntent {
    static var title: LocalizedStringResource = "Play with your pet"
    static var description = IntentDescription("A quick play session with your WatchPet.")

    func perform() async throws -> some IntentResult {
        PetActions.apply { $0.play() }
        return .result()
    }
}
