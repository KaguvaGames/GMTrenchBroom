"""Writes the demo level (datafiles/levels/house.map). Open it in TrenchBroom and build on: the script is only where it came from.
    python tools/make_demo_map.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maplib import *

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BRICK, STONE, TILES, PLASTER, WOOD, METAL, GRASS, DIRT, STRIPES, CONCRETE = ["demo/" + n for n in "brick stone tiles plaster wood metal grass dirt stripes concrete".split()]
m = Map()
w = m.world
half = dict(scale=(0.5, 0.5))

w(message="The house", _minlight=44, _sunlight=170, _sunlight_color="255 236 200", _sun_mangle="215 -48 0", _sunlight2=80, _sunlight2_color="170 200 255",
  _fog_color="150 186 214", _fog_start=900, _fog_end=4200)

# ------------------------------------------------------------ the hall: 0..512 x 0..384, 256 high. Walls are 16 thick, brick outside
def wall(x1, y1, z1, x2, y2, z2, inner, outer=BRICK):
    t = {"all": outer}
    t[inner] = PLASTER
    w(box(x1, y1, z1, x2, y2, z2, t))

w(box(-16, -16, -16, 528, 400, 0, TILES))
w(box(-16, -16, 256, 528, 400, 272, {"all": CONCRETE, "bottom": WOOD}))
wall(-16, -16, 0, 0, 400, 256, "east")
wall(0, 384, 0, 528, 400, 256, "south")
# the south wall has a window
wall(0, -16, 0, 160, 0, 256, "north"); wall(352, -16, 0, 512, 0, 256, "north"); wall(160, -16, 0, 352, 0, 48, "north"); wall(160, -16, 136, 352, 0, 256, "north")
w(box(160, -10, 48, 352, -6, 136, "demo/glass_blue"))
w(box(160, -20, 44, 352, 4, 49, WOOD)); w(box(252, -12, 48, 260, -4, 136, WOOD)); w(box(160, -12, 88, 252, -4, 94, WOOD)); w(box(260, -12, 88, 352, -4, 94, WOOD))
# the east wall: a door below, a way out to the balcony above
wall(512, -16, 0, 528, 144, 256, "west"); wall(512, 144, 112, 528, 240, 256, "west"); wall(512, 240, 0, 528, 288, 256, "west"); wall(512, 288, 0, 528, 384, 128, "west"); wall(512, 288, 232, 528, 384, 256, "west")
for y in (140, 236): w(box(508, y, 0, 532, y + 8, 116, METAL))
w(box(508, 148, 112, 532, 236, 120, METAL))
# stairs along the north wall up to a landing
for i in range(8): w(box(96 + i * 32, 296, 0, 96 + i * 32 + 32, 384, 16 * (i + 1), {"all": STONE, "top": WOOD}))
w(box(352, 288, 112, 512, 384, 128, {"all": WOOD, "bottom": WOOD})); w(box(352, 296, 0, 368, 384, 112, STONE))
# the railing: a fence one sees through
w(box(352, 288, 128, 512, 290, 168, {"all": "demo/hole_fence"})); w(box(352, 286, 168, 512, 292, 172, WOOD))
# columns, beams, a table and crates
for x in (128, 384):
    w(prism(x, 144, 0, 16, 30, 8, STONE, 22.5)); w(prism(x, 144, 16, 224, 20, 8, STONE, 22.5)); w(prism(x, 144, 224, 240, 30, 8, STONE, 22.5))
for x in (128, 384): w(box(x - 12, 0, 240, x + 12, 384, 256, WOOD))
w(box(208, 40, 32, 304, 88, 38, WOOD))
for x, y in ((212, 44), (292, 44), (212, 76), (292, 76)): w(box(x, y, 0, x + 8, y + 8, 32, WOOD))
w(box(8, 40, 0, 56, 88, 48, WOOD)); w(box(8, 92, 0, 48, 132, 40, WOOD)); w(hull(ring(30, 66, 80, 24, 4, 60), ring(30, 66, 48, 24, 4, 60), WOOD))
w(box(440, 8, 0, 496, 64, 56, METAL))

# ------------------------------------------------------------ outside: 528..1424 x -320..704
def ground(x1, y1, x2, y2, t): w(box(x1, y1, -16, x2, y2, 0, t))
ground(528, -320, 880, 704, GRASS); ground(1200, -320, 1424, 704, GRASS); ground(880, -320, 1200, -112, GRASS); ground(880, 144, 1200, 704, GRASS)
w(box(-16, -320, -16, 528, -16, 0, GRASS)); w(box(-16, 400, -16, 528, 704, 0, GRASS))
w(box(528, 152, 0, 880, 232, 2, TILES))
# the pool: deeper in the middle, with a rim
w(box(896, -96, -80, 1184, 128, -64, TILES)); w(box(880, -112, -80, 896, 144, 8, STONE)); w(box(1184, -112, -80, 1200, 144, 8, STONE)); w(box(896, -112, -80, 1184, -96, 8, STONE)); w(box(896, 128, -80, 1184, 144, 8, STONE))
for i in range(5): w(box(896 + i * 20, -16, -64, 916 + i * 20, 48, -13 * i - 4, STONE))
w(box(896, -96, -60, 1184, 128, -10, "demo/water"))
# walls around it all, with clip on top: nobody climbs over, but one sees the sky
for x1, y1, x2, y2 in ((-32, -336, 1440, -320), (-32, 704, 1440, 720), (1424, -320, 1440, 704), (-32, -320, -16, 704)):
    w(box(x1, y1, -16, x2, y2, 96, STONE)); w(box(x1, y1, 96, x2, y2, 400, "tools/clip"))
# the balcony and its roof post
w(box(528, 280, 112, 672, 392, 128, {"all": WOOD, "side": STRIPES})); w(prism(656, 296, 0, 112, 8, 6, METAL)); w(prism(656, 376, 0, 112, 8, 6, METAL))
w(box(528, 280, 128, 672, 282, 168, "demo/hole_fence")); w(box(528, 390, 128, 672, 392, 168, "demo/hole_fence"))
# a hill with a ramp, and a look-out
w(hull([(1200, 448, 64), (1360, 448, 64), (1360, 640, 64), (1200, 640, 64)], [(1168, 416, 0), (1392, 416, 0), (1392, 672, 0), (1168, 672, 0)], {"top": GRASS, "side": DIRT}))
w(hull([(1048, 500, 64), (1200, 500, 64), (1200, 580, 64), (1048, 580, 64)][0:0] or [(1180, 500, 62), (1200, 500, 64), (1200, 580, 64), (1180, 580, 62)], [(976, 500, 0), (1200, 500, 0), (1200, 580, 0), (976, 580, 0)], {"top": DIRT, "side": DIRT, "bottom": DIRT}))
for x, y in ((1224, 480), (1336, 480), (1224, 608), (1336, 608)): w(prism(x, y, 64, 176, 8, 8, STONE))
w(hull([(1272, 536, 232), (1288, 536, 232), (1288, 552, 232), (1272, 552, 232)], [(1200, 456, 176), (1360, 456, 176), (1360, 632, 176), (1200, 632, 176)], {"top": BRICK, "side": BRICK, "bottom": WOOD}))
# trees
for x, y, h in ((720, 560, 150), (620, -200, 130), (1300, -180, 170), (980, 320, 140), (200, 560, 150), (330, -190, 120)):
    w(prism(x, y, 0, h * 0.4, 8, 6, WOOD, r2=6)); w(prism(x, y, h * 0.3, h * 0.72, 48, 8, GRASS, 10, r2=26)); w(prism(x, y, h * 0.62, h * 1.1, 34, 8, GRASS, 30, r2=3))

# ------------------------------------------------------------ what moves, each with brushes of its own
m.add("obj_tb_door", brushes=[box(516, 148, 0, 524, 236, 112, "demo/door", offset=(-20, 0))], targetname="front_door", height=104, travel=90, stay=4, _shadow=0)
for at, box_ in (((0, 0), box(500, 118, 44, 512, 134, 60, {"all": METAL, "west": "demo/button"}, offset=(-22, 28))), ((0, 0), box(528, 250, 44, 540, 266, 60, {"all": METAL, "east": "demo/button"}, offset=(6, 28)))):
    m.add("obj_tb_button", brushes=[box_], target="front_door", text="Press E, A or tap: the door opens")
m.add("obj_tb_lift", brushes=[box(680, 288, 0, 776, 384, 8, {"all": STRIPES, "top": METAL})], targetname="lift", height=120, travel=60, stay=2)
m.add("obj_tb_spinner", brushes=[box(1060, 8, 40, 1068, 24, 122, METAL), box(960, 10, 112, 1168, 22, 120, STRIPES)], origin="1064 16 80", travel=40)
m.add("obj_tb_message", brushes=[box(680, 250, 0, 776, 288, 80, "tools/trigger")], text="Step on the plate: it takes you up")
m.add("obj_tb_message", brushes=[box(1200, 460, 64, 1360, 628, 130, "tools/trigger")], text="The look-out. All of this is one .map file")

# ------------------------------------------------------------ places
m.add("obj_tb_start", (72, 200, 0), angle=0)
for i, p in enumerate(((256, 64, 60), (432, 336, 150), (600, 336, 150), (1040, 80, -30), (1280, 544, 92), (30, 66, 104), (700, -240, 24), (120, 620, 24))): m.add("obj_tb_coin", p, worth=5 if i == 4 else 1)
m.add("light", (128, 220, 208), light=330, _color="255 214 160"); m.add("light", (384, 220, 208), light=330, _color="255 214 160")
m.add("light", (440, 340, 224), light=170, _color="255 200 140")
m.add("light_spot", (256, 64, 236), light=420, target="table", _cone=50, _softcone=30, _color="255 240 210"); m.add("info_null", (256, 64, 30), targetname="table")
m.add("light", (600, 336, 96), light=190, _color="255 120 80"); m.add("light", (1280, 544, 168), light=240, _color="255 210 150")
m.add("light", (1140, 16, -30), light=180, _color="90 220 255")
path = os.path.join(ROOT, "source", "GMTrenchBroom_gml", "datafiles", "levels", "house.map")
os.makedirs(os.path.dirname(path), exist_ok=True)
m.save(path)
print(path, os.path.getsize(path), "bytes,", sum(len(b) for _, b, _ in m.entities), "brushes,", len(m.entities), "entities")
