# App Store draft | English

**Name:** TOKIBOO. **Subtitle:** A pixel pet on your wrist

**Internal draft only.** [Exact name conflict with another game](NAMING.md).
Resolve before submission or promotion.

**Keywords:** virtual,creature,hatch,raise,evolve,monster,battle,steps,fitness,companion,retro,egg,care

## Description

What's inside your TOKIBOO egg? Tap the egg or gently shake your wrist to meet your new companion.

Feed your pet, clean its habitat and turn the Digital Crown to give it some attention. As your pet grows, the way you care for it and train it helps decide what it becomes.

Take a walk together. With permission, your pet can jog along to your pace. Check your activity rings for rewards or start a training session to see your heart rate while you move.

Ready for a challenge? Take on wild creatures in three waves. Pick a perk between rounds and see how far your pet can go. On iPhone, open the compendium to revisit discoveries and compare moves.

Play on Apple Watch. The iPhone app is a companion. The first evolution requires a one-time Full Game purchase. Optional themes are sold separately on the watch.

## Capture order

Use actual Release UI, clean test data, consistent time and matching device
size within each set. Check [current slot requirements](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)
at upload. No simulated health readings, production personal data or Blender
art in place of gameplay. Capture alternate accessible sizes separately for QA.

| Set | Frame | What must be legible |
|---|---|---|
| Watch | 1. Home after hatch | Sparky, needs and action dock, no overlay |
| Watch | 2. Care | Food choice and changing fullness |
| Watch | 3. Today | Rings and an available reward, with consent |
| Watch | 4. Battle | Wild opponent, HP and move choice |
| Watch | 5. Evolution | Actual new form with “Full Game purchase required” caption |
| iPhone | 1. Compendium | Synced portraits, unknown cards and progress |
| iPhone | 2. Detail | Discovered wild creature and move powers |
| iPhone | 3. Settings | Paired watch status, no personal identifiers |

## Review notes to finalize after TestFlight

Install both targets and launch on the watch first. Tap Hatch repeatedly
or gently shake the wrist. Open Care to feed. For a direct sandbox purchase after
hatching use More > Shop > Packs, choose Full Game (`com.watchpet.fullgame`).
Restore Purchases is below products. First baby-to-child evolution is gated.
Supply tested real-time evolution prerequisites and a reviewer-accessible
path before submission. DEBUG skips the gate and is not evidence.

Train uses a workout session and saves to Health. Today uses activity and sleep
for in-game rewards. Open iPhone Compendium after a watch save. Do not
advertise multiplayer, cloud backup, medical benefits or phone checkout.
Confirm denial behavior before claiming any permission is optional for play.

**Submission blockers:** name clearance and reservation, support and privacy URLs, iPhone
`PrivacyPolicyURL` HTTPS Info.plist value, in-app policy access on watch,
age rating, export compliance, EU trader status, data disclosures, localized
IAP listings and review screenshots. Verify theme branding rights before
using third-party console names. See [launch gates](LAUNCH_CHECKLIST.md).
