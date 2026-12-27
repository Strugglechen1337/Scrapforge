"""Freight yard and factory hall: everything the mech can run over, and the edges of both arenas.

Models are put together with kit.Mesh as usual. Site.adopt() then sorts the solids into chunks,
so ruin.gdshader can let them fall apart like the houses. x is always the long side."""
from houses import SURF, House
from kit import *
import hangar
import mechs

W = (1, 1, 1)
OLIVE, RED, OCHRE, TEAL = (.45, .50, .33), (.60, .25, .19), (.78, .52, .20), (.36, .47, .42)
YELLOW = (.76, .54, .14)
CRANE = (.30, .39, .31)
CONCRETE = (.50, .49, .46)
RUSTY = (.40, .25, .19)
PLANK = (.47, .34, .21)
LAMP = (.80, .95, 1.0)
FIRE = (1.0, .55, .18)
SHEET = (.45, .47, .47)
SURFACE = {"paint": "panel", "metal": "panel", "dark": "dark", "glow": "glow", "accent": "panel", "hazard": "hazard",
           "concrete": "concrete", "wood": "wood", "ribbed": "ribbed", "rust": "rust", "fixed": "fixed"}
TO_SURF = {CLS[k]: SURF[v] for k, v in SURFACE.items()}


class Site(House):
    def adopt(self, m, at=(0, 0, 0), yaw=0.0, size=1.0, cell=.75, tint=None):
        """Takes over a kit mesh. Solids that belong together (same cell, same flat side) share a chunk."""
        turn = Euler((0, math.radians(yaw), 0)).to_matrix()
        base = len(self.verts)
        self.verts += [turn @ v * size + Vector(at) for v in m.verts]
        root = list(range(len(m.verts)))

        def find(i):
            while root[i] != i:
                root[i] = root[root[i]]
                i = root[i]
            return i
        for f in m.faces:
            for i in f[0][1:]:
                root[find(i)] = find(f[0][0])
        solids = {}
        for f in m.faces:
            solids.setdefault(find(f[0][0]), []).append(f)
        groups = {}
        for faces in solids.values():
            pts = [self.verts[base + i] for f in faces for i in f[0]]
            lo = Vector([min(p[a] for p in pts) for a in range(3)])
            hi = Vector([max(p[a] for p in pts) for a in range(3)])
            mid, s = (lo + hi) / 2, hi - lo
            thin = min(s.x, s.z)
            kind = 0 if s.y < thin * 1.6 or max(s.x, s.z) < thin * 2.2 else (1 if s.x < s.z else 2)
            key = (kind, round(mid.x / cell), round(mid.y / cell), round(mid.z / cell))
            groups.setdefault(key, []).append((mid, s.length, faces))
        for (kind, *_), members in groups.items():
            weight = sum(w for _, w, _ in members)
            c = sum((mid * w for mid, w, _ in members), Vector()) / weight
            self.chunk(kind, tuple(c))
            for _, _, faces in members:
                for idx, col, k, _ in faces:
                    if tint and k in (0, 1, 4):
                        col = tint(col)
                    self.faces.append(([base + i for i in idx], col, TO_SURF[k], self.part))
        return self


def site(*parts, seed=1, **kw):
    s = Site(seed)
    for p in parts:
        s.adopt(*(p if isinstance(p, tuple) else (p,)), **kw)
    return s


# -- freight yard: on the field -------------------------------------------------------------
L, D, H = 2.5, 1.06, 1.08


def container(m, at, col, doors=1):
    x, y, z = at
    for s in (-1, 1):
        for i in range(3):
            m.box((x + (i - 1) * L / 3, y + H / 2, z + s * (D / 2 - .035)), (L / 3, H - .1, .04), "ribbed", col, 0)
        m.box((x, y + .05, z + s * (D / 2 - .03)), (L, .09, .07), "paint", shade(col, .82), .01)
        m.box((x, y + H - .045, z + s * (D / 2 - .03)), (L, .08, .07), "paint", shade(col, .9), .01)
        for e in (-1, 1):
            m.box((x + e * (L / 2 - .045), y + H / 2, z + s * (D / 2 - .045)), (.10, H, .10), "paint", shade(col, .85), .012)
        m.box((x + s * (L / 2 - .03), y + H - .045, z), (.07, .08, D), "paint", shade(col, .9), .01)
        m.box((x + s * (L / 2 - .03), y + .05, z), (.07, .09, D), "paint", shade(col, .8), .01)
    for i in range(3):
        m.box((x + (i - 1) * L / 3, y + H - .03, z), (L / 3, .04, D - .1), "ribbed", shade(col, 1.08), 0)
    m.box((x - doors * (L / 2 - .05), y + H / 2, z), (.04, H - .1, D - .16), "ribbed", col, 0)
    for s in (-1, 1):
        m.box((x + doors * (L / 2 - .045), y + H / 2, z + s * .23), (.05, H - .16, .44), "paint", shade(col, .96), .012, .02)
        for k in (.12, .32):
            m.cyl((x + doors * (L / 2 - .005), y + .12, z + s * k), (x + doors * (L / 2 - .005), y + H - .12, z + s * k), .014, None, 6, "metal", STEEL)
        m.box((x + doors * (L / 2), y + .42, z + s * .22), (.03, .04, .22), "metal", STEEL, .004)


def stack(*boxes, seed=1):
    m = Mesh(seed)
    for i, (at, col) in enumerate(boxes):
        container(m, at, shade(col, m.rng.uniform(.9, 1.08)), 1 if i % 2 else -1)
    return m


def cont_a():
    return site(stack(((0, 0, -.56), OLIVE), ((0, 0, .56), OLIVE), ((-.02, H, -.55), shade(OLIVE, 1.1)), seed=301))


def cont_b():
    return site(stack(((0, 0, 0), RED), ((.03, H, .02), OCHRE), seed=302))


def cont_c():
    return site(stack(((0, 0, 0), RED), seed=303))


def cont_d():
    return site(stack(((0, 0, -1.13), RED), ((0, 0, 0), TEAL), ((0, 0, 1.13), OLIVE), ((.02, H, -.02), OCHRE), ((-.05, H, -1.14), TEAL), seed=304))


def flatcar(m, load=False):
    for i in range(6):
        m.box((-1.83 + i * .732, .56, 0), (.71, .07, 1.0), "rust", shade(RUSTY, m.rng.uniform(.85, 1.2)), .008)
    for s in (-1, 1):
        m.box((0, .48, s * .47), (4.4, .16, .07), "rust", shade(RUSTY, .8), .01)
        m.box((s * 2.18, .48, 0), (.08, .2, 1.0), "rust", shade(RUSTY, .7), .01)
        m.cyl((s * 2.2, .47, -.28), (s * 2.32, .47, -.28), .07, .09, 10, "metal", GUN)
        m.cyl((s * 2.2, .47, .28), (s * 2.32, .47, .28), .07, .09, 10, "metal", GUN)
        for i in range(5):
            m.box((-1.8 + i * .9, .62, s * .47), (.05, .12, .05), "rust", shade(RUSTY, .9), 0)
    for b in (-1.45, 1.45):
        m.box((b, .34, 0), (.95, .12, .56), "metal", GUN, .015)
        for w in (-.28, .28):
            m.cyl((b + w, .18, -.46), (b + w, .18, .46), .03, None, 6, "metal", GUN)
            for s in (-1, 1):
                m.cyl((b + w, .18, s * .38), (b + w, .18, s * .46), .18, None, 14, "metal", shade(STEEL, .7), .01)
        for s in (-1, 1):
            m.box((b, .28, s * .5), (.8, .1, .05), "metal", shade(RUSTY, .7), .008)
    if load:
        container(m, (-.72, .6, 0), TEAL)
        for i in range(2):
            m.box((1.0 + .62 * i, .88, 0), (.56, .56, .8), "paint", shade(OLIVE, .95), .02, .03)
            m.box((1.0 + .62 * i, 1.0, 0), (.6, .05, .84), "metal", GUN, .008)
    return m


def wagon():
    return site(flatcar(Mesh(305)), cell=1.1)


def wagon_load():
    return site(flatcar(Mesh(306), True), cell=.9)


def loco():
    """Shunting engine of the freight train, nose towards +x."""
    m = Mesh(307)
    red = (.50, .15, .09)
    for s in (-1, 1):
        m.box((0, .44, s * .46), (4.5, .20, .08), "rust", shade(RUSTY, .7), .01)
        for i in range(4):
            m.cyl((-1.6 + i * 1.05, .22, s * .38), (-1.6 + i * 1.05, .22, s * .48), .22, None, 16, "metal", shade(STEEL, .65), .012)
        m.box((0, .24, s * .50), (3.7, .07, .05), "metal", STEEL, .01)
        m.tube([(-2.2, .95, s * .50), (.2, .95, s * .50), (2.1, .95, s * .50)], .016, 6, "metal", STEEL)
    m.box((0, .58, 0), (4.55, .12, 1.06), "metal", GUN, .02)
    # Hood with vents, the cab behind it.
    m.hull([(x, y, z) for x, y, z in ((2.15, .64, -.36), (2.15, .64, .36), (2.05, 1.18, -.30), (2.05, 1.18, .30), (-.35, .64, -.38), (-.35, .64, .38), (-.35, 1.30, -.34), (-.35, 1.30, .34))], "paint", red, .03, .05)
    m.hull([(x, y, z) for x, y, z in ((-.35, .64, -.50), (-.35, .64, .50), (-.42, 1.86, -.44), (-.42, 1.86, .44), (-1.55, .64, -.50), (-1.55, .64, .50), (-1.48, 1.86, -.44), (-1.48, 1.86, .44))], "paint", shade(red, .9), .03, .05)
    m.box((-.95, 1.91, 0), (1.35, .08, 1.02), "metal", GUN, .02)
    m.hull([(x, y, z) for x, y, z in ((-1.55, .64, -.42), (-1.55, .64, .42), (-2.15, .64, -.40), (-2.15, .64, .40), (-1.55, 1.15, -.36), (-1.55, 1.15, .36), (-2.10, 1.05, -.34), (-2.10, 1.05, .34))], "paint", red, .03, .04)
    for s in (-1, 1):
        m.box((-.95, 1.52, s * .475), (.74, .38, .05), "dark", INK, .01)
        m.box((-.385, 1.55, s * .22), (.05, .32, .32), "dark", INK, .01)
        for i in range(6):
            m.box((.10 + i * .28, .96, s * .365), (.16, .30, .04), "dark", INK, .006)
        m.cyl((2.12, .88, s * .24), (2.20, .88, s * .24), .085, .085, 12, "metal", GUN)
        m.ball((2.19, .88, s * .24), .066, "glow", (1.0, .86, .55))
    for x in (.45, 1.15):
        m.cyl((x, 1.22, 0), (x, 1.48, 0), .09, .075, 10, "metal", shade(RUSTY, .5), .01, hole=.7)
    m.cyl((-.9, 1.95, 0), (-.9, 2.06, 0), .07, .06, 10, "glow", (1.0, .45, .08))
    # Plough with warning paint.
    m.hull([(x, y, z) for x, y, z in ((2.24, .10, -.58), (2.24, .10, .58), (2.24, .56, -.55), (2.24, .56, .55), (2.62, .08, 0), (2.40, .50, 0))], "hazard", (1, 1, 1), .015)
    return site(m, cell=1.1)


def crane():
    """Portal crane over the track with a loaded wagon below."""
    m = Mesh(307)
    flatcar(m, True)
    for z in (-1.75, 1.75):
        m.box((0, .24, z), (3.7, .2, .3), "paint", CRANE, .02, .02)
        for x in (-1.65, 1.65):
            m.box((x, .1, z), (.5, .2, .24), "hazard", W, .01)
            m.hull([(x * k + a * .11, y, z + b * .12) for k, y in ((1, .3), (.82, 3.3)) for a in (-1, 1) for b in (-1, 1)], "paint", CRANE, .02)
        m.box((0, 1.5, z), (3.1, .1, .1), "paint", shade(CRANE, .9), .01)
        for s in (-1, 1):
            m.cyl((s * 1.5, .4, z), (0, 1.5, z), .035, None, 6, "paint", CRANE)
            m.cyl((s * 1.38, 2.5, z), (0, 1.5, z), .035, None, 6, "paint", CRANE)
        m.box((0, 3.22, z), (3.1, .2, .26), "paint", CRANE, .02, .02)
    for x in (-.62, .62):
        for i in range(3):
            m.box((x, 3.46, (i - 1) * 1.45), (.24, .32, 1.45), "paint", shade(CRANE, 1.12), .015, .025)
        m.box((x, 3.64, 0), (.1, .04, 4.35), "metal", STEEL, 0)
    m.box((0, 3.78, .3), (1.6, .24, .9), "paint", shade(OLIVE, .9), .02, .03)
    m.box((.2, 4.0, .3), (.8, .22, .6), "paint", OLIVE, .02, .02)
    m.box((0, 3.80, .76), (1.3, .1, .02), "hazard", W, 0)
    for x in (-.3, .3):
        m.cyl((x, 3.6, .3), (x, 2.2, .3), .016, None, 6, "metal", STEEL)
    m.box((0, 2.12, .3), (1.2, .12, .5), "metal", YELLOW, .015)
    for x in (-1.3, 1.3):
        m.ball((x, 3.42, 1.95), .07, "glow", LAMP)
    return site(m, cell=.95)


def crate(m, at, s, col=PLANK, rot=0):
    x, y, z = at
    m.box((x, y + s / 2, z), (s * .94, s * .94, s * .94), "wood", shade(col, .72), 0, rot=(0, rot, 0))
    a = math.radians(rot)
    for e in (-1, 1):
        for u in (-1, 1):
            for dx, dz, w, d in ((e * .46, u * .46, .1, .1), ):
                p = (x + (dx * math.cos(a) + dz * math.sin(a)) * s, y + s / 2, z + (-dx * math.sin(a) + dz * math.cos(a)) * s)
                m.box(p, (s * w, s, s * d), "wood", col, .008, rot=(0, rot, 0))
        for v in (.06, .94):
            for dx, dz, w, d in ((0, e * .46, .9, .08), (e * .46, 0, .08, .9)):
                p = (x + (dx * math.cos(a) + dz * math.sin(a)) * s, y + v * s, z + (-dx * math.sin(a) + dz * math.cos(a)) * s)
                m.box(p, (s * w, s * .1, s * d), "wood", shade(col, 1.08), .008, rot=(0, rot, 0))
    m.box((x, y + s * .98, z), (s * .12, s * .04, s * 1.1), "wood", shade(col, 1.1), 0, rot=(0, rot + 45, 0))


def crates():
    m = Mesh(308)
    for at, s, r in (((-.42, 0, -.38), .62, 4), ((.32, 0, -.40), .66, -6), ((-.36, 0, .36), .58, 12), ((.42, 0, .42), .44, 30), ((-.1, .62, -.36), .56, -14)):
        crate(m, at, s, shade(PLANK, m.rng.uniform(.8, 1.12)), r)
    return site(m, cell=.5)


def forklift():
    m = Mesh(309)
    m.box((-.1, .32, 0), (.9, .3, .56), "paint", YELLOW, .03, .03)
    m.box((-.46, .44, 0), (.24, .46, .56), "metal", GUN, .03)
    m.box((-.12, .52, 0), (.3, .12, .36), "dark", DARK, .02)
    for x in (-.36, .18):
        for z in (-.24, .24):
            m.box((x, .74, z), (.04, .56, .04), "metal", GUN, 0)
    m.box((-.09, 1.03, 0), (.64, .04, .56), "paint", YELLOW, .01)
    for z in (-.15, .15):
        m.box((.42, .62, z), (.05, 1.1, .06), "metal", GUN, .006)
        m.box((.68, .06, z), (.5, .03, .08), "metal", STEEL, .004)
    crate(m, (.70, .08, 0), .42)
    for x in (-.4, .24):
        for z in (-.28, .28):
            m.cyl((x, .15, z - .05), (x, .15, z + .05), .15, None, 14, "dark", (.10, .10, .10), .012)
            m.cyl((x, .15, z - .055), (x, .15, z + .055), .07, None, 8, "metal", YELLOW)
    return site(m, cell=.45)


def lamp():
    m = Mesh(310)
    m.box((0, .12, 0), (.34, .24, .34), "concrete", CONCRETE, .02)
    m.box((0, .27, 0), (.28, .06, .28), "hazard", W, 0)
    for i in range(4):
        m.cyl((0, .24 + i * .8, 0), (0, 1.04 + i * .8, 0), .055 - i * .006, .049 - i * .006, 8, "metal", GUN)
    m.box((0, 3.44, 0), (.9, .06, .06), "metal", GUN, .008)
    for x in (-.4, 0, .4):
        m.box((x, 3.42, .1), (.24, .18, .14), "metal", GUN, .015)
        m.box((x, 3.42, .178), (.19, .13, .02), "glow", LAMP, 0)
        m.box((x, 3.42, .022), (.19, .13, .02), "glow", LAMP, 0)
        m.box((x, 3.525, .1), (.17, .02, .08), "glow", LAMP, 0)
    return site(m, cell=.8)


# -- freight yard: around the field ---------------------------------------------------------
def railing(m, a, b, y, z, post=1.0):
    for h, r in ((.55, .022), (.3, .016)):
        m.cyl((a, y + h, z), (b, y + h, z), r, None, 6, "metal", YELLOW)
    n = max(1, round((b - a) / post))
    for i in range(n + 1):
        m.box((a + (b - a) * i / n, y + .28, z), (.04, .56, .04), "metal", YELLOW, 0)


def yard_wall(tunnel=False):
    """Four metres of the concrete wall with a walkway on top. The front looks along +z."""
    m = Mesh(320 + tunnel)
    if tunnel:
        for s in (-1, 1):
            m.box((s * 1.45, 1.5, 0), (1.1, 3.0, .9), "concrete", CONCRETE, .03)
            m.box((s * .84, 1.0, .47), (.14, 2.0, .06), "hazard", W, 0)
        m.box((0, 2.55, 0), (1.9, .9, .9), "concrete", shade(CONCRETE, .95), .03)
        m.box((0, 1.05, -.3), (1.9, 2.1, .1), "dark", (.02, .02, .025), 0)
    else:
        m.box((0, 1.5, 0), (4.0, 3.0, .7), "concrete", CONCRETE, .02)
        for x in (-.95, .95):
            m.box((x, 1.7, .37), (1.6, 1.9, .06), "concrete", shade(CONCRETE, 1.07), .02, .03)
    m.hull([(x, y, z) for x in (-2, -.95 if tunnel else 2) for y, z in ((0, .3), (0, .95), (.55, .45), (.55, .3))], "concrete", shade(CONCRETE, .9), .02)
    if tunnel:
        m.hull([(x, y, z) for x in (.95, 2) for y, z in ((0, .3), (0, .95), (.55, .45), (.55, .3))], "concrete", shade(CONCRETE, .9), .02)
    for x in (-2, 2):
        m.hull([(x + a * .17, y, z) for a in (-1, 1) for y, z in ((0, 0), (0, 1.1), (3.0, 0), (3.0, .55))], "concrete", shade(CONCRETE, 1.04), .03)
    m.box((0, 3.08, .05), (4.0, .16, 1.3), "concrete", shade(CONCRETE, 1.1), .02)
    m.box((0, 3.18, .05), (4.0, .04, 1.0), "dark", (.20, .21, .22), 0)
    for s in (-1, 1):
        railing(m, -2, 2, 3.16, .05 + s * .6)
    return site(m)


def yard_tower():
    m = Mesh(322)
    m.box((0, .5, 0), (2.0, 1.0, 2.0), "concrete", shade(CONCRETE, .92), .04, taper=(.9, .9))
    m.box((0, 2.2, 0), (1.7, 2.6, 1.7), "concrete", CONCRETE, .04, .05, taper=(.92, .92))
    m.box((0, 3.75, 0), (1.95, .55, 1.95), "concrete", shade(CONCRETE, 1.1), .05)
    m.box((0, 4.05, 0), (1.5, .06, 1.5), "concrete", shade(CONCRETE, .8), .01)
    for x in (-.55, .55):
        m.box((x, .55, .98), (.24, .7, .05), "hazard", W, 0, rot=(-6, 0, 0))
    m.box((0, 2.9, .84), (.5, .16, .12), "metal", GUN, .01)
    m.box((0, 2.83, .88), (.42, .03, .1), "glow", LAMP, 0)
    return site(m)


def yard_bridge():
    """Walkway over a road: four metres between two towers."""
    m = Mesh(323)
    m.box((0, 3.02, 0), (4.4, .16, 1.2), "metal", GUN, .02)
    m.box((0, 3.12, 0), (4.4, .04, 1.0), "dark", (.20, .21, .22), 0)
    for s in (-1, 1):
        m.box((0, 2.62, s * .55), (4.4, .1, .1), "metal", GUN, .01)
        for i in range(6):
            m.cyl((-2.2 + i * .74, 2.62 if i % 2 else 3.0, s * .55), (-1.46 + i * .74, 3.0 if i % 2 else 2.62, s * .55), .03, None, 6, "metal", GUN)
        railing(m, -2.2, 2.2, 3.1, s * .58)
    m.box((0, 2.85, .63), (1.6, .26, .02), "hazard", W, 0)
    return site(m)


def yard_low():
    """Low wall on the camera side."""
    m = Mesh(324)
    m.hull([(x, y, z) for x in (-2, 2) for y, z in ((0, -.4), (0, .4), (.8, -.2), (.8, .2))], "concrete", CONCRETE, .03)
    for x in (-1.3, 0, 1.3):
        m.box((x, .3, -.35), (.7, .16, .02), "hazard", W, 0, rot=(14, 0, 0))
    railing(m, -2, 2, .8, 0)
    return site(m)


def tank():
    m = Mesh(325)
    r = 2.0
    white = (.66, .64, .59)
    for i in range(3):
        m.cyl((0, .1 + i * .95, 0), (0, 1.05 + i * .95, 0), r, None, 28, "rust", white, .015)
        m.cyl((0, 1.0 + i * .95, 0), (0, 1.06 + i * .95, 0), r + .04, None, 28, "metal", shade(RUSTY, 1.1))
    m.cyl((0, 2.95, 0), (0, 3.35, 0), r, .35, 28, "rust", shade(white, 1.08))
    m.cyl((0, 3.3, 0), (0, 3.5, 0), .3, None, 12, "metal", GUN)
    for i in range(14):
        a, b = math.tau * i / 14, math.tau * (i + 1) / 14
        p, q = (math.cos(a) * 1.95, math.sin(a) * 1.95), (math.cos(b) * 1.95, math.sin(b) * 1.95)
        m.cyl((p[0], 3.4, p[1]), (q[0], 3.4, q[1]), .02, None, 5, "metal", YELLOW)
        m.cyl((p[0], 2.95, p[1]), (p[0], 3.4, p[1]), .02, None, 5, "metal", YELLOW)
    m.tube([(1.2, 3.1, 1.2), (1.7, 3.2, 1.7), (1.75, .5, 1.75), (3.2, .5, 1.9)], .11, 8, "rust", RUSTY)
    return site(m)


def shed():
    """Corrugated iron shed with a broken roof."""
    m = Mesh(326)
    X, Z = 6.0, 3.6
    for i in range(6):
        x = -X / 2 + (i + .5) * X / 6
        m.box((x, 1.1, -Z / 2), (X / 6, 2.2, .06), "ribbed", shade(SHEET, m.rng.uniform(.8, 1.05)), 0)
        if i % 2:
            m.box((x, 1.1, Z / 2), (X / 6, 2.2, .06), "ribbed", shade(SHEET, m.rng.uniform(.8, 1.05)), 0)
        else:
            m.box((x, 1.9, Z / 2), (X / 6, .6, .06), "ribbed", SHEET, 0)
            m.box((x, .8, Z / 2 - .5), (X / 6, 1.6, .06), "dark", (.03, .03, .035), 0)
        for s in (-1, 1):
            if (i, s) != (3, 1):
                m.hull([(x + a * (X / 12 + .02), y, z) for a in (-1, 1) for y, z in ((2.2, s * (Z / 2 + .25)), (2.26, s * (Z / 2 + .25)), (3.1, 0), (3.16, 0))], "ribbed", shade(SHEET, m.rng.uniform(.95, 1.25)), 0)
            else:
                m.box((x, 2.55, s * .9), (.05, .05, 1.8), "wood", PLANK, 0, rot=(26, 0, 0))
    for s in (-1, 1):
        m.hull([(s * X / 2 + a, y, z) for a in (-.03, .03) for y, z in ((0, -Z / 2), (0, Z / 2), (2.2, -Z / 2), (2.2, Z / 2), (3.08, 0))], "ribbed", shade(SHEET, .9), 0)
        for z in (-1, 1):
            m.box((s * X / 2, 1.1, z * Z / 2), (.14, 2.24, .14), "metal", GUN, .01)
    return site(m)


def lattice(m, a, b, w, col, step=.8):
    """Square truss between two points, along y or x."""
    a, b = Vector(a), Vector(b)
    d = b - a
    n = max(1, round(d.length / step))
    u, v = (Vector((1, 0, 0)), Vector((0, 0, 1))) if abs(d.y) > abs(d.x) else (Vector((0, 1, 0)), Vector((0, 0, 1)))
    for s in (-1, 1):
        for t in (-1, 1):
            o = (u * s + v * t) * w / 2
            m.cyl(a + o, b + o, w * .07, None, 4, "metal", col)
    for i in range(n):
        p, q = a + d * i / n, a + d * (i + 1) / n
        for s in (-1, 1):
            k = 1 if i % 2 else -1
            m.cyl(p + (u * s + v * k) * w / 2, q + (u * s - v * k) * w / 2, w * .045, None, 4, "metal", col)
            m.cyl(p + (v * s + u * k) * w / 2, q + (v * s - u * k) * w / 2, w * .045, None, 4, "metal", col)


def tower_crane():
    m = Mesh(327)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        m.hull([(math.cos(a) * r + math.cos(a + 1.57) * s * .2, y, math.sin(a) * r + math.sin(a + 1.57) * s * .2) for s in (-1, 1) for r, y in ((.3, .5), (.3, 1.2), (2.0, 0), (2.0, .35))], "metal", (.33, .36, .38), .03)
        m.box((math.cos(a) * 1.9, .12, math.sin(a) * 1.9), (.6, .24, .6), "hazard", W, .01, rot=(0, 45, 0))
    m.box((0, 1.2, 0), (1.2, .4, 1.2), "metal", GUN, .03)
    lattice(m, (0, 1.3, 0), (0, 8.2, 0), .85, YELLOW, .85)
    m.box((0, 8.4, 0), (1.3, .4, 1.3), "metal", GUN, .03)
    m.box((.3, 8.0, .85), (.7, .8, .7), "paint", YELLOW, .03, .03)
    lattice(m, (0, 8.6, 0), (0, 10.4, 0), .6, YELLOW, .8)
    lattice(m, (-2.8, 8.9, 0), (8.6, 8.9, 0), .55, YELLOW, .8)
    m.box((-2.5, 8.5, 0), (1.0, .9, .8), "concrete", CONCRETE, .03)
    for x in (-2.6, 4.2, 8.0):
        m.cyl((0, 10.4, 0), (x, 9.2, 0), .02, None, 4, "metal", GUN)
    m.cyl((6.4, 8.6, 0), (6.4, 5.0, 0), .02, None, 4, "metal", GUN)
    m.box((6.4, 4.9, 0), (.3, .34, .2), "metal", YELLOW, .02)
    return site(m)


# -- factory hall: on the field -------------------------------------------------------------
STEELBOX, ARMY, NIGHT = (.36, .39, .42), (.47, .49, .28), (.31, .37, .35)


def case(m, at, s, col, rot=0):
    """Transport box with ribs, corner guards and latches."""
    x, y, z = at
    w, h, d = s
    a = math.radians(rot)

    def put(dx, dy, dz, size, cls, c, bevel=.008):
        m.box((x + dx * math.cos(a) + dz * math.sin(a), y + dy, z - dx * math.sin(a) + dz * math.cos(a)), size, cls, c, bevel, rot=(0, rot, 0))
    put(0, h / 2, 0, (w * .97, h * .97, d * .97), "paint", col, .015)
    put(0, h * .78, 0, (w, .035, d), "metal", shade(col, .6), 0)
    for e in (-1, 1):
        for f in (-1, 1):
            put(e * w * .47, h / 2, f * d * .47, (.075, h, .075), "paint", shade(col, 1.2))
        put(e * w * .2, h / 2, 0, (.05, h * 1.01, d * 1.01), "paint", shade(col, .85))
        put(e * w * .2, h * .74, d * .5, (.07, .1, .03), "metal", STEEL, 0)
    put(0, h * .42, d * .49, (w * .2, h * .16, .01), "paint", YELLOW, 0)


def cases_a():
    m = Mesh(340)
    case(m, (-.52, 0, -.32), (1.0, .66, .62), STEELBOX)
    case(m, (.52, 0, -.30), (.96, .66, .62), NIGHT)
    case(m, (-.45, .66, -.32), (.98, .62, .6), NIGHT, 3)
    case(m, (.55, .66, -.28), (.86, .5, .56), STEELBOX, -5)
    case(m, (-.5, 0, .38), (.98, .62, .6), STEELBOX, -2)
    case(m, (.55, 0, .42), (.8, .4, .5), ARMY, 8)
    return site(m, cell=.55)


def cases_b():
    m = Mesh(341)
    case(m, (-.35, 0, -.22), (.9, .44, .52), ARMY)
    case(m, (-.30, .44, -.2), (.86, .42, .5), shade(ARMY, 1.12), 5)
    case(m, (.5, 0, -.2), (.6, .46, .52), STEELBOX, -4)
    case(m, (.2, 0, .38), (.9, .4, .46), shade(ARMY, .9), 12)
    return site(m, cell=.5)


def generator():
    m = Mesh(342)
    for z in (-.55, .55):
        m.box((0, .09, z), (1.5, .18, .84), "metal", GUN, .02)
        m.hull([(x, y, z + s * k) for s in (-1, 1) for x, y, k in ((-.70, .18, .38), (.70, .18, .38), (-.70, .95, .38), (.70, .95, .38), (-.55, 1.15, .28), (.55, 1.15, .28))], "paint", (.33, .36, .39), .03, .03)
        for x in (-.5, .5):
            m.box((x, .62, z), (.09, .98, .84), "metal", (.24, .26, .28), .012)
        for e in (-1, 1):
            m.box((e * .705, .62, z), (.02, .5, .3), "dark", DARK, 0)
            for i in range(4):
                m.box((e * .715, .46 + i * .11, z), (.02, .05, .2), "glow", FIRE, 0)
        m.box((0, .8, z + math.copysign(.39, z)), (.5, .05, .02), "glow", (.3, .65, 1.0), 0)
        m.box((0, 1.16, z), (.6, .04, .36), "dark", DARK, .006)
        for i in range(5):
            m.box((-.24 + i * .12, 1.19, z), (.04, .03, .34), "metal", GUN, 0)
    m.tube([(.4, .3, -.1), (.8, .06, 0), (.4, .3, .15)], .04)
    return site(m, cell=.6)


def bare(col):
    """Unpainted steel for a mech that is still being built."""
    v = (col[0] + col[1] + col[2]) / 3
    return tuple(min(.42, .10 + v * .5) * k for k in (.96, 1.0, 1.04))


def stand():
    """Service frame with a mech that is not finished yet."""
    s = Site(343)
    m = Mesh(343)
    m.box((0, .05, 0), (2.5, .1, 2.0), "metal", (.24, .25, .26), .015)
    m.box((0, .11, 0), (.8, .03, 1.8), "dark", DARK, 0)
    for x in (-1.05, 1.05):
        m.box((x, .16, 0), (.34, .14, 1.8), "metal", GUN, .02, .02)
        m.box((x, 1.05, -.35), (.26, 1.8, .34), "metal", (.28, .29, .31), .025, .03)
        m.box((x * 1.13, 1.1, -.35), (.02, .9, .16), "hazard", W, 0)
        m.box((x, 2.0, -.35), (.32, .22, .42), "metal", GUN, .02)
        m.box((x * .75, 1.62, -.30), (.5, .14, .16), "metal", STEEL, .015)
        m.tube([(x, .3, -.6), (x * 1.1, 1.0, -.72), (x * .8, 1.7, -.5)], .035)
    s.adopt(m, cell=.6)
    parts = mechs.mech(1.0, 1.0, 1.0, "colossus")
    world = {}
    for key, (mesh, parent, at) in parts.items():
        world[key] = Vector(at) + (world[parent] if parent else Vector())
        s.adopt(mesh, world[key] * .92 + Vector((0, .16, 0)), 0, .92, .6, bare)
    return s


def robot_arm():
    s = Site(344)
    s.adopt(hangar.arm(), (0, 0, -.45), cell=.6)
    m = Mesh(344)
    m.box((0, .3, .75), (.7, .6, .5), "metal", GUN, .02, .02)
    m.box((0, .64, .72), (.5, .10, .34), "metal", (.42, .44, .45), .01)
    return s.adopt(m, cell=.6)


def gripper():
    """Small portal with a claw."""
    m = Mesh(345)
    for x in (-1.45, 1.45):
        m.box((x, .1, 0), (.62, .2, .9), "metal", GUN, .02, .02)
        m.box((x, .22, .3), (.5, .06, .2), "hazard", W, 0)
        for z in (-.16, .16):
            m.box((x, 1.2, z), (.2, 2.0, .12), "metal", (.27, .29, .31), .015)
    for i in range(3):
        for z in (-.18, .18):
            m.box((-1.05 + i * 1.05, 2.3, z), (1.05, .26, .1), "metal", (.31, .33, .35), .012)
    m.box((.1, 2.32, 0), (.7, .4, .6), "metal", YELLOW, .025, .03)
    m.cyl((.1, 2.1, 0), (.1, 1.55, 0), .06, None, 10, "metal", STEEL)
    m.box((.1, 1.5, 0), (.34, .16, .34), "metal", YELLOW, .02)
    for i in range(3):
        a = math.tau * i / 3
        m.tube([(.1 + math.cos(a) * .14, 1.46, math.sin(a) * .14), (.1 + math.cos(a) * .34, 1.3, math.sin(a) * .34), (.1 + math.cos(a) * .2, 1.06, math.sin(a) * .2)], .04, 6, "metal", GUN)
    case(m, (.1, 0, 0), (.9, .5, .6), NIGHT)
    return site(m, cell=.6)


def desk():
    s = Site(346)
    return s.adopt(hangar.cabinet(), cell=.5, tint=lambda c: (.52, .24, .16) if min(c) > .7 else c)


# -- factory hall: around the field ---------------------------------------------------------
PANEL = (.38, .40, .41)
TRUSS = (.30, .31, .33)


def truss_pillar(m, x, h=5.6):
    for a in (-.2, .2):
        for z in (.1, .55):
            m.box((x + a, h / 2, z), (.1, h, .1), "metal", TRUSS, 0)
    for i in range(7):
        s = 1 if i % 2 else -1
        m.cyl((x - s * .2, i * .8, .58), (x + s * .2, i * .8 + .8, .58), .03, None, 4, "metal", TRUSS)
    m.box((x, .3, .35), (.7, .6, .8), "metal", TRUSS, .02)
    m.box((x, .3, .76), (.5, .4, .02), "hazard", W, 0)


def catwalk(m, y=2.7):
    m.box((0, y, 1.0), (6, .12, 1.0), "metal", GUN, .01)
    m.box((0, y + .08, 1.0), (6, .03, .9), "dark", (.30, .31, .32), 0)
    for i in range(8):
        m.cyl((-3 + i * .75, y - .38 if i % 2 else y - .05, 1.42), (-2.25 + i * .75, y - .05 if i % 2 else y - .38, 1.42), .025, None, 4, "metal", TRUSS)
    m.box((0, y - .4, 1.42), (6, .07, .07), "metal", TRUSS, 0)
    railing(m, -3, 3, y + .08, 1.46)


def hall_wall():
    m = Mesh(360)
    m.box((0, 2.9, -.1), (6, 5.8, .2), "metal", PANEL, 0)
    for x in (-2, 0, 2):
        for y, h in ((1.2, 2.2), (4.2, 2.6)):
            m.box((x, y, .02), (1.86, h, .06), "metal", shade(PANEL, .85 + .14 * ((x == 0) ^ (y > 2))), .02, .03)
    for x, r, c in ((-1.3, .10, RUSTY), (-1.02, .07, (.33, .35, .36)), (1.8, .12, (.35, .30, .25))):
        m.cyl((x, 0, .2), (x, 5.8, .2), r, None, 10, "metal", c)
        for y in (.9, 3.6, 5.0):
            m.box((x, y, .2), (r * 2.6, .08, .16), "metal", GUN, 0)
    m.box((.6, 1.4, .1), (.7, .8, .16), "metal", (.34, .37, .37), .02, .02)
    m.box((.6, 1.55, .19), (.34, .12, .02), "glow", FIRE, 0)
    for y in (4.0, 4.35, 4.7):
        m.box((.5, y, .06), (1.2, .1, .06), "dark", DARK, 0)
    truss_pillar(m, -3)
    catwalk(m)
    m.box((0, 5.35, .5), (1.2, .1, .3), "metal", GUN, .01)
    m.box((0, 5.28, .52), (1.1, .05, .22), "glow", LAMP, 0)
    m.box((-3, 2.1, .66), (.16, .5, .06), "metal", GUN, 0)
    for i in range(3):
        m.box((-3, 1.95 + i * .15, .70), (.09, .09, .03), "glow", FIRE, 0)
    return site(m)


def hall_gate():
    """Open gate into the next hall."""
    m = Mesh(361)
    for s in (-1, 1):
        m.box((s * 2.55, 2.9, -.1), (.9, 5.8, .4), "metal", PANEL, .02, .03)
        m.hull([(s * x, y, z) for z in (-.1, .22) for x, y in ((2.2, 0), (2.42, 0), (2.42, 4.2), (2.2, 3.3), (1.4, 4.2))], "metal", TRUSS, .015)
        m.box((s * 2.3, .9, .24), (.18, 1.5, .02), "hazard", W, 0)
        m.box((s * 2.75, 1.9, .2), (.16, .6, .08), "metal", GUN, 0)
        for i in range(3):
            m.box((s * 2.75, 1.72 + i * .18, .25), (.09, .1, .03), "glow", FIRE, 0)
    m.box((0, 4.9, -.1), (6, 1.7, .4), "metal", PANEL, .02, .03)
    m.box((0, 4.22, .13), (4.4, .2, .04), "hazard", W, 0)
    # Lit floor and rear wall of the hall behind.
    m.box((0, .01, -3.2), (4.8, .02, 6.0), "concrete", (.52, .62, .68), 0)
    m.box((0, 2.0, -6.2), (5.6, 4.4, .1), "metal", (.42, .54, .62), 0)
    m.box((0, 3.6, -6.1), (2.6, .12, .06), "glow", LAMP, 0)
    case(m, (-1.6, 0, -4.8), (1.0, .7, .7), NIGHT)
    case(m, (1.5, 0, -3.6), (.9, .5, .6), ARMY, 12)
    truss_pillar(m, -3)
    return site(m)


def hall_low():
    """Kerb, railing and half a girder on the camera side."""
    m = Mesh(362)
    m.box((0, .18, 0), (6, .36, .5), "metal", PANEL, .03)
    m.box((0, .2, -.26), (6, .2, .02), "hazard", W, 0)
    railing(m, -3, 3, .36, 0)
    m.box((-3, .5, 0), (.6, 1.0, .7), "metal", TRUSS, .03, .03)
    m.box((-3, .7, -.36), (.12, .3, .03), "glow", FIRE, 0)
    return site(m)


FIELD = {
    "cont_a": cont_a, "cont_b": cont_b, "cont_c": cont_c, "cont_d": cont_d, "wagon": wagon, "loco": loco, "wagon_load": wagon_load,
    "crane": crane, "crates": crates, "forklift": forklift, "lamp": lamp,
    "cases_a": cases_a, "cases_b": cases_b, "generator": generator, "stand": stand, "robot_arm": robot_arm, "gripper": gripper, "desk": desk,
}
EDGE = {
    "yard_wall": yard_wall, "yard_tunnel": lambda: yard_wall(True), "yard_tower": yard_tower, "yard_bridge": yard_bridge, "yard_low": yard_low,
    "tank": tank, "shed": shed, "tower_crane": tower_crane, "hall_wall": hall_wall, "hall_gate": hall_gate, "hall_low": hall_low,
}
