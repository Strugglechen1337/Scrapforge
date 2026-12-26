"""Sculpting with distance fields: solids melt into each other, cloth folds, straps lie on the body.
The result is a dense mesh with painted vertices; bake.py turns it into a light model with textures.

Game space: x = the figure's left, y = up, z = front. Metres."""
import math

import numpy as np
import openvdb

FAR = 0.06


def vec(p):
    return np.array(p, dtype=np.float32)


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def smax(a, b, k):
    return -smin(-a, -b, k)


# -- noise ---------------------------------------------------------------------------------------
_RNG = np.random.default_rng(5)
_LATTICE = _RNG.uniform(-1, 1, (32, 32, 32)).astype(np.float32)


def noise(x, y, z):
    """Smooth value noise, about -1 to 1."""
    x, y, z = np.broadcast_arrays(x, y, z)
    xi, yi, zi = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32), np.floor(z).astype(np.int32)
    xf, yf, zf = x - xi, y - yi, z - zi
    xf, yf, zf = (t * t * (3 - 2 * t) for t in (xf, yf, zf))
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (xf if dx else 1 - xf) * (yf if dy else 1 - yf) * (zf if dz else 1 - zf)
                out = out + w * _LATTICE[(xi + dx) & 31, (yi + dy) & 31, (zi + dz) & 31]
    return out


# -- solids: functions of (x, y, z) ---------------------------------------------------------------
def ellipsoid(c, r, rot=None):
    c, r = vec(c), vec(r)

    def f(x, y, z):
        x, y, z = turn(rot, x - c[0], y - c[1], z - c[2])
        k0 = np.sqrt((x / r[0]) ** 2 + (y / r[1]) ** 2 + (z / r[2]) ** 2)
        k1 = np.sqrt((x / r[0] ** 2) ** 2 + (y / r[1] ** 2) ** 2 + (z / r[2] ** 2) ** 2)
        return k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)
    m = float(max(r))
    return f, c - m, c + m


def ball(c, r):
    c = vec(c)
    return (lambda x, y, z: np.sqrt((x - c[0]) ** 2 + (y - c[1]) ** 2 + (z - c[2]) ** 2) - r), c - r, c + r


def matrix(rot):
    """Rows are the axes of the local frame. Angles in degrees around x, y, z."""
    a, b, c = (math.radians(v) for v in rot)
    rx = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    ry = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return (rz @ ry @ rx).T.astype(np.float32)


def turn(rot, x, y, z):
    if rot is None:
        return x, y, z
    m = rot if isinstance(rot, np.ndarray) else matrix(rot)
    return tuple(m[i, 0] * x + m[i, 1] * y + m[i, 2] * z for i in range(3))


def frame(along, front=(0, 0, 1)):
    """Local frame whose y axis runs `along`, z as near to `front` as possible."""
    y = vec(along) / np.linalg.norm(along)
    z = vec(front) - y * np.dot(front, y)
    z = z / np.linalg.norm(z)
    return np.stack([np.cross(y, z), y, z]).astype(np.float32)


def box(c, size, r=0.004, rot=None):
    c, s = vec(c), vec(size) / 2 - r

    def f(x, y, z):
        x, y, z = turn(rot, x - c[0], y - c[1], z - c[2])
        qx, qy, qz = np.abs(x) - s[0], np.abs(y) - s[1], np.abs(z) - s[2]
        out = np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2 + np.maximum(qz, 0) ** 2)
        return out + np.minimum(np.maximum(qx, np.maximum(qy, qz)), 0) - r
    m = float(np.linalg.norm(vec(size) / 2))
    return f, c - m, c + m


def rod(a, b, r0, r1=None):
    """Capsule whose radius changes from a to b."""
    a, b = vec(a), vec(b)
    r1 = r0 if r1 is None else r1
    d = b - a
    q = float(np.dot(d, d))

    def f(x, y, z):
        x, y, z = x - a[0], y - a[1], z - a[2]
        t = np.clip((x * d[0] + y * d[1] + z * d[2]) / q, 0, 1)
        return np.sqrt((x - d[0] * t) ** 2 + (y - d[1] * t) ** 2 + (z - d[2] * t) ** 2) - (r0 + (r1 - r0) * t)
    m = max(r0, r1)
    return f, np.minimum(a, b) - m, np.maximum(a, b) + m


def wire(points, r0, r1=None):
    """Rods along a polyline."""
    r1 = r0 if r1 is None else r1
    n = len(points) - 1
    parts = [rod(points[i], points[i + 1], r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n) for i in range(n)]
    return merge(parts)


def merge(parts, k=0.0):
    def f(x, y, z):
        out = parts[0][0](x, y, z)
        for p in parts[1:]:
            out = smin(out, p[0](x, y, z), k)
        return out
    return f, np.min([p[1] for p in parts], axis=0), np.max([p[2] for p in parts], axis=0)


def curve(points, steps=8):
    """Catmull-Rom through the points."""
    p = [vec(q) for q in points]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        for j in range(steps):
            t = j / steps
            out.append(0.5 * ((2 * p[i]) + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return out + [p[-2]]


def disc(a, b, r0, r1=None, soft=0.002):
    """Cylinder or cone with flat ends."""
    a, b = vec(a), vec(b)
    r1 = r0 if r1 is None else r1
    d = b - a
    length = float(np.linalg.norm(d))
    d = d / length

    def f(x, y, z):
        x, y, z = x - a[0], y - a[1], z - a[2]
        t = x * d[0] + y * d[1] + z * d[2]
        rad = np.sqrt(np.maximum(x * x + y * y + z * z - t * t, 0))
        side = rad - (r0 + (r1 - r0) * np.clip(t / length, 0, 1))
        return smax(side, np.maximum(-t, t - length), soft)
    m = max(r0, r1)
    return f, np.minimum(a, b) - m, np.maximum(a, b) + m


def hull(points, soft=0.004, grow=0.0):
    """Rounded convex hull."""
    import bmesh
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    bmesh.ops.convex_hull(bm, input=bm.verts)
    mid = np.mean([vec(p) for p in points], axis=0)
    planes = []
    for face in bm.faces:
        n = np.array(face.normal, dtype=np.float32)
        if np.linalg.norm(n) < 0.5:
            continue
        d = float(np.dot(n, np.array(face.verts[0].co)))
        if np.dot(n, mid) > d:
            n, d = -n, -d
        if not any(np.dot(n, q[0]) > 0.999 and abs(d - q[1]) < 1e-4 for q in planes):
            planes.append((n, d))
    bm.free()

    def f(x, y, z):
        out = None
        for n, d in planes:
            v = n[0] * x + n[1] * y + n[2] * z - d
            out = v if out is None else smax(out, v, soft)
        return out - grow
    pts = np.array([vec(p) for p in points])
    return f, pts.min(axis=0) - grow, pts.max(axis=0) + grow


def outline(poly, u, v):
    """Signed distance to a closed polygon that may have notches."""
    p = np.array(poly, dtype=np.float32)
    best = None
    sign = 1.0
    for i in range(len(p)):
        a, b = p[i], p[i - 1]
        ex, ey = b - a
        wx, wy = u - a[0], v - a[1]
        t = np.clip((wx * ex + wy * ey) / max(ex * ex + ey * ey, 1e-12), 0, 1)
        d = (wx - ex * t) ** 2 + (wy - ey * t) ** 2
        best = d if best is None else np.minimum(best, d)
        c1, c2, c3 = v >= a[1], v < b[1], ex * wy > ey * wx
        sign = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -sign, sign)
    return sign * np.sqrt(best)


def profile(poly, half, r=0.003, at=0.0, axis="x"):
    """A plate cut out along a polygon. axis x: polygon in (z, y), axis z: in (x, y), axis y: in (x, z)."""
    p = np.array(poly, dtype=np.float32)
    lo2, hi2 = p.min(0), p.max(0)

    def f(x, y, z):
        u, v, w = {"x": (z, y, x), "z": (x, y, z), "y": (x, z, y)}[axis]
        return smax(outline(poly, u, v) + r, np.abs(w - at) - half + r, r * 2) - r
    if axis == "x":
        return f, vec((at - half, lo2[1], lo2[0])), vec((at + half, hi2[1], hi2[0]))
    if axis == "z":
        return f, vec((lo2[0], lo2[1], at - half)), vec((hi2[0], hi2[1], at + half))
    return f, vec((lo2[0], at - half, lo2[1])), vec((hi2[0], at + half, hi2[1]))


def tube(a, b, rings, front=(0, 0, 1), square=2.0):
    """Limb from a to b. rings: (metres from a, half width, half depth, shift aside, shift ahead)."""
    a, b = vec(a), vec(b)
    m = frame(b - a, front)
    t = np.array([r[0] for r in rings], dtype=np.float32)
    # Smooth in between: sampled Catmull-Rom.
    fine = np.linspace(t[0], t[-1], 90)
    cols = []
    for k in range(1, 5):
        v = np.array([r[k] if len(r) > k else 0.0 for r in rings])
        g = np.gradient(v, t)
        i = np.clip(np.searchsorted(t, fine) - 1, 0, len(t) - 2)
        w = t[i + 1] - t[i]
        s = (fine - t[i]) / w
        cols.append((2 * s ** 3 - 3 * s ** 2 + 1) * v[i] + (s ** 3 - 2 * s ** 2 + s) * w * g[i] + (-2 * s ** 3 + 3 * s ** 2) * v[i + 1] + (s ** 3 - s ** 2) * w * g[i + 1])

    def f(x, y, z):
        u, h, v = turn(m, x - a[0], y - a[1], z - a[2])
        shape = np.shape(h)
        flat = np.ravel(h)
        rx, rz, ox, oz = (np.interp(flat, fine, c).reshape(shape).astype(np.float32) for c in cols)
        rho = (np.abs((u - ox) / rx) ** square + np.abs((v - oz) / rz) ** square) ** (1 / square)
        return smax((rho - 1) * np.minimum(rx, rz), np.maximum(t[0] - h, h - t[-1]), 0.02)
    ends = np.array([a + m[1] * t[0], a + m[1] * t[-1]])
    wide = float(max(np.abs(cols[0]).max() + np.abs(cols[2]).max(), np.abs(cols[1]).max() + np.abs(cols[3]).max()))
    f.frame, f.origin = m, a
    return f, ends.min(axis=0) - wide, ends.max(axis=0) + wide


def mirrored(solid):
    f, lo, hi = solid
    return (lambda x, y, z: f(-x, y, z)), np.array([-hi[0], lo[1], lo[2]]), np.array([-lo[0], hi[1], hi[2]])


# -- the block of clay ----------------------------------------------------------------------------
class Clay:
    def __init__(self, lo, hi, voxel):
        self.lo, self.h = vec(lo), voxel
        self.n = np.ceil((vec(hi) - self.lo) / voxel).astype(int)
        self.axes = [self.lo[i] + np.arange(self.n[i], dtype=np.float32) * voxel for i in range(3)]
        self.d = np.full(self.n, FAR, np.float32)
        self.mat = np.zeros(self.n, np.int16)
        self.mats = []

    def index(self, name):
        if name not in self.mats:
            self.mats.append(name)
        return self.mats.index(name)

    def block(self, lo, hi, margin=0.0):
        a = np.clip(np.floor((np.asarray(lo) - margin - self.lo) / self.h).astype(int), 0, self.n)
        b = np.clip(np.ceil((np.asarray(hi) + margin - self.lo) / self.h).astype(int) + 1, 0, self.n)
        cut = tuple(slice(a[i], b[i]) for i in range(3))
        return cut, (self.axes[0][cut[0]][:, None, None], self.axes[1][cut[1]][None, :, None], self.axes[2][cut[2]][None, None, :])

    def add(self, solid, mat, k=0.0, fold=None):
        f, lo, hi = solid
        cut, p = self.block(lo, hi, 0.02 + k)
        if 0 in self.d[cut].shape:
            return
        d = np.broadcast_to(f(*p), self.d[cut].shape).astype(np.float32)
        if fold is not None:
            d = self._folded(d, p, fold)
        old = self.d[cut]
        self.mat[cut] = np.where(d < old, self.index(mat), self.mat[cut])
        self.d[cut] = np.minimum(smin(old, d, k), FAR)

    @staticmethod
    def _folded(d, p, fold):
        near = np.abs(d) < 0.03
        if not near.any():
            return d
        x, y, z = (np.broadcast_to(q, d.shape)[near] for q in p)
        d = d.copy()
        d[near] -= fold(x, y, z).astype(np.float32)
        return d

    def cut(self, solid, mat=None, k=0.0):
        f, lo, hi = solid
        cut, p = self.block(lo, hi, 0.01 + k)
        if 0 in self.d[cut].shape:
            return
        d = np.broadcast_to(f(*p), self.d[cut].shape)
        old = self.d[cut]
        if mat is not None:
            self.mat[cut] = np.where(-d > old - self.h * 1.5, self.index(mat), self.mat[cut])
        self.d[cut] = smax(old, -d, k)

    def soften(self, radius, low=None, high=None):
        """Melts edges away: a blur of the whole field, about `radius` metres wide."""
        r = max(1, int(round(radius / self.h / 1.7)))
        d = self.d
        for _ in range(3):
            for ax in range(3):
                pad = [(0, 0)] * 3
                pad[ax] = (r + 1, r)
                s = np.cumsum(np.pad(d, pad, mode="edge"), axis=ax, dtype=np.float64)
                n = d.shape[ax]
                hi = [slice(None)] * 3
                lo = [slice(None)] * 3
                hi[ax], lo[ax] = slice(2 * r + 1, 2 * r + 1 + n), slice(0, n)
                d = ((s[tuple(hi)] - s[tuple(lo)]) / (2 * r + 1)).astype(np.float32)
        self.d = d

    def keep(self):
        """The body as it is now, for things that lie on it."""
        return self.d.copy()

    def ironed(self, base, lo, hi, radius=.02):
        """`base` without its folds between lo and hi, for hard plates that lie on cloth."""
        cut, _ = self.block(lo, hi, radius)
        part = Clay.__new__(Clay)
        part.d, part.h = base[cut].copy(), self.h
        part.soften(radius)
        out = base.copy()
        out[cut] = np.minimum(part.d, base[cut] + .004)
        return out

    def lay(self, base, region, thick, mat, soft=0.003, k=0.0, fold=None):
        """A layer on top of `base` inside `region`: straps, plates, patches."""
        f, lo, hi = region
        cut, p = self.block(lo, hi, 0.012)
        if 0 in self.d[cut].shape:
            return
        skin = base[cut] - thick
        if fold is not None:
            skin = self._folded(skin, p, fold)
        d = smax(skin, np.broadcast_to(f(*p), skin.shape), soft).astype(np.float32)
        old = self.d[cut]
        self.mat[cut] = np.where(d < old, self.index(mat), self.mat[cut])
        self.d[cut] = smin(old, d, k)

    def paint(self, region, mat, only=None):
        f, lo, hi = region
        cut, p = self.block(lo, hi, 0.0)
        inside = np.broadcast_to(f(*p), self.d[cut].shape) < 0
        if only is not None:
            inside = inside & np.isin(self.mat[cut], [self.index(n) for n in only])
        self.mat[cut] = np.where(inside, self.index(mat), self.mat[cut])

    # -- reading ---------------------------------------------------------------------------------
    def sample(self, field, pts):
        g = np.clip((pts - self.lo) / self.h, 0, self.n - 1.001)
        i = g.astype(int)
        f = (g - i).astype(np.float32)
        out = 0
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                    out = out + w * field[i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz]
        return out

    def blend(self, pts):
        """Share of every material at each point, so that borders come out smooth."""
        g = np.clip((pts - self.lo) / self.h, 0, self.n - 1.001)
        i = g.astype(int)
        f = (g - i).astype(np.float32)
        out = np.zeros((len(pts), len(self.mats)), np.float32)
        row = np.arange(len(pts))
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                    out[row, self.mat[i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz]] += w
        return out

    def snap(self, base, points, core=None, off=0.0):
        """Moves the points of a line onto the surface of `base`."""
        p = np.array(points, dtype=np.float32)
        for turn_ in range(3):
            for _ in range(60):
                d = self.sample(base, p)
                far = d > 0.012
                if not far.any():
                    break
                mid = np.stack([np.zeros(len(p)), p[:, 1], np.full(len(p), -0.01)], 1) if core is None else core(p)
                way = mid - p
                way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-6)
                p[far] += (way * 0.004)[far]
            for _ in range(14):
                d = self.sample(base, p)
                g = np.stack([self.sample(base, p + np.eye(3, dtype=np.float32)[i] * .004) - self.sample(base, p - np.eye(3, dtype=np.float32)[i] * .004) for i in range(3)], 1)
                g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6)
                p -= g * np.clip(d - off, -.02, .02)[:, None] * .8
            if turn_ < 2 and len(p) > 2:
                p[1:-1] = p[1:-1] * .5 + (p[:-2] + p[2:]) * .25
        return [q for q in p]

    def surface(self):
        """Points, quads and triangles of the skin."""
        grid = openvdb.FloatGrid(FAR)
        grid.copyFromArray(np.clip(self.d, -FAR, FAR))
        pts, tris, quads = grid.convertToPolygons(isovalue=0.0, adaptivity=0.0)
        return pts.astype(np.float32) * self.h + self.lo, tris, quads

    def normal(self, pts):
        e = np.eye(3, dtype=np.float32) * self.h
        n = np.stack([self.sample(self.d, pts + e[i]) - self.sample(self.d, pts - e[i]) for i in range(3)], 1)
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)

    def settle(self, pts, reach=0.012, along=None):
        """Moves points that are close to the skin onto it. `along`: only this way, so that a thin sheet
        keeps its two sides apart."""
        p = pts.copy()
        if along is not None:
            for _ in range(5):
                p -= along * np.clip(self.sample(self.d, p), -reach, reach)[:, None]
            return p
        for _ in range(4):
            p -= self.normal(p) * np.clip(self.sample(self.d, p), -reach, reach)[:, None]
        return p

    def read(self, pts):
        """What the painter wants to know: normal, materials, hollow (-) or edge (+) at two sizes, openness."""
        n = self.normal(pts)
        bend = []
        for size in (max(0.0045, self.h * 1.8), max(0.012, self.h * 4)):
            around = 0
            for v in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
                around = around + self.sample(self.d, pts + vec(v) * size)
            bend.append(np.clip(around / 6 / size, -1, 1))
        ao = 0
        for step, weight in ((0.006, 0.35), (0.015, 0.35), (0.032, 0.30)):
            step = max(step, self.h * 2)
            ao = ao + weight * np.clip(self.sample(self.d, pts + n * step) / step, 0, 1)
        return {"pts": pts, "n": n, "mat": self.blend(pts - n * self.h * 0.5), "fine": bend[0], "broad": bend[1], "ao": ao}

    def mesh(self):
        pts, tris, quads = self.surface()
        return dict(self.read(pts), quads=quads, tris=tris)
