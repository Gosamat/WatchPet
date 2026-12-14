// swift-tools-version:5.9
// Logic-only package so the pure game code (no SwiftUI, no HealthKit) can be built and unit-tested
// with `swift test` on Windows, Linux or macOS. It is NOT the app: the app is the Xcode project.
import PackageDescription

let package = Package(
    name: "WatchPetCore",
    products: [
        .library(name: "WatchPetCore", targets: ["WatchPetCore"]),
    ],
    targets: [
        .target(
            name: "WatchPetCore",
            path: "WatchPet WatchKit App/Models",
            exclude: ["Perk.swift"],   // imports SwiftUI
            sources: [
                "BattleState.swift",
                "DailyCheckIn.swift",
                "EvolutionTree.swift",
                "FoodInventory.swift",
                "Item.swift",
                "RingRally.swift",
                "SleepWindow.swift",
                "Species.swift",
                "VirtualPet.swift",
            ]
        ),
        .testTarget(
            name: "WatchPetCoreTests",
            dependencies: ["WatchPetCore"],
            path: "Tests/WatchPetCoreTests"
        ),
    ]
)
