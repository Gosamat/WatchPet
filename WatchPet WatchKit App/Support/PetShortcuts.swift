import AppIntents

struct PetShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: FeedPetIntent(), phrases: ["Feed my pet in \(.applicationName)"],
                    shortTitle: "Feed pet", systemImageName: "fork.knife")
        AppShortcut(intent: PlayWithPetIntent(), phrases: ["Play with my pet in \(.applicationName)"],
                    shortTitle: "Play with pet", systemImageName: "star")
        AppShortcut(intent: CleanPetIntent(), phrases: ["Clean my pet in \(.applicationName)"],
                    shortTitle: "Clean pet", systemImageName: "drop")
    }
}
