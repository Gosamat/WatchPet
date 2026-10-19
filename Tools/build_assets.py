"""Merge fight-only wild monsters into EvolutionData.json and generate their sprites.

The hand-made roster in EvolutionData.json (baby/child/adult lines) is never touched except for
an `affinity` tag on each species. Wild monsters (stage 3) are replaced on every run, so this
script is safe to re-run.

usage:
    python Tools/build_assets.py [--preview OUT.png] [--all-sprites]

--all-sprites also writes PNGs for the full 38-species draft roster in roster.py
(useful when expanding the tree to 4 / 8 / 16).
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import roster  # noqa: E402
import sprites  # noqa: E402
from PIL import Image  # noqa: E402

ROOT = os.path.dirname(HERE)
APP = os.path.join(ROOT, "WatchPet WatchKit App")
JSON_PATH = os.path.join(APP, "Assets", "EvolutionData.json")
CATALOG = os.path.join(APP, "Sprites.xcassets")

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


def mv(entry, aff):
    mid, name, power, acc = entry[:4]
    return {"id": mid, "name": name, "basePower": power, "accuracy": acc, "attributeBoost": aff}


def wild_moves(aff, tier):
    L = WILD_LADDER[aff]
    if tier <= 1:
        picks = [mv(L[0], aff), mv(TACKLE, "combat")]
    elif tier == 2:
        picks = [mv(L[0], aff), mv(L[1], aff), mv(TACKLE, "combat")]
    elif tier == 3:
        picks = [mv(L[1], aff), mv(L[2], aff), mv(L[0], aff)]
    else:
        picks = [mv(L[1], aff), mv(L[2], aff), mv(L[3], aff), mv(L[0], aff)]
    return picks


def wild_species():
    out = []
    for s in roster.S:
        if s["stage"] != 3:
            continue
        hp, power, tier, boss = WILD_STATS[s["id"]]
        out.append({
            "id": s["id"],
            "name": s["name"],
            "stage": 3,
            "spritePrefix": s["id"],
            "frameCount": 2,
            "description": s["desc"],
            "moves": wild_moves(s["aff"], tier),
            "affinity": s["aff"],
            "color": s["color"],
            "hp": hp,
            "power": power,
            "tier": tier,
            "boss": boss,
        })
    return out


def patch_json():
    with open(JSON_PATH, encoding="utf-8") as f:
        data = json.load(f)
    species = [s for s in data["species"] if s.get("stage") != 3]
    for s in species:
        if s["id"] in AFFINITY:
            s["affinity"] = AFFINITY[s["id"]]
    species += wild_species()
    data["species"] = species
    with open(JSON_PATH, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")
    return len(species)


def write_sprites(ids):
    os.makedirs(CATALOG, exist_ok=True)
    with open(os.path.join(CATALOG, "Contents.json"), "w") as f:
        json.dump({"info": {"author": "xcode", "version": 1}}, f, indent=2)
    sheets = {}
    for s in roster.S:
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


def main():
    roster.check()
    count = patch_json()
    ids = {s["id"] for s in roster.S} if "--all-sprites" in sys.argv else set(WILD_STATS)
    sheets = write_sprites(ids)
    print("species in json:", count, "| sprites written:", len(sheets))
    if "--preview" in sys.argv:
        preview(sheets, sys.argv[sys.argv.index("--preview") + 1])


if __name__ == "__main__":
    main()
