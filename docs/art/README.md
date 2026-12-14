# DIALSPROUT pixel reliefs

Two studio sheets: [starters](starters.png) and [showcase](showcase.png).
Posters: [Hatch Day](hatch-day.png) and [one fire path](fire-line.png).
Internal marketing illustrations, not screenshots. Hold publication for
[name clearance](../NAMING.md). Labels read `PET_DISPLAY_NAME` from
`Config/Brand.xcconfig` on regeneration. Sparky icons stay text-free at watch size.

Open any matching `src/*.blend` in Blender 3.6 and render the active camera.
Meshes and materials are embedded. To regenerate from the current game art,
run from the repository root with Pillow and Blender 3.6:

```powershell
python docs\art\src\prepare.py
& 'C:\Program Files\Blender Foundation\Blender 3.6\blender.exe' -b --factory-startup --python-exit-code 1 -P docs\art\src\render.py
```

Preparation checks both idle frames, generated pose filenames and icon entries,
writes both Sparky app icons and stages an audit contact sheet and sprite data
in `%TEMP%\dragonfish-1b853b5f`. Run Blender with `-- --proof` appended for
512px drafts there instead of overwriting the four sources and 2160px PNGs.
Use an isolated background process only. The script resets scenes between shots.
