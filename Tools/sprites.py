"""Procedural 24x24 pixel monsters. Deterministic per species id.

Poses: idle0, idle1, happy, attack, sleep. Swap these PNGs for Blender renders later,
the Swift side only cares about the file names (<id>_0, <id>_1, <id>_happy, <id>_attack, <id>_sleep).
"""
import math
import random
from PIL import Image

W = H = 24
CX = 11.5
BOTTOM = 19  # body bottom row, leaves room for feet + outline + idle bob

# palette indices
OUT, BODY, SHADE, ACC, BELLY, WHITE, DARK, MOUTH, BONE, HI, GOLD = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11

STAGE_SCALE = {0: 0.62, 1: 0.82, 2: 1.0, 3: 1.0}

# rx, ry, exponent
SHAPES = {
    "blob":  (8.2, 6.6, 2.5),
    "round": (7.2, 7.2, 2.0),
    "bean":  (6.2, 8.6, 2.3),
    "tall":  (5.6, 9.2, 3.0),
    "squat": (9.2, 5.6, 3.0),
    "drop":  (7.6, 7.6, 2.0),
    "ghost": (7.2, 9.0, 2.0),
}

STAMPS = {
    "ear_cat_s": ["#..", "#a.", "###"],
    "ear_cat_l": ["#...", "##..", "#a#.", "#a##", "####"],
    "ear_bun_s": ["#a", "#a", "#a", "##"],
    "ear_bun_l": ["#a", "#a", "#a", "#a", "#a", "##", "##"],
    "horn_s":    ["h.", "hh"],
    "horn_l":    ["h...", "hh..", ".hh.", "..hh"],
    "wing_s":    ["..a", ".aa", "aa."],
    "wing_l":    ["....a", "...aa", ".aaaa", "aaaa.", "aa...", "a...."],
    "arm":       ["##", "##"],
    "foot":      ["###"],
    "halo":      [".ggg", "g...", ".ggg"],
    "flame_s":   ["...g", "..gg", ".ggg"],
    "flame_l":   ["...g", "...g", "..gg", ".ggg", "gggg"],
    "antenna_s": ["aa", ".#", ".#"],
    "antenna_l": ["aa", "aa", ".#", ".#", ".#"],
    "spike":     ["a", "a"],
}

CODE = {"#": BODY, "a": ACC, "s": SHADE, "w": WHITE, "k": DARK, "h": BONE, "g": GOLD, "b": BELLY}


def hex2rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(c, t, f):
    return tuple(int(c[i] + (t[i] - c[i]) * f) for i in range(3))


def palette(sp):
    body = hex2rgb(sp["color"])
    acc = hex2rgb(sp["accent"])
    ink = (18, 12, 30)
    dark = tuple(int(v * 0.35) for v in body)
    outline = mix(dark, ink, 0.55)
    pupil = acc if sp.get("pupil") == "accent" else (26, 18, 38)
    return {
        OUT: outline,
        BODY: body,
        SHADE: tuple(int(v * 0.70) for v in body),
        ACC: acc,
        BELLY: mix(body, (255, 255, 255), 0.55),
        WHITE: (255, 248, 240),
        DARK: pupil,
        MOUTH: (60, 20, 40),
        BONE: (242, 230, 201),
        HI: mix(body, (255, 255, 255), 0.45),
        GOLD: (255, 213, 74),
    }


class Canvas:
    def __init__(self):
        self.g = [[0] * W for _ in range(H)]
        self.clipped = False

    def get(self, x, y):
        if 0 <= x < W and 0 <= y < H:
            return self.g[y][x]
        return 0

    def set(self, x, y, v):
        if 0 <= x < W and 0 <= y < H:
            self.g[y][x] = v
        else:
            self.clipped = True

    def mset(self, x, y, v):
        self.set(x, y, v)
        self.set(W - 1 - x, y, v)

    def bbox(self):
        xs, ys = [], []
        for y in range(H):
            for x in range(W):
                if self.g[y][x]:
                    xs.append(x)
                    ys.append(y)
        return min(xs), max(xs), min(ys), max(ys)

    def top_y(self, x):
        for y in range(H):
            if self.g[y][x]:
                return y
        return H


def stamp(cv, rows, ax, ay, mirror=True, only_empty=False):
    h, w = len(rows), len(rows[0])
    for r, row in enumerate(rows):
        y = ay - (h - 1) + r
        for c, ch in enumerate(row):
            if ch == ".":
                continue
            x = ax - (w - 1) + c
            if only_empty and cv.get(x, y):
                continue
            v = CODE[ch]
            cv.set(x, y, v)
            if mirror:
                cv.set(W - 1 - x, y, v)


# ---------------------------------------------------------------------------
# body
# ---------------------------------------------------------------------------
def draw_body(cv, sp, scale):
    shape = sp["shape"]
    rx, ry, n = SHAPES[shape]
    rx *= scale
    ry *= scale
    if shape == "drop":
        eb = ry * 0.62
        cyb = BOTTOM - eb + 0.5
        top = BOTTOM - 2 * ry
        for y in range(H):
            for x in range(W):
                dx = abs(x - CX)
                inside = (dx / rx) ** 2.2 + (abs(y - cyb) / eb) ** 2.2 <= 1.0 and y >= cyb - 1
                if y < cyb and y >= top:
                    half = rx * (y - top) / max(1.0, cyb - top)
                    inside = dx <= half
                if inside:
                    cv.set(x, y, BODY)
        return
    if shape == "ghost":
        top_c = BOTTOM - 2 * ry + ry * 0.55
        top_ry = ry * 0.55
        bot = BOTTOM
        for y in range(H):
            for x in range(W):
                dx = abs(x - CX)
                if y <= top_c:
                    if (dx / rx) ** 2 + ((y - top_c) / top_ry) ** 2 <= 1.0:
                        cv.set(x, y, BODY)
                elif y <= bot and dx <= rx * 0.98:
                    cv.set(x, y, BODY)
        # wavy hem
        for x in range(W):
            if cv.get(x, bot) and (x // 2) % 2 == 0:
                cv.set(x, bot, 0)
            if cv.get(x, bot - 1) and (x // 2) % 2 == 0 and False:
                cv.set(x, bot - 1, 0)
        return
    cy = BOTTOM - ry + 0.5
    for y in range(H):
        for x in range(W):
            dx = abs(x - CX) / rx
            dy = abs(y - cy) / ry
            if dx ** n + dy ** n <= 1.0:
                cv.set(x, y, BODY)


# ---------------------------------------------------------------------------
# features
# ---------------------------------------------------------------------------
def big(sp):
    return sp["stage"] >= 2 or sp.get("size", 1.0) >= 1.0 and sp["stage"] == 3


def f_fluff(cv, bb, sp, rng):
    adds = []
    for x in range(0, 12):
        for y in range(H):
            if cv.get(x, y) != BODY:
                continue
            for dx, dy in ((-1, 0), (0, -1)):
                nx, ny = x + dx, y + dy
                if cv.get(nx, ny) == 0 and rng.random() < 0.5:
                    adds.append((nx, ny))
    for x, y in adds:
        if 0 <= x < W and 0 <= y < H:
            cv.mset(x, y, BODY)


def f_ears_cat(cv, bb, sp, rng):
    hw = (bb[1] - bb[0]) / 2
    ax = int(CX - hw * 0.25)
    key = "ear_cat_l" if big(sp) or sp["stage"] == 1 else "ear_cat_s"
    stamp(cv, STAMPS[key], ax, bb[2] + 2)


def f_ears_bunny(cv, bb, sp, rng):
    hw = (bb[1] - bb[0]) / 2
    ax = int(CX - hw * 0.28)
    key = "ear_bun_l" if sp["stage"] >= 2 else "ear_bun_s"
    stamp(cv, STAMPS[key], ax, bb[2] + 1)


def f_horns(cv, bb, sp, rng):
    hw = (bb[1] - bb[0]) / 2
    ax = int(CX - hw * 0.45)
    key = "horn_l" if sp["stage"] >= 1 else "horn_s"
    stamp(cv, STAMPS[key], ax, bb[2] + 2)


def f_spikes(cv, bb, sp, rng):
    for col, h in ((11, 4), (9, 3), (7, 2)):
        if col < bb[0] + 2:
            continue
        ty = cv.top_y(col)
        stamp(cv, ["a"] * h, col, ty + 1)


def f_wings(cv, bb, sp, rng):
    key = "wing_l" if sp["stage"] >= 2 or sp["stage"] == 3 else "wing_s"
    ay = int((bb[2] + bb[3]) / 2) + 1
    stamp(cv, STAMPS[key], bb[0] + 1, ay, only_empty=True)


def f_arms(cv, bb, sp, rng):
    ay = int((bb[2] + bb[3]) / 2) + 2
    stamp(cv, STAMPS["arm"], bb[0] + 0, ay)


def f_feet(cv, bb, sp, rng):
    hw = (bb[1] - bb[0]) / 2
    ax = int(CX - hw * 0.25)
    stamp(cv, STAMPS["foot"], ax, bb[3] + 2)
    stamp(cv, STAMPS["foot"], ax, bb[3] + 1)


def f_tail(cv, bb, sp, rng):
    x0, y0 = bb[1] + 1, bb[3] - 3
    path = [(0, 0), (1, 0), (2, -1), (3, -2), (3, -3), (2, -4)]
    for dx, dy in path:
        cv.set(x0 + dx, y0 + dy, BODY)
    cv.set(x0 + 2, y0 - 4, ACC)
    cv.set(x0 + 3, y0 - 3, ACC)


def f_halo(cv, bb, sp, rng):
    stamp(cv, STAMPS["halo"], 11, bb[2] - 1)


def f_flame(cv, bb, sp, rng):
    key = "flame_l" if sp["stage"] >= 2 else "flame_s"
    stamp(cv, STAMPS[key], 11, cv.top_y(11) + 1)


def f_antenna(cv, bb, sp, rng):
    key = "antenna_l" if sp["stage"] >= 2 else "antenna_s"
    stamp(cv, STAMPS[key], 11, cv.top_y(11) + 1)


def f_belly(cv, bb, sp, rng):
    cy = bb[3] - (bb[3] - bb[2]) * 0.28
    rx = (bb[1] - bb[0]) * 0.27
    ry = (bb[3] - bb[2]) * 0.22
    for y in range(H):
        for x in range(W):
            if cv.get(x, y) == BODY and ((x - CX) / max(1, rx)) ** 2 + ((y - cy) / max(1, ry)) ** 2 <= 1.0:
                cv.set(x, y, BELLY)


def f_stripes(cv, bb, sp, rng):
    for y in range(bb[2] + 3, bb[3] - 1, 3):
        for x in range(W):
            if cv.get(x, y) == BODY:
                cv.set(x, y, ACC)


def f_shine(cv, bb, sp, rng):
    x, y = int(CX - (bb[1] - bb[0]) * 0.25), bb[2] + 4
    cv.set(x, y, WHITE)
    cv.set(x, y + 1, WHITE)
    cv.set(x + 1, y, WHITE)


def f_cap(cv, bb, sp, rng):
    limit = bb[2] + (bb[3] - bb[2]) * 0.5
    for y in range(H):
        for x in range(W):
            if cv.get(x, y) == BODY and y <= limit:
                cv.set(x, y, ACC)
    for _ in range(3):
        sx = rng.randint(bb[0] + 2, 11)
        sy = rng.randint(bb[2] + 1, int(limit) - 1)
        if cv.get(sx, sy) == ACC:
            cv.mset(sx, sy, WHITE)
            cv.mset(sx, sy + 1, WHITE)
    # overhang
    for y in range(bb[2] + 2, int(limit) + 1):
        for x in (bb[0] - 1, bb[1] + 1):
            cv.set(x, y, ACC)


def f_shell(cv, bb, sp, rng):
    limit = bb[2] + (bb[3] - bb[2]) * 0.62
    for y in range(H):
        for x in range(W):
            if cv.get(x, y) == BODY and y <= limit:
                cv.set(x, y, ACC if (x + y) % 4 else SHADE)


def f_ribs(cv, bb, sp, rng):
    for y in range(bb[2] + 9, bb[3] - 1):
        if (y - bb[2]) % 2 == 0:
            for x in range(8, 16):
                if cv.get(x, y) == BODY:
                    cv.set(x, y, ACC)


def f_cracks(cv, bb, sp, rng):
    x = 11
    for y in range(bb[2] + 2, bb[3]):
        if cv.get(x, y) == BODY:
            cv.set(x, y, ACC)
        x += rng.choice((-1, 0, 1))
        x = max(bb[0] + 2, min(bb[1] - 2, x))
        if x > 11:
            x = 11
    for _ in range(4):
        sx, sy = rng.randint(bb[0] + 1, 11), rng.randint(bb[2] + 3, bb[3] - 1)
        if cv.get(sx, sy) == BODY:
            cv.mset(sx, sy, ACC)


def f_cheeks(cv, bb, sp, rng):
    pass  # drawn together with the face so they follow eye position


FEATURES = {
    "fluff": f_fluff, "ears_cat": f_ears_cat, "ears_bunny": f_ears_bunny, "horns": f_horns,
    "spikes": f_spikes, "wings": f_wings, "arms": f_arms, "feet": f_feet, "tail": f_tail,
    "halo": f_halo, "flame": f_flame, "antenna": f_antenna, "belly": f_belly,
    "stripes": f_stripes, "shine": f_shine, "cap": f_cap, "shell": f_shell, "ribs": f_ribs,
    "cracks": f_cracks, "cheeks": f_cheeks,
}

PRE = ["fluff"]
PAINT = ["belly", "stripes", "shine", "cap", "shell", "ribs", "cracks"]
STAMPED = ["ears_cat", "ears_bunny", "horns", "spikes", "wings", "arms", "feet", "tail", "halo", "flame", "antenna"]


# ---------------------------------------------------------------------------
# face
# ---------------------------------------------------------------------------
def draw_face(cv, bb, sp, pose):
    x0, x1, y0, y1 = bb
    h = y1 - y0
    hw = (x1 - x0) / 2
    ey = y0 + max(3, int(round(h * 0.34)))
    off = max(2, int(round(hw * 0.42)))
    lc = int(CX - off)  # left eye column
    style = sp["eyes"]
    small = sp["stage"] == 0 or h < 10

    if pose == "sleep":
        style = "sleepy"
    elif pose == "happy":
        style = "happy"
    elif pose == "attack" and style in ("dot", "big", "sleepy"):
        style = "angry"

    def eye_dot(c, y):
        cv.mset(c, y, DARK)
        cv.mset(c - 1, y, DARK)
        cv.mset(c, y + 1, DARK)
        cv.mset(c - 1, y + 1, DARK)

    if style == "dot":
        eye_dot(lc, ey)
        cv.mset(lc - 1, ey, WHITE)
    elif style == "big":
        if small:
            for yy in (ey, ey + 1):
                for xx in (lc - 1, lc):
                    cv.mset(xx, yy, WHITE)
            cv.mset(lc, ey + 1, DARK)
            cv.mset(lc - 1, ey + 1, DARK)
        else:
            for yy in range(ey, ey + 3):
                for xx in range(lc - 1, lc + 1):
                    cv.mset(xx, yy, WHITE)
            cv.mset(lc, ey + 1, DARK)
            cv.mset(lc, ey + 2, DARK)
            cv.mset(lc - 1, ey + 2, DARK)
            cv.mset(lc - 1, ey + 1, DARK)
    elif style == "angry":
        eye_dot(lc, ey + 1)
        cv.mset(lc - 1, ey - 1, DARK)
        cv.mset(lc, ey, DARK) if cv.get(lc, ey) else None
        cv.mset(lc - 2, ey - 1, DARK) if cv.get(lc - 2, ey - 1) else None
    elif style == "sleepy":
        cv.mset(lc, ey + 1, DARK)
        cv.mset(lc - 1, ey + 1, DARK)
    elif style == "happy":
        cv.mset(lc - 1, ey + 1, DARK)
        cv.mset(lc, ey, DARK)
        cv.mset(lc + 1, ey + 1, DARK)
    elif style == "cyclops":
        for yy in range(ey, ey + 4):
            for xx in (10, 11, 12, 13):
                cv.set(xx, yy, WHITE)
        for yy in (ey + 1, ey + 2):
            for xx in (11, 12):
                cv.set(xx, yy, DARK)
    elif style == "three":
        eye_dot(lc, ey + 1)
        cv.mset(lc - 1, ey + 1, WHITE)
        cv.mset(11, ey - 1, DARK)
        cv.mset(11, ey - 2, DARK)

    if "cheeks" in sp["features"] and pose != "sleep":
        cv.mset(lc - 2, ey + 3, ACC)
        cv.mset(lc - 3, ey + 3, ACC) if not small else None

    my = ey + (3 if small else 4)
    mouth = sp["mouth"]
    if pose == "attack":
        mouth = "open"
    elif pose == "happy":
        mouth = "open_s"
    elif pose == "sleep":
        mouth = "flat" if mouth not in ("none",) else "none"
    if mouth == "smile":
        cv.mset(10, my, MOUTH)
        cv.mset(11, my + 1, MOUTH)
    elif mouth == "flat":
        cv.mset(11, my, MOUTH)
        cv.mset(10, my, MOUTH)
    elif mouth == "fang":
        cv.mset(11, my, MOUTH)
        cv.mset(10, my, MOUTH)
        cv.mset(10, my + 1, WHITE)
    elif mouth == "cat":
        cv.mset(11, my - 1, MOUTH)
        cv.mset(11, my, MOUTH)
        cv.mset(10, my + 1, MOUTH)
    elif mouth == "open":
        for yy in (my, my + 1):
            for xx in (10, 11):
                cv.mset(xx, yy, MOUTH)
        cv.mset(11, my + 1, ACC)
    elif mouth == "open_s":
        cv.mset(11, my, MOUTH)
        cv.mset(10, my, MOUTH)
        cv.mset(11, my + 1, MOUTH)


# ---------------------------------------------------------------------------
# finishing
# ---------------------------------------------------------------------------
def finish(cv):
    g = cv.g
    # outline
    out = []
    for y in range(H):
        for x in range(W):
            if g[y][x] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if cv.get(x + dx, y + dy) not in (0, OUT):
                        out.append((x, y))
                        break
    for x, y in out:
        g[y][x] = OUT
    # shading + highlights on body colour only
    sh, hi = [], []
    for y in range(H):
        for x in range(W):
            if g[y][x] != BODY:
                continue
            if cv.get(x, y + 1) == OUT or (x > CX and cv.get(x + 1, y) == OUT):
                sh.append((x, y))
            elif x < CX and cv.get(x, y - 1) == OUT and cv.get(x - 1, y) in (BODY, OUT) and (x + y) % 2 == 0:
                hi.append((x, y))
    for x, y in sh:
        g[y][x] = SHADE
    for x, y in hi[:4]:
        g[y][x] = HI


def render_grid(sp, pose, scale):
    cv = Canvas()
    rng = random.Random(sp["id"])
    draw_body(cv, sp, scale)
    for f in sp["features"]:
        if f in PRE:
            FEATURES[f](cv, cv.bbox(), sp, rng)
    bb = cv.bbox()
    for f in sp["features"]:
        if f in PAINT:
            FEATURES[f](cv, bb, sp, rng)
    for f in sp["features"]:
        if f in STAMPED:
            FEATURES[f](cv, bb, sp, rng)
    draw_face(cv, bb, sp, pose)
    cv.extent = cv.bbox()
    finish(cv)
    return cv


def build(sp, pose="idle"):
    scale = STAGE_SCALE[sp["stage"]] * sp.get("size", 1.0) if sp["stage"] != 3 else sp.get("size", 1.0) * 0.95
    for _ in range(14):
        cv = render_grid(sp, pose, scale)
        bb = cv.extent
        if not cv.clipped and bb[2] >= 1 and bb[3] <= H - 3:
            break
        scale *= 0.94
    return cv


def to_image(cv, sp, dy=0):
    pal = palette(sp)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    for y in range(H):
        for x in range(W):
            v = cv.g[y][x]
            if v:
                ny = y + dy
                if 0 <= ny < H:
                    px[x, ny] = pal[v] + (255,)
    return img


def sprite_set(sp):
    base = build(sp, "idle")
    return {
        "0": to_image(base, sp),
        "1": to_image(base, sp, dy=1),
        "happy": to_image(build(sp, "happy"), sp),
        "attack": to_image(build(sp, "attack"), sp),
        "sleep": to_image(build(sp, "sleep"), sp, dy=1),
    }
