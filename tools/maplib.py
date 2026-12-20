"""Writes .map files from scripts: shapes as planes, in the formats Standard and Valve 220. Made for the tests and the demo level."""
import math

EPS = 1e-9


def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def normal(p):
    """Outwards: (third - first) x (second - first)"""
    n = cross(sub(p[2], p[0]), sub(p[1], p[0]))
    l = math.sqrt(dot(n, n))
    return (n[0] / l, n[1] / l, n[2] / l)


def num(v):
    v = round(v, 6)
    return str(int(v)) if v == int(v) else repr(v)


class Face:
    def __init__(self, points, texture, offset=(0, 0), turn=0, scale=(1, 1), flags=None, axes=None):
        self.p, self.texture, self.offset, self.turn, self.scale, self.flags, self.axes = points, texture, offset, turn, scale, flags, axes
        self.n = normal(points)

    def base_axes(self):
        """The picture's right and down for a face without axes: along the axis the face looks at most"""
        a, k = [abs(c) for c in self.n], 2
        if a[0] > a[k]: k = 0
        if a[1] > a[k]: k = 1
        return (((0, 1, 0), (0, 0, -1)), ((1, 0, 0), (0, 0, -1)), ((1, 0, 0), (0, -1, 0)))[k]

    def real_axes(self):
        if self.axes: return self.axes
        u, v = self.base_axes()
        if not self.turn: return u, v
        c, s = math.cos(math.radians(self.turn)), math.sin(math.radians(self.turn))
        # turned in the plane of the two axes
        iu = [i for i in range(3) if u[i]][0]
        iv = [i for i in range(3) if v[i]][0]
        out = []
        for w in (u, v):
            x, y = w[iu], w[iv]
            r = [0.0, 0.0, 0.0]
            r[iu], r[iv] = c * x - s * y, s * x + c * y
            out.append(tuple(r))
        return out[0], out[1]

    def uv(self, p):
        """Texture place of a point, in pixels"""
        u, v = self.real_axes()
        return (dot(p, u) / self.scale[0] + self.offset[0], dot(p, v) / self.scale[1] + self.offset[1])

    def text(self, valve):
        s = " ".join("( %s %s %s )" % tuple(num(c) for c in p) for p in self.p) + " " + self.texture
        if valve:
            u, v = self.real_axes()
            s += " [ %s %s %s %s ] [ %s %s %s %s ]" % (*[num(c) for c in u], num(self.offset[0]), *[num(c) for c in v], num(self.offset[1]))
        else:
            s += " %s %s" % (num(self.offset[0]), num(self.offset[1]))
        s += " %s %s %s" % (num(self.turn), num(self.scale[0]), num(self.scale[1]))
        if self.flags: s += " %d %d %d" % tuple(self.flags)
        return s


def hull(top, bottom, texture, sides=None, **kw):
    """A shape between two outlines with the same number of corners, both counterclockwise seen from above. texture: a name, or a dict with
    top, bottom, side"""
    t = texture if isinstance(texture, dict) else {"all": texture}
    get = lambda k: t.get(k, t.get("side", t.get("all")) if k not in ("top", "bottom") else t.get("all", t.get("side")))
    n, out = len(top), []
    out.append(Face([top[2], top[1], top[0]][::-1] if normal([top[2], top[1], top[0]])[2] < 0 else [top[2], top[1], top[0]], get("top"), **kw))
    b = [bottom[0], bottom[1], bottom[2]]
    out.append(Face(b if normal(b)[2] < 0 else b[::-1], get("bottom"), **kw))
    for i in range(n):
        j = (i + 1) % n
        p = [bottom[i], top[i], top[j]] if bottom[i] != top[i] else [bottom[i], top[j], bottom[j]]
        mid = [sum(c[k] for c in top + bottom) / (2 * n) for k in range(3)]
        if len({tuple(q) for q in p}) < 3: p = [bottom[i], top[i], bottom[j]]
        if dot(normal(p), sub(p[0], mid)) < 0: p = p[::-1]
        out.append(Face(p, get("side") if not isinstance(get("side"), (list, tuple)) else get("side")[i], **kw))
    return out


def box(x1, y1, z1, x2, y2, z2, texture, **kw):
    """texture: a name or a dict: top, bottom, side, west, east, south, north"""
    t = texture if isinstance(texture, dict) else {"all": texture}
    g = lambda k: t.get(k) or (t.get("side") if k in ("west", "east", "south", "north") else None) or t.get("all") or t.get("side") or t.get("top")
    return [Face([(x1, y1, z1), (x1, y1 + 1, z1), (x1, y1, z1 + 1)], g("west"), **kw),
            Face([(x1, y1, z1), (x1, y1, z1 + 1), (x1 + 1, y1, z1)], g("south"), **kw),
            Face([(x1, y1, z1), (x1 + 1, y1, z1), (x1, y1 + 1, z1)], g("bottom"), **kw),
            Face([(x2, y2, z2), (x2, y2 + 1, z2), (x2 + 1, y2, z2)], g("top"), **kw),
            Face([(x2, y2, z2), (x2 + 1, y2, z2), (x2, y2, z2 + 1)], g("north"), **kw),
            Face([(x2, y2, z2), (x2, y2, z2 + 1), (x2, y2 + 1, z2)], g("east"), **kw)]


def ring(x, y, z, r, n, start=0.0):
    return [(round(x + r * math.cos(math.radians(start + i * 360 / n)), 3), round(y + r * math.sin(math.radians(start + i * 360 / n)), 3), z) for i in range(n)]


def prism(x, y, z1, z2, r, n, texture, start=0.0, r2=None, **kw):
    return hull(ring(x, y, z2, r if r2 is None else r2, n, start), ring(x, y, z1, r, n, start), texture, **kw)


class Map:
    def __init__(self, valve=True, game="GMTrenchBroom"):
        self.valve, self.game, self.entities = valve, game, [({"classname": "worldspawn"}, [], [])]
        if valve: self.entities[0][0]["mapversion"] = "220"

    def world(self, *brushes, **keys):
        self.entities[0][0].update(keys)
        self.entities[0][1].extend(brushes)

    def add(self, classname, at=None, brushes=(), patches=(), **keys):
        k = {"classname": classname}
        if at is not None: k["origin"] = " ".join(num(c) for c in at)
        k.update({a: str(b) for a, b in keys.items()})
        self.entities.append((k, list(brushes), list(patches)))

    def text(self, newline="\n"):
        o = ["// Game: " + self.game, "// Format: " + (("Quake3 (Valve)" if any(e[2] for e in self.entities) else "Valve") if self.valve else "Standard")]
        for i, (keys, brushes, patches) in enumerate(self.entities):
            o += ["// entity %d" % i, "{"] + ['"%s" "%s"' % (a, str(b).replace('"', '\\"')) for a, b in keys.items()]
            for k, b in enumerate(brushes):
                o += ["// brush %d" % k, "{"] + [f.text(self.valve) for f in b] + ["}"]
            for k, p in enumerate(patches):
                name, w, h, rows = p
                o += ["// brush %d" % (len(brushes) + k), "{", "patchDef2", "{", name, "( %d %d 0 0 0 )" % (w, h), "("]
                o += ["( " + " ".join("( %s )" % " ".join(num(c) for c in q) for q in row) + " )" for row in rows]
                o += [")", "}", "}"]
            o.append("}")
        return newline.join(o) + newline

    def save(self, path, newline="\n"):
        with open(path, "w", encoding="utf-8", newline="") as f: f.write(self.text(newline))


def polygon(faces, i):
    """The corners of one side, worked out by brute force from three planes at a time (another way than the extension's)"""
    planes = [(f.n, dot(f.n, f.p[0])) for f in faces]
    n, d = planes[i]
    pts = []
    for a in range(len(planes)):
        for b in range(a + 1, len(planes)):
            if i in (a, b): continue
            (na, da), (nb, db) = planes[a], planes[b]
            det = dot(n, cross(na, nb))
            if abs(det) < 1e-7: continue
            c1, c2, c3 = cross(na, nb), cross(nb, n), cross(n, na)
            p = tuple((d * c1[k] + da * c2[k] + db * c3[k]) / det for k in range(3))
            if all(dot(m, p) <= e + 1e-4 for m, e in planes) and not any(math.dist(p, q) < 1e-3 for q in pts): pts.append(p)
    if len(pts) < 3: return []
    mid = tuple(sum(p[k] for p in pts) / len(pts) for k in range(3))
    u = sub(pts[0], mid); l = math.sqrt(dot(u, u)); u = tuple(c / l for c in u); v = cross(n, u)
    return sorted(pts, key=lambda p: math.atan2(dot(sub(p, mid), v), dot(sub(p, mid), u)))


def measure(faces):
    """volume, surface, number of sides, number of corners"""
    vol = area = corners = sides = 0
    for i, f in enumerate(faces):
        p = polygon(faces, i)
        if not p: continue
        s = (0, 0, 0)
        for k in range(1, len(p) - 1):
            c = cross(sub(p[k], p[0]), sub(p[k + 1], p[0])); s = (s[0] + c[0], s[1] + c[1], s[2] + c[2])
        a = math.sqrt(dot(s, s)) / 2
        area += a; vol += a * dot(f.n, f.p[0]) / 3; corners += len(p); sides += 1
    return vol, area, sides, corners
