# AGENTS.md

Guidance for AI agents working on DIALSPROUT (WatchPet repository), an Apple Watch pet (SwiftUI, watchOS, iPhone companion, widgets). Read `README.md` first, then `docs/ROADMAP.md`.

## Architecture

- `WatchPet WatchKit App/`
  - `Models/`: game state and rules. Foundation-only except `Perk.swift` (SwiftUI). `VirtualPet` (state, decay, care), `EvolutionTree` + `Species` (data from `Assets/EvolutionData.json`), `BattleState`, `Item`/`ItemCatalog`, `FoodInventory`, `DailyCheckIn`.
  - `Managers/`: singletons with side effects. `PersistenceManager` (UserDefaults, app group), `ItemManager`, `StoreManager` (StoreKit 2), `CosmeticsManager`, `HealthKitManager`, `MotionManager`, `WorkoutManager`, `DailyManager`, notifications, haptics.
  - `ViewModels/`: `PetViewModel` (+ `+Sensors`), `BattleViewModel`. Views read these via `@EnvironmentObject`.
  - `Views/`: SwiftUI screens. `Support/`: design system and shared components.
  - `Complication/`: widget extension sources, share `VirtualPet`, `Species`, persistence.
- `WatchPet iOS/`: companion app (compendium, nearby battles, connectivity).
- `Tools/`: Python sprite and roster pipeline (`build_assets.py`, `lines.py`), plus `swift-test.ps1`.
- `Tests/WatchPetCoreTests/`: XCTest for `Models/`. `Package.swift` exposes those files as target `WatchPetCore` (logic only, not the app).
- Stages: 0 baby, 1 child, 2 adult, 3 wild (fight-only). Affinity ring: athleticism > combat > wisdom > cuteness > athleticism.

## Conventions

- Design system "Pixel Console": use `Theme` colours, `.heading/.label/.number` fonts, `PixelIconView`, `.pixelPanel`, `PixelButtonStyle`, `PixelBar`, `PixelTabs`, `PixelBanner`. No emoji, SF Symbols, gradients or hex strings in new UI. Screens use `Theme.bg` and caps labels.
- Game rules go in `Models/` as pure code with injectable `now` and `calendar`, so they can be unit tested. Views stay thin.
- New model fields must be optional or defaulted so old saves still decode.
- Prices come from StoreKit `displayPrice`. Never hard-code a price or a species count in copy.
- Never claim something builds or works on device unless it was compiled or run.
- Small commits, one concern each. Never push to main. PRs only.

## Build and test

Logic tests (Windows or Mac, no Xcode needed):

```
swift test                      # macOS/Linux
.\Tools\swift-test.ps1          # Windows: sets up MSVC env, uses the native build system
```

Needs Swift 6.x (`winget install Swift.Toolchain`) and VS Build Tools with the Windows SDK. Run it after any change in `Models/` and add tests for new rules. If you add a file to `Models/` that is Foundation-only, add it to the `sources` list in `Package.swift`.

Roster and sprites: `python Tools\build_assets.py` (needs Pillow), then commit the regenerated JSON and assets.

App build: run `xcodegen generate` on a Mac from `project.yml`, then open `WatchPet.xcodeproj` in Xcode 26. Schemes: Companion and PetWatch. Never hand-edit generated files.

## What an agent cannot verify

- Anything under `Views/`, `Managers/`, `ViewModels/`, `Complication/`, `WatchPet iOS/`: no Xcode on Windows, so they are never compiled here. Review carefully by reading, and list the change in `docs/OWNER_VERIFY.md`.
- HealthKit, StoreKit, CoreMotion, WatchConnectivity, widgets, haptics, always-on display, real layouts and sprite rendering: need a Mac and a real watch.
- Signing, App Store Connect, TestFlight, review outcome: owner only.

Every change that needs owner verification must be added to `docs/OWNER_VERIFY.md`.

## Memory

- Obsidian vault "Brain" at `C:\Users\gonca\Documents\obsidian Brain\Brain` is long-term memory for all ventures. This project's hub: `Ventures\Apps - WatchPet\` with `Hub.md` (status, goals, repo link), `Decisions.md` (dated ADR-style log: date, decision, why, alternatives), `Initiatives.md` (active and planned, owner, status), `Log.md` (short dated session notes).
- Before non-trivial work, read `Hub.md` and `Decisions.md`. After finishing, append a dated line to `Log.md`, and to `Decisions.md` when a decision was made. Never store secrets.
- Repo docs (`README.md`, `docs/`) stay the source of truth for code architecture. The vault records why, decisions and initiatives, and links here.
