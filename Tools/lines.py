"""Expansion of the hand-made roster from 4 / 4 / 4 to 4 / 8 / 16.

Stage numbers follow EvolutionData.json: 0 baby, 1 child, 2 adult (the "elder" tier), 3 wild.
New children and adults keep the four elemental themes of the existing lines
(fire / nature / tech / shadow) and add cross-branches reachable through care.
"""

THEME_MOVES = {
    # names per power tier: starter, mid, strong, ultimate
    "fire":   ["Ember", "Flame Lash", "Inferno Breath", "Meteor Crash"],
    "nature": ["Vine Whip", "Thorn Strike", "Leaf Storm", "Solar Bloom"],
    "tech":   ["Zap", "Shock Pulse", "Overclock", "Plasma Burst"],
    "shadow": ["Glare", "Shadow Claw", "Void Pulse", "Eclipse Beam"],
}


def _s(id, name, stage, aff, theme, color, accent, desc, shape, feats, eyes, mouth, support=None, **kw):
    d = dict(id=id, name=name, stage=stage, aff=aff, theme=theme, color=color, accent=accent, desc=desc,
             shape=shape, features=feats, eyes=eyes, mouth=mouth, support=support)
    d.update(kw)
    return d


NEW = [
    # --- new children (stage 1) -------------------------------------------------
    _s("child_ember", "Cindercat", 1, "athleticism", "fire", "#FF7A2B", "#FFD23C",
       "A cat made of embers. It never sits still.",
       "bean", ["ears_cat", "tail", "flame"], "dot", "smile"),
    _s("child_thorn", "Thornback", 1, "combat", "nature", "#4FA84F", "#8B5A2B",
       "A bristling thorn-armored boar. Do not hug.",
       "squat", ["spikes", "feet", "tail"], "angry", "fang"),
    _s("child_bytebun", "Bytebun", 1, "cuteness", "tech", "#CFE8FF", "#00D4FF",
       "A pocket robot bunny that hums in binary.",
       "round", ["ears_bunny", "antenna", "cheeks", "belly"], "big", "cat"),
    _s("child_gloomkit", "Gloomkit", 1, "cuteness", "shadow", "#3A2B5C", "#A77BFF",
       "A shy shadow kitten that glows when petted.",
       "bean", ["ears_cat", "cheeks", "tail"], "big", "cat", pupil="accent"),

    # --- new adults (stage 2) ---------------------------------------------------
    _s("adult_wyrm", "Emberwyrm", 2, "athleticism", "fire", "#FF5A2B", "#FFC93C",
       "A fire serpent that rides the heat of its own flight.",
       "tall", ["horns", "wings", "tail", "spikes"], "angry", "fang"),
    _s("adult_bloom", "Bloomqueen", 2, "cuteness", "nature", "#FF9ECF", "#5FD65F",
       "Petals open wherever she walks. The air smells of spring.",
       "round", ["fluff", "ears_bunny", "halo", "wings"], "big", "smile", support="heal"),
    _s("adult_nexus", "Nexus", 2, "wisdom", "tech", "#6C8CFF", "#00FFD0",
       "A hovering mind of light that links every gadget around it.",
       "tall", ["antenna", "halo", "arms", "belly"], "three", "flat", support="guard"),
    _s("adult_reaper", "Duskreaper", 2, "combat", "shadow", "#2B2540", "#B04DFF",
       "Arrives at dusk. Leaves nothing but quiet.",
       "tall", ["horns", "wings", "spikes"], "angry", "fang", pupil="accent"),
    _s("adult_phoenix", "Phoenyx", 2, "wisdom", "fire", "#FFB347", "#FF4D5E",
       "Reborn from its own ashes a little wiser each time.",
       "bean", ["wings", "flame", "tail"], "big", "smile"),
    _s("adult_magma", "Magmadon", 2, "combat", "fire", "#D9381E", "#FFB000",
       "A living lava flow with a temper to match.",
       "squat", ["horns", "cracks", "spikes", "arms"], "angry", "fang", size=1.05),
    _s("adult_briar", "Briarlord", 2, "combat", "nature", "#3E8E3E", "#C0E040",
       "Armored in thorns, crowned in horns. The forest obeys.",
       "tall", ["horns", "spikes", "arms", "feet"], "angry", "fang"),
    _s("adult_elderoak", "Elderoak", 2, "wisdom", "nature", "#8B6B3E", "#6FD66F",
       "A walking tree older than the hills. It remembers everything.",
       "squat", ["antenna", "arms", "belly", "feet"], "sleepy", "flat", support="heal", size=1.05),
    _s("adult_mecha", "Mechabun", 2, "cuteness", "tech", "#E8F0FF", "#FF4DDE",
       "A giant robot bunny. Its hug cannon is set to cuddle.",
       "round", ["ears_bunny", "arms", "belly", "antenna"], "big", "smile"),
    _s("adult_glitch", "Glitchking", 2, "athleticism", "tech", "#00FFB0", "#2B2B40",
       "Flickers between frames. Always one step ahead of you.",
       "bean", ["spikes", "arms", "feet", "antenna"], "dot", "smile"),
    _s("adult_nightmare", "Nightfox", 2, "cuteness", "shadow", "#1B1033", "#FF7AC8",
       "Wears bad dreams like a scarf and somehow makes it adorable.",
       "round", ["fluff", "ears_cat", "tail", "halo"], "big", "cat", pupil="accent"),
    _s("adult_umbra", "Umbraxis", 2, "wisdom", "shadow", "#101030", "#4DE3FF",
       "A void scholar. Reads minds the way you read menus.",
       "tall", ["horns", "halo", "wings"], "three", "flat", pupil="accent", support="guard"),
]


def moves_for(s):
    """Inline moves in the scale of the hand-made roster."""
    t = THEME_MOVES[s["theme"]]
    aff = s["aff"]

    def mv(i, name, power, acc, attr=aff, effect=None):
        d = {"id": ("%s_%d" % (s["theme"], i)) if effect is None else effect + "_" + s["theme"],
             "name": name, "basePower": power, "accuracy": acc, "attributeBoost": attr}
        if effect:
            d["effect"] = effect
        return d

    if s["stage"] == 1:
        return [
            {"id": "scratch", "name": "Scratch", "basePower": 18, "accuracy": 100, "attributeBoost": "combat"},
            mv(0, t[0], 22, 92),
            mv(1, t[1], 28, 88),
        ]
    out = [mv(1, t[1], 38, 90), mv(2, t[2], 44, 85), mv(3, t[3], 50, 80)]
    if s.get("support") == "heal":
        out.append(mv(9, "Regrow", 0, 100, effect="heal"))
    elif s.get("support") == "guard":
        out.append(mv(9, "Barrier", 0, 100, effect="guard"))
    else:
        out.append(mv(0, t[0], 24, 100))
    return out


# --- evolution edges -------------------------------------------------------------------------
CHILD_COND = {"minTimeInStageHours": 24, "minHappiness": 50, "minBattleWins": 3, "minTotalSteps": 500}
ADULT_COND = {"minTimeInStageHours": 72, "minBattleWins": 10, "minHappiness": 65, "minTotalSteps": 3000}


def _p(frm, to, prio, base, thr=None):
    cond = dict(base)
    if thr:
        cond["attributeThresholds"] = thr
    return {"fromSpeciesID": frm, "toSpeciesID": to, "priority": prio, "condition": cond}


PATHS = [
    # baby -> new child (special: needs an attribute the default route does not)
    _p("baby_flame",  "child_ember",    15, CHILD_COND, {"athleticism": 15}),
    _p("baby_sprout", "child_thorn",    15, CHILD_COND, {"combat": 15}),
    _p("baby_spark",  "child_bytebun",  15, CHILD_COND, {"cuteness": 15}),
    _p("baby_shadow", "child_gloomkit", 15, CHILD_COND, {"cleanliness": 15}),
    # original children -> new adult (special)
    _p("child_dragon",  "adult_wyrm",   25, ADULT_COND, {"athleticism": 35}),
    _p("child_flora",   "adult_bloom",  25, ADULT_COND, {"cuteness": 35}),
    _p("child_circuit", "adult_nexus",  25, ADULT_COND, {"wisdom": 35}),
    _p("child_phantom", "adult_reaper", 25, ADULT_COND, {"combat": 35}),
    # new children -> adults (default fallback + two specials each)
    _p("child_ember",   "adult_inferno",   10, ADULT_COND),
    _p("child_ember",   "adult_phoenix",   25, ADULT_COND, {"wisdom": 30}),
    _p("child_ember",   "adult_magma",     20, ADULT_COND, {"combat": 30}),
    _p("child_thorn",   "adult_gaia",      10, ADULT_COND),
    _p("child_thorn",   "adult_briar",     25, ADULT_COND, {"combat": 30}),
    _p("child_thorn",   "adult_elderoak",  20, ADULT_COND, {"wisdom": 30}),
    _p("child_bytebun", "adult_voltron",   10, ADULT_COND),
    _p("child_bytebun", "adult_mecha",     25, ADULT_COND, {"cuteness": 30}),
    _p("child_bytebun", "adult_glitch",    20, ADULT_COND, {"athleticism": 30}),
    _p("child_gloomkit", "adult_eclipse",  10, ADULT_COND),
    _p("child_gloomkit", "adult_nightmare", 25, ADULT_COND, {"cuteness": 30}),
    _p("child_gloomkit", "adult_umbra",    20, ADULT_COND, {"wisdom": 30}),
]

NEW_IDS = {s["id"] for s in NEW}
