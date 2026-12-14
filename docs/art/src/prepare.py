"""Extract the shipping idle art (PNG first, then Swift) without running the asset writer."""
import ast
import json
import re
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[3]
WATCH = ROOT / "WatchPet WatchKit App"
TEMP = Path(tempfile.gettempdir()) / "dragonfish-1b853b5f"
TEMP.mkdir(exist_ok=True)
data = json.loads((WATCH / "Assets/EvolutionData.json").read_text(encoding="utf8"))
source = (WATCH / "Views/PixelSpriteView.swift").read_text(encoding="utf8")
registry = {}
for key, frames, colors in re.findall(
    r'r\["(\w+)"\] = SpriteDefinition\(frames: (\[.*?\]), palette: \[(.*?)\]\)', source, re.S
):
    palette = {0: (0, 0, 0, 0)}
    for index, rgb in re.findall(r"(\d+): Color\((.*?)\)", colors):
        palette[int(index)] = tuple(round(255 * float(c)) for c in re.findall(r"[\d.]+", rgb)) + (255,)
    for i, grid in enumerate(ast.literal_eval(re.sub("//[^\n]*", "", frames))):
        assert len(grid) == 16 and all(len(row) == 16 for row in grid), key
        im = Image.new("RGBA", (16, 16))
        im.putdata([palette[v] for row in grid for v in row])
        registry[f"{key}_{i}"] = im


def image(key):
    path = WATCH / "Sprites.xcassets" / f"{key}.imageset" / f"{key}.png"
    if not path.exists():
        return registry[key]
    assert json.loads((path.parent / "Contents.json").read_text())["images"][0]["filename"] == path.name
    im = Image.open(path).convert("RGBA")
    assert im.size == (24, 24) and im.getbbox(), key
    return im


sheet = Image.new("RGB", (960, 800), "#050A1A")
draw = ImageDraw.Draw(sheet)
art = {}
for i, species in enumerate(data["species"]):
    prefix = species["spritePrefix"]
    frames = [image(f"{prefix}_{n}") for n in range(species["frameCount"])]
    im = frames[0]
    if im.width == 24:
        for suffix in ["attack", "sleep", "happy"]:
            image(f"{prefix}_{suffix}")
    if im.tobytes() == frames[1].tobytes():
        print("Static idle:", prefix)
    x, y = i % 8 * 120, i // 8 * 160
    for j, frame in enumerate(frames):
        size = 96 if not j else 40
        tile = frame.resize((size, size), Image.Resampling.NEAREST)
        sheet.paste(tile, (x + (12 if not j else 75), y + (0 if not j else 100)), tile)
    draw.text((x + 4, y + 108), species["name"], fill="white")
    tile = im.crop(im.getbbox())
    art[species["name"]] = [
        ["%02x%02x%02x" % tile.getpixel((x, y))[:3] if tile.getpixel((x, y))[3] else ""
         for x in range(tile.width)] for y in range(tile.height)
    ]
sheet.save(TEMP / "audit.png")
(TEMP / "sprites.json").write_text(json.dumps(art))

# Sparky on an unmasked dial. Keep the antenna inside the watch's circular crop.
icon = Image.new("RGB", (1024, 1024), "#1E1040")
pen = ImageDraw.Draw(icon)
pen.ellipse((86, 86, 938, 938), fill="#050A1A", outline="#8B5CF6", width=32)
for x, y in [(512, 160), (160, 512), (864, 512), (512, 864)]:
    pen.rectangle((x - 24, y - 24, x + 23, y + 23), "#00D4FF")
spark = image("baby_spark_0")
spark = spark.crop(spark.getbbox())
spark = spark.resize((spark.width * 64, spark.height * 64), Image.Resampling.NEAREST)
icon.paste(spark, ((1024 - spark.width) // 2, (1024 - spark.height) // 2), spark)
for target in [WATCH, ROOT / "WatchPet iOS"]:
    catalog = target / "Assets.xcassets/AppIcon.appiconset"
    entry, = json.loads((catalog / "Contents.json").read_text())["images"]
    assert entry["size"] == "1024x1024" and entry["filename"] == "AppIcon.png"
    icon.save(catalog / entry["filename"])
