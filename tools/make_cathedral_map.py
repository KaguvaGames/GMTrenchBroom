"""Writes the cathedral of the demo (datafiles/levels/cathedral.map). Open it in TrenchBroom and build on: the script is only where it came from.
    python tools/make_cathedral_map.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maplib import *

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIME, STONE, TILES, VAULT, WOOD, METAL, GOLD, CARPET = ["demo/" + n for n in "lime stone tiles vault wood metal gold carpet".split()]
BAY, BAYS, HALF, SIDE = 256, 7, 192, 384    # length of a bay, half the width of the nave, and of the whole
LONG = BAY * BAYS
m = Map()
w = m.world
w(message="The cathedral", _minlight=34, _fog_color="38 34 52", _fog_start=700, _fog_end=5200, _show=1)


def slab(along, u0, u1, v0, v1, b0, b1, t0, t1, texture, **kw):
    """A piece of a wall that runs along x or y: from u0 to u1, thick from v0 to v1, its lower edge from b0 to b1, its upper from t0 to t1"""
    if along == "x": f = [(u0, v0, 0), (u1, v0, 1), (u1, v1, 1), (u0, v1, 0)]
    else: f = [(v0, u0, 0), (v1, u0, 0), (v1, u1, 1), (v0, u1, 1)]
    w(hull([(x, y, round((t0, t1)[k], 3)) for x, y, k in f], [(x, y, round((b0, b1)[k], 3)) for x, y, k in f], texture, **kw))


def pointed(a, flat=1.0):
    """Height of a pointed arch over its foot, at u from -a to a"""
    return lambda u: flat * math.sqrt(max(0, 4 * a * a - (abs(u) + a) ** 2))


def cuts(a, n): return [round(-a * math.cos(math.pi * i / n), 3) if n > 6 else -a + 2 * a * i / n for i in range(n + 1)]


def over_arch(along, c, a, foot, top, v0, v1, texture, n=8, **kw):
    """The wall above a pointed opening"""
    h, u = pointed(a), cuts(a, n)
    for p, q in zip(u, u[1:]): slab(along, c + p, c + q, v0, v1, foot + h(p), foot + h(q), top, top, texture, **kw)


def ring_arch(along, c, a, thick, foot, v0, v1, texture, n=8, flat=1.0, **kw):
    """A rib: follows the arch, `thick` high"""
    h, u = pointed(a, flat), cuts(a, n)
    for p, q in zip(u, u[1:]): slab(along, c + p, c + q, v0, v1, foot + h(p) - thick, foot + h(q) - thick, foot + h(p), foot + h(q), texture, **kw)


def window(along, c, half, a, sill, foot, low, top, v0, v1, texture):
    """One bay of a wall with a pointed window"""
    slab(along, c - half, c + half, v0, v1, low, low, sill, sill, texture)
    slab(along, c - half, c - a, v0, v1, sill, sill, top, top, texture)
    slab(along, c + a, c + half, v0, v1, sill, sill, top, top, texture)
    slab(along, c - a, c + a, v0, v1, sill, sill, foot, foot, "tools/clip") if low == 0 else None
    over_arch(along, c, a, foot, top, v0, v1, texture)


def glass(at, wide, high, look, seed, into=None, far=0, color="255 255 255"):
    """What the demo draws in an opening: coloured glass, and the beam that comes in. A point entity, so that the editor shows it"""
    k = dict(glass="%d %d" % (wide, high), look=look, seed=seed, _color=color)
    if into: k.update(beam="%g %g %g" % into, beam_far=far)
    m.add("info_null", at, **k)


# ------------------------------------------------------------ floor, carpet, steps
w(box(-32, -SIDE - 24, -16, LONG + 32, SIDE + 24, 0, TILES, scale=(1, 1)))
w(box(24, -44, 0, 1408, 44, 1, CARPET, scale=(0.6875, 0.6875), offset=(64, 64)))
for i in range(3): w(box(1408 + i * 28, -HALF + 30, 0, LONG, HALF - 30, 8 * (i + 1), {"all": LIME, "top": TILES}))
w(box(1660, -62, 24, 1712, 62, 66, {"all": LIME, "top": GOLD})); w(box(1654, -70, 66, 1718, 70, 72, GOLD)); w(box(1652, -22, 24, 1660, 22, 72, CARPET))

# ------------------------------------------------------------ columns and the arches between them
for i in range(BAYS + 1):
    x = i * BAY
    for s in (-1, 1):
        y = s * HALF
        w(prism(x, y, 0, 14, 36, 8, LIME, 22.5)); w(prism(x, y, 14, 24, 32, 8, STONE, 22.5, r2=27))
        w(prism(x, y, 24, 176, 24, 12, LIME, 15)); w(prism(x, y, 176, 190, 25, 8, STONE, 22.5, r2=37)); w(box(x - 28, y - 26, 190, x + 28, y + 26, 198, LIME))
        # a thin shaft up the wall to the vault
        w(prism(x, y - s * 22, 198, 584, 8, 8, LIME, 22.5)); w(prism(x, y - s * 22, 584, 600, 9, 8, STONE, 22.5, r2=16))
for i in range(BAYS):
    c = i * BAY + BAY / 2
    for s in (-1, 1):
        v0, v1 = (HALF - 14, HALF + 14) if s > 0 else (-HALF - 14, -HALF + 14)
        slab("x", c - 128, c - 100, v0, v1, 198, 198, 392, 392, LIME); slab("x", c + 100, c + 128, v0, v1, 198, 198, 392, 392, LIME)
        over_arch("x", c, 100, 198, 392, v0, v1, LIME)
        ring_arch("x", c, 101, 11, 198, v0 - 7, v1 + 7, STONE)
        # a ledge, and the upper wall with its window
        f0, f1 = (HALF - 24, HALF + 14) if s > 0 else (-HALF - 14, -HALF + 24)
        slab("x", c - 128, c + 128, f0, f1, 392, 392, 402, 402, STONE)
        window("x", c, 128, 46, 432, 500, 402, 640, v0, v1, LIME)
        ring_arch("x", c, 54, 9, 500, v0 - 5, v1 + 5, STONE); slab("x", c - 54, c - 46, v0 - 5, v1 + 5, 432, 432, 500, 500, STONE); slab("x", c + 46, c + 54, v0 - 5, v1 + 5, 432, 432, 500, 500, STONE)
        slab("x", c - 60, c + 60, v0 - 7, v1 + 7, 424, 424, 433, 433, STONE)
        # the outer wall of the aisle, and its roof
        o0, o1 = (SIDE, SIDE + 24) if s > 0 else (-SIDE - 24, -SIDE)
        window("x", c, 128, 54, 104, 212, 0, 400, o0, o1, LIME)
        ring_arch("x", c, 62, 9, 212, o0 - 5, o1 + 5, STONE); slab("x", c - 62, c - 54, o0 - 5, o1 + 5, 104, 104, 212, 212, STONE); slab("x", c + 54, c + 62, o0 - 5, o1 + 5, 104, 104, 212, 212, STONE)
        slab("x", c - 70, c + 70, o0 - 8, o1 + 8, 94, 94, 105, 105, STONE)
        a0, a1 = sorted((s * (HALF + 14), s * (SIDE + 24)))
        w(box(c - 128, a0, 392, c + 128, a1, 408, {"all": STONE, "bottom": WOOD}))
        for k in (-128, -43, 43): w(box(c + k - 5, a0, 380, c + k + 5, a1, 392, WOOD))
# the vault
FOOT, FLAT = 600, 0.62
arch, u = pointed(HALF + 14, FLAT), cuts(HALF + 14, 12)
for i in range(BAYS):
    for p, q in zip(u, u[1:]): slab("y", p, q, i * BAY, (i + 1) * BAY, FOOT + arch(p), FOOT + arch(q), FOOT + arch(p) + 30, FOOT + arch(q) + 30, VAULT)
for i in range(BAYS + 1):
    ring_arch("y", 0, HALF - 4, 15, FOOT + 6, i * BAY - 9, i * BAY + 9, LIME, n=12, flat=FLAT)
w(box(0, -6, FOOT + arch(0) - 13, LONG, 6, FOOT + arch(0) + 2, GOLD))

# ------------------------------------------------------------ the east end: three tall windows and the rose
V0, V1, TOP = LONG, LONG + 28, 900
for c in (-104, 0, 104): window("y", c, 52, 32, 120, 260 if c == 0 else 230, 0, 352, V0, V1, LIME)
for s in (-1, 1): slab("y", *sorted((s * 156, s * (SIDE + 24))), V0, V1, 0, 0, 352, 352, LIME)
R, Z = 128, 520
e = cuts(R, 16)
hole = lambda t: math.sqrt(max(0, R * R - t * t))
for p, q in zip(e, e[1:]):
    slab("y", p, q, V0, V1, 352, 352, Z - hole(p), Z - hole(q), LIME); slab("y", p, q, V0, V1, Z + hole(p), Z + hole(q), TOP, TOP, LIME)
    for s in (-1, 1):   # its frame
        a, b = [Z + s * hole(t) for t in (p, q)], [Z + s * hole(t) * 0.93 for t in (p, q)]
        lo, hi = (b, a) if s > 0 else (a, b)
        slab("y", p * 0.985, q * 0.985, V0 - 9, V1, lo[0], lo[1], hi[0] + 0.2, hi[1] + 0.2, STONE)
for s in (-1, 1): slab("y", *sorted((s * R, s * (HALF + 14))), V0, V1, 352, 352, TOP, TOP, LIME)
# the west end, with its door
for s in (-1, 1): slab("y", *sorted((s * 60, s * (SIDE + 24))), -28, 0, 0, 0, 400, 400, LIME)
over_arch("y", 0, 60, 140, 400, -28, 0, LIME); ring_arch("y", 0, 70, 12, 140, -6, 8, STONE); w(box(-20, -60, 0, -10, 60, 250, WOOD, scale=(0.5, 0.5)))
slab("y", -HALF - 14, HALF + 14, -28, 0, 400, 400, TOP, TOP, LIME)

# ------------------------------------------------------------ benches
for i in range(12):
    x = 330 + i * 82
    for s in (-1, 1):
        y0, y1 = sorted((s * 58, s * 156))
        w(box(x, y0, 16, x + 20, y1, 20, WOOD)); w(box(x - 4, y0, 0, x, y1, 44, WOOD))
        for y in (y0 - 3, y1): w(box(x - 6, y, 0, x + 22, y + 3, 30, WOOD))

# ------------------------------------------------------------ light: torches, chandeliers, candles
def flame(x, y, z, size): m.add("info_null", (x, y, z), flame=size)
for i in range(1, BAYS):
    for s in (-1, 1):
        x, y = i * BAY, s * (HALF - 40)
        w(box(x - 3, *sorted((y, y + s * 18)), 134, x + 3, 138, METAL) if False else box(x - 3, min(y, y + s * 18), 134, x + 3, max(y, y + s * 18), 138, METAL)); w(prism(x, y, 128, 146, 4, 6, METAL, r2=8))
        flame(x, y, 156, 24); m.add("light", (x, y - s * 6, 168), light=300, _color="255 150 66")
for i in range(3):
    x = 320 + i * 416
    w(box(x - 1, -1, 372, x + 1, 1, 780, METAL)); w(prism(x, 0, 330, 338, 62, 12, GOLD, 15)); w(prism(x, 0, 338, 372, 10, 6, GOLD, r2=3))
    for k in range(12):
        a = math.radians(k * 30)
        cx, cy = round(x + 56 * math.cos(a), 2), round(56 * math.sin(a), 2)
        w(prism(cx, cy, 338, 350, 2.5, 4, "demo/plaster", 45)); flame(cx, cy, 355, 10)
    m.add("light", (x, 0, 392), light=330, _color="230 165 95"); m.add("light", (x, 0, 300), light=230, _color="200 140 80")
for y in (-56, -40, 40, 56): w(prism(1690, y, 72, 72 + 34, 2.5, 6, "demo/plaster")); flame(1690, y, 112, 12)
m.add("light", (1684, 0, 128), light=260, _color="255 190 110")
for s in (-1, 1):
    for k in range(3):
        x, y, h = 1500 + k * 44, s * 138, 70 + 12 * k
        w(prism(x, y, 24, 24 + h, 3, 6, GOLD)); w(prism(x, y, 24, 30, 11, 8, GOLD)); flame(x, y, 24 + h + 9, 16)
    m.add("light", (1544, s * 130, 140), light=230, _color="255 180 100")

# ------------------------------------------------------------ the sun through the glass
SUN = (0.22, 0.70, -0.68)
l = math.sqrt(dot(SUN, SUN)); SUN = tuple(c / l for c in SUN)
def dim(color, much):
    """the glass's colour on the floor: deeper and darker than the glass"""
    c = [int(v) / 255 for v in color.split()]
    return " ".join(str(round(255 * much * v ** 1.7)) for v in c)
COLORS = ["255 96 70", "255 196 80", "90 230 150", "90 170 255", "190 110 255", "255 120 170", "255 210 110"]
for i in range(BAYS):
    c = i * BAY + BAY / 2
    for y, z, high, wide, cone, far, k in ((-SIDE - 12, 206, 205, 108, 17, 330, 0), (-HALF, 506, 152, 92, 13, 620, 3)):
        color = COLORS[(i + k) % 7]
        glass((c, y, z), wide + 8, high + 8, 1, i + k * 10, SUN, far, color)
        m.add("light_spot", tuple(round(p - q * 720, 2) for p, q in zip((c, y, z), SUN)), light=2300, _color=dim(color, 0.40), _cone=cone * 1.5, _softcone=cone * 1.4, target="sun%d_%d" % (i, k))
        m.add("info_null", tuple(round(p + q * 50, 2) for p, q in zip((c, y, z), SUN)), targetname="sun%d_%d" % (i, k))
        glass((c, -y, z), wide + 8, high + 8, 1, i + k * 10 + 5, color=COLORS[(i + k + 3) % 7])
for k, c in enumerate((-104, 0, 104)): glass((LONG + 14, c, 220 if c == 0 else 205), 72, 210 if c == 0 else 180, 2, 60 + k, color=COLORS[k * 2])
IN = (-0.86, 0.0, -0.51)
glass((LONG + 14, 0, Z), 2 * R, 2 * R, 3, 77, IN, 760, "255 190 110")
m.add("light_spot", (LONG + 14 + 0.86 * 800, 0, Z + 0.51 * 800), light=2300, _color="66 42 20", _cone=30, _softcone=28, target="rose"); m.add("info_null", (LONG + 14 - 86, 0, Z - 51), targetname="rose")
m.add("light", (1500, 0, 540), light=420, _color="120 110 200")

m.add("obj_tb_start", (72, 0, 0), angle=0)
for p in ((1690, 0, 96), (640, -290, 24), (1150, 290, 24)): m.add("obj_tb_coin", p, worth=1)
path = os.path.join(ROOT, "source", "GMTrenchBroom_gml", "datafiles", "levels", "cathedral.map")
m.save(path)
print(path, os.path.getsize(path), "bytes,", sum(len(b) for _, b, _ in m.entities), "brushes,", len(m.entities), "entities")
