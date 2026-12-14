"""Blender 3.6 background only. Run prepare.py first in regular Python."""
import json
import math
import sys
import tempfile
from pathlib import Path

import bpy
from mathutils import Euler

assert bpy.app.background, "Use a separate background Blender process"
OUT = Path(__file__).resolve().parents[1]
BRAND, = [line.partition("=")[2].strip() for line in
          (OUT.parents[1] / "Config/Brand.xcconfig").read_text().splitlines()
          if line.partition("=")[0].strip() == "PET_DISPLAY_NAME"]
TEMP = Path(tempfile.gettempdir()) / "dragonfish-1b853b5f"
ART = json.loads((TEMP / "sprites.json").read_text())
INK, PAPER, SUN, ICE, LILAC = "151035", "fff6dc", "ffcf39", "58e1ff", "b699ff"
START = ["Flameling", "Sproutling", "Sparky", "Shady"]
ACCENTS = ["ff9062", "92ec95", ICE, LILAC]
PREVIEW = "--proof" in sys.argv


def material(hexcode):
    mat = bpy.data.materials.get(hexcode)
    if not mat:
        mat = bpy.data.materials.new(hexcode)
        mat.diffuse_color = [pow(v / 255, 2.2) for v in bytes.fromhex(hexcode)] + [1]
    return mat


def finish(color, bevel):
    obj = bpy.context.object
    obj.data.materials.append(material(color))
    if bevel:
        mod = obj.modifiers.new("Cut edge", "BEVEL")
        mod.width, mod.segments = bevel, 3
    return obj


def block(x, y, z, w, h, d, color, bevel=0, angle=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z))
    obj = bpy.context.object
    obj.dimensions = (w, h, d)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler.z = angle
    return finish(color, bevel)


def disc(x, y, z, radius, color):
    bpy.ops.mesh.primitive_cylinder_add(vertices=128, radius=radius, depth=.08, location=(x, y, z))
    return finish(color, .025)


def label(x, y, body, size, color=PAPER, z=.15):
    bpy.ops.object.text_add(location=(x, y, z))
    text = finish(color, 0).data
    text.body, text.size, text.space_character = body, size, 1.12
    text.align_x, text.align_y = "CENTER", "CENTER"
    text.offset = size * .012
    text.extrude = .008


def charm(name, x, y, span, tilt=0, base=.6):
    # One bevelled relief mesh per mascot. Raised faces sit on a dark backing.
    grid = ART[name]
    w, h = len(grid[0]), len(grid)
    step = span / max(w, h)
    mesh = bpy.data.meshes.new(name)
    vertices, faces, indices, colors = [], [], [], []
    for row, line in enumerate(grid):
        for col, color in enumerate(line):
            if not color:
                continue
            for layer, paint in enumerate([INK, color]):
                if paint not in colors:
                    colors.append(paint)
                i = len(vertices)
                r = .496 if layer else .57
                for z in ((.32, .95) if layer else (-.55, .34)):
                    for dx, dy in [(-r, -r), (r, -r), (r, r), (-r, r)]:
                        vertices.append(((col + .5 - w/2 + dx)*step, (h/2 - row - .5 + dy)*step, z*step))
                for face in [(3,2,1,0), (4,5,6,7), (0,1,5,4), (1,2,6,5), (2,3,7,6), (3,0,4,7)]:
                    faces.append(tuple(i + k for k in face))
                    indices.append(colors.index(paint))
    mesh.from_pydata(vertices, [], faces)
    for color in colors:
        mesh.materials.append(material(color))
    mesh.polygons.foreach_set("material_index", indices)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = (x, y, base)
    obj.rotation_euler = Euler((.13, -.17, tilt))
    edge = obj.modifiers.new("Enamel", "BEVEL")
    edge.width, edge.segments = step * .035, 2


def setup(bg):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 2 if PREVIEW else 8
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 2
    scene.render.resolution_x = scene.render.resolution_y = 512 if PREVIEW else 2160
    scene.render.resolution_percentage = 100
    scene.render.image_settings.color_mode = "RGB"
    scene.view_settings.view_transform = "Standard"
    scene.world = bpy.data.worlds.new("Softbox")
    scene.world.color = (.48, .48, .55)
    bpy.ops.object.camera_add(location=(0, 0, 22))
    scene.camera = bpy.context.object
    scene.camera.data.type, scene.camera.data.ortho_scale = "ORTHO", 12
    bpy.ops.object.light_add(type="AREA", location=(-5, 6, 12))
    light = bpy.context.object
    light.rotation_euler = (-light.location).to_track_quat("-Z", "Y").to_euler()
    light.data.energy, light.data.size = 1450, 5
    block(0, 0, -.25, 15, 15, .4, bg)


def save(name):
    scene = bpy.context.scene
    scene.name = name
    scene.render.filepath = str((TEMP if PREVIEW else OUT) / (name + ".png"))
    if not PREVIEW:
        bpy.context.preferences.filepaths.save_version = 0
        scene.render.filepath = "//../" + name + ".png"
        bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "src" / (name + ".blend")), compress=True)
    bpy.ops.render.render(write_still=True)


def dial(radius, color):
    for i in range(60):
        a = math.tau * i / 60
        major = i % 5 == 0
        block(radius*math.sin(a), radius*math.cos(a), .08, .105 if major else .045,
              .42 if major else .16, .08, color, .01, -a)


for index, cast in enumerate([START, ["Bytebun", "Briarlord", "Magmadon", "Wispurr"]]):
    setup(INK)
    label(0, 5.40, "%s    /    0%d     +     %s" % (BRAND, index + 1, "HATCHLINGS" if not index else "ENCOUNTERS"), .41)
    for i, name in enumerate(cast):
        x, y = (-2.78 if i % 2 == 0 else 2.78), (2.32 if i < 2 else -2.93)
        color = ACCENTS[i]
        block(x, y, 0, 5.23, 4.92, .1, color, .045)
        disc(x, y + .29, .09, 1.9, PAPER)
        charm(name, x, y + .29, 3.05, (-1)**i * .075, .85)
        label(x, y - 1.99, name.upper(), .42, INK)
    save(["starters", "showcase"][index])

setup("372473")
dial(5.46, LILAC)
disc(0, 0, .015, 4.83, INK)
label(0, 3.52, BRAND, 1.05, SUN)
for name, x, y, angle, color in zip(START, [-1.87, 1.69, -1.69, 1.87],
                                     [1.24, 1.24, -1.95, -1.95], [.19, -.18, -.16, .2], ACCENTS):
    disc(x, y, .11, 1.51, color)
    charm(name, x, y, 2.43, angle, .88)
label(0, -4.02, "HATCH DAY    /    WHO'S INSIDE?", .33)
save("hatch-day")

setup("ffad56")
label(0, 5.06, "FROM SPARK TO SKY", .8, INK)
label(0, 4.29, BRAND + "    /    FIRE EVOLUTION", .31, INK)
for i, (name, span) in enumerate([("Flameling", 1.75), ("Cindercat", 2.45), ("Phoenyx", 3.62)]):
    x, y = -3.8 + 3.8*i, -2.66 + 1.9*i
    block(x, (y-8)/2, .01, 3.8, y+8, .11, ["a52d36", "702342", INK][i])
    disc(x, y + .57, .13, 1.53, ["ffdf84", "fff0ae", PAPER][i])
    charm(name, x, y + .65, span, .08, .85)
    label(x, y-1.58, "0%d   /   %s" % (i+1, name.upper()), .29, PAPER)
save("fire-line")
