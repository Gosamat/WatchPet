# WatchPet

Digimon-style pet for Apple Watch. Raise a baby, evolve it through 3 stages, fight wild monsters in short roguelite runs.

## Roster (38)

| Stage | Count | Notes |
|---|---|---|
| Baby | 4 | one per affinity: SPEED / POWER / CHARM / MIND |
| Adult | 8 | each baby splits in two by how you raise it |
| Elder | 16 | each adult splits in two |
| Wild | 10 | fight-only, tiers 1-4, two bosses (Magmaw, Voidwyrm) |

Affinity ring (x1.5 damage on advantage): SPEED > POWER > MIND > CHARM > SPEED.
Every node has a default path (time + decent happiness) and a special path (attributes, steps, wins, cleanliness).
Specials win when satisfied at the moment the time gate opens, so care shapes the form.

## Loop

- Care: feed, clean (tap piles on the floor too), sleep, medicine, cake, vitamin. Refused actions say why. No spam.
- Play: 3-round timing game.
- Fight: spend a ticket (+1 per 500 steps or per hour, max 5). Three waves, pick 1 of 3 perks between waves, chest at the end.
  Damage is Balatro-style: chips x mult = damage. Combo, crits, type advantage and perks all feed mult.
- Coins buy care items. Dex tracks every form raised or beaten.
- Elders can retire after 24h: new egg, legacy attributes, Dex and coins kept.
- Local notifications: hungry, mess, evolution close, "misses you".

## Layout

- `WatchPet WatchKit App/` watch app (Models, ViewModels, Views, Managers, Support, Complication)
- `WatchPet iOS/` companion (multiplayer is still a skeleton, not wired to the watch)
- `Tools/` roster + procedural sprite generator

`Support/Theme.swift` holds `Responsive` / `Metrics`: every screen measures the space it is given and scales from a 170x190pt reference (38mm to 49mm Ultra). `FitScroll` falls back to Crown scrolling if content cannot fit.
`Support/FX.swift` holds the juice: particles, floating numbers, screen shake, flashes, haptics, squash/pop/lunge/sway modifiers.

## Regenerating data and art

```bash
python Tools/build_assets.py --preview roster.png
```

Needs Pillow. Writes `Assets/EvolutionData.json` and `Sprites.xcassets` (5 PNGs per species: `_0`, `_1`, `_happy`, `_attack`, `_sleep`, 24x24).
To replace art with Blender or hand-drawn sprites, drop PNGs with the same names into the catalog. Swift only needs the names.

## Xcode integration checklist

1. Add every new `.swift` file to the watch app target (Support/, Models/Perk.swift, Views/HatchView, DexView, ShopView, PlayGameView, Managers/NotificationManager).
2. Add `Sprites.xcassets` to the watch app target. Also add it to the widget target if the complication should show sprites.
3. Replace `Assets/EvolutionData.json` (same target membership as before).
4. Models/*.swift, PersistenceManager and EvolutionTree are shared with the widget target. `Perk.swift` and everything under Views/ and Support/ are watch-only.
5. Old saves are kept. Pets from the old 6-species roster show the egg picker once, coins/dex/lifetime stats survive.
6. DEBUG builds have `+6h` / `+24h` buttons in Stats to test evolution.

## Status

Written without a Swift toolchain (Windows). Syntax is parse-checked, types and previews are not. Expect a few compile fixes on first build.
Battle balance was tuned with a Python simulation of the same formulas (4-7 turns per fight, babies ~45% run clears, adults ~60-95%, elders ~45-80% depending on affinity).
