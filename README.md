# WatchPet

Digimon-style pet for Apple Watch: raise it, hatch it, evolve it, fight wild monsters.

## What is in the app

- Pet field, shake-to-hatch eggs, Digital Crown petting, items and equipment, cosmetics, complications, IAP, iPhone companion.
- **Battle runs** (Fight button): 3 waves of wild monsters, pick 1 of 3 perks between waves, chest at the end.
  - Damage is `chips x mult`: chips = move power scaled by the attacker's stat, mult = combo + crit + type advantage + perks.
  - Affinity ring (x1.5 on advantage): SPEED > POWER > MIND > CHARM > SPEED. Every species carries an `affinity` tag.
  - Cost is HP: runs use the pet's real persisted HP (regen over time, sleep heals). Below 25% HP you cannot start one.
  - Rewards go through the existing systems: coins and item drops via `ItemManager`, stat gains via `recordBattleResult`.
- 10 fight-only wild monsters (tiers 1-4, bosses Magmaw and Voidwyrm) discovered through fighting, shown in the Compendium.
- `Support/Theme.swift`: `Responsive` / `Metrics` scale every screen from a 170x190pt reference (38mm to 49mm Ultra), `FitScroll` falls back to Crown scrolling.
- `Support/FX.swift`: particles, floating numbers, screen shake, flashes, haptics, pop / lunge / sway modifiers.

Only the battle screens use the new responsive layer so far. The rest of the app still uses fixed point layouts.

## Tools

```bash
python Tools/build_assets.py [--preview out.png] [--all-sprites]
```

Needs Pillow. Merges the wild roster into `Assets/EvolutionData.json` (the hand-made roster is untouched apart from an `affinity` tag) and writes generated 24x24 sprites to `Sprites.xcassets` (`<id>_0, _1, _happy, _attack, _sleep`).
`PixelSpriteView` already prefers a PNG named `<spritePrefix>_<frame>` over its code-drawn registry, so hand-made or Blender art can replace any sprite by dropping in a PNG with the same name.
`Tools/roster.py` also holds a 38-species draft (4 baby / 8 adult / 16 elder / 10 wild) for when the tree grows. `--all-sprites` generates art for all of it.

## Xcode checklist after pulling

1. Add `Sprites.xcassets` to the watch target (and the widget target if the complication should show wild sprites).
2. Add the new files to the watch target: `Support/Theme.swift`, `Support/FX.swift`, `Models/Perk.swift`, `Views/SpriteBox.swift`.
3. `Models/Species.swift` is shared with the widget target and now also declares `Stage`, `Affinity`, `MoveKind`.
4. `MaxHP` now includes a stage bonus (+20 / +35 / +60). Existing saves keep their HP ratio.

## Status

The code in this branch was written without a Swift toolchain. It parses, but has not been compiled. Expect a few compile fixes on the first build.
Battle numbers were tuned with a Python simulation of the same formulas: babies 20-60% run clears, children 60-95%, adults 50-95%, depending on affinity.
