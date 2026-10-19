# WatchPet

Digimon-style pet for Apple Watch: raise it, hatch it, evolve it, fight wild monsters.

## Roster (38)

| Stage | Count | Notes |
|---|---|---|
| Baby | 4 | Flameling, Sproutling, Sparky, Shady |
| Child | 8 | the original four plus Cindercat, Thornback, Bytebun, Gloomkit |
| Adult | 16 | the original four plus twelve cross-branches (Emberwyrm, Bloomqueen, Nexus, Duskreaper, Phoenyx, Magmadon, Briarlord, Elderoak, Mechabun, Glitchking, Nightfox, Umbraxis) |
| Wild | 10 | fight-only, tiers 1-4, bosses Magmaw and Voidwyrm |

Four elemental themes (fire, nature, tech, shadow). Every species has an `affinity` for the battle ring.
New branches are earned through attributes (steps, wins, wisdom, cuteness, cleanliness), the original paths stay as the fallback.
The 16 new forms and the 10 wilds use generated 24x24 sprites, the original 12 keep their hand-made art.

## What is in the app

- Pet field, shake-to-hatch eggs, Digital Crown petting, items and equipment, cosmetics, complications, IAP, iPhone companion.
- **Battle runs** (Fight button): 3 waves of wild monsters, pick 1 of 3 perks between waves, chest at the end.
  - Damage is `chips x mult`: chips = move power scaled by the attacker's stat, mult = combo + crit + type advantage + perks.
  - Affinity ring (x1.5 on advantage): SPEED > POWER > MIND > CHARM > SPEED.
  - Cost is HP: runs use the pet's persisted HP (regen over time, sleep heals). Below 25% HP you cannot start one.
  - Rewards go through the existing systems: coins and item drops via `ItemManager`, stat gains via `recordBattleResult`.

## Game feel

`Support/FX.swift` is the shared effects stage (`FXCenter`, drawn by `FXLayer` / `FXOverlay`): pixel particles, floating numbers, screen shake, full-screen flashes, haptics, plus `.juice`, `.lunge`, `.sway`, `.popIn` modifiers.

| Moment | Effects |
|---|---|
| Battle hit | chips x mult tally, hit-stop, white flash on the target, screen shake, floating damage, impact burst, haptics, crit gold flash |
| Wave win / chest | coin burst, perk cards sway in, chest shakes with rising haptics then flash + confetti |
| Care action | stat-coloured burst, floating "+N", screen tint, card pops |
| Any stat jump on the pet screen | floating "+N" with sparkles |
| Egg shake | screen jolt, dust, "CRACK!" |
| Hatch / evolve | white-out, confetti, fanfare haptic |
| Sickness / cure | shake + floating text, sparkles |
| Shop | coin burst per purchase, confetti on the daily gift |

## Responsive layout

- New battle screens use `Responsive` / `Metrics` (scaled sizes, `FitScroll` falls back to Crown scrolling).
- Existing hand-laid screens (pet screen, care menu) use `.watchFit()`: content is laid out in `screen / scale` and scaled back, so it fills any watch from 38mm to 49mm Ultra without overflowing.
- Scroll-based screens (Stats, Shop, Items) already flow with the screen width.

## Tools

```bash
python Tools/build_assets.py [--preview out.png] [--all-sprites]
```

Needs Pillow. Re-runnable. It
- merges the 10 wild monsters and the 16 new forms (`Tools/lines.py`) into `Assets/EvolutionData.json`, adds their evolution edges, validates the tree (4 / 8 / 16 / 10, nothing unreachable),
- writes generated sprites to `Sprites.xcassets` (`<id>_0, _1, _happy, _attack, _sleep`),
- regenerates the species list in the iPhone compendium between the `GENERATED` markers in `WatchPet iOS/ContentView.swift`.

`PixelSpriteView` prefers a PNG named `<spritePrefix>_<frame>` over its code-drawn registry, so hand-made or Blender art can replace any sprite by dropping in a PNG with the same name.
`Tools/roster.py` also keeps an older 38-species draft for reference.

## Xcode checklist after pulling

1. Add `Sprites.xcassets` to the watch target (and the widget target if the complication should show the new sprites).
2. Add the new files to the watch target: `Support/Theme.swift`, `Support/FX.swift`, `Models/Perk.swift`, `Views/SpriteBox.swift`.
3. `Models/Species.swift` is shared with the widget target and now also declares `Stage`, `Affinity`, `MoveKind`.
4. `maxHP` now includes a stage bonus (+20 / +35 / +60). Existing saves keep their HP ratio.

## Status

Written without a Swift toolchain. It parses, but has not been compiled. Expect a few compile fixes on the first build.
Battle numbers were tuned with a Python simulation of the same formulas: babies 20-60% run clears, children 60-95%, adults 50-95%, depending on affinity.
