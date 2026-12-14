# Owner verification list

Nothing on this branch was compiled in Xcode or run on a device. Only `Models/` logic was tested (37 XCTest cases, Windows, `Tools/swift-test.ps1`). Check each item below on a Mac and a real watch.

## Pre-release legal check

- [ ] Obtain and record trademark/legal review for DIALSPROUT and Dial Sprout in launch territories, including [existing commercial use](NAMING.md) at dialsprout.com and software, games and entertainment classes 9, 28 and 41. Confirm App Store Connect name availability before promotion or submission. Owner approval is not legal clearance. Use only owner-controlled support and privacy URLs.

## Build

- [ ] Whole project compiles under Xcode 26. Confirm generated watch target includes `Support/PixelTabs.swift`, `Support/ItemIcons.swift`, `Models/DailyCheckIn.swift`, `Views/RunAwayView.swift`.
- [ ] `PetViewModel.swift` now imports WatchKit (for `WKApplication`). Confirm no ambiguity.
- [ ] `PaywallView` uses the two-parameter `onChange(of:) { _, new in }`, needs watchOS 10+. Check the deployment target.
- [ ] `VirtualPet.swift` is shared with the widget target. It gained `DecayCarry`, `decayCarry` and `newEgg`. Confirm the widget still builds.
- [ ] `Package.swift` is for tests only. Make sure Xcode does not try to treat it as the app.

## Behaviour changes (game logic, unit tested)

- [ ] **Decay now works as designed.** The old code truncated every call to whole points and then moved the clock forward, so most decay was lost when the app was opened often. Now fractions are banked. Check a normal day still feels fair (hunger -5/h, happiness -3/h, cleanliness -2/h; sick x1.5). Tune in `VirtualPet.applyDecay` if too harsh.
- [ ] Sickness: counts whole hours spent dirty (cleanliness under 20), not app opens.
- [ ] HP regen: 2 HP/hour with carry, no free point per open.
- [ ] Old saves still load (`decayCarry` optional). Test with a save from a previous build.
- [ ] Daily check-in: once per calendar day, stored under `dailyCheckIn_v1`. Test across midnight and a timezone change.
- [ ] Free food counter shows the real remaining count after midnight.
- [ ] **New games start as an egg** (random baby species) and need shaking to hatch, as the README says. Before, new games skipped the egg. DEBUG builds still skip the egg. Decision recorded in the vault, change in `PetViewModel.freshEgg` if unwanted.
- [ ] **Run-away flow**: after 7+ days away (or a clock jump of 7+ days) the new `RunAwayView` covers the home screen. "NEW EGG" keeps the compendium and resets everything else. Test by changing the watch/simulator clock. Before, this state was a dead end.

## UI (never seen on a device)

- [ ] Items, Shop (Daily, Coins, Packs), Stats (4 pages), Paywall, Run-away: layout on 40/41mm and 49mm, text truncation, scrolling, Digital Crown, always-on.
- [ ] `PixelTabs` tap targets (22pt high) on the smallest watch.
- [ ] Item icons: category/ID mapping in `ItemIcons.swift` is my choice. Confirm icons are readable.
- [ ] Stats themes page shows the StoreKit price, or a lock icon while products load. Themes are bought in Shop > Packs. The old text said "Buy more on iPhone", which was not wired to anything. Confirm that is how you want it.
- [ ] Paywall: price shows "LOADING PRICE..." and the button is disabled until StoreKit returns the product. Test with offline and with a `.storekit` file.
- [ ] Check remaining `ItemTemplate.emoji`, daily and chest reward text. iPhone compendium now uses shared sprites.

## Release (cannot be done by an agent)

- [ ] `PrivacyInfo.xcprivacy`: added at `WatchPet WatchKit App/`. Add to watch, widget and iOS targets. Reason codes CA92.1 (own defaults) and 1C8F.1 (app group). Run Xcode privacy report to confirm.
- [ ] Info.plist purpose strings, HealthKit and Workout processing capabilities, signing, App Group on all targets.
- [ ] IAP products in App Store Connect and a local `.storekit` file. Paywall copy claims: evolve into every form, full arena progression, complete compendium, one-time purchase. Confirm these match what the unlock really gates.
- [ ] The paywall blocks the first evolution. Reviewer must be able to buy in sandbox. Add review notes.
- [ ] Verify generated sizes from both new AppIcon catalogs, screenshots, privacy policy URL, age rating, DSA trader status.

## Launch polish

- [ ] Follow [launch gates](LAUNCH_CHECKLIST.md) in Release. Inspect `CFBundleDisplayName` in all three built plists. Confirm DIALSPROUT on phone, watch and widget gallery, unchanged signing IDs, retained saves and purchases after upgrade. Check generic evolution notification and Siri intent descriptions.
- [ ] Share `Views/PixelSpriteView.swift` and `Sprites.xcassets` with iPhone and widget. Verify Home navigation, VO meters, reduced sprite motion, every widget slot, egg masking on wrist down and in widgets, and disabled care states.
- [ ] Test phone empty sync, cards/detail, run-away guidance, Settings version and HTTPS `PrivacyPolicyURL` key. Confirm watch checkout path, missing-price retry, unlock and restore. Check [store draft](APPSTORE.md) against release behavior.

## Pocket Rally and feedback (not tested on Apple hardware)

- [ ] Include `RingRally.swift`, `ScoreCue.swift` and three `Assets/score*.wav` files in watch app only. In Release deny Motion and use Hatch. Relaunch halfway, check progress survives. Repeat with shaking, egg tap and supported Double Tap. Confirm no more accelerometer hatches once active.
- [ ] Feed, play and sleep from Care, close immediately and inspect crumbs, hop and nap. Load a sick pet and check subdued posture. Buy or restore, tap Evolve once, check 600 ms anticipation then tap twice to hatch. Try Later and interrupt mid-charge.
- [ ] Open Today with completed rings. Claim in different orders, tap twice, dismiss the card and check totals 10/30/60. Check coins unchanged from original payouts, sleep excluded, foil only at 60. Kill/reopen and cross local midnight with Today visible. Yesterday's readings must not pay again.
- [ ] Turn on Score sounds under Today. Compare each claim and arena chips/multiplier/impact with sound off, Bluetooth disconnected, other audio playing, silent mode and haptics disabled. No loud override, stuck playback or trailing effects after abandoning a battle.
- [ ] Win a wave. Rotate Crown to all three cards on small and large screens. Check highlight follows, tap to choose once, press then drag away to cancel, Home happiness unchanged. Check boss and rare item edges without obscured labels. Repeat with Reduce Motion, wrist down and VoiceOver. Profile 10 minutes with Instruments Energy Log.

## Platform sign-off

On a Mac with Xcode 26 and XcodeGen, run from repository root:

```sh
xcodegen generate
xcodebuild -project WatchPet.xcodeproj -scheme PetWatch -configuration Release -destination 'generic/platform=watchOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project WatchPet.xcodeproj -scheme Companion -configuration Release -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

- [ ] Inspect target memberships, deployment versions, generated plists and embedded watch app/widget. Set actual team, IDs, `PET_PRIVACY_URL`, watch HealthKit and workout processing, shared watch/widget group. Archive signed Companion, validate and generate privacy report. Inspect both policy links, launch background, version and App Shortcuts extraction log.
- [ ] Fresh install: deny Health and Motion separately. Hatch via taps, perform care, open Today, confirm no false reward. Grant Health via Settings, reopen, walk through 200 steps over multiple refreshes, verify speed once, no repeated gains after relaunch. Cross midnight. Compare overlapping sleep sources in Health with Today. For a trail find, Skip or collect once, or visit arena. Verify no alert over active battle.
- [ ] Start a walk, lower wrist, return, finish after one minute. Compare Health workout, duration, distance, calories and zones. Repeat with running, denied writes and interrupted session. Check no orphan session, double reward or reward after save failure. Confirm cadence still works back on Home.
- [ ] End training from outside DIALSPROUT during startup and during tracking. Expect an error, stopped timer, no payout and an available restart. Restart immediately. Late callbacks must not cancel the new workout or advance its timer. Finish normally and verify one saved workout and one reward.
- [ ] More > Pet alerts: no launch prompt, enable and accept. Near 18:00 local time verify one evening alert, tap In one hour and check one follow-up. Open pet, disable alerts and verify cancellation. Reinstall and deny alerts, expect settings guidance. Verify evolution and new-species alerts only while enabled.
- [ ] On the watch use Shortcuts and Siri with “Feed my pet in DIALSPROUT”, “Play with my pet in DIALSPROUT” and “Clean my pet in DIALSPROUT”. Repeat via Smart Stack. Check one state change, no care during eggs/run-away, relaunch persists, widget and paired phone agree. Trigger background refresh after a widget action, verify no rollback.
- [ ] Close phone app, save on watch with phone offline, reconnect and reopen phone. Verify latest context, timestamp and no old message rollback. Switch paired watches and check old pet clears. Inspect payload in debugger: no step, heart rate, sleep or workout fields. Use a disposable simulator to remove roster from a test bundle or corrupt save data, verify error and original bytes unchanged.
- [ ] Sandbox: approve a pending transaction outside the app. Verify unlock without repurchase. Revoke theme, check fallback and lock. Revoke Full Game before confirmation, verify evolution blocked. Disable store network and check restore feedback. Try an empty catalog, reinstall and restore using same sandbox account.

## Review fixes (Codex review on PR 1, both in code that predates this branch)

- [ ] Daily rings: `DailyManager.rollover()` now also runs when the app becomes active, so keeping the app alive past midnight no longer blocks today's claims. Test across midnight.
- [ ] Battle: backing out mid-animation no longer lets the pending AI turn or wave end run (`finished` checked after each await in `BattleViewModel`). Test by leaving a battle during a move animation, HP and coins must match the abandon result.
