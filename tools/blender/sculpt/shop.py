"""Parts that machines share: lamps, bolts, hatches, hooks, aerials."""
from clay import *

SIDES = (1, -1)
X, Y, Z = vec((1, 0, 0)), vec((0, 1, 0)), vec((0, 0, 1))


class Shop:
    def __init__(self, lo, hi, voxel):
        self.c = Clay(lo, hi, voxel)

    def add(self, solid, mat, k=0.0):
        self.c.add(solid, mat, k)

    def cut(self, solid, mat=None, k=0.0):
        self.c.cut(solid, mat, k)

    def pair(self, make, mat, k=0.0):
        for i in SIDES:
            self.c.add(make(i), mat, k)

    def block(self, pts, mat="armour", soft=.008, k=0.0):
        """Convex body from one half of its corners, the other half mirrored."""
        self.c.add(hull([(i * x, y, z) for x, y, z in pts for i in SIDES], soft), mat, k)

    def surface(self, at, way):
        """Where a ray from inside leaves the machine."""
        at, way = vec(at), vec(way) / np.linalg.norm(way)
        t = np.arange(0, 1.2, self.c.h * .5)
        line = np.array([at + way * q for q in t], dtype=np.float32)
        d = self.c.sample(self.c.d, line)
        inside = np.nonzero(d < 0)[0]
        return line[inside[-1]] if len(inside) else at

    def rivets(self, points, way, r=.0105, mat="metal"):
        spots = [self.surface(p, way) for p in points]
        for p in spots:
            self.c.add(ellipsoid(p, (r, r, r)), mat, .002)

    def row(self, a, b, count, way, r=.0105, mat="armour"):
        self.rivets([vec(a) + (vec(b) - vec(a)) * i / (count - 1) for i in range(count)], way, r, mat)

    def groove(self, a, b, r=.0045):
        self.c.cut(rod(a, b, r), "seam")

    def panel(self, at, way, up, w, h, thick=.012, mat="armour", bolts=True, soft=.004):
        """A plate screwed onto the surface."""
        m = frame(up, way)
        p = self.surface(at, way)
        self.c.add(box(p, (w, h, thick * 2), soft, m), mat)
        if bolts:
            for a in SIDES:
                for b in SIDES:
                    q = p + m[0] * a * (w / 2 - .022) + m[1] * b * (h / 2 - .022) + m[2] * thick
                    self.c.add(ellipsoid(q, (.0090, .0090, .0090)), "metal", .001)
        return p, m

    def vent(self, at, way, up, w, h, slats, mat="gun", glow=None):
        m = frame(up, way)
        p = self.surface(at, way)
        self.c.add(box(p, (w + .036, h + .036, .030), .005, m), "armour")
        self.c.cut(box(p + m[2] * .016, (w, h, .050), .003, m), "seam")
        if glow:
            self.c.add(box(p - m[2] * .004, (w * .96, h * .96, .008), .001, m), glow)
        for i in range(slats):
            q = p + m[1] * ((i + .5) / slats - .5) * h
            self.c.add(box(q + m[2] * .003, (w, h / slats * .42, .020), .002, frame(m[1] + m[2] * .7, m[2] - m[1] * .7)), mat)

    def lamp(self, at, r, way=Z, lens="lamp"):
        way = vec(way) / np.linalg.norm(vec(way))
        at = vec(at)
        self.c.add(disc(at - way * r * .8, at + way * r * .5, r * 1.18, None, .003), "gun")
        self.c.cut(disc(at + way * r * .25, at + way * r * 1.5, r * .98), None)
        self.c.add(ellipsoid(at + way * r * .20, (r * .96, r * .96, r * .30), frame((0, 1, .001), way)), lens)

    def lamps(self, at, r, lens="lamp", mat="armour"):
        """Twin headlights in an armoured box."""
        x, y, z = at
        self.c.add(hull([(x + a * r * 2.7, y + b, z + q) for a in SIDES for b, q in ((-r * 1.5, -r * 3.4), (r * 1.3, -r * 3.0), (r * 1.6, r * .4), (-r * 1.5, r * .4))], .005), mat)
        self.c.cut(box((x, y, z + r * .6), (r * 4.7, r * 2.5, r * 1.6), .004), "seam")
        for a in SIDES:
            self.lamp((x + a * r * 1.18, y, z - r * .05), r * .92, Z, lens)

    def hook(self, at, r=.030, way=Z):
        at = vec(at)
        pts = [at + vec((0, math.cos(a) * r, 0)) + vec(way) * (math.sin(a) * r + .01) for a in np.linspace(-.3, math.pi + .3, 9)]
        self.c.add(wire(pts, r * .30), "metal")

    def handle(self, a, b, out, r=.006):
        a, b, out = vec(a), vec(b), vec(out)
        self.c.add(wire([a, a + out, b + out, b], r), "metal")

    def aerial(self, at, tall, lean=(0, 0, -.05), r=.0055):
        at = vec(at)
        self.c.add(disc(at - Y * .02, at + Y * .045, .021, .016, .003), "gun")
        self.c.add(disc(at + Y * .04, at + Y * .085, .012, .009, .002), "metal")
        self.c.add(rod(at + Y * .08, at + Y * tall + vec(lean) * tall, max(r, self.c.h * .95)), "gun")

    def slit(self, at, w, tilt=18, lens="cyan"):
        """Driver's hood with a lit vision slit."""
        x, y, z = at
        self.c.add(hull([(x + a * w * q, y + b, z + d) for a in SIDES for q, b, d in ((.62, -.030, -.10), (.50, .038, -.075), (.52, .042, .010), (.62, -.030, .052))], .006), "armour")
        m = matrix((-tilt, 0, 0))
        p = self.surface((x, y, z - .02), Z)
        self.c.cut(box(p, (w * .80, .034, .030), .003), "seam")
        self.c.add(box(p - Z * .008, (w * .74, .022, .012), .002), lens)

    def hatch(self, at, r, open_=68, lens="cyan", sides=8):
        """Round shaft with light from inside, the lid folded back."""
        at = vec(at)
        self.c.add(disc(at - Y * .03, at + Y * .030, r * 1.22, None, .005), "armour")
        self.c.cut(disc(at - Y * .11, at + Y * .08, r, None, .002), "gun")
        self.c.add(disc(at - Y * .125, at - Y * .085, r * .98), lens)
        for a in range(0, 360, 45):
            q = at + vec((math.cos(math.radians(a)) * r * 1.12, .032, math.sin(math.radians(a)) * r * 1.12))
            self.c.add(ellipsoid(q, (.008, .008, .008)), "metal")
        t = math.radians(open_)
        back, up = vec((0, math.sin(t), -math.cos(t))), vec((0, math.cos(t), math.sin(t)))
        hinge = at + vec((0, .035, -r * 1.12))
        corner = [(-.55, 0), (.55, 0), (1, .5), (1, 1.5), (.55, 2), (-.55, 2), (-1, 1.5), (-1, .5)]
        lid = lambda k, lo, hi: hull([hinge + X * x * r * k + back * ((y - 1) * k + 1.06) * r + up * q for x, y in corner for q in (lo, hi)], .004)
        self.c.add(lid(1.06, -.020, .022), "armour")
        self.c.add(lid(.72, -.030, .0), "armour")
        self.c.add(lid(.80, .012, .030), "gun")
        self.c.add(lid(.34, .02, .036), lens)
        for i in SIDES:
            self.c.add(disc(hinge + X * i * r * .45 - X * .022, hinge + X * i * r * .45 + X * .022, .017, None, .002), "gun")
            self.c.add(rod(at + vec((i * r * 1.05, .02, -r * .2)), hinge + X * i * r * .92 + back * r * .85, .0075), "metal")

    def cylinder_bag(self, a, b, r, mat="canvas", straps=2, strap="strap"):
        a, b = vec(a), vec(b)
        self.c.add(disc(a, b, r, None, r * .35), mat)
        for i in range(straps):
            m = a + (b - a) * ((i + 1) / (straps + 1))
            d = (b - a) / np.linalg.norm(b - a)
            self.c.add(disc(m - d * .013, m + d * .013, r * 1.07, None, .003), strap)
        for e, s in ((a, -1), (b, 1)):
            d = (b - a) / np.linalg.norm(b - a) * s
            self.c.cut(disc(e - d * .004, e + d * .05, r * .60), None)
            self.c.add(disc(e - d * .02, e + d * .004, r * .30, None, .003), strap)

    def crate(self, at, size, mat="armour", rot=None):
        at = vec(at)
        self.c.add(box(at, size, .010, rot), mat)
        m = np.eye(3, dtype=np.float32) if rot is None else matrix(rot)
        for i in SIDES:
            self.c.add(box(at + m[2] * i * size[2] * .28, (size[0] * 1.05, size[1] * 1.05, .020), .003, rot), "strap" if mat != "gun" else "metal")
        self.c.cut(box(at + m[1] * size[1] * .22, (size[0] * 1.2, .006, size[2] * 1.2), .001, rot), None)

    def machine_gun(self, at, long=.34):
        """Small gun on a swivel."""
        x, y, z = at
        self.c.add(disc((x, y - .05, z), (x, y + .03, z), .024, .018, .003), "gun")
        self.c.add(box((x, y + .062, z - .02), (.052, .062, .170), .006), "gun")
        self.c.add(box((x + .046, y + .055, z), (.050, .066, .074), .005), "armour")
        self.c.add(disc((x, y + .068, z + .05), (x, y + .068, z + .05 + long), .0125, None, .002), "steel")
        self.c.add(disc((x, y + .068, z + .06), (x, y + .068, z + .06 + long * .5), .0185, None, .003), "gun")
        self.c.add(disc((x, y + .068, z + .02 + long), (x, y + .068, z + .07 + long), .0180, None, .002), "gun")
        for i in SIDES:
            self.c.add(rod((x + i * .018, y + .070, z - .10), (x + i * .024, y + .070, z - .155), .0085), "polymer")

    def stripes(self, solid, only=("armour",)):
        self.c.paint(solid, "stripes", list(only))
