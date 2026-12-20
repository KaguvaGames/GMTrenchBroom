"""Writes the maps of the self-test and what must come out of them (expected.json), worked out here in another way than in the extension.
    python tools/make_test_maps.py"""
import json, math, os, shutil, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maplib import *

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
D = os.path.join(ROOT, "source", "GMTrenchBroom_gml", "datafiles", "test")
os.makedirs(D, exist_ok=True)
T = "test/corners"


def shapes():
    """name, faces"""
    out = [("box", box(0, 0, 0, 64, 96, 128, T)),
           ("turned pictures", box(128, 0, 0, 192, 64, 64, T, offset=(13, -7), turn=30, scale=(0.5, 2))),
           ("mirrored", box(256, 0, 0, 320, 64, 64, T, offset=(5.5, 3.25), turn=90, scale=(-1, 1))),
           ("wedge", hull([(384, 0, 64), (384, 0, 64), (384, 64, 64), (384, 64, 64)][:0] or [(384, 0, 64), (385, 0, 64), (385, 64, 64), (384, 64, 64)], [(384, 0, 0), (448, 0, 0), (448, 64, 0), (384, 64, 0)], T)),
           ("pyramid", hull([(543, 31, 80), (545, 31, 80), (545, 33, 80), (543, 33, 80)], [(512, 0, 0), (576, 0, 0), (576, 64, 0), (512, 64, 0)], T, turn=15)),
           ("six sides", prism(672, 32, 0, 48, 32, 6, T)),
           ("sixteen sides", prism(800, 32, 16, 112, 40, 16, T, 11.25)),
           ("cone", prism(928, 32, 0, 96, 40, 8, T, r2=10)),
           ("tiny", box(1024, 0, 0, 1025, 1, 1, T)),
           ("huge", box(-4096, 4096, -64, 4096, 8192, 0, T)),
           ("below zero", box(-300, -200, -100, -236, -137, -37, T, scale=(0.25, 0.25)))]
    c, s = math.cos(math.radians(27)), math.sin(math.radians(27))
    spin = lambda x, y, z: (round(1200 + c * x - s * y, 3), round(32 + s * x + c * y, 3), z)
    out.append(("turned box", hull([spin(x, y, 50) for x, y in ((-40, -20), (40, -20), (40, 20), (-40, 20))], [spin(x, y, 0) for x, y in ((-40, -20), (40, -20), (40, 20), (-40, 20))], T)))
    return out


def expect(faces):
    v, a, sides, corners = measure(faces)
    uvs = []
    for i, f in enumerate(faces):
        for p in polygon(faces, i): uvs.append([i, round(p[0], 4), round(-p[1], 4), round(p[2], 4), round(f.uv(p)[0] / 64, 5), round(f.uv(p)[1] / 64, 5)])
    return {"volume": v, "area": a, "sides": sides, "corners": corners, "uvs": uvs}


E = {}
for valve in (False, True):
    m = Map(valve)
    E["shapes"] = []
    for name, f in shapes():
        m.world(f); E["shapes"].append(dict(expect(f), what=name))
    m.save(os.path.join(D, "shapes_%s.map" % ("valve" if valve else "standard")), "\r\n" if valve else "\n")

# sides at exactly 45 degrees in the Standard format. Which way TrenchBroom lays their pictures was read from its own export (File, Export,
# Wavefront OBJ) of this map: one letter for each side, the axis it looks along
here = os.path.dirname(os.path.abspath(__file__))
shutil.copyfile(os.path.join(here, "editor_ties.map"), os.path.join(D, "ties.map"))
# the same maps as opened and saved again by TrenchBroom v2026.2
for f in os.listdir(os.path.join(here, "editor_saved")): shutil.copyfile(os.path.join(here, "editor_saved", f), os.path.join(D, "editor_" + f))
E["ties"] = open(os.path.join(here, "editor_ties.txt")).read().strip()

# faces that touch. hidden: how many each brush must lose
m = Map()
rows = [(box(0, 0, 0, 64, 64, 64, T), 1), (box(64, 0, 0, 128, 64, 64, T), 1),                         # two cubes side by side
        (box(256, 0, -16, 512, 256, 0, T), 0), (box(300, 50, 0, 364, 114, 64, T), 1),                # a cube on a floor: only its bottom goes
        (box(600, 0, -16, 728, 128, 0, T), 1),                                                         # a floor under four cubes is covered whole
        (box(600, 0, 0, 664, 64, 64, T), 3), (box(664, 0, 0, 728, 64, 64, T), 3), (box(600, 64, 0, 664, 128, 64, T), 3), (box(664, 64, 0, 728, 128, 64, T), 3),
        (box(800, 0, 0, 864, 64, 64, T), 0), (box(864, 0, 0, 928, 64, 64, "demo/glass_blue"), 1),    # glass doesn't hide the wall, the wall hides the glass
        (box(1000, 0, 0, 1064, 64, 64, T), 0), (box(1064, 0, 0, 1128, 64, 64, "tools/clip"), 0),     # clip hides nothing
        (box(1200, 0, 0, 1328, 128, 128, T), 0), (box(1232, 32, 32, 1264, 64, 64, T), 6),            # one inside another
        (box(1400, 0, 0, 1464, 64, 64, T), 0), (box(1465, 0, 0, 1529, 64, 64, T), 0)]                 # a gap of one unit
for f, _ in rows: m.world(f)
E["hidden"] = [n for _, n in rows]
m.save(os.path.join(D, "hidden.map"))

# layers and groups as the editor writes them, and things of all kinds
m = Map()
m.world(box(-512, -512, -16, 512, 512, 0, "demo/tiles"), message='The "first" level', _minlight=40, _fog_end=2000, _fog_start=100, _fog_color="10 20 30")
m.world(box(-512, -512, 0, -496, 512, 128, "demo/brick"), box(0, 100, 0, 64, 116, 64, "demo/brick"))
m.add("func_group", brushes=[box(100, 0, 0, 132, 32, 32, "demo/wood")], _tb_type="_tb_layer", _tb_name="Furniture", _tb_id=1, _tb_layer_sort_index=0)
m.add("func_group", brushes=[box(200, 0, 0, 232, 32, 32, "demo/wood")], _tb_type="_tb_group", _tb_name="Table", _tb_id=2, _tb_layer=1)
m.add("func_group", brushes=[box(300, 0, 0, 332, 32, 32, "demo/wood")], _tb_type="_tb_layer", _tb_name="Notes", _tb_id=3, _tb_layer_omit_from_export=1)
m.add("func_group", brushes=[], _tb_type="_tb_group", _tb_name="Inside notes", _tb_id=4, _tb_layer=3)
m.add("light", (0, 0, 100), _tb_group=4, light=100)
m.add("func_group", brushes=[], _tb_type="_tb_group", _tb_name="Inner", _tb_id=5, _tb_group=2)
m.add("obj_tb_thing", (10, 20, 30), _tb_group=5, angle=90, speed_up="2.5", title="Hello world", targetname="one", target="two", count="7", color_of="255 128 0")
m.add("obj_tb_thing", (40, 20, 30), targetname="two", target="nobody", angles="-30 45 10", title="", big="1e3")
m.add("obj_tb_mover", brushes=[box(0, 200, 0, 64, 216, 96, "demo/door")], targetname="gate", height="-5.5", angle="-1")
m.add("obj_tb_mover", brushes=[box(300, 300, 0, 364, 364, 16, "demo/metal")], origin="332 332 0", _solid=0)
m.add("trigger_once", brushes=[box(-100, -100, 0, -36, -36, 64, "tools/trigger")], target="gate")
m.add("no_such_object", (1, 2, 3), score=5, layer=6, depth=7, visible=0)
m.add("light_spot", (0, 0, 200), target="two", light=500, _cone=40)
m.save(os.path.join(D, "things.map"))

# curved patches
m = Map(game="GMTrenchBroom")
m.world(box(-64, -64, -16, 320, 192, 0, "demo/tiles"))
flat = [[(x * 32, y * 32, 32, x / 2, 1 - y / 2) for y in range(3)] for x in range(3)]
m.entities[0][2].append((T, 3, 3, flat))
r = 64
quarter = [[(200 + dx, y * 64, dz, u, 1 - y / 2) for y in range(3)] for (dx, dz, u) in ((-r, 0, 0), (-r, r, 0.5), (0, r, 1))]
m.entities[0][2].append(("demo/metal", 3, 3, quarter))
m.save(os.path.join(D, "patches.map"))

# a place to walk and to look at light
m = Map()
m.world(box(-512, -512, -16, 512, 512, 0, "demo/tiles"), _minlight=0)
m.world(box(200, -512, 0, 216, 512, 128, "demo/brick"))                                              # a wall
for i in range(8): m.world(box(-200 - i * 24 - 24, -64, 0, -200 - i * 24, 64, 16 * (i + 1), "demo/stone"))   # stairs to the west
m.world(box(0, 200, 0, 64, 264, 24, "demo/stone"))                                                     # too high for a step
m.world(hull([(100, 300, 96), (101, 300, 96), (101, 400, 96), (100, 400, 96)], [(-66, 300, 0), (101, 300, 0), (101, 400, 0), (-66, 400, 0)], "demo/stone"))   # 30 degrees
m.world(hull([(-150, 300, 160), (-149, 300, 160), (-149, 400, 160), (-150, 400, 160)], [(-242, 300, 0), (-149, 300, 0), (-149, 400, 0), (-242, 400, 0)], "demo/stone"))   # 60 degrees
m.world(box(0, -300, 64, 128, -172, 80, "demo/wood"))                                                  # a table: one fits under it only crouching
m.add("obj_tb_mover", brushes=[box(-64, -400, 0, 64, -330, 16, "demo/metal")], targetname="lift")
m.add("light", (64, -236, 200), light=400)
m.save(os.path.join(D, "walk.map"))

with open(os.path.join(D, "expected.json"), "w", newline="\n") as f: json.dump(E, f, separators=(",", ":"))
for f in sorted(os.listdir(D)): print(f, os.path.getsize(os.path.join(D, f)))
for s in E["shapes"]: print("%-16s volume %.3f area %.3f sides %d corners %d" % (s["what"], s["volume"], s["area"], s["sides"], s["corners"]))
