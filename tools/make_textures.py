"""Draws the pictures of the demo: simple ones of our own, no one else's work in them.   python tools/make_textures.py"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
D = os.path.join(ROOT, "source", "GMTrenchBroom_gml", "datafiles", "textures")
rng = np.random.default_rng(7)


def noise(n, cells, amount):
    """soft noise that repeats"""
    a = rng.random((cells, cells))
    im = Image.fromarray((np.tile(a, (3, 3)) * 255).astype("uint8")).resize((n * 3, n * 3), Image.BICUBIC).crop((n, n, n * 2, n * 2))
    return (np.asarray(im, dtype=float) / 255 - 0.5) * amount


def base(n, color, *layers):
    a = np.zeros((n, n, 3)) + np.array(color, dtype=float)
    for cells, amount in layers: a += noise(n, cells, amount)[..., None]
    return a


def save(name, a, alpha=None):
    a = np.clip(a, 0, 255).astype("uint8")
    im = Image.fromarray(a, "RGB")
    if alpha is None: im = im.quantize(128, dither=Image.Dither.NONE)
    else: im.putalpha(Image.fromarray(alpha.astype("uint8")))
    path = os.path.join(D, name + ".png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, optimize=True)


def blocks(n, w, h, shift, gap, color, mortar, spread, bevel=18):
    """bricks or tiles: each with its own shade, lighter at the top and left edge, darker at the others"""
    a = base(n, mortar, (32, 20), (n // 2, 14))
    for r in range(n // h):
        off = (r % 2) * shift
        for c in range(n // w):
            x0, y0 = c * w + off, r * h
            shade = rng.uniform(-spread, spread)
            tint = rng.uniform(-4, 4, 3)
            for y in range(y0, y0 + h - gap):
                for x in range(x0, x0 + w - gap):
                    v = np.array(color) + shade + tint
                    if y == y0 or x == x0: v = v + bevel
                    if y == y0 + h - gap - 1 or x == x0 + w - gap - 1: v = v - bevel
                    a[y % n, x % n] = v
    return a + noise(n, 64, 16)[..., None] + noise(n, 16, 14)[..., None]


def main():
    n = 128
    save("demo/brick", blocks(n, 32, 16, 16, 2, (150, 84, 66), (112, 104, 98), 16))
    save("demo/stone", blocks(n, 64, 32, 32, 2, (132, 132, 136), (84, 84, 88), 12))
    save("demo/tiles", blocks(n, 32, 32, 0, 1, (150, 146, 136), (96, 92, 86), 8, 10))
    save("demo/plaster", base(n, (196, 186, 166), (8, 14), (32, 10), (64, 10)))
    save("demo/concrete", base(n, (126, 128, 132), (8, 18), (32, 12), (64, 16)))
    save("demo/grass", base(n, (84, 128, 62), (8, 26), (32, 26), (64, 44)))
    save("demo/dirt", base(n, (128, 100, 70), (8, 24), (32, 22), (64, 30)))
    # planks
    a = base(n, (146, 104, 64), (4, 10))
    for p in range(4):
        shade, grain = rng.uniform(-12, 12), rng.random((n, 8))
        g = np.asarray(Image.fromarray((np.tile(grain, (3, 1)) * 255).astype("uint8")).resize((32, n * 3), Image.BICUBIC).filter(ImageFilter.GaussianBlur(0.8)), dtype=float)[n:2 * n] / 255 - 0.5
        a[:, p * 32:p * 32 + 32] += shade + (g * 34)[..., None]
        a[:, p * 32] -= 46; a[:, p * 32 + 1] += 12
        y = rng.integers(0, n); a[y, p * 32:p * 32 + 32] -= 46
    save("demo/wood", a)
    # metal plates with rivets
    a = blocks(n, 64, 64, 0, 1, (112, 122, 136), (58, 62, 70), 6, 24)
    im = Image.fromarray(np.clip(a, 0, 255).astype("uint8")); d = ImageDraw.Draw(im)
    for x in range(0, n, 64):
        for y in range(0, n, 64):
            for dx, dy in ((7, 7), (55, 7), (7, 55), (55, 55)):
                d.ellipse((x + dx - 2, y + dy - 2, x + dx + 2, y + dy + 2), fill=(170, 180, 192)); d.arc((x + dx - 2, y + dy - 2, x + dx + 2, y + dy + 2), 0, 180, fill=(60, 66, 76))
    save("demo/metal", np.asarray(im, dtype=float))
    # yellow and black, for edges
    y, x = np.mgrid[0:64, 0:64]
    s = ((x + y) // 16) % 2
    save("demo/stripes", np.where(s[..., None] == 0, (222, 176, 44), (44, 44, 46)) + noise(64, 32, 14)[..., None])
    # a door: 128 x 128, two panels
    im = Image.fromarray(np.clip(base(n, (70, 96, 124), (16, 8), (64, 8)), 0, 255).astype("uint8")); d = ImageDraw.Draw(im)
    for y0 in (8, 68):
        d.rectangle((10, y0, 117, y0 + 51), outline=(40, 58, 78), width=3); d.line((13, y0 + 49, 115, y0 + 49, 115, y0 + 3), fill=(120, 148, 178), width=2)
    save("demo/door", np.asarray(im, dtype=float))
    # a button: 32 x 32
    for name, c in (("button", (204, 60, 48)), ("button_on", (70, 190, 90))):
        im = Image.new("RGB", (128, 128), (88, 92, 100)); d = ImageDraw.Draw(im)
        d.rectangle((0, 0, 127, 127), outline=(52, 56, 62), width=10); d.ellipse((22, 22, 106, 106), fill=tuple(v // 2 for v in c)); d.ellipse((28, 24, 100, 96), fill=c); d.ellipse((42, 34, 66, 52), fill=tuple(min(255, v + 80) for v in c))
        save("demo/" + name, np.asarray(im.resize((32, 32), Image.LANCZOS), dtype=float))
    # a fence one sees through
    big = Image.new("L", (256, 256), 0); d = ImageDraw.Draw(big)
    for k in range(-256, 513, 64): d.line((k, 0, k + 256, 256), fill=255, width=10); d.line((k, 256, k + 256, 0), fill=255, width=10)
    d.rectangle((0, 0, 255, 13), fill=255); d.rectangle((0, 242, 255, 255), fill=255)
    al = np.where(np.asarray(big.resize((64, 64), Image.LANCZOS)) > 110, 255, 0)
    save("demo/hole_fence", base(64, (150, 156, 164), (32, 24)), al)
    save("demo/glass_blue", base(64, (150, 200, 220), (4, 12)), np.full((64, 64), 255))
    save("demo/water", base(64, (60, 120, 160), (4, 30), (8, 26), (16, 14)))
    # the cathedral
    save("demo/lime", blocks(n, 64, 32, 32, 1, (190, 176, 150), (138, 126, 106), 9, 9))
    a = base(n, (30, 44, 104), (8, 16), (32, 12), (64, 12))
    y, x = np.mgrid[0:n, 0:n]
    for cx, cy in ((32, 32), (96, 96)):
        dx, dy = np.abs(x - cx), np.abs(y - cy)
        star = np.clip(1.6 - (np.sqrt(dx) + np.sqrt(dy)) / 2.9, 0, 1)[..., None]
        a = a * (1 - star) + np.array((250, 208, 110)) * star
    save("demo/vault", a)
    save("demo/gold", base(64, (214, 164, 72), (4, 26), (16, 22), (32, 16)))
    # red, with a gold border along x: 128 units across
    a = base(n, (138, 22, 34), (32, 14), (64, 18))
    edge = np.minimum(y, n - 1 - y)
    a = np.where(((edge > 6) & (edge < 11) | (edge > 19) & (edge < 21))[..., None], np.array((214, 160, 70)) + noise(n, 64, 30)[..., None], a)
    dia = (np.abs((x % 32) - 16) + np.abs(edge - 40) * 1.0 < 7) | (np.abs((x % 64) - 32) + np.abs(edge - 63) < 9)
    a = np.where(dia[..., None], np.array((190, 126, 56)), a)
    save("demo/carpet", a)
    # for the tests: red at the top left, green top right, blue bottom left, white bottom right, and a black F in the middle
    im = Image.new("RGB", (64, 64)); d = ImageDraw.Draw(im)
    for c, r in (((220, 40, 40), (0, 0, 31, 31)), ((40, 200, 60), (32, 0, 63, 31)), ((50, 70, 220), (0, 32, 31, 63)), ((240, 240, 240), (32, 32, 63, 63))): d.rectangle(r, fill=c)
    d.rectangle((24, 14, 29, 49), fill=(0, 0, 0)); d.rectangle((24, 14, 43, 19), fill=(0, 0, 0)); d.rectangle((24, 28, 38, 33), fill=(0, 0, 0))
    save("test/corners", np.asarray(im, dtype=float))
    # the textures with a meaning
    def tool(name, color, letters):
        im = Image.new("RGB", (64, 64), color); d = ImageDraw.Draw(im); light = tuple(int(v + (255 - v) * 0.45) for v in color)
        for l in letters: d.line(l, fill=light, width=6)
        d.rectangle((0, 0, 63, 63), outline=light, width=2)
        save("tools/" + name, np.asarray(im, dtype=float))
    tool("clip", (176, 74, 122), [(20, 16, 44, 16), (20, 16, 20, 48), (20, 48, 44, 48)])
    tool("skip", (138, 138, 64), [(20, 16, 44, 16), (20, 16, 20, 32), (20, 32, 44, 32), (44, 32, 44, 48), (20, 48, 44, 48)])
    tool("trigger", (192, 112, 32), [(16, 16, 48, 16), (32, 16, 32, 48)])
    tool("sky", (80, 144, 208), [(14, 40, 50, 40), (22, 30, 42, 30)])
    im = Image.new("RGB", (64, 64), (140, 140, 150)); d = ImageDraw.Draw(im); d.rectangle((0, 0, 31, 31), fill=(160, 160, 170)); d.rectangle((32, 32, 63, 63), fill=(160, 160, 170))
    save("tools/floor", np.asarray(im, dtype=float))
    # the castle and the forge. Added after the others: the dice of those stay the same
    a = base(n, (64, 84, 118), (8, 16), (64, 12))
    for r in range(8):                                     # slates
        for c in range(9):
            x0, y0, shade = c * 16 + (r % 2) * 8 - 8, r * 16, rng.uniform(-14, 14)
            for yy in range(16):
                for xx in range(16):
                    v = np.array((70, 92, 128)) + shade + (7 - yy) * 1.1
                    if yy > 12 - 0.09 * (xx - 7.5) ** 2 and yy > 11: v = v * 0.62
                    if xx == 0: v = v * 0.72
                    a[y0 + yy, (x0 + xx) % n] = v
    save("demo/roof", a + noise(n, 64, 12)[..., None])
    a = base(n, (112, 104, 102), (4, 34), (8, 30), (16, 26), (32, 22), (64, 26))
    crack = np.abs(noise(n, 8, 2.0) + noise(n, 16, 0.9)) < 0.045
    save("demo/rock", np.where(crack[..., None], a * 0.62, a))
    v = np.abs(noise(n, 6, 2.0) + noise(n, 14, 0.9))
    k = np.clip(1 - v / 0.34, 0, 1)[..., None]
    save("demo/lava", np.array((110, 22, 8)) * (1 - k) + np.array((255, 196, 60)) * k ** 1.3 + np.array((120, 40, 0)) * (k * (1 - k) * 2) + noise(n, 32, 20)[..., None])
    a = base(n, (150, 26, 40), (64, 16), (32, 10))         # a banner: a gold border and a crown
    edge = np.minimum(np.minimum(x, n - 1 - x), np.minimum(y, n - 1 - y))
    gold = np.array((232, 180, 76)) + noise(n, 64, 20)[..., None]
    crown = (y > 66) & (y < 82) & (abs(x - 64) < 30) | (y > 40) & (y <= 66) & (np.abs((x - 34) % 20 - 10) < (y - 40) * 0.40) & (abs(x - 64) < 30)
    save("demo/banner", np.where(((edge > 5) & (edge < 12) | crown)[..., None], gold, a))
    a = base(64, (74, 78, 90), (8, 18), (32, 18)); a[:, :2] += 18; a[:, -2:] -= 18
    save("demo/iron", a)
    save("demo/eye", base(32, (120, 240, 255), (4, 10)))
    total = sum(os.path.getsize(os.path.join(b, f)) for b, _, fs in os.walk(D) for f in fs)
    print("pictures:", total, "bytes")


main()
