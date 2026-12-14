# TOKIBOO

Owner-selected display name. **Hold public release:** [an existing iPhone game
uses the same name](docs/NAMING.md). `Config/Brand.xcconfig` controls the
display name. WatchPet remains the repository and Xcode project identifier.

Digimon-style pet for Apple Watch: raise it, hatch it, evolve it, train with it, fight wild monsters.

## Roster (38)

4 babies, 8 children, 16 adults, 10 fight-only wild monsters. Four elemental themes (fire, nature, tech, shadow), every species has a battle `affinity`. New branches are earned through attributes, the original paths remain as fallback. Art: the original 12 are hand-made code sprites, the 16 new forms and the wilds use generated 24x24 PNGs (see Tools).

## Design system ("Pixel Console")

Flat panels, 2pt ink outlines, hard offset shadows, one accent per context, no glows. Emoji are gone from the UI: everything uses the hand-drawn pixel icon set.

- `Support/Theme.swift`: palette, `Responsive` / `Metrics`, `FitScroll`, `WatchFit`, `PixelPanel`, `PixelButtonStyle`, `PixelBar`.
- `Support/PixelIcon.swift`: 20 icons (`PixelIconView(icon: .heart, size: 14, color: ...)`).
- `Support/Components.swift`: type scale (`.heading`, `.label`, `.number`), `CoinChip`, `NeedMeter`, `DockLabel`, `RingGauge`.
- `Support/FX.swift`: particles, floating numbers, screen shake, flashes, haptics, `.juice` / `.lunge` / `.sway` / `.popIn`.
- Screens redone in this system: Home, habitat, Care, Battle (all screens), Today, Train, Catch, More, Stats, Shop, Items, Paywall, Run-away. Shared pieces: `Support/PixelTabs.swift` (`PixelTabs`, `PixelBanner`), `Support/ItemIcons.swift` (item and rarity to icon and colour).

## Using the watch's sensors

| Sensor | What it does |
|---|---|
| Pedometer (CoreMotion) | Live cadence. When you walk, the pet jogs next to you at your pace. Floors climbed (barometer) pay +1 SPEED and 2 coins each, up to 15 a day |
| Heart rate (HealthKit workout session) | **Train** tab: live BPM, five heart-rate zones, the pet's heartbeat follows yours, zone-ups buzz and burst. Hard minutes build POWER, time on feet builds SPEED. The session is saved to Health |
| Activity rings (HealthKit) | **Today**: Move, Exercise, Stand each unlock a once-a-day reward (coins, item drop, SPEED/POWER, happiness) |
| Sleep (HealthKit) | Sleep 6h+ and the pet wakes up rested (+happy, +health, +mind), 7.5h+ for a bigger bonus. Claimed automatically the first time you open the app |
| Accelerometer / gyro (CoreMotion) | Shake to hatch eggs, **Catch** minigame is steered by tilting your wrist |
| Digital Crown | Pet the pet, nudge the catcher |
| Always-On display | Flat, dim, static pet with HP when the wrist is down |
| Double Tap (watchOS 11) | Primary action on Home (Care) and in Catch (Start) |
| Haptics | Every hit, tally, zone change and purchase has its own tap |

## Widgets and complications

Widget bundle (`Complication/`): `PetWidgetBundle` registers
- **TOKIBOO complication** (circular wellness ring, rectangular bars, corner, inline). Its timeline projects the pet's decay for the next 4 hours, so the face stays honest and the Smart Stack knows when the pet will need you (entry relevance).
- **Pet Care** Smart Stack card: Feed / Play / Clean buttons that work without opening the app (App Intents in `PetIntents.swift`; also usable from Shortcuts and Siri).

Changes made by widget buttons are synced back into the app when it returns to the foreground (`syncFromStore`).

## Battle runs

3 waves of wild monsters, 1-of-3 perk between waves, chest at the end. `chips x mult` tally, affinity ring (SPEED > POWER > MIND > CHARM > SPEED), combos, crits. A run costs real persisted HP (regen over time, sleep heals), below 25% HP you cannot start one.

## Tools

```bash
python Tools/build_assets.py [--preview out.png] [--all-sprites]
```

Needs Pillow. Re-runnable. Merges wilds and the new forms (`Tools/lines.py`) into `Assets/EvolutionData.json`, validates the 4/8/16/10 tree, writes `Sprites.xcassets`, regenerates the iPhone compendium list. `PixelSpriteView` prefers a PNG named `<spritePrefix>_<frame>` over its code art, so any sprite can be replaced by dropping in a PNG with the same name.

## Xcode checklist

On Mac with Xcode 26 and XcodeGen installed, run `xcodegen generate` from
the repository root, then open `WatchPet.xcodeproj`. `project.yml` owns
target membership, generated plists, embedding and schemes. Set the Apple
team and published `PET_PRIVACY_URL` in `Config/Brand.xcconfig` before
distribution. Keep the existing IDs if already registered. Do not check in
signing credentials. Verify the generated project against the following list.

Targets and capabilities
1. Watch app: add **HealthKit** (already), **Background Modes > Workout processing** (needed for Train).
2. Info.plist (watch app): `NSHealthShareUsageDescription`, `NSHealthUpdateUsageDescription` (Train saves workouts), `NSMotionUsageDescription` (pedometer, floors, tilt).
3. App Group `group.com.watchpet.app` on both the watch app and the widget extension (widget buttons write to it).

Files
4. Watch target: `Support/` (Theme, FX, PixelIcon, Components, PixelTabs, ItemIcons), `Models/Perk.swift`, `Models/DailyCheckIn.swift`, `Views/SpriteBox`, `Views/TodayView`, `TrainView`, `CatchGameView`, `RunAwayView`, `Managers/MotionManager`, `ActivityManager`, `WorkoutManager`, `DailyManager`, `ViewModels/PetViewModel+Sensors`, `Sprites.xcassets`.
5. Widget extension: `Complication/` (all four files), plus the shared model files it already uses and `Support/PixelIcon.swift`, `Views/PixelSpriteView.swift`, `Sprites.xcassets`, `Managers/PersistenceManager.swift`. If the extension has a template `@main` bundle, delete it, `PetWidgetBundle` replaces it.
6. `Models/Species.swift` and `Models/VirtualPet.swift` are shared with the widget.
7. iPhone: `CompanionApp.swift` presents `ContentView`, sharing `Views/PixelSpriteView.swift` and `Sprites.xcassets` from the watch folder. Each platform uses its own `Assets.xcassets`. Both apps read `PrivacyPolicyURL` from the generated plist.
8. Include `Config/Brand.xcconfig` in all target configurations. See [naming](docs/NAMING.md), [launch gates](docs/LAUNCH_CHECKLIST.md), [store draft](docs/APPSTORE.md) and [art sources](docs/art/README.md).

## Status

Written without Xcode. It has not been compiled or run in Xcode and none of the visuals were seen on a device. Expect compile fixes on first build and a polish pass on spacing. Battle numbers were tuned with a Python simulation, not play-tested.

What is tested: the Foundation-only game logic in `Models/` (decay, daily limits, evolution data, battle state) has XCTest coverage that runs without Xcode, see `AGENTS.md`. Plan and open items: `docs/ROADMAP.md`. Everything that needs a Mac or device to confirm: `docs/OWNER_VERIFY.md`.
