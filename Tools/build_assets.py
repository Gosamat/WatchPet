"""Grow the roster and generate sprites. Safe to re-run.

- The four hand-made baby/child/adult lines in EvolutionData.json keep their data.
  They only get an `affinity` tag.
- lines.py adds 4 children + 12 adults (a 4 / 8 / 16 tree) with their evolution edges.
- roster.py supplies the 10 fight-only wild monsters (stage 3).
- The iPhone compendium list in ContentView.swift is regenerated between GENERATED markers.

usage:
    python Tools/build_assets.py [--preview OUT.png] [--all-sprites]

--all-sprites also writes PNGs for the 38-species draft in roster.py.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import lines  # noqa: E402
import roster  # noqa: E402
import sprites  # noqa: E402
from PIL import Image  # noqa: E402

ROOT = os.path.dirname(HERE)
APP = os.path.join(ROOT, "WatchPet WatchKit App")
JSON_PATH = os.path.join(APP, "Assets", "EvolutionData.json")
CATALOG = os.path.join(APP, "Sprites.xcassets")
IOS_VIEW = os.path.join(ROOT, "WatchPet iOS", "ContentView.swift")

# affinity per hand-made species (line colour theme -> battle ring)
AFFINITY = {
    "baby_flame": "combat", "child_dragon": "combat", "adult_inferno": "combat",
    "baby_sprout": "cuteness", "child_flora": "cuteness", "adult_gaia": "cuteness",
    "baby_spark": "athleticism", "child_circuit": "athleticism", "adult_voltron": "athleticism",
    "baby_shadow": "wisdom", "child_phantom": "wisdom", "adult_eclipse": "wisdom",
}

# Wild move ladders, tuned to the scale of the hand-made roster (Tackle 10 ... Dragon Rage 50).
WILD_LADDER = {
    "athleticism": [("zip_dash", "Zip Dash", 9, 100), ("sprint", "Sprint", 16, 92),
                    ("swift_kick", "Swift Kick", 26, 88), ("lightning", "Lightning Rush", 36, 80)],
    "combat":      [("scratch", "Scratch", 9, 100), ("bite", "Bite", 17, 90),
                    ("blazing", "Blazing Fist", 28, 84), ("crush", "Crushing Blow", 38, 76)],
    "cuteness":    [("charm", "Charm", 9, 100), ("cute_eyes", "Cute Eyes", 16, 95),
                    ("fluff_slam", "Fluff Slam", 26, 88), ("adorable", "Adorable Rage", 36, 80)],
    "wisdom":      [("insight", "Insight", 9, 100), ("psybeam", "Psybeam", 17, 92),
                    ("mind_blast", "Mind Blast", 27, 86), ("cosmic", "Cosmic Ray", 37, 78)],
}
TACKLE = ("tackle", "Tackle", 10, 95, "combat")

# id -> (hp, main stat, tier, boss)
WILD_STATS = {
    "slimeko":    (38, 15, 1, False),
    "gloomling":  (36, 16, 1, False),
    "zapbat":     (34, 17, 1, False),
    "mossback":   (66, 28, 2, False),
    "rattlebone": (60, 30, 2, False),
    "fungoro":    (64, 27, 2, False),
    "cragpup":    (70, 31, 2, False),
    "wispurr":    (100, 42, 3, False),
    "magmaw":     (130, 48, 3, True),
    "voidwyrm":   (170, 60, 4, True),
}

EMOJI = {
    "baby_flame": "🔥", "baby_sprout": "🌱", "baby_spark": "⚡️", "baby_shadow": "👁",
    "child_dragon": "🐉", "child_flora": "🌿", "child_circuit": "🤖", "child_phantom": "👻",
    "adult_inferno": "🌋", "adult_gaia": "🌳", "adult_voltron": "⚙️", "adult_eclipse": "🌑",
    "child_ember": "🐈", "child_thorn": "🐗", "child_bytebun": "🐰", "child_gloomkit": "🐱",
    "adult_wyrm": "🐍", "adult_bloom": "🌸", "adult_nexus": "💠", "adult_reaper": "💀",
    "adult_phoenix": "🦅", "adult_magma": "🪨", "adult_briar": "🌵", "adult_elderoak": "🌲",
    "adult_mecha": "🦾", "adult_glitch": "👾", "adult_nightmare": "🦊", "adult_umbra": "🕳️",
    "slimeko": "🟢", "gloomling": "🌚", "zapbat": "🦇", "mossback": "🐢", "rattlebone": "☠️",
    "fungoro": "🍄", "cragpup": "🐕", "wispurr": "😸", "magmaw": "🌋", "voidwyrm": "🐲",
}


def mv(entry, aff):
    mid, name, power, acc = entry[:4]
    return {"id": mid, "name": name, "basePower": power, "accuracy": acc, "attributeBoost": aff}


def wild_moves(aff, tier):
    L = WILD_LADDER[aff]
    if tier <= 1:
        return [mv(L[0], aff), mv(TACKLE, "combat")]
    if tier == 2:
        return [mv(L[0], aff), mv(L[1], aff), mv(TACKLE, "combat")]
    if tier == 3:
        return [mv(L[1], aff), mv(L[2], aff), mv(L[0], aff)]
    return [mv(L[1], aff), mv(L[2], aff), mv(L[3], aff), mv(L[0], aff)]


def wild_species():
    out = []
    for s in roster.S:
        if s["stage"] != 3:
            continue
        hp, power, tier, boss = WILD_STATS[s["id"]]
        out.append({
            "id": s["id"], "name": s["name"], "stage": 3, "spritePrefix": s["id"], "frameCount": 2,
            "description": s["desc"], "moves": wild_moves(s["aff"], tier),
            "affinity": s["aff"], "color": s["color"], "hp": hp, "power": power, "tier": tier, "boss": boss,
        })
    return out


def line_species():
    return [{
        "id": s["id"], "name": s["name"], "stage": s["stage"], "spritePrefix": s["id"], "frameCount": 2,
        "description": s["desc"], "moves": lines.moves_for(s), "affinity": s["aff"], "color": s["color"],
    } for s in lines.NEW]


def patch_json():
    with open(JSON_PATH, encoding="utf-8") as f:
        data = json.load(f)
    drop = lines.NEW_IDS
    species = [s for s in data["species"] if s.get("stage") != 3 and s["id"] not in drop]
    for s in species:
        if s["id"] in AFFINITY:
            s["affinity"] = AFFINITY[s["id"]]
    data["species"] = species + line_species() + wild_species()
    mine = {(p["fromSpeciesID"], p["toSpeciesID"]) for p in lines.PATHS}
    keep = [p for p in data["paths"]
            if p["fromSpeciesID"] not in drop and p["toSpeciesID"] not in drop
            and (p["fromSpeciesID"], p["toSpeciesID"]) not in mine]
    data["paths"] = keep + lines.PATHS
    with open(JSON_PATH, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")
    return data


def swift_str(t):
    return t.replace("\\", "\\\\").replace('"', '\\"')


def patch_ios(data):
    with open(IOS_VIEW, encoding="utf-8") as f:
        src = f.read()
    rows = []
    for sp in sorted(data["species"], key=lambda x: (x["stage"], x["id"])):
        moves = ", ".join('("%s", %d)' % (swift_str(m["name"]), m["basePower"])
                          for m in sp["moves"] if m["basePower"] > 0)
        rows.append('    .init(id: "%s", name: "%s", stage: %d,\n          description: "%s",\n          moves: [%s]),'
                    % (sp["id"], swift_str(sp["name"]), sp["stage"], swift_str(sp["description"]), moves))
    species_block = ("// BEGIN GENERATED SPECIES (Tools/build_assets.py)\n"
                     "private let allSpecies: [PhoneSpecies] = [\n" + "\n".join(rows) +
                     "\n]\n// END GENERATED SPECIES")
    cases = "\n".join('        case "%s": return "%s"' % (k, v) for k, v in EMOJI.items())
    emoji_block = ("// BEGIN GENERATED EMOJI\n    private var speciesEmoji: String {\n        switch species.id {\n"
                   + cases + '\n        default:              return "❓"\n        }\n    }\n    // END GENERATED EMOJI')

    if "// BEGIN GENERATED SPECIES" in src:
        src = re.sub(r"// BEGIN GENERATED SPECIES.*?// END GENERATED SPECIES", lambda m: species_block, src, flags=re.S)
        src = re.sub(r"// BEGIN GENERATED EMOJI.*?// END GENERATED EMOJI", lambda m: emoji_block, src, flags=re.S)
    else:
        src, n1 = re.subn(r"private let allSpecies: \[PhoneSpecies\] = \[.*?\n\]\n",
                          lambda m: species_block + "\n", src, count=1, flags=re.S)
        src, n2 = re.subn(r"    private var speciesEmoji: String \{.*?\n    \}\n",
                          lambda m: emoji_block + "\n", src, count=1, flags=re.S)
        assert n1 == 1 and n2 == 1, (n1, n2)

    # stage-indexed arrays and the grid learn about the wild tier
    src = src.replace("ForEach(0..<3) { stage in", "ForEach(0..<4) { stage in")
    src = src.replace('["Baby Forms", "Child Forms", "Adult Forms"][stage]',
                      '["Baby Forms", "Child Forms", "Adult Forms", "Wild Monsters"][stage]')
    src = src.replace('["Baby", "Child", "Adult"][species.stage]',
                      '["Baby", "Child", "Adult", "Wild"][min(species.stage, 3)]')
    src = src.replace("[Color.neonGreen, Color.accentBlue, Color.accentViolet][species.stage]",
                      "[Color.neonGreen, Color.accentBlue, Color.accentViolet, Color.orange][min(species.stage, 3)]")
    with open(IOS_VIEW, "w", encoding="utf-8", newline="\n") as f:
        f.write(src)


def write_sprites(ids):
    os.makedirs(CATALOG, exist_ok=True)
    with open(os.path.join(CATALOG, "Contents.json"), "w") as f:
        json.dump({"info": {"author": "xcode", "version": 1}}, f, indent=2)
    ids = set(ids) | lines.NEW_IDS
    sheets = {}
    for s in list(roster.S) + lines.NEW:
        if s["id"] not in ids:
            continue
        imgs = sprites.sprite_set(s)
        sheets[s["id"]] = imgs
        for key, img in imgs.items():
            name = "%s_%s" % (s["id"], key)
            d = os.path.join(CATALOG, name + ".imageset")
            os.makedirs(d, exist_ok=True)
            img.save(os.path.join(d, name + ".png"))
            with open(os.path.join(d, "Contents.json"), "w") as f:
                json.dump({
                    "images": [{"filename": name + ".png", "idiom": "universal", "scale": "1x"}],
                    "info": {"author": "xcode", "version": 1},
                }, f, indent=2)
    return sheets


def preview(sheets, path, zoom=5):
    ids = list(sheets)
    cols = 8
    cell = sprites.W * zoom + 8
    rows = (len(ids) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell, rows * cell), (30, 24, 50, 255))
    for i, sid in enumerate(ids):
        im = sheets[sid]["0"].resize((sprites.W * zoom, sprites.H * zoom), Image.NEAREST)
        sheet.alpha_composite(im, ((i % cols) * cell + 4, (i // cols) * cell + 4))
    sheet.convert("RGB").save(path)


def check_tree(data):
    species = {s["id"]: s for s in data["species"]}
    count = {i: sum(1 for s in species.values() if s["stage"] == i) for i in range(4)}
    assert count == {0: 4, 1: 8, 2: 16, 3: 10}, count
    reach = {p["toSpeciesID"] for p in data["paths"]}
    for s in species.values():
        if s["stage"] in (1, 2):
            assert s["id"] in reach, "unreachable: " + s["id"]
        if s["stage"] in (0, 1):
            assert any(p["fromSpeciesID"] == s["id"] for p in data["paths"]), "dead end: " + s["id"]
    return count


def main():
    roster.check()
    data = patch_json()
    count = check_tree(data)
    patch_ios(data)
    ids = {s["id"] for s in roster.S} if "--all-sprites" in sys.argv else set(WILD_STATS)
    sheets = write_sprites(ids)
    print("tree", count, "| paths:", len(data["paths"]), "| sprites written:", len(sheets))
    if "--preview" in sys.argv:
        preview(sheets, sys.argv[sys.argv.index("--preview") + 1])


if __name__ == "__main__":
    main()
