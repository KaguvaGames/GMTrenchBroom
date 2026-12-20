"""Compares a picture of TrenchBroom's own 3D view with what the self-test expects, corner by corner (test/expected.json).
    python tools/compare_with_editor.py <picture of the whole editor window, 1600 x 1000, showing test/shapes_*.map as it opens> [picture to write]
The view is found from its first camera place (-80 -128 96, looking at 0 0 0); the width of the lens is fitted."""
import json, math, os, sys
import numpy as np
from PIL import Image
ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "source", "GMTrenchBroom_gml", "datafiles")
X0, Y0, X1, Y1 = 9, 107, 1235, 863                              # the 3D view inside the window
shot = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(float)[Y0:Y1, X0:X1]
tex = np.asarray(Image.open(os.path.join(ROOT, "textures", "test", "corners.png")).convert("RGB")).astype(float)
shapes = json.load(open(os.path.join(ROOT, "test", "expected.json")))["shapes"]
H, W = shot.shape[:2]
eye = np.array([-80., -128., 96.])
f = -eye / np.linalg.norm(eye); r = np.cross(f, [0, 0, 1]); r /= np.linalg.norm(r); u = np.cross(r, f)

def draw(focal, step=1):
    xs, ys = np.meshgrid(np.arange(0, W, step), np.arange(0, H, step))
    d = f + ((xs + .5 - W / 2) / focal)[..., None] * r - ((ys + .5 - H / 2) / focal)[..., None] * u
    out = np.full(d.shape, -1.); depth = np.full(d.shape[:2], 1e9)
    for s in shapes:
        sides = {}
        for i, x, y, z, a, b in s["uvs"]: sides.setdefault(i, []).append((x, -y, z, a, b))
        near, far, which, planes = np.full(depth.shape, 0.), np.full(depth.shape, 1e9), np.full(depth.shape, -1), []
        mid = np.mean([c[:3] for p in sides.values() for c in p], 0)
        for k, p in enumerate(sides.values()):
            p = np.array(p); best = max(((i, j) for i in range(1, len(p)) for j in range(i + 1, len(p))), key=lambda q: np.linalg.norm(np.cross(p[q[0], :3] - p[0, :3], p[q[1], :3] - p[0, :3])))
            e1, e2 = p[best[0]] - p[0], p[best[1]] - p[0]
            n = np.cross(e1[:3], e2[:3]); n /= np.linalg.norm(n)
            if np.dot(n, p[0, :3] - mid) < 0: n = -n
            planes.append((p[0], e1, e2)); dn = d @ n; t = np.dot(n, p[0, :3] - eye) / np.where(abs(dn) < 1e-12, 1e-12, dn)
            hit = (dn < 0) & (t > near); near[hit] = t[hit]; which[hit] = k
            back = (dn > 0) & (t < far); far[back] = t[back]
        for k, (p0, e1, e2) in enumerate(planes):
            m = (which == k) & (near < far) & (near < depth)
            if not m.any(): continue
            q = eye + d[m] * near[m][:, None] - p0[:3]
            A = np.stack([e1[:3], e2[:3]], 1); c = q @ np.linalg.pinv(A).T
            uv = p0[3:] + c[:, :1] * e1[3:] + c[:, 1:] * e2[3:]
            i = np.floor((uv % 1) * 64).astype(int) % 64
            out[m] = tex[i[:, 1], i[:, 0]]; depth[m] = near[m]
    return out

def kind(a):                                                    # red, green, blue, white, black, nothing
    c = np.array([[230, 50, 50], [45, 215, 65], [65, 85, 230], [225, 225, 225], [0, 0, 0], [38, 38, 38]]); s = a / 1
    return np.argmin(((s[..., None, :] - c) ** 2).sum(-1), -1)
real = kind(shot)
def same(focal, step):
    o = draw(focal, step); k = kind(np.where(o < 0, 38., o)); m = o[..., 0] >= 0; R = real[::step, ::step]
    return (k == R)[m].mean(), o, k, m
focal = max(np.arange(350, 750, 10), key=lambda v: same(v, 6)[0])
focal = max(np.arange(focal - 10, focal + 10, 1), key=lambda v: same(v, 3)[0])
score, o, k, m = same(focal, 1)
near = m & (np.arange(H)[:, None] > 100)                         # without the far floor, whose pictures are smaller than a pixel
print("lens %.0f px, pixels of the shapes with the same colour: %.2f%%, without the far floor: %.2f%%" % (focal, score * 100, (k == real)[near].mean() * 100))
if len(sys.argv) > 2: Image.fromarray(np.concatenate([shot, np.where(o < 0, 38, o), np.repeat(((k != real) & m)[..., None] * 255., 3, 2)], 0).astype("uint8")).save(sys.argv[2])
