"""Pours the plate models of tools/blender/concept into clay: the same calls, but every solid becomes
part of one sculpture with rounded edges, joints, panel lines and rivets that bake.py can read."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "concept"))
from mathutils import Euler, Vector

import helmets
import kit
import mechs
import squad
from clay import *


def _near(a, b):
    return max(abs(p - q) for p, q in zip(a, b)) < .03


def material(cls, col, second):
    if cls == "paint":
        f = sum(col) / 3
        if second:
            return "paint2"
        return "paint_hi" if f > 1.035 else "paint_lo" if f < .93 else "paint"
    if cls == "accent":
        return "accent"
    if cls == "hazard":
        return "caution"
    if cls == "glow":
        r, g, b = col
        if r > b * 1.4:
            return "red" if g < r * .4 else "amber" if b < .3 and r > .9 else "lamp"
        return "visor" if r + g + b < 1.6 else "cyan"
    if cls == "dark":
        return "seam" if max(col) < .08 else "rubber"
    for ref, name in (((.74, .74, .72), "chrome"), ((.62, .6, .57), "metal"), (kit.GUN, "gun"), (kit.STEEL, "steel"), ((.30, .24, .20), "hose"), ((.80, .58, .24), "brass"), ((.16, .30, .35), "lens")):
        if _near(col, ref):
            return name
    return "copper" if col[0] > col[2] * 1.3 else "gun" if max(col) < .33 else "steel"


def plates(points, soft, panel=0.0, groove=.0042, wide=.0030):
    """Rounded hull; `panel` draws a line on every face, this far from its edges."""
    f, lo, hi = hull(points, soft)
    if panel <= 0:
        return f, lo, hi
    import bmesh
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.dissolve_limit(bm, angle_limit=.06, verts=bm.verts, edges=bm.edges)
    bm.normal_update()
    mid = np.mean([vec(p) for p in points], axis=0)
    sides = []
    for face in bm.faces:
        n = np.array(face.normal, dtype=np.float32)
        d = float(np.dot(n, np.array(face.verts[0].co)))
        if np.dot(n, mid) > d:
            n, d = -n, -d
        # Only wide faces carry a line.
        sides.append((n, d, face.calc_area() > panel * panel * 26 and len(face.verts) <= 8))
    bm.free()

    def g(x, y, z):
        first = second = None
        big = None
        for n, d, wide_ in sides:
            v = n[0] * x + n[1] * y + n[2] * z - d
            if first is None:
                first, second, big = v, np.full(np.shape(v), -9.0, np.float32), np.full(np.shape(v), wide_)
                continue
            top = v > first
            second = np.where(top, first, np.maximum(second, v))
            big = np.where(top, wide_, big)
            first = np.where(top, v, first)
        line = np.clip(1.6 - np.abs(second + panel) / wide, 0, 1)
        return f(x, y, z) + groove * line * big
    return g, lo, hi


class Cast:
    """Records what the old builders do; pour() replays it into clay."""

    def __init__(self, seed=1):
        self.jobs = []
        self.mirror = False
        self.part = 0
        self.scale = 1.0
        self.shift = vec((0, 0, 0))
        self.second = False

    def _job(self, kind, mat, **kw):
        for side in ((1, -1) if self.mirror else (1,)):
            self.jobs.append((kind, mat, side, kw))

    def hull(self, pts, cls="paint", col=(1, 1, 1), bevel=.014, panel=0.0, origin=(0, 0, 0), rot=(0, 0, 0), edge=0):
        m = Euler([math.radians(a) for a in rot], "XYZ").to_matrix()
        pts = [tuple(m @ Vector(p) + Vector(origin)) for p in pts]
        self._job("hull", (cls, tuple(col)), pts=pts, bevel=bevel, panel=panel)

    box = kit.Mesh.box

    def cyl(self, a, b, r0, r1=None, n=10, cls="metal", col=kit.STEEL, bevel=0.0, hole=0.0):
        self._job("cyl", (cls, tuple(col)), a=tuple(a), b=tuple(b), r0=r0, r1=r0 if r1 is None else r1, bevel=bevel, hole=hole)

    def ball(self, c, r, cls="metal", col=kit.STEEL, sub=1, squash=(1, 1, 1)):
        self._job("ball", (cls, tuple(col)), c=tuple(c), r=tuple(r * q for q in squash))

    def tube(self, pts, r, n=6, cls="dark", col=kit.DARK):
        self._job("tube", (cls, tuple(col)), pts=[tuple(p) for p in pts], r=r)

    def bolts(self, pts, r=.012, axis=(0, 1, 0), col=(.62, .6, .57)):
        for p in pts:
            self._job("bolt", ("metal", col), c=tuple(p), r=r, axis=tuple(axis))

    def spike(self, c, d, r=.035, col=(.56, .52, .48)):
        self._job("cyl", ("metal", col), a=tuple(c), b=tuple(Vector(c) + Vector(d)), r0=r, r1=.003, bevel=0, hole=0)

    def decal(self, pts, normal, cls, col, lift):
        self._job("decal", (cls, tuple(col)), pts=pts, normal=normal, lift=lift)

    def rivets(self, a, b, count, way, r=.0105):
        self._job("rivets", ("metal", (.62, .6, .57)), a=a, b=b, count=count, way=way, r=r)

    def vent(self, at, way, up, w, h, slats, glow=None):
        self._job("vent", ("dark", kit.INK), at=at, way=way, up=up, w=w, h=h, slats=slats, glow=glow)

    def cutout(self, pts, soft=.004, cls="dark", col=kit.INK):
        self._job("cut", (cls, tuple(col)), pts=[tuple(p) for p in pts], soft=soft)

    def sheet(self, make):
        """Anything else: make(clay, side)."""
        self._job("free", ("paint", (1, 1, 1)), make=make)

    # -- into the clay ---------------------------------------------------------------------------
    def bounds(self):
        lo, hi = np.full(3, 9.0), np.full(3, -9.0)
        for kind, _, side, kw in self.jobs:
            pts, r = [], 0.0
            if kind in ("hull", "tube"):
                pts, r = kw["pts"], kw.get("r", 0)
            elif kind == "cyl":
                pts, r = [kw["a"], kw["b"]], max(kw["r0"], kw["r1"])
            elif kind == "ball":
                pts, r = [kw["c"]], max(kw["r"])
            elif kind == "free":
                pts = getattr(kw["make"], "reach", [])
            for p in pts:
                q = np.array((p[0] * side, p[1], p[2]))
                lo, hi = np.minimum(lo, q - r), np.maximum(hi, q + r)
        return lo * self.scale + self.shift, hi * self.scale + self.shift

    def pour(self, voxel):
        from shop import Shop
        lo, hi = self.bounds()
        s = Shop(lo - voxel * 4, hi + voxel * 4, voxel)
        c = s.c
        k = self.scale
        for kind, (cls, col), side, kw in self.jobs:
            at = lambda p: vec((p[0] * side, p[1], p[2])) * k + self.shift
            turn_ = lambda p: vec((p[0] * side, p[1], p[2]))
            mat = material(cls, col, self.second)
            if kind == "hull":
                pts = [at(p) for p in kw["pts"]]
                size = np.ptp(np.array(pts), axis=0)
                bevel = kw["bevel"] * k
                # Plates sit in a joint of their own, small parts are simply stuck on.
                if mat.startswith("paint") and kw["panel"] > 0 and size.min() > .03:
                    c.cut(hull(pts, max(bevel, .003), .0045), "seam")
                thin = max(0.0, voxel * 1.7 - size.min()) / 2
                c.add(plates(pts, max(bevel * 1.15, voxel * .4), kw["panel"] * k) if thin <= 0 else hull(pts, voxel * .3, thin), mat)
            elif kind == "cyl":
                a, b, r0, r1 = at(kw["a"]), at(kw["b"]), max(kw["r0"] * k, voxel * .9), max(kw["r1"] * k, voxel * .55)
                long = np.linalg.norm(b - a)
                if long < 1e-5:
                    continue
                d = (b - a) / long
                if long < voxel * 1.6:
                    a, b = a - d * voxel * .8, b + d * voxel * .4
                c.add(disc(a, b, r0, r1, max(kw["bevel"] * k, voxel * .45)), mat)
                if kw["hole"] > 0:
                    c.cut(disc(b - d * min(long * .5, r1 * 1.6), b + d * r1, r1 * kw["hole"], None, .001), "seam")
            elif kind == "ball":
                c.add(ellipsoid(at(kw["c"]), [max(r * k, voxel) for r in kw["r"]]), mat)
            elif kind == "tube":
                r = max(kw["r"] * k, voxel * .95)
                pts = curve([at(p) for p in kw["pts"]], 6) if len(kw["pts"]) > 2 else [at(p) for p in kw["pts"]]
                c.add(wire(pts, r), mat)
                if mat in ("hose", "rubber", "copper") and r > voxel * 1.6:
                    # Ribs.
                    way = np.cumsum([0] + [np.linalg.norm(q - p) for p, q in zip(pts, pts[1:])])
                    for t in np.arange(r, way[-1], r * 1.5):
                        i = min(np.searchsorted(way, t) - 1, len(pts) - 2)
                        p = pts[i] + (pts[i + 1] - pts[i]) * (t - way[i]) / max(way[i + 1] - way[i], 1e-6)
                        d = (pts[i + 1] - pts[i]) / max(np.linalg.norm(pts[i + 1] - pts[i]), 1e-6)
                        c.add(disc(p - d * r * .32, p + d * r * .32, r * 1.20, None, r * .2), mat)
            elif kind == "bolt":
                p, ax = at(kw["c"]), turn_(kw["axis"])
                r = max(kw["r"] * k, voxel * 1.5)
                n = np.linalg.norm(ax)
                if n < .01:
                    ax, n = p / max(np.linalg.norm(p), 1e-6), 1.0
                p = s.surface(p - ax / n * .05, ax / n) if c.sample(c.d, (p - ax / n * .05)[None])[0] < 0 else p
                c.add(ellipsoid(p, (r, r, r)), mat, .0015)
            elif kind == "decal":
                pts, n, lift = [at(p) for p in kw["pts"]], turn_(kw["normal"]), kw["lift"] * k
                slab = lambda low, high, soft=.001: hull([p + n * q for p in pts for q in (low, high)], soft)
                if mat == "seam":
                    c.cut(slab(-.012, .03), "seam")
                elif cls == "glow":
                    c.add(slab(-.016, -.004), mat)
                elif lift > .005:
                    c.add(slab(-.010, lift), mat)
                else:
                    c.paint(slab(-.018, .018), mat, ["paint", "paint_hi", "paint_lo", "paint2"])
            elif kind == "rivets":
                s.row(at(kw["a"]), at(kw["b"]), kw["count"], turn_(kw["way"]), kw["r"], "metal")
            elif kind == "vent":
                s.vent(at(kw["at"]), turn_(kw["way"]), turn_(kw["up"]), kw["w"], kw["h"], kw["slats"], "gun", kw["glow"])
            elif kind == "cut":
                c.cut(hull([at(p) for p in kw["pts"]], kw["soft"]), mat)
            elif kind == "free":
                kw["make"](s, side)
        return c


def _decal(h, face, area, cls, col=(1, 1, 1), lift=.003):
    a, b, c, d = (Vector(p) for p in face)
    n = (b - a).cross(d - a).normalized()
    if n.z < 0:
        n = -n
    u0, u1, v0, v1 = area
    at = lambda u, v: a.lerp(b, u).lerp(d.lerp(c, u), v)
    h.decal([tuple(at(u, v)) for u in (u0, u1) for v in (v0, v1)], tuple(n), cls, col, lift)


def _ankle(parts, n, foot, at):
    foot.shift = foot.shift - vec(at)
    parts["foot_" + n] = (foot, "shin_" + n, at)


def _inside(h, size=.64):
    h.scale *= size
    return h


for module in (kit, helmets, mechs, squad):
    module.Mesh = Cast
helmets._decal = _decal
helmets.inside_hood = _inside
mechs.ankle = squad.ankle = _ankle


# -- arms that hang down and end in a real fist ------------------------------------------------------
def _middle(job):
    kw = job[3]
    pts = kw.get("pts") or ([kw["a"], kw["b"]] if "a" in kw and "r0" in kw else [kw["c"]] if "c" in kw else [(0, 0, 0)])
    return np.mean([vec(p) for p in pts], axis=0)


def rearm(P, k, shield=False):
    """Swaps the block in front of each forearm for a mechanical hand: fingers curl towards the body,
    the thumb is up, so it lies ahead when the arm hangs. `k` is the size of the hand."""
    for s, n in ((1, "l"), (-1, "r")):
        f = P["forearm_" + n][0]
        f.jobs = [j for j in f.jobs if not (j[0] == "hull" and j[1][0] == "metal" and _middle(j)[2] > .255 and abs(_middle(j)[0]) < .08)]
        if shield:
            # The shield follows the forearm: its long side lies along it.
            for i, (kind, mat, side, kw) in enumerate(f.jobs):
                if kind in ("hull", "bolt") and abs(_middle(f.jobs[i])[0]) > .245:
                    flip = lambda p: (p[0], (p[2] - .04) * .95, .13 - p[1] * .86)
                    kw = dict(kw, **({"pts": [flip(p) for p in kw["pts"]]} if kind == "hull" else {"c": flip(kw["c"])}))
                    f.jobs[i] = (kind, mat, side, kw)
        at = lambda x, y, z: (s * x * k, y * k - .012, .235 + (z - .235) * k)
        GUN, STEEL = kit.GUN, kit.STEEL
        f.cyl(at(0, 0, .215), at(0, 0, .275), .058 * k, .052 * k, 16, "metal", STEEL, .005)
        for z in (.236, .256):
            f.cyl(at(0, 0, z), at(0, 0, z + .010), .066 * k, None, 16, "metal", GUN, .003)
        f.hull([at(x, y, z) for x, y, z in ((.030, .062, .272), (.030, -.062, .272), (-.034, .056, .272), (-.034, -.056, .272), (.040, .078, .345), (.040, -.078, .345), (-.026, .072, .345), (-.026, -.072, .345))], "metal", GUN, .010)
        # Armoured back of the hand.
        f.hull([at(x, y, z) for x, y, z in ((.036, .050, .278), (.036, -.050, .278), (.056, .044, .284), (.056, -.044, .284), (.044, .068, .345), (.044, -.068, .345), (.062, .058, .340), (.062, -.058, .340))], "paint", (.97,) * 3, .006, .010)
        for q in range(4):
            y = .057 - q * .038
            r = .0165 if q < 3 else .0145
            joints = [(.036, y, .352), (.040, y * .97, .404 - .006 * (q == 3)), (-.016, y * .95, .428 - .008 * (q == 3)), (-.046, y * .93, .388)]
            for a, b in zip(joints, joints[1:]):
                a, b = vec(at(*a)), vec(at(*b))
                d = (b - a) / np.linalg.norm(b - a)
                up = vec((0, 1, 0))
                out = np.cross(d, up)
                f.hull([tuple(p + d * e + up * u * r * k + out * o * r * k) for p, e in ((a, .006 * k), (b, -.004 * k)) for u in (-1, 1) for o in (-1, 1)], "metal", STEEL, .005 * k)
            for x, yy, z in joints[:3]:
                f.cyl(at(x, yy - r * 1.02, z), at(x, yy + r * 1.02, z), .0165 * k, None, 12, "metal", GUN, .003)
        thumb = [(-.012, .070, .300), (-.040, .092, .346), (-.060, .070, .392)]
        for a, b in zip(thumb, thumb[1:]):
            f.tube([at(*a), at(*b)], .0165 * k, 8, "metal", STEEL)
        for p in thumb[:2]:
            f.ball(at(*p), .021 * k, "metal", GUN, 2)
        # Two rams below the forearm and a plate with a vent outside.
        for x in (-.030, .030):
            f.tube([at(x, -.088, .150), at(x * .8, -.050, .285)], .010 * k, 8, "metal", (.74, .74, .72))
