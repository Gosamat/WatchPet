"""WatchPet roster: single source of truth for species, moves and evolution paths.

Run `python Tools/build_assets.py` to regenerate EvolutionData.json and the sprite catalog.
Stages: 0 baby, 1 adult, 2 elder, 3 wild (fight-only).
"""

AFF = ["athleticism", "combat", "cuteness", "wisdom"]

# id, name, power, accuracy, affinity, effect
MOVES = [
    ("tackle",      "Tackle",         20, 95,  "combat",      None),
    ("zip_dash",    "Zip Dash",       18, 100, "athleticism", None),
    ("sprint",      "Sprint",         26, 92,  "athleticism", None),
    ("swift_kick",  "Swift Kick",     36, 88,  "athleticism", None),
    ("lightning",   "Lightning Rush", 48, 78,  "athleticism", None),
    ("evade",       "Evade",          0,  100, "athleticism", "guard"),
    ("scratch",     "Scratch",        18, 100, "combat",      None),
    ("bite",        "Bite",           28, 90,  "combat",      None),
    ("blazing",     "Blazing Fist",   42, 82,  "combat",      None),
    ("crush",       "Crushing Blow",  54, 72,  "combat",      None),
    ("charm",       "Charm",          18, 100, "cuteness",    None),
    ("cute_eyes",   "Cute Eyes",      27, 95,  "cuteness",    None),
    ("fluff_slam",  "Fluff Slam",     37, 88,  "cuteness",    None),
    ("adorable",    "Adorable Rage",  49, 78,  "cuteness",    None),
    ("snuggle",     "Snuggle",        0,  100, "cuteness",    "heal"),
    ("insight",     "Insight",        18, 100, "wisdom",      None),
    ("psybeam",     "Psybeam",        29, 92,  "wisdom",      None),
    ("mind_blast",  "Mind Blast",     38, 86,  "wisdom",      None),
    ("cosmic",      "Cosmic Ray",     52, 76,  "wisdom",      None),
    ("mind_shield", "Mind Shield",    0,  100, "wisdom",      "guard"),
]

LADDER = {
    "athleticism": ["zip_dash", "sprint", "swift_kick", "lightning"],
    "combat":      ["scratch", "bite", "blazing", "crush"],
    "cuteness":    ["charm", "cute_eyes", "fluff_slam", "adorable"],
    "wisdom":      ["insight", "psybeam", "mind_blast", "cosmic"],
}
SUPPORT = {"athleticism": "evade", "cuteness": "snuggle", "wisdom": "mind_shield", "combat": None}


def _dedupe(seq):
    out = []
    for m in seq:
        if m and m not in out:
            out.append(m)
    return out


def moves_for(stage, aff, aff2=None, tier=0):
    L = LADDER[aff]
    sup = SUPPORT[aff]
    L2 = LADDER[aff2] if aff2 else None
    if stage == 0:
        m = [L[0], "tackle"]
    elif stage == 1:
        m = [L[1], L[2], sup or L[0]]
    elif stage == 2:
        m = [L[1], L[2], L[3], sup]
        if L2:
            m.append(L2[1])
    else:  # wild
        if tier <= 1:
            m = [L[0], "tackle"]
        elif tier == 2:
            m = [L[0], L[1], "tackle"]
        elif tier == 3:
            m = [L[1], L[2], L[0]]
        else:
            m = [L[1], L[2], L[3], sup]
            if L2:
                m.append(L2[2])
    m = _dedupe(m)
    return m[:4]


# ---------------------------------------------------------------------------
# Species. look: shape, features, eyes, mouth (consumed by sprites.py)
# ---------------------------------------------------------------------------
S = []


def sp(id, name, stage, aff, color, accent, desc, shape, feats, eyes, mouth, **kw):
    d = dict(id=id, name=name, stage=stage, aff=aff, color=color, accent=accent, desc=desc,
             shape=shape, features=feats, eyes=eyes, mouth=mouth)
    d.update(kw)
    S.append(d)


# --- Babies -----------------------------------------------------------------
sp("sparkit", "Sparkit", 0, "athleticism", "#FFD84A", "#FF9A3C",
   "A jittery little spark. Cannot sit still for even a second.",
   "round", ["antenna", "cheeks"], "big", "smile")
sp("gruntle", "Gruntle", 0, "combat", "#FF5A5F", "#FFD0A0",
   "Born angry and proud of it. Headbutts everything.",
   "blob", ["horns"], "angry", "fang")
sp("pluffy", "Pluffy", 0, "cuteness", "#FF9ECF", "#FFFFFF",
   "A cloud of pink fluff. Hugs are a weapon.",
   "round", ["fluff", "ears_cat", "cheeks"], "big", "cat")
sp("noodlet", "Noodlet", 0, "wisdom", "#8F7BFF", "#5EE0D0",
   "Quiet and curious. Stares at stars and thinks about snacks.",
   "bean", ["antenna"], "sleepy", "smile")

# --- Adults -----------------------------------------------------------------
sp("zipper", "Zipper", 1, "athleticism", "#FFC93C", "#3C8CFF",
   "Fast enough to outrun its own shadow.",
   "bean", ["ears_cat", "tail", "feet", "belly"], "dot", "smile")
sp("voltigor", "Voltigor", 1, "combat", "#FF8A3C", "#FFF06A",
   "Crackles with static. Loves a brawl.",
   "squat", ["horns", "tail", "arms", "stripes"], "angry", "fang")
sp("bruxor", "Bruxor", 1, "combat", "#E5484D", "#3B1F2B",
   "A bruiser. Shrugs off hits and hits back harder.",
   "blob", ["horns", "arms", "feet"], "angry", "fang")
sp("cindrake", "Cindrake", 1, "athleticism", "#FF6A2B", "#FFD23C",
   "A flickering flame that never stops running.",
   "tall", ["flame", "wings", "tail"], "angry", "smile")
sp("fluffernox", "Fluffernox", 1, "cuteness", "#FF8AC4", "#FFFFFF",
   "Too soft to be real. Absolutely deadly in a hug.",
   "round", ["fluff", "ears_bunny", "belly", "cheeks"], "big", "cat")
sp("bellwing", "Bellwing", 1, "wisdom", "#FFB3E6", "#7FD7FF",
   "Chimes softly when it senses something wise.",
   "bean", ["wings", "ears_cat", "cheeks"], "big", "smile")
sp("sagewick", "Sagewick", 1, "wisdom", "#7C6CFF", "#FFE27A",
   "Carries a candle of knowledge on its head.",
   "tall", ["flame", "arms", "belly"], "dot", "flat")
sp("mochimoon", "Mochimoon", 1, "cuteness", "#F3E9FF", "#A98BFF",
   "A soft dumpling that glows at night.",
   "round", ["ears_bunny", "cheeks", "belly"], "sleepy", "smile")

# --- Elders -----------------------------------------------------------------
sp("rocketeer", "Rocketeer", 2, "athleticism", "#FFD23F", "#FF4D4D",
   "Breaks the sound barrier on a lazy Sunday jog.",
   "tall", ["spikes", "wings", "feet", "belly"], "dot", "smile")
sp("stormcaller", "Stormcaller", 2, "wisdom", "#4DA3FF", "#E9F4FF",
   "Reads the sky. The sky listens back.",
   "tall", ["halo", "wings", "spikes"], "big", "flat")
sp("thunderhorn", "Thunderhorn", 2, "combat", "#FFB02E", "#7A4B1E",
   "Charges first, thunder follows.",
   "squat", ["horns", "spikes", "tail", "arms"], "angry", "fang")
sp("dynamo", "Dynamo", 2, "athleticism", "#C8FF3C", "#2B2B40",
   "A living battery. Gets stronger with every step you take.",
   "bean", ["antenna", "spikes", "arms", "feet"], "dot", "smile")
sp("warlord", "Warlord", 2, "combat", "#C23B3B", "#2B2B2B",
   "Armored in scars. Has never lost a staring contest.",
   "tall", ["horns", "spikes", "arms", "wings", "feet"], "angry", "fang")
sp("titanox", "Titanox", 2, "athleticism", "#8B93A8", "#FFC93C",
   "Built like a mountain, moves like a storm.",
   "squat", ["horns", "arms", "belly", "feet"], "dot", "flat", size=1.05)
sp("infernox", "Infernox", 2, "combat", "#FF4A1C", "#FFE55A",
   "Smolders. Occasionally erupts. Never apologizes.",
   "blob", ["flame", "horns", "wings", "tail"], "angry", "fang")
sp("phoenyx", "Phoenyx", 2, "wisdom", "#FFB347", "#FF4D5E",
   "Reborn every sunrise with a few more tricks.",
   "bean", ["wings", "flame", "tail"], "big", "smile")
sp("cuddlezilla", "Cuddlezilla", 2, "cuteness", "#FF7EB6", "#FFFFFF",
   "Enormous, adorable, and sits on whoever it likes.",
   "squat", ["fluff", "ears_cat", "tail", "arms", "belly"], "big", "cat", size=1.05)
sp("dreamweaver", "Dreamweaver", 2, "wisdom", "#B79CFF", "#5EE0FF",
   "Spins dreams from moonlight. Naps constantly.",
   "round", ["halo", "antenna", "wings"], "sleepy", "smile")
sp("chimewing", "Chimewing", 2, "wisdom", "#8FE3FF", "#FFFFFF",
   "Its song calms every monster within a mile.",
   "bean", ["wings", "ears_bunny", "halo"], "big", "smile")
sp("serafluff", "Serafluff", 2, "cuteness", "#FFD6EC", "#FFC93C",
   "A fluffy angel. Do not mistake kindness for weakness.",
   "round", ["fluff", "wings", "halo", "belly"], "big", "smile")
sp("oracle", "Oracle", 2, "wisdom", "#6C5CE7", "#FFE27A",
   "Sees three seconds into the future. Still trips on stairs.",
   "tall", ["antenna", "halo", "belly"], "three", "flat")
sp("hexmaster", "Hexmaster", 2, "combat", "#3B2E5A", "#FF4DDE",
   "Curses in dead languages. Hexes hit hard.",
   "tall", ["horns", "spikes", "arms"], "angry", "fang", pupil="accent")
sp("lunabun", "Lunabun", 2, "cuteness", "#FFF6D6", "#B9A6FF",
   "Hops across the moon and brings good dreams home.",
   "round", ["fluff", "ears_bunny", "tail", "belly"], "sleepy", "cat")
sp("eclipsa", "Eclipsa", 2, "combat", "#2B2540", "#FFC93C",
   "Swallows the sun for a snack. Glares at you after.",
   "bean", ["horns", "halo", "wings"], "angry", "fang", pupil="accent")

# --- Wild (fight only). tier 1..4, boss flag ---------------------------------
sp("slimeko", "Slimeko", 3, "cuteness", "#5EE08A", "#B8FFD0",
   "A bouncy puddle with big opinions.",
   "drop", ["shine"], "dot", "smile", size=0.85, tier=1, hp=42, power=10)
sp("gloomling", "Gloomling", 3, "wisdom", "#3F3A5C", "#A77BFF",
   "Lurks in corners. Mostly harmless. Mostly.",
   "round", ["spikes"], "big", "fang", size=0.8, pupil="accent", tier=1, hp=40, power=12)
sp("zapbat", "Zapbat", 3, "athleticism", "#6C6CFF", "#FFE24A",
   "Flaps in circles and zaps whatever it touches.",
   "round", ["wings", "ears_cat"], "dot", "fang", size=0.8, tier=1, hp=38, power=14)
sp("mossback", "Mossback", 3, "wisdom", "#5FA85F", "#8B6B3E",
   "Slow, stubborn and carrying a whole forest.",
   "squat", ["shell", "feet"], "dot", "flat", size=1.0, tier=2, hp=70, power=18)
sp("rattlebone", "Rattlebone", 3, "combat", "#EDEBE0", "#6B6B6B",
   "Rattles when it's angry. Always angry.",
   "tall", ["ribs"], "big", "none", size=0.95, pupil="accent", tier=2, hp=62, power=22)
sp("fungoro", "Fungoro", 3, "cuteness", "#F2E6C9", "#D95D5D",
   "Releases sleepy spores. Do not sniff.",
   "squat", ["cap", "cheeks"], "big", "smile", size=0.95, tier=2, hp=66, power=20)
sp("cragpup", "Cragpup", 3, "athleticism", "#9A9AA8", "#5A5A66",
   "A stony pup. Bites like a landslide.",
   "blob", ["ears_cat", "spikes", "tail"], "angry", "fang", size=1.0, tier=2, hp=72, power=24)
sp("wispurr", "Wispurr", 3, "cuteness", "#B8F0FF", "#7FA8FF",
   "A ghost cat from nowhere. Purrs through walls.",
   "ghost", ["ears_cat", "cheeks"], "big", "cat", size=1.0, tier=3, hp=88, power=26)
sp("magmaw", "Magmaw", 3, "combat", "#D9381E", "#FFB000",
   "A walking volcano. Boss of the caves.",
   "blob", ["horns", "cracks", "spikes"], "angry", "fang", size=1.1, tier=3, boss=True, hp=130, power=32)
sp("voidwyrm", "Voidwyrm", 3, "wisdom", "#1B1033", "#B04DFF",
   "Something old woke up. It is hungry.",
   "tall", ["horns", "wings", "spikes"], "three", "fang", size=1.1, pupil="accent", tier=4, boss=True, hp=150, power=36)

BY_ID = {s["id"]: s for s in S}

# ---------------------------------------------------------------------------
# Evolution paths: (from, to, kind). kind "default" is the fallback, "special" needs care.
# ---------------------------------------------------------------------------
BABY_H = 18
ADULT_H = 36

PATHS_DEF = [
    # baby -> adult
    ("sparkit", "zipper",     "default", {}),
    ("sparkit", "voltigor",   "special", {"thr": {"combat": 20}, "wins": 3}),
    ("gruntle", "bruxor",     "default", {}),
    ("gruntle", "cindrake",   "special", {"thr": {"athleticism": 15}, "steps": 3000}),
    ("pluffy",  "fluffernox", "default", {}),
    ("pluffy",  "bellwing",   "special", {"thr": {"wisdom": 12}, "clean": 60}),
    ("noodlet", "sagewick",   "default", {}),
    ("noodlet", "mochimoon",  "special", {"thr": {"cuteness": 18}, "happy": 70}),
    # adult -> elder
    ("zipper",     "rocketeer",   "default", {}),
    ("zipper",     "stormcaller", "special", {"thr": {"wisdom": 25}}),
    ("voltigor",   "thunderhorn", "default", {}),
    ("voltigor",   "dynamo",      "special", {"thr": {"athleticism": 45}, "steps": 15000}),
    ("bruxor",     "warlord",     "default", {}),
    ("bruxor",     "titanox",     "special", {"thr": {"athleticism": 35}, "wins": 8}),
    ("cindrake",   "infernox",    "default", {}),
    ("cindrake",   "phoenyx",     "special", {"thr": {"wisdom": 25}, "clean": 60}),
    ("fluffernox", "cuddlezilla", "default", {}),
    ("fluffernox", "dreamweaver", "special", {"thr": {"wisdom": 25}}),
    ("bellwing",   "chimewing",   "default", {}),
    ("bellwing",   "serafluff",   "special", {"thr": {"cuteness": 30}, "happy": 80}),
    ("sagewick",   "oracle",      "default", {}),
    ("sagewick",   "hexmaster",   "special", {"thr": {"combat": 30}, "wins": 5}),
    ("mochimoon",  "lunabun",     "default", {}),
    ("mochimoon",  "eclipsa",     "special", {"thr": {"combat": 30}, "wins": 5}),
]


def build_paths():
    out = []
    for frm, to, kind, c in PATHS_DEF:
        stage = BY_ID[frm]["stage"]
        hours = BABY_H if stage == 0 else ADULT_H
        cond = {"minTimeInStageHours": hours, "minHappiness": 30, "attributeThresholds": {}}
        prio = 10
        if kind == "special":
            prio = 20
            cond["minHappiness"] = c.get("happy", 50)
            cond["attributeThresholds"] = c.get("thr", {})
            if "wins" in c:
                cond["minBattleWins"] = c["wins"]
            if "steps" in c:
                cond["minTotalSteps"] = c["steps"]
            if "clean" in c:
                cond["minCleanliness"] = c["clean"]
        out.append({"fromSpeciesID": frm, "toSpeciesID": to, "priority": prio, "condition": cond})
    return out


def parent_aff():
    pa = {}
    for frm, to, _, _ in PATHS_DEF:
        pa[to] = BY_ID[frm]["aff"]
    return pa


def check():
    assert len([s for s in S if s["stage"] == 0]) == 4
    assert len([s for s in S if s["stage"] == 1]) == 8
    assert len([s for s in S if s["stage"] == 2]) == 16
    assert len([s for s in S if s["stage"] == 3]) == 10
    tos = [p[1] for p in PATHS_DEF]
    assert len(tos) == len(set(tos)) == 24
    for s in S:
        if s["stage"] in (1, 2):
            assert s["id"] in tos, s["id"]
        if s["stage"] in (0, 1):
            assert sum(1 for p in PATHS_DEF if p[0] == s["id"]) == 2, s["id"]
