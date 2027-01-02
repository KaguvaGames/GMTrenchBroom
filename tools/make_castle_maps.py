"""Writes two levels of the demo: castle.map (an island castle at sunset) and forge.map (stone golems over a lake of lava). Open them in
TrenchBroom and build on: the script is only where they came from.
    python tools/make_castle_maps.py"""
import os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maplib import *

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NAMES = "lime stone tiles wood metal gold carpet grass dirt brick plaster stripes roof rock lava banner iron door".split()
LIME, STONE, TILES, WOOD, METAL, GOLD, CARPET, GRASS, DIRT, BRICK, PLASTER, STRIPES, ROOF, ROCK, LAVA, BANNER, IRON, DOOR = ["demo/" + n for n in NAMES]
rnd = random.Random(5)


def wedge(points, z0, z1, texture, grow=1.0, mid=None, **kw):
    """A pillar over any outline that bulges outwards; its top is `grow` times as wide"""
    mx, my = mid or (sum(p[0] for p in points) / len(points), sum(p[1] for p in points) / len(points))
    top = [(round(mx + (x - mx) * grow, 2), round(my + (y - my) * grow, 2), z1) for x, y in points]
    return hull(top, [(x, y, z0) for x, y in points], texture, **kw)


def turned(faces, x, y, degrees):
    """The same shape turned around a place"""
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    f = lambda p: (round(x + (p[0] - x) * c - (p[1] - y) * s, 3), round(y + (p[0] - x) * s + (p[1] - y) * c, 3), p[2])
    return [Face([f(p) for p in a.p], a.texture, a.offset, a.turn, a.scale) for a in faces]


def pointed(a): return lambda u: math.sqrt(max(0, 4 * a * a - (abs(u) + a) ** 2))


class Level:
    def __init__(self, **keys):
        self.m = Map()
        self.w = self.m.world
        self.w(**keys)

    def slab(self, along, u0, u1, v0, v1, b0, b1, t0, t1, texture, **kw):
        if along == "x": f = [(u0, v0, 0), (u1, v0, 1), (u1, v1, 1), (u0, v1, 0)]
        else: f = [(v0, u0, 0), (v1, u0, 0), (v1, u1, 1), (v0, u1, 1)]
        self.w(hull([(x, y, round((t0, t1)[k], 3)) for x, y, k in f], [(x, y, round((b0, b1)[k], 3)) for x, y, k in f], texture, **kw))

    def arch(self, along, c, a, foot, top, v0, v1, texture, n=8):
        """The wall above a pointed opening"""
        h = pointed(a)
        u = [-a + 2 * a * i / n for i in range(n + 1)]
        for p, q in zip(u, u[1:]): self.slab(along, c + p, c + q, v0, v1, foot + h(p), foot + h(q), top, top, texture)

    def ring(self, along, c, a, thick, foot, v0, v1, texture, n=8):
        h = pointed(a)
        u = [-a + 2 * a * i / n for i in range(n + 1)]
        for p, q in zip(u, u[1:]): self.slab(along, c + p, c + q, v0, v1, foot + h(p) - thick, foot + h(q) - thick, foot + h(p), foot + h(q), texture)

    def teeth(self, along, u0, u1, v0, v1, z, texture, size=28, high=30):
        """Battlements"""
        n = max(1, round((u1 - u0) / (size * 2)))
        step = (u1 - u0) / n
        for i in range(n):
            a, b = u0 + i * step + step * 0.25, u0 + i * step + step * 0.75
            self.w(box(a, v0, z, b, v1, z + high, texture) if along == "x" else box(v0, a, z, v1, b, z + high, texture))

    def tower(self, x, y, r, high, roof=True, n=12, z0=-40, texture=STONE):
        w = self.w
        w(prism(x, y, z0, 18, r + 10, n, LIME, 15, r2=r + 4)); w(prism(x, y, 18, high, r, n, texture, 15))
        w(prism(x, y, high * 0.55, high * 0.55 + 10, r + 4, n, LIME, 15))
        w(prism(x, y, high, high + 24, r, n, LIME, 15, r2=r + 16)); w(prism(x, y, high + 24, high + 34, r + 16, n, LIME, 15))
        for i in range(n):
            a = math.radians(15 + (i + 0.5) * 360 / n)
            d = (r + 8) * math.cos(math.pi / n) + 1
            cx, cy = x + d * math.cos(a), y + d * math.sin(a)
            self.w(turned(box(cx - 7, cy - 11, high + 34, cx + 7, cy + 11, high + 62, LIME), cx, cy, math.degrees(a)))
        if roof:
            w(prism(x, y, high + 34, high + 84, r - 14, n, PLASTER, 15)); w(prism(x, y, high + 84, high + 96, r + 6, n, WOOD, 15))
            w(prism(x, y, high + 96, high + 96 + r * 2.3, r + 12, n, ROOF, 15, r2=3)); w(prism(x, y, high + 90 + r * 2.3, high + 150 + r * 2.3, 2.5, 6, GOLD))
            w(box(x + 2, y - 1, high + 118 + r * 2.3, x + 46, y + 1, high + 144 + r * 2.3, BANNER, scale=(0.36, 0.2)))
        # small windows, lit from inside
        for k, a in enumerate(range(0, 360, 60)):
            a = math.radians(a + 30)
            z = high * (0.3 + 0.4 * (k % 2)) + 20
            cx, cy = x + r * 0.985 * math.cos(a), y + r * 0.985 * math.sin(a)
            self.w(turned(box(cx - 4, cy - 11, z - 6, cx + 5, cy + 11, z, LIME), cx, cy, math.degrees(a))); self.w(turned(box(cx - 4, cy - 7, z, cx + 1.5, cy + 7, z + 30, GOLD), cx, cy, math.degrees(a)))

    def flame(self, x, y, z, size): self.m.add("info_null", (x, y, z), flame=size)

    def torch(self, x, y, z, dx=0, dy=0, light=260, color="255 150 66", bowl=METAL):
        """On a wall behind it: dx, dy points into the wall"""
        self.w(prism(x, y, z, z + 16, 4, 6, bowl, r2=8))
        if dx or dy: self.w(box(min(x, x + dx * 18) - 2, min(y, y + dy * 18) - 2, z + 4, max(x, x + dx * 18) + 2, max(y, y + dy * 18) + 2, z + 8, bowl))
        self.flame(x, y, z + 27, 26); self.m.add("light", (x - dx * 8, y - dy * 8, z + 36), light=light, _color=color)

    def save(self, name):
        path = os.path.join(ROOT, "source", "GMTrenchBroom_gml", "datafiles", "levels", name)
        self.m.save(path)
        print(path, os.path.getsize(path), "bytes,", sum(len(b) for _, b, _ in self.m.entities), "brushes,", len(self.m.entities), "entities")


def castle():
    L = Level(message="The castle", _minlight=22, _minlight_color="120 130 190", _sunlight=250, _sun_mangle="38 -24 0", _sunlight_color="255 176 104", _sunlight2=118, _sunlight2_color="128 150 224", _fog_color="232 170 150",
              _fog_start=1500, _fog_end=9000, _sky="sunset", _sea=-130)
    w, m = L.w, L.m
    # ------------------------------------------------ the sea, the rock, the other shore
    w(box(-6000, -6000, -420, 6000, 6000, -400, ROCK, scale=(4, 4))); w(box(-6000, -6000, -396, 6000, 6000, -130, "demo/water", scale=(3, 3)))
    def island(cx, cy, rx, ry, n, top, skirt=1.24, texture=GRASS):
        o = []
        for i in range(n):
            a = 2 * math.pi * (i + 0.5) / n
            k = 1 + 0.07 * math.sin(i * 2.3) * (1 if n > 9 else 0)
            o.append((cx + rx * k * math.cos(a), cy + ry * k * math.sin(a)))
        # an outline that bulges outwards everywhere
        w(hull([(round(x, 1), round(y, 1), top) for x, y in o], [(round(cx + (x - cx) * skirt, 1), round(cy + (y - cy) * skirt, 1), top - 210) for x, y in o], {"top": texture, "side": ROCK, "bottom": ROCK}, scale=(2, 2)))
    island(560, 0, 860, 820, 9, -2)
    island(-1560, -60, 640, 760, 8, -2)
    for i in range(30):
        a = i * 12 + rnd.uniform(-4, 4)
        d = rnd.uniform(0.98, 1.12)
        x, y, s = 560 + 960 * d * math.cos(math.radians(a)), 920 * d * math.sin(math.radians(a)), rnd.uniform(40, 110)
        if x < -250 and abs(y) < 190: continue
        w(turned(wedge([(x - s, y - s * 0.7), (x + s * 0.8, y - s), (x + s, y + s * 0.6), (x - s * 0.5, y + s)], -260, rnd.uniform(-110, -24), ROCK, rnd.uniform(0.3, 0.6)), x, y, rnd.uniform(0, 90)))
    # ------------------------------------------------ the bridge
    for i in range(5):
        x = -360 - i * 156
        w(wedge([(x - 26, -62), (x + 26, -62), (x + 26, 62), (x - 26, 62)], -400, -40, STONE, 0.86)); w(box(x - 30, -66, -40, x + 30, 66, -24, LIME))
    for i in range(26):
        x = -1000 + i * 31
        w(box(x, -56, -12, x + 29, 56, 0, WOOD, offset=(rnd.randrange(0, 64), rnd.randrange(0, 64))))
    for s in (-1, 1):
        w(box(-1000, s * 52 - 5, -24, -194, s * 52 + 5, -12, WOOD))
        for i in range(11): w(box(-992 + i * 78, s * 52 - 4, -2, -984 + i * 78, s * 52 + 4, 40, WOOD))
        w(box(-1000, s * 52 - 3, 30, -194, s * 52 + 3, 36, WOOD))
    steps = [len(m.entities[0][1])]     # how many brushes there are after each part: the film of the saved level uses them
    # ------------------------------------------------ walls: 0..1120 x -520..520
    X0, X1, Y, T, H = 0, 1120, 520, 52, 200
    def wall(along, u0, u1, v0, v1, out):
        """out: 1 or -1, the side the enemy stands"""
        w(box(u0, v0, -40, u1, v1, H, STONE) if along == "x" else box(v0, u0, -40, v1, u1, H, STONE))
        e0, e1 = (v1, v1 + 10) if out > 0 else (v0 - 10, v0)
        a0, a1 = (v1 - 4, v1 + 10) if out > 0 else (v0 - 10, v0 + 4)
        put = lambda b0, b1, z0, z1, t: w(box(u0, b0, z0, u1, b1, z1, t) if along == "x" else box(b0, u0, z0, b1, u1, z1, t))
        put(e0, e1, H - 16, H, LIME); put(a0, a1, H, H + 14, LIME)
        L.teeth(along, u0, u1, a0, a1, H + 14, LIME)
        n = round((u1 - u0) / 130)
        for i in range(1, n):       # buttresses
            u = u0 + (u1 - u0) * i / n
            o = [(u - 13, v1), (u + 13, v1), (u + 13, v1 + 26), (u - 13, v1 + 26)] if out > 0 else [(u - 13, v0 - 26), (u + 13, v0 - 26), (u + 13, v0), (u - 13, v0)]
            lo = o if along == "x" else [(b, a) for a, b in o][::-1]
            edge = v1 if out > 0 else v0
            hi = [(x, edge if y != edge else y) if abs(y - edge) > 1 and along == "x" else ((edge if x != edge else x), y) if abs(x - edge) > 1 and along != "x" else (x, y) for x, y in lo]
            hi = [(x + (0.0), y) for x, y in hi]
            k = 8 * out
            hi = [(x, y + (k if abs(lo[j][1] - edge) > 1 else 0)) if along == "x" else (x + (k if abs(lo[j][0] - edge) > 1 else 0), y) for j, (x, y) in enumerate(hi)]
            w(hull([(x, y, 130) for x, y in hi], [(x, y, -40) for x, y in lo], LIME))
    wall("x", X0, X1, Y - T, Y, 1); wall("x", X0, X1, -Y, -Y + T, -1); wall("y", -Y, Y, X1 - T, X1, 1)
    wall("y", -Y, -150, X0, X0 + T, -1); wall("y", 150, Y, X0, X0 + T, -1)
    steps.append(len(m.entities[0][1]))
    for x, y, r, h, roof in ((0, 520, 84, 300, True), (0, -520, 84, 270, True), (1120, 520, 78, 290, True), (1120, -520, 92, 380, True)): L.tower(x, y, r, h, roof); steps.append(len(m.entities[0][1]))
    # ------------------------------------------------ the gate house
    for s in (-1, 1):
        L.tower(-16, s * 124, 58, 288, True, 12)
    GX0, GX1 = -44, 92
    for s in (-1, 1): w(box(GX0, min(s * 62, s * 130), -40, GX1, max(s * 62, s * 130), 290, STONE))
    w(box(GX0, -62, -16, GX1, 62, 0, TILES)); w(box(-194, -56, -60, GX0, 56, 0, {"all": STONE, "top": TILES}))
    L.arch("y", 0, 62, 104, 290, GX0, GX0 + 34, STONE); L.arch("y", 0, 62, 104, 290, GX1 - 34, GX1, STONE); w(box(GX0 + 34, -62, 226, GX1 - 34, 62, 290, WOOD))
    L.ring("y", 0, 74, 13, 104, GX0 - 9, GX0 + 2, LIME)
    for s in (-1, 1): w(box(GX0 - 9, min(s * 61, s * 74), 0, GX0 + 2, max(s * 61, s * 74), 104, LIME))
    w(box(GX0 - 8, -130, 290, GX1 + 8, 130, 302, LIME)); L.teeth("y", -130, 130, GX0 - 8, GX0 + 6, 302, LIME); L.teeth("y", -130, 130, GX1 - 6, GX1 + 8, 302, LIME)
    for s in (-1, 1): w(box(GX0 - 12, s * 96 - 17, 120, GX0 - 9, s * 96 + 17, 250, BANNER, scale=(0.28, 1.02))); L.torch(GX0 - 22, s * 92, 66, 1, 0, 300)
    steps.append(len(m.entities[0][1]))
    # the iron gate, and the lever for it
    bars = [box(6, y - 2.5, 4, 11, y + 2.5, 208, IRON) for y in range(-54, 55, 18)] + [box(5, -60, z, 12, 60, z + 5, IRON) for z in range(24, 208, 30)]
    bars += [hull(ring(8.5, y, 4, 3.5, 4, 45), ring(8.5, y, -4, 0.5, 4, 45), IRON) for y in range(-54, 55, 18)]
    m.add("obj_tb_door", brushes=bars, targetname="gate", height=190, travel=84, stay=14, _shadow=0)
    m.add("obj_tb_button", brushes=[box(-50, -88, 36, -44, -72, 52, {"all": METAL, "west": "demo/button"}, offset=(-8, 52))], target="gate", text="The gate goes up")
    # ------------------------------------------------ the yard
    w(box(T, -Y + T, -16, 700, Y - T, 0, GRASS)); w(box(92, -48, -2, 690, 48, 1.5, TILES)); w(box(T, -48, -2, 92, 48, 1.5, TILES))
    w(prism(390, 0, -2, 2, 128, 16, TILES, 11.25))
    # a well in the middle
    for i in range(12): a = i * 30; w(turned(box(390 + 30, -9.5, 0, 390 + 42, 9.5, 26, LIME), 390, 0, a))
    w(prism(390, 0, 2, 12, 31, 12, "demo/glass_blue"))
    for s in (-1, 1): w(box(386, s * 36 - 4, 26, 394, s * 36 + 4, 92, WOOD))
    w(hull([(388, -46, 118), (392, -46, 118), (392, 46, 118), (388, 46, 118)], [(356, -50, 90), (424, -50, 90), (424, 50, 90), (356, 50, 90)], ROOF)); w(box(387, -36, 76, 393, 36, 82, WOOD))
    # stalls with cloth roofs, barrels, crates, hay, trees
    def stall(x, y, t, a):
        for dx in (-40, 40):
            for dy in (-26, 26): w(turned(box(x + dx - 3, y + dy - 3, 0, x + dx + 3, y + dy + 3, 74 if dy > 0 else 88, WOOD), x, y, a))
        w(turned(box(x - 38, y - 22, 0, x + 38, y - 2, 30, WOOD), x, y, a))
        w(turned(hull([(x - 50, y - 38, 92), (x + 50, y - 38, 92), (x + 50, y + 36, 76), (x - 50, y + 36, 76)], [(x - 50, y - 38, 88), (x + 50, y - 38, 88), (x + 50, y + 36, 72), (x - 50, y + 36, 72)], t, scale=(0.5, 0.5)), x, y, a))
        for k in range(5): w(turned(box(x - 32 + k * 14, y - 18, 30, x - 22 + k * 14, y - 8, 36 + k % 3 * 3, [GOLD, CARPET, ROOF][k % 3]), x, y, a))
    stall(210, 330, CARPET, 0); stall(330, 340, BANNER, 8); stall(210, -330, BANNER, 180); stall(330, -340, CARPET, 172)
    for x, y in ((470, 300), (492, 318), (474, 326), (560, -300), (580, -318), (120, 180), (136, 196), (118, -190)): w(prism(x, y, 0, 15, 9, 10, WOOD, r2=12)); w(prism(x, y, 15, 30, 12, 10, WOOD, r2=9)); w(prism(x, y, 14, 17, 12.4, 10, METAL))
    for x, y, s, a in ((540, 320, 26, 10), (566, 334, 20, 40), (538, 322, 16, 30), (120, 330, 24, 0), (118, 362, 18, 20), (500, -330, 26, 15)):
        z = 26 if s == 16 else 0
        w(turned(box(x - s / 2, y - s / 2, z, x + s / 2, y + s / 2, z + s, WOOD), x, y, a))
    def tree(x, y, h, z=-2):
        w(prism(x, y, z - 6, z + h * 0.42, 8, 7, WOOD, r2=5))
        for k in range(3): w(prism(x, y, z + h * (0.26 + k * 0.22), z + h * (0.62 + k * 0.22), h * (0.30 - k * 0.07), 9, GRASS, k * 17, r2=2 if k == 2 else h * 0.07))
    for x, y, h in ((600, 380, 150), (640, 250, 120), (600, -390, 160), (100, 420, 130), (150, -420, 140), (-130, 420, 190), (-150, -360, 170), (-90, 620, 150), (200, 660, 180), (560, 700, 160), (900, 680, 190), (-160, 250, 130), (-120, -600, 180), (330, -680, 190), (760, -700, 170),
        (-1250, 260, 200), (-1400, 420, 230), (-1180, -330, 190), (-1330, -480, 220), (-1560, 240, 240), (-1640, -260, 230), (-1120, 420, 160), (-1480, -620, 210)): tree(x, y, h)
    # stairs up to the walk on the wall
    for i in range(12): w(box(560 + i * -24, 468 - 44, 0, 584 + i * -24, 468, 16.6 * (i + 1), LIME))
    steps.append(len(m.entities[0][1]))
    # ------------------------------------------------ the keep: 700..1068 x -230..230
    K0, K1, KY, KH = 700, 1030, 230, 430
    w(box(K0 - 14, -KY - 14, -40, K1 + 14, KY + 14, 2, LIME)); w(box(K0, -KY, 2, K1, KY, 4, TILES))
    for s in (-1, 1): w(box(K0, min(s * KY, s * (KY - 34)), 2, K1, max(s * KY, s * (KY - 34)), KH, STONE))
    w(box(K1 - 34, -KY, 2, K1, KY, KH, STONE))
    for s in (-1, 1): w(box(K0, min(s * 52, s * KY), 2, K0 + 34, max(s * 52, s * KY), 220, STONE))
    L.arch("y", 0, 52, 92, 220, K0, K0 + 34, STONE); L.ring("y", 0, 64, 12, 92, K0 - 8, K0 + 2, LIME)
    for s in (-1, 1): w(box(K0 - 8, min(s * 52, s * 64), 2, K0 + 2, max(s * 52, s * 64), 92, LIME))
    # above the door: three tall windows
    L.slab("y", -KY, KY, K0, K0 + 34, 220, 220, 250, 250, STONE)
    for c in (-130, 0, 130):
        L.slab("y", c - 100 if c else -65, c - 26, K0, K0 + 34, 250, 250, KH, KH, STONE) if c <= 0 else None
        L.slab("y", c + 26, c + 100 if c else 65, K0, K0 + 34, 250, 250, KH, KH, STONE) if c >= 0 else None
        L.arch("y", c, 26, 320, KH, K0, K0 + 34, STONE, 6); L.ring("y", c, 34, 8, 320, K0 - 5, K0 + 1, LIME, 6)
        m.add("info_null", (K0 + 18, c, 308), glass="60 124", look=2, seed=c + 7, _color=["255 120 80", "255 200 90", "120 190 255"][(c + 130) // 130])
    L.slab("y", -104, -65, K0, K0 + 34, 250, 250, KH, KH, STONE); L.slab("y", 65, 104, K0, K0 + 34, 250, 250, KH, KH, STONE)
    w(box(K0 - 12, -KY - 12, KH, K1 + 12, 60 - KY - 12, KH + 14, LIME)); w(box(K0 - 12, KY - 48, KH, K1 + 12, KY + 12, KH + 14, LIME)); w(box(K0 - 12, 60 - KY - 12, KH, K0 + 120, KY - 48, KH + 14, LIME)); w(box(K0 + 240, 60 - KY - 12, KH, K1 + 12, KY - 48, KH + 14, LIME))
    w(box(K0 + 120, 60 - KY - 12, KH, K0 + 240, -60, KH + 14, LIME)); w(box(K0 + 120, 60, KH, K0 + 240, KY - 48, KH + 14, LIME))
    for a, b in ((K0 - 12, K0 + 2), (K1 - 2, K1 + 12)): L.teeth("y", -KY - 12, KY + 12, a, b, KH + 14, LIME)
    for a, b in ((-KY - 12, -KY + 2), (KY - 2, KY + 12)): L.teeth("x", K0 - 12, K1 + 12, a, b, KH + 14, LIME)
    for x, y in ((K0, KY), (K0, -KY), (K1, KY), (K1, -KY)): L.tower(x, y, 44, KH + 40, True, 10)
    # inside: pillars, carpet, a throne, torches, the lift to the roof
    w(box(K0 + 34, -40, 4, K0 + 120, 40, 5, CARPET, scale=(0.625, 0.625), offset=(64, 64)))
    for x in (K0 + 90, K0 + 270):
        for s in (-1, 1): w(prism(x, s * 110, 4, 18, 22, 8, LIME, 22.5)); w(prism(x, s * 110, 18, KH - 24, 15, 10, STONE, 18)); w(prism(x, s * 110, KH - 24, KH, 15, 8, LIME, 22.5, r2=30)); L.torch(x - 22, s * 110, 84, 1, 0, 280)
    m.add("light", (K0 + 180, 0, 300), light=350, _color="255 190 120"); m.add("light", (K0 + 120, 0, 150), light=170, _color="255 170 100")
    m.add("obj_tb_lift", brushes=[prism(K0 + 180, 0, 4, 10, 56, 12, {"all": GOLD, "top": TILES}, 15), prism(K0 + 180, 0, 10, 12, 30, 12, GOLD, 15)], targetname="lift", height=432, travel=92, stay=5)
    for s in (-1, 1): w(box(K0 - 12, s * 100 - 20, 90, K0 - 8, s * 100 + 20, 215, BANNER, scale=(0.32, 0.98))); L.torch(K0 - 22, s * 72, 62, 1, 0, 300)
    for x, y, dx, dy in ((X0 + T + 12, 300, -1, 0), (X0 + T + 12, -300, -1, 0), (400, Y - T - 12, 0, 1), (400, -Y + T + 12, 0, -1)): L.torch(x, y, 90, dx, dy, 300)
    m.add("obj_tb_start", (-900, 0, 0), angle=0)
    for p in ((390, 0, 60), (K0 + 180, 0, 60), (K0 + 60, -160, KH + 40), (500, 440, 222), (-600, 0, 24)): m.add("obj_tb_coin", p, worth=1)
    m.add("obj_tb_message", brushes=[box(-190, -50, 0, -60, 50, 90, "tools/trigger")], text="Press the red button beside the gate")
    m.add("obj_tb_message", brushes=[box(K0 + 120, -60, 4, K0 + 240, 60, 90, "tools/trigger")], text="Up to the roof")
    w(_steps=" ".join(map(str, steps + [len(m.entities[0][1])])))
    L.save("castle.map")


def forge():
    L = Level(message="The golem forge", _minlight=20, _minlight_color="130 110 200", _fog_color="44 14 20", _fog_start=500, _fog_end=3600, _sky="0", _lava=-96)
    w, m = L.w, L.m
    LONG, HALF, TOP = 2100, 470, 620
    w(box(-260, -HALF - 60, -170, LONG + 300, HALF + 60, -150, ROCK)); w(box(-260, -HALF, -150, LONG + 300, HALF, -96, LAVA, scale=(2, 2)))
    for s in (-1, 1): w(box(-260, min(s * HALF, s * (HALF + 60)), -150, LONG + 300, max(s * HALF, s * (HALF + 60)), TOP, ROCK, scale=(2, 2)))
    w(box(-320, -HALF, -150, -260, HALF, TOP, ROCK, scale=(2, 2))); w(box(LONG + 300, -HALF, -150, LONG + 360, HALF, TOP, ROCK, scale=(2, 2))); w(box(-320, -HALF - 60, TOP, LONG + 360, HALF + 60, TOP + 40, ROCK, scale=(2, 2)))
    for x in range(-200, LONG + 300, 210):
        for y in (-330, 330): m.add("light", (x + (40 if y > 0 else -40), y, -60), light=360, _color="255 92 24")
    # rocks in the lava, and hanging ones
    for i in range(64):
        x, y, s = rnd.uniform(-220, LONG + 260), rnd.choice((-1, 1)) * rnd.uniform(190, 440), rnd.uniform(18, 54)
        w(turned(wedge([(x - s, y - s * 0.7), (x + s * 0.8, y - s), (x + s, y + s * 0.6), (x - s * 0.5, y + s)], -150, rnd.uniform(-84, -50), ROCK, rnd.uniform(0.35, 0.7)), x, y, rnd.uniform(0, 90)))
        x, y, s, h = rnd.uniform(-220, LONG + 260), rnd.uniform(-430, 430), rnd.uniform(20, 46), rnd.uniform(60, 210)
        w(hull(ring(x, y, TOP, s, 6, i * 20), ring(x, y, TOP - h, 2, 6, i * 20), ROCK))
    # ------------------------------------------------ the way: 128 wide on pillars
    def floor(x0, x1, half=84):
        w(box(x0, -half, -14, x1, half, 0, {"all": LIME, "top": TILES})); w(box(x0, -half - 6, -6, x1, -half, 6, LIME)); w(box(x0, half, -6, x1, half + 6, 6, LIME))
        n = max(1, round((x1 - x0) / 180))
        for i in range(n):
            c = x0 + (x1 - x0) * (i + 0.5) / n
            w(wedge([(c - 34, -half + 8), (c + 34, -half + 8), (c + 34, half - 8), (c - 34, half - 8)], -150, -30, STONE, 0.8)); w(box(c - 34, -half, -30, c + 34, half, -14, LIME))
    floor(-260, 420); floor(600, 1010); floor(1250, LONG + 300)
    # side places where the golems sleep, each behind a grille
    SIDE = []
    for x in (110, 760, 1420, 1700):
        for s in (-1, 1):
            a, b = sorted((s * 90, s * 250)); SIDE.append((x, s))
            w(box(x - 74, a, -14, x + 74, b, 0, {"all": LIME, "top": TILES})); w(wedge([(x - 50, a + 20), (x + 50, a + 20), (x + 50, b - 10), (x - 50, b - 10)], -150, -14, STONE, 0.9))
            # a niche: back, sides, arch
            c, d = sorted((s * 250, s * 290)); w(box(x - 110, c, -150, x + 110, d, 330, STONE))
            for k in (-1, 1): p, q = sorted((x + k * 74, x + k * 110)); e, f = sorted((s * 150, s * 250)); w(box(p, e, -150, q, f, 226, STONE)); w(box(p - 3, e - 3, 120, q + 3, f + 3, 130, LIME))
            e, f = sorted((s * 150, s * 190)); L.arch("x", x, 74, 130, 330, e, f, STONE); L.ring("x", x, 84, 11, 130, min(s * 143, s * 152), max(s * 143, s * 152), LIME)
            e, f = sorted((s * 190, s * 250)); w(box(x - 74, e, 250, x + 74, f, 330, STONE)); w(box(x - 118, min(s * 142, s * 290), 330, x + 118, max(s * 142, s * 290), 346, LIME))
            for k in (-1, 1): L.torch(x + k * 92, s * 132, 78, 0, s, 225, "255 140 60")
            m.add("light", (x, s * 196, 190), light=230, _color="110 190 255")
    # great ribs under the roof
    for x in range(-60, LONG + 300, 330):
        for s in (-1, 1):
            w(box(x - 26, min(s * 400, s * HALF), -150, x + 26, max(s * 400, s * HALF), 330, STONE)); y0, y1 = s * 400, s * 180
            o = sorted([(y0, 330, 420), (y1, 520, TOP)])
            L.slab("y", o[0][0], o[1][0], x - 26, x + 26, o[0][1], o[1][1], o[0][2], o[1][2], STONE)
            w(box(x - 26, min(s * 400, s * HALF), 330, x + 26, max(s * 400, s * HALF), TOP, STONE))
        w(box(x - 26, -180, 520, x + 26, 180, TOP, STONE))
        # chains with lamps
        w(box(x - 1.5, -1.5, 340, x + 1.5, 1.5, 520, IRON)); w(prism(x, 0, 318, 330, 30, 8, IRON, r2=36)); L.flame(x, 0, 350, 52); m.add("light", (x, 0, 300), light=470, _color="235 175 115")
    # ------------------------------------------------ what moves: blades, sliding stones, a lift
    for x, t in ((300, 110), (690, -150), (930, 150)):
        w(prism(x, 0, 0, 8, 26, 10, METAL))
        b = [prism(x, 0, 8, 46, 8, 8, METAL)]
        for k in range(2):
            b.append(turned(box(x + 6, -4, 24, x + 70, 4, 30, IRON), x, 0, k * 180)); b.append(turned(hull([(x + 20, -3, 28), (x + 76, -16, 28), (x + 88, 0, 28), (x + 20, 3, 28)], [(x + 20, -3, 26), (x + 76, -16, 26), (x + 88, 0, 26), (x + 20, 3, 26)], METAL), x, 0, k * 180))
        m.add("obj_tb_spinner", brushes=b, origin="%d 0 20" % x, travel=t)
    for x, go, t in ((465, 0, 0), (555, 0, 0.5), (1055, 0, 0.25), (1130, 0, 0.75), (1205, 0, 0)):
        m.add("obj_tb_platform", brushes=[box(x - 34, -44, -14, x + 34, 44, 0, {"all": STRIPES, "top": METAL}), prism(x, 0, -34, -14, 10, 8, METAL, r2=26)], far_y=64, seconds=3.6, start_at=t)
    # ------------------------------------------------ the gate at the end, and the heart of the forge
    E = LONG + 120
    for s in (-1, 1): w(box(E, min(s * 70, s * 400), -150, E + 40, max(s * 70, s * 400), 520, STONE))
    L.arch("y", 0, 70, 130, 520, E, E + 40, STONE); L.ring("y", 0, 82, 13, 130, E - 9, E + 2, GOLD)
    m.add("obj_tb_door", brushes=[box(E + 14, -72, 0, E + 26, 72, 250, IRON)] + [box(E + 11, y - 4, 0, E + 29, y + 4, 250, GOLD) for y in (-36, 0, 36)], targetname="end", height=236, travel=80, stay=8, _shadow=0)
    m.add("obj_tb_button", brushes=[box(E - 8, 84, 40, E, 100, 56, {"all": METAL, "west": "demo/button"}, offset=(-20, 56))], target="end", text="The last gate")
    for s in (-1, 1): L.torch(E - 20, s * 110, 76, 1, 0, 340)
    m.add("light", (E + 100, 0, 120), light=300, _color="120 220 255")
    # ------------------------------------------------ the golems: blocks, made in the editor like everything else. They look along x
    def golem(x, y, z, angle, name, size=1.0, wake=0, eyes="demo/eye"):
        k = size
        def b(x0, y0, z0, x1, y1, z1, t, grow=1.0):
            o = [(x + x0 * k, y + y0 * k), (x + x1 * k, y + y0 * k), (x + x1 * k, y + y1 * k), (x + x0 * k, y + y1 * k)]
            return wedge(o, z + z0 * k, z + z1 * k, t, grow, scale=(0.5, 0.5))
        at = "%s %s %s" % (num(x), num(y), num(z))
        m.add("obj_tb_golem", brushes=[b(-13, -22, 42, 15, 22, 74, ROCK, 1.28), b(-10, -15, 32, 11, 15, 42, STONE), b(15, -7, 52, 19, 7, 66, "demo/eye"), b(-19, -16, 60, -12, 16, 84, ROCK, 0.6)],
              origin=at, angle=angle, targetname=name, wake=wake, size=size, _minlight=1)
        part = lambda kind, side, bs: m.add("obj_tb_golem_part", brushes=bs, origin=at, angle=angle, target=name, part=kind, side=side)
        part("head", 0, [b(-6, -11, 74, 20, 11, 94, ROCK, 0.86), b(18, -9, 84, 22.5, -3, 89, eyes), b(18, 3, 84, 22.5, 9, 89, eyes), b(12, -11, 90, 23, 11, 95, STONE, 0.9)])
        for s in (-1, 1):
            f = lambda y0, y1: sorted((s * y0, s * y1))
            a0, a1 = f(31, 48); c0, c1 = f(33, 51); d0, d1 = f(7, 22); e0, e1 = f(5, 24)
            part("arm", s, [b(-9, a0, 50, 10, a1, 80, ROCK, 1.18), b(-7, c0 + s * 1, 30, 9, c1 - s * 3, 50, STONE), b(-10, c0, 10, 14, c1, 31, ROCK, 1.1)])
            part("leg", s, [b(-9, d0, 12, 9, d1, 34, STONE, 1.1), b(-11, e0, 0, 15, e1, 13, ROCK, 0.84)])
    for i, (x, s) in enumerate(SIDE): golem(x, s * 196, 0, 270 if s > 0 else 90, "golem%d" % i, 1.12, i * 0.35)
    golem(LONG + 40, 0, 0, 180, "king", 1.9, 4, "demo/eye")
    m.add("obj_tb_start", (-180, 0, 0), angle=0)
    for x in (-60, 510, 860, 1130, 1560): m.add("obj_tb_coin", (x, 0, 30), worth=1)
    L.save("forge.map")


castle()
forge()
