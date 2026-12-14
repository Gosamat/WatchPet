# WatchPet roadmap to v1

Audit of repo state on branch `agent/finish-v1` (based on `claude/port-pass2`, commit d98657e plus this branch's work).
Sizes: **S** under 2h, **M** half a day, **L** multi-day. Owner column: **Agent** = doable on Windows without Xcode, **Mac** = needs Xcode or a device, **Owner** = needs the owner's accounts or decisions.

## Done

- Watch game loop: egg, hatch by shaking, care (feed/play/clean/sleep/medicine), decay, sickness, evolution, run-away.
- Roster: 38 species (4 baby, 8 child, 16 adult, 10 wild), affinity ring, attribute-driven branches. Data in `Assets/EvolutionData.json`, built by `Tools/`.
- Battles: arena, wild encounters, chests, nearby battles (iPhone companion).
- Sensors: steps, floors, heart rate, workouts (Train), tilt, shake. Activity rings and daily rewards (Today).
- Items, coin shop, daily food, StoreKit 2 full-game unlock and 6 themes, widgets/complications, iPhone companion.
- "Pixel Console" design system on every watch screen (this branch finished Stats, Shop, Items, Paywall and the new Run-away screen).
- Logic fixes with unit tests (this branch): fractional decay carry, sickness per hour, regen, daily check-in once per day, free-food count after midnight, start as egg, new egg after run-away.
- 32 XCTest cases for `Models/` via a SwiftPM package (`Package.swift`, run with `Tools/swift-test.ps1`). Passed on Windows, Swift 6.4.3.

## Known state

- Never compiled in Xcode. README says "written without a Swift toolchain". Expect compile fixes.
- No `.xcodeproj`, `Info.plist`, StoreKit config or widget/iOS entitlements in the repo. See [launch gates](LAUNCH_CHECKLIST.md) for current graphics and companion status.
- Only `Models/` (Foundation-only) is compiled by tests. Views, managers, HealthKit, StoreKit and widgets are not.

## To ship v1, by priority

| # | Item | Size | Who |
|---|------|------|-----|
| 1 | Create or restore the Xcode project, add every target and file (README "Xcode checklist", plus new files `Support/PixelTabs.swift`, `Support/ItemIcons.swift`, `Models/DailyCheckIn.swift`, `Views/RunAwayView.swift`). Build with **Xcode 26 / watchOS 26 SDK** and fix compile errors | L | Mac |
| 2 | Signing: Apple Developer team, bundle IDs for iOS app, watch app, widget extension, App Group `group.com.watchpet.app` on all three | M | Owner + Mac |
| 3 | Info.plist strings: `NSHealthShareUsageDescription`, `NSHealthUpdateUsageDescription`, `NSMotionUsageDescription`. Capabilities: HealthKit (+ background delivery), Background Modes > Workout processing. Wording must match real use (steps, floors, heart rate, saving workouts) | S | Mac |
| 4 | Add `PrivacyInfo.xcprivacy` (drafted at `WatchPet WatchKit App/PrivacyInfo.xcprivacy`) to watch app, widget and iOS targets. Confirm via Xcode "Generate Privacy Report" that no other required-reason API is used (including third-party SDKs: none today) | S | Agent drafted, Mac verifies |
| 5 | Run on a real watch: HealthKit permission flow, pedometer, workout session, shake hatch, widgets, complication refresh, always-on dim view, small (40/41mm) and large (49mm) layouts | L | Mac + device |
| 6 | StoreKit: create `com.watchpet.fullgame` (non-consumable, $3.99) and the 6 theme IDs in App Store Connect, add a local `.storekit` config, test buy, restore, ask-to-buy, refund. IDs are in `Managers/StoreManager.swift` | M | Owner + Mac |
| 7 | Verify both new 1024x1024 AppIcon sources, generated sizes and system masks | S | Owner + Mac |
| 8 | App Store Connect metadata: privacy policy URL (required, HealthKit), support URL, age rating questionnaire (the new 2025+ version is required), DSA trader status for EU distribution, App Privacy "nutrition label" (declare Health & Fitness data if it leaves the device: it does not today), screenshots for watch and iPhone, description, review notes | M | Owner |
| 9 | Review notes and demo path: the paywall blocks the first evolution (baby to child). Reviewer must be able to reach it and buy in sandbox. Say so in review notes. HealthKit data must not be used for ads or sold (guideline 5.1.3) | S | Owner |
| 10 | Play-test battles and economy. Numbers were only tuned by Python simulation. Decay now truly runs at the intended rates (the old code dropped most of it), so check that a normal day feels fair: hunger -5/h, happiness -3/h, cleanliness -2/h | M | Mac + device |
| 11 | TestFlight beta (internal, then external) for at least a week of real wear | M | Owner |
| 12 | Accessibility pass: VoiceOver labels on custom `PixelIconView` buttons, Dynamic Type limits on tiny fonts, contrast on dim text (`Theme.dim` on `Theme.bg`) | M | Agent drafts, Mac verifies |
| 13 | Notifications: confirm wording, permission timing (currently requested on first appear, consider asking after the first care action) | S | Agent can do, Mac verifies |
| 14 | Replace remaining emoji (`ItemTemplate.emoji`, `CosmeticTheme.icon`, daily/chest reward text, iPhone companion) with Pixel Console icons | S | Agent can do |
| 15 | iPhone companion: confirm it still builds against shared models (`PetSnapshot`, `PhoneConnectivityManager`), show run-away/egg states | M | Mac |
| 16 | Crash and analytics: none today. Decide (MetricKit only is privacy-friendly) | S | Owner decision |
| 17 | Localisation: none (owner is Portuguese). Strings are inline in views | L | Agent can do after decision, Mac verifies |
| 18 | CI: GitHub Actions macOS runner for `xcodebuild` and `swift test`. Needs the Xcode project first | M | Agent can write, Mac verifies |

## Review risks (App Store)

- **Health data (5.1.3)**: purpose strings must be truthful, privacy policy mandatory, no advertising use. Today nothing leaves the device or watch/phone pair.
- **IAP (3.1.1)**: price text must come from StoreKit (fixed on this branch: no hard-coded "$3.99" or "$0.99"). Restore Purchases must be reachable (Shop > Packs, Paywall).
- **Paywall wording**: no unsubstantiated claims. Fixed stale "12 forms" and "unlimited lineages".
- **Minimum functionality / watch-only apps**: ok as a watch app with a companion, but check the iPhone app does something useful.
- **Required reason API manifest**: UserDefaults is used (app group). Drafted manifest covers it.
- **Xcode 26 / watchOS 26 SDK** required for submission since 2026-04-28 (Apple upcoming requirements page).
