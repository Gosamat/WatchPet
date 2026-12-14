# DIALSPROUT launch gates | 2026-12-14

**Name approved for development.** [Dial Sprout](NAMING.md) markets unrelated
business software. Complete legal review and confirm App Store Connect availability before publishing.

**Hold submission.** Based on `agent/finish-v1` at `97cbdea`. Windows Swift
frontend parsing checks syntax only. No Apple SDK type-check, simulator run,
signed archive, TestFlight session or device sign-off. “Done” means inspected
source/assets, “Fixed” means changed here, “Owner” means still open. Every UI
change needs the corresponding Release check below.

## Build and first run

| Status | Area | Pass condition |
|---|---|---|
| Owner | Project | Generate from `project.yml` with XcodeGen. Verify `CompanionApp`, `PetWatch` and `PetWidgets` entry points and embedding. Follow README, sign, build and archive in Xcode 26 with watchOS 26 SDK. Test smallest supported and 49 mm watches, light/dark iPhone. |
| Fixed | Home syntax | Closed `MainPetView` stack before navigation modifiers. Present/dismiss Care, More, evolution, paywall and run-away without stacked sheets or dead taps. |
| Fixed | Icons | Both catalogs contain one opaque 1024x1024 RGB Sparky dial per platform. Set AppIcon single-size generation in each target, inspect every generated slot in archive validation, watch grid/circle, notifications, Settings, iOS tinted/dark and store preview. No separate hand-scaled slots. |
| Fixed | Launch screen | `UILaunchScreen` in generated iPhone plist. Check cold launch and state restoration on both devices, no branded interstitial, white flash, debug pet or stale snapshot. |
| Fixed | Onboarding | Release starts with random egg, DEBUG skips hatch and purchase gate. Test shake, interrupted shake, VoiceOver, declined motion and limited mobility. Tap egg or use Hatch with Double Tap as an alternative. |
| Fixed | Store | Real prices and restore on watch only. Paywall retries missing product. Shop offers restore even after a failed catalog load. Test absent SKU, offline, cancellation, Ask to Buy, reinstall, refund and restore. Verify entitlement refresh does not reopen an invalid evolution or reapply a refunded theme. |
| Fixed | iPhone companion | Before first sync show instructions. Cards and details use shared art. Check paired/unpaired, fresh egg, active, run-away, disconnected and delayed snapshots. Store points to watch. Removed unhandled purchase, restore and notification commands, fictitious CloudKit backup and example links. Verify policy link and version. |
| Owner | Errors | Check Items > empty, Shop > unavailable/retry and Train > error. Check snapshot decode error and last sync date. Nearby transport is a skeleton excluded from the build, not a launch feature. |

## Art and interaction

| Status | Area | Evidence and device checks |
|---|---|---|
| Done | Roster | 4 babies, 8 children, 16 adults, 10 fight-only wilds. 40 edges, all child/adult IDs targeted. All 38 ID/prefix pairs align with iPhone. Reviewed both idle frames per creature on the dark contact sheet from [prepare.py](art/src/prepare.py). All pairs differ. |
| Done | Frames | 12 original species use two 16x16 Swift grids each. Remaining 26 have 130 readable 24x24 PNGs (two idle plus attack, happy, sleep). Originals lack dedicated poses, so `SpriteBox` falls back to idle. Elderoak sleep duplicates idle 1. Check pose readability before art lock. |
| Owner | Weak silhouettes | Compare Drakeling/Infernus and Florakat/Gaiathorn at actual size: close body shapes, little adult distinction. Shady, Nightfox and Umbraxis lose edges on dark panels. Compare against light and dimmed habitats, try a one-pixel rim before replacing silhouettes. Check transition from simple original eyes to highlighted PNG eyes, especially Flameling > Cindercat. Avoid blanket `--all-sprites` overwrites. |
| Fixed | Motion | Reduce Motion freezes sprite cycles and `SpriteBox` breathing. Still check habitat movement, blink, screen shakes, flashes and evolution bursts separately. Confirm no shaking/particles on wrist down, usable timing after wake and no battery drain in idle. |
| Owner | Haptics | Real wrist: hatch, care, Crown, critical hits, zone changes, purchases. Check system haptics off, rapid actions and no duplicate buzz. Confirm Double Tap and Crown focus do not trap scrolling. |
| Fixed | Widget | Portraits fit 22/28/30/32 pt slots. Egg art hides species. Stack hides care for eggs and run-away. Test inline, corner, circular, rectangular and Smart Stack in full color and tinted modes. Confirm actions persist exactly once after foregrounding and timeline refresh. No save currently returns sample Flameling, check first-install behavior. |
| Fixed | Accessibility | VoiceOver: coins, four needs with percentages, circular wellness, discovered card buttons and unknown cards. Test order and hints, large text, contrast and inactive states. Dim on base is 7.68:1, purple 4.66:1, red 5.73:1 at full opacity only. Check custom themes, small fixed 7-10 pt captions, badges and touch targets. |
| Done | Marketing | [Two design sheets and two posters](art/README.md), 2160px square. Current four starters supersede the three-starter concept. Do not submit artwork as app screenshots. |

## Privacy and publication

**Owner:** `project.yml` generates Info.plist. Verify watch purpose strings
after comparing actual requests in `ActivityManager.HealthTypes` with use:

| Key | Draft |
|---|---|
| `NSHealthShareUsageDescription` | Read steps, floors, energy, distance, workouts, heart rate, activity rings and sleep to show training progress and reward your pet. Use your date of birth to estimate heart rate zones. |
| `NSHealthUpdateUsageDescription` | Save training sessions you start, including active energy and distance, to Apple Health. |
| `NSMotionUsageDescription` | Use walking pace and stairs for pet activity, wrist shakes to hatch eggs and tilt to steer Catch. |

**Owner:** remove unused Health types, verify permission denial and revocation,
workout end/save, no duplicate sessions and no health-based advertising.
If enabling Nearby Interaction, first add `NSNearbyInteractionUsageDescription`
on iPhone and verify actual transport and any local network disclosure.
Inspect the `PetSnapshot` payload sent via WatchConnectivity (pet stats,
egg/run-away state, pet birth date and discovered IDs, not steps). Verify paired-device handling, retention,
deletion and backups against policy and App Privacy answers. Add the draft
manifest to each target and review archive privacy report, including app group
and standard UserDefaults reasons. No claim of legal compliance.

**Owner:** finish [store fields](APPSTORE.md), [name checks](NAMING.md)
and [device sign-off](OWNER_VERIFY.md). Require an internal/external
TestFlight wear test across midnight and a full week before launch.

## API decisions | implemented in source, Apple builds unverified

| API | Use or deliberate omission |
|---|---|
| HealthKit | Shared authorization. Steps and floors, active energy, exercise and stand goals, sleep intervals, latest and workout heart rate. Age estimates zones. No medical claim. Verify workout distance and energy writes. |
| HKWorkoutSession / HKLiveWorkoutBuilder | Walk/run sessions with zone feedback. No reward on save failure. Skip WorkoutKit: no scheduled plan or interval authoring in the game. |
| Core Motion | Pedometer cadence and floors, accelerometer for eggs, tilt for Catch. Tap to hatch remains available. |
| Digital Crown / handGestureShortcut | Home petting, Catch steering and perk tilt/scroll. Double Tap for Hatch/Care and Catch on supported watches. Keep explicit buttons, no accidental feeding from scrolling. |
| WKInterfaceDevice | Action patterns, affinity-based hatch signature, click/rise/success tally. [Core Haptics engine](https://developer.apple.com/documentation/corehaptics/chhapticengine) lacks watchOS support. No custom amplitude or phone buzz during watch play. |
| AVAudioPlayer | Three optional ascending mono chimes. No spatial audio: a single watch speaker cannot convey the intended positioning and headphones must not be required. |
| SwiftUI Canvas / SpriteKit | Canvas ink, moving scanlines, particles, foil edges, sprite keyframes and score transitions. No second SpriteKit scene graph, GPU shader pipeline or extra render clock. |
| WidgetKit / Smart Stack | Circular, corner, rectangular, inline and interactive care. Relevance prioritizes care needs. Skip [ActivityKit](https://developer.apple.com/documentation/activitykit/activity) Live Activities: watch does not originate them and no phone-started session exists to mirror. |
| Always-On | Static home, egg concealment, dim-aware effects. Test other pushed screens separately. |
| UserNotifications | More > Pet alerts opts in to evening check-in, discoveries and evolution. Open or defer one hour. No server pushes. |
| App Intents / Siri / Shortcuts | Shared feed, clean and play intents with application-name phrases. Invalid states throw instead of reporting success. Verify app/extension discovery and handoff. |
| WatchConnectivity | Latest application context plus reachable messages, activation replay and timestamp ordering. No matchmaking, remote backup or live health stream. |
| Persistence | Keep Codable App Group defaults for one watch-owned save shared with widget. Skip SwiftData migration without a relational use case. No CloudKit: avoid moving health-derived progress off the pair or introducing unresolved multi-writer conflicts. |
| Background tasks | Budgeted watch refresh for decay and widget changes, not polling Health in the background. No promise of exact intervals. |
| StoreKit 2 | Verified non-consumables, restore, deferred transaction updates and revocation. Products and local test catalog still need owner configuration. |
