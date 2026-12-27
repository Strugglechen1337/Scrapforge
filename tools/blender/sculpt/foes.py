"""The scrap army: machines of the swarm, built for clay. Run through build_swarm.py.

Front is +z, y is up. The numbers of the parts and the joints they turn in belong to LOOKS in
scripts/enemy_swarm_3d.gd: odd parts are the left side, the right side is their mirror image."""
import math

from mathutils import Vector

import kit
from kit import DARK, GUN, STEEL

Mesh = kit.Mesh

W = (1, 1, 1)
RED = (1.0, .16, .10)
AMBER = (1.0, .55, .12)
CHROME = (.74, .74, .72)
HOSE = (.30, .24, .20)
SCORCHED = (.52, .33, .20)


def tint(f):
    return (f, f, f)


class Kit:
    """Recurring pieces, put onto a Cast."""

    def __init__(self, m):
        self.m = m

    def ram(self, a, b, r):
        """Hydraulic cylinder: a thick sleeve and a bright rod."""
        a, b = Vector(a), Vector(b)
        mid = a.lerp(b, .56)
        self.m.cyl(a, mid, r, None, 10, "metal", GUN)
        self.m.cyl(a.lerp(b, .50), mid, r * 1.22, None, 10, "metal", STEEL)
        self.m.cyl(mid, b, r * .58, None, 8, "metal", CHROME)

    def plate(self, a, b, wa, wb, up, low, high, cls="paint", col=W, panel=.022, bevel=.012):
        """Armour along a limb from a to b: half widths at both ends, thickness from low to high along `up`."""
        a, b, up = Vector(a), Vector(b), Vector(up)
        d = (b - a).normalized()
        side = d.cross(up).normalized()
        up = side.cross(d).normalized()
        pts = []
        for p, w in ((a, wa), (b, wb)):
            for s in (-1, 1):
                pts += [p + side * s * w + up * low, p + side * s * w * .62 + up * high]
        self.m.hull(pts, cls, col, bevel, panel)

    def blade(self, spine, widths, thick, edge, cls="metal", col=(.66, .67, .68)):
        """Curved blade along `spine`; the cutting edge lies towards `edge`."""
        spine = [Vector(p) for p in spine]
        e = Vector(edge).normalized()
        for i in range(len(spine) - 1):
            a, b = spine[i], spine[i + 1]
            n = (b - a).cross(e).normalized()
            pts = []
            for p, w in ((a, widths[i]), (b, widths[i + 1])):
                pts += [p + n * thick, p - n * thick, p + e * w]
            self.m.hull(pts, cls, col, .002)

    def drum(self, at, axis, r, half, cap=True):
        """Joint with a bolted cap."""
        at, ax = Vector(at), Vector(axis).normalized()
        self.m.cyl(at - ax * half, at + ax * half, r, None, 14, "metal", GUN, .006)
        if cap:
            self.m.cyl(at + ax * half * .8, at + ax * (half + r * .18), r * .66, r * .56, 12, "metal", STEEL, .004)

    def stack(self, a, b, r, glow=True):
        """Exhaust: heat rings and embers inside."""
        a, b = Vector(a), Vector(b)
        self.m.cyl(a, b, r * .9, r, 12, "metal", SCORCHED, hole=.74)
        for t in (.25, .55):
            p = a.lerp(b, t)
            d = (b - a).normalized()
            self.m.cyl(p - d * r * .16, p + d * r * .16, r * 1.16, None, 12, "metal", GUN)
        if glow:
            self.m.ball(a.lerp(b, .90), r * .66, "glow", AMBER)

    def eye(self, at, half, h, turn=0, col=RED):
        """Lit slit in a dark frame."""
        x, y, z = at
        self.m.box((x, y, z - .012), (half * 2 + .034, h + .034, .05), "dark", DARK, .006, rot=(0, turn, 0))
        self.m.box((x, y, z + .008), (half * 2, h, .036), "glow", col, .004, rot=(0, turn, 0))


def _leg(k, part, hip, knee, foot, r, spur=True):
    """Crawling leg in one piece: ram, armoured thigh, a shin like a pick."""
    m = k.m
    m.part, m.mirror = part, True
    h, n, f = Vector(hip), Vector(knee), Vector(foot)
    out = Vector((n.x - h.x, 0, n.z - h.z)).normalized()
    side = Vector((0, 1, 0)).cross(out).normalized()
    up = Vector((0, 1, 0))
    k.drum(h, side, r * 1.25, r * 1.15)
    m.cyl(h, n, r * .72, r * .62, 8, "metal", GUN)
    d = (n - h).normalized()
    k.ram(h + out * r * 1.2 - up * r * 1.1, h.lerp(n, .86) - up * r * 1.0, r * .42)
    k.plate(h.lerp(n, .16), h.lerp(n, .97), r * 1.45, r * 1.12, up, r * .15, r * 1.75, col=tint(1.04), panel=.016)
    k.drum(n, side, r * 1.12, r * 1.25)
    # The shin: broad below the knee, then a hardened pick.
    front = (f - n).normalized().cross(side).normalized()
    if front.dot(out) < 0:
        front = -front
    low = n.lerp(f, .60)
    m.hull([n + side * s * r * 1.0 + front * q for s in (-1, 1) for q in (-r * .7, r * 1.15)] + [low + side * s * r * .62 + front * q for s in (-1, 1) for q in (-r * .7, r * .8)] + [n.lerp(f, .22) + front * r * 1.9], "paint", W, .010, .016)
    m.cyl(n.lerp(f, .10) - front * r * .95, low - front * r * .65, r * .26, None, 8, "metal", CHROME)
    m.hull([low + side * s * r * .55 + front * q for s in (-1, 1) for q in (-r * .6, r * .7)] + [n.lerp(f, .76) + front * r * .95] + [f + side * s * r * .10 for s in (-1, 1)], "metal", (.46, .45, .44), .004)
    if spur:
        a = n.lerp(f, .34) + front * r * .9
        m.spike(a, front * r * 1.7 - up * r * 1.0, r * .42)
    m.part, m.mirror = 0, False


def crawler():
    """Ripper: low scrap beetle, jaws ahead, an open reactor behind."""
    m = Mesh(3)
    k = Kit(m)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.20, .30, .40), (.25, .30, -.34), (.12, .32, -.60), (.26, .46, .40), (.30, .48, -.36), (.16, .50, -.62))], "metal", GUN, .02)
    # Three shells that slide over each other.
    for z, w, h, f in ((-.40, .30, .70, .86), (-.14, .355, .79, .94), (.13, .345, .75, 1.04)):
        m.hull([(s * x, y, z + q) for s in (-1, 1) for x, y, q in ((w, .42, .19), (w * .96, .44, -.13), (w * .92, h * .80, .16), (w * .88, h * .84, -.13), (w * .42, h, .11), (w * .42, h + .02, -.13), (w * .25, h * .86, .22))], "paint", tint(f), .012, .022)
        m.mirror = True
        k.blade([(w * .93, h * .74, z - .08), (w * 1.12, h * .86, z - .16), (w * 1.22, h * 1.0, z - .28)], (.075, .05, .004), .014, (0, 0, 1), col=(.42, .40, .38))
        m.mirror = False
    for z, h in ((.14, .77), (-.13, .81), (-.39, .72)):
        m.hull([(s * .020, h - .05, z + q) for s in (-1, 1) for q in (.09, -.12)] + [(0, h + .085, z - .10)], "metal", STEEL, .003)
    # Head: a wedge under a brow, and the jaws.
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.19, .32, .36), (.15, .30, .62), (.07, .33, .78), (.20, .52, .36), (.14, .47, .62), (.07, .42, .78))], "metal", GUN, .012)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.23, .55, .34), (.21, .50, .58), (.08, .455, .84), (.17, .67, .34), (.12, .60, .56), (.04, .50, .80))], "paint", tint(1.10), .012, .022)
    m.hull([(-.035, .60, .40), (.035, .60, .40), (-.03, .50, .84), (.03, .50, .84), (0, .72, .42), (0, .56, .78)], "accent", W, .008)
    m.mirror = True
    m.hull([(.080, .405, .800), (.075, .470, .800), (.205, .420, .60), (.205, .515, .60), (.10, .405, .70), (.10, .475, .70)], "glow", RED, .004)
    m.ball((.040, .375, .795), .032, "glow", RED)
    m.ball((.115, .375, .69), .020, "glow", RED)
    k.drum((.155, .355, .60), (0, 1, 0), .058, .045)
    k.blade([(.16, .35, .62), (.27, .33, .80), (.27, .31, .99), (.15, .29, 1.14), (.04, .28, 1.17)], (.10, .12, .10, .07, .004), .020, (-1, 0, -.15))
    for x, z in ((.175, .82), (.180, .92), (.150, 1.02)):
        m.spike((x, .32, z), (-.075, 0, .02), .024, (.70, .70, .70))
    k.ram((.20, .43, .42), (.235, .36, .72), .022)
    for x, y, z in ((.20, .74, .16), (.27, .68, .06), (.21, .78, -.10), (.29, .70, -.22), (.18, .70, -.36), (.25, .62, -.46)):
        m.spike((x, y - .02, z), (.035, .13, -.06), .024, (.36, .345, .33))
    m.tube([(.14, .40, .40), (.27, .46, .28), (.30, .43, .08), (.24, .35, -.06)], .020, 6, "metal", HOSE)
    m.tube([(.10, .60, -.52), (.22, .58, -.60), (.20, .42, -.64), (.10, .40, -.60)], .018, 6, "metal", HOSE)
    m.mirror = False
    m.vent((0, .48, -.50), (0, .15, -1), (0, 1, 0), .20, .13, 4, "amber")
    _leg(k, 1, (.27, .44, .30), (.72, .80, .60), (.98, 0, .92), .066)
    _leg(k, 3, (.30, .44, .0), (.84, .86, .02), (1.14, 0, .04), .066)
    _leg(k, 5, (.27, .44, -.32), (.70, .82, -.64), (.92, 0, -1.02), .066)
    return m


def _runner_legs(k, hip, knee, hock, foot, r, claw=1.0):
    """Legs of a runner: thigh (1), then shin, long heel and claws in one piece (3)."""
    m = k.m
    H, K, A, F = (Vector(p) for p in (hip, knee, hock, foot))
    side, up = Vector((1, 0, 0)), Vector((0, 0, 1))
    m.mirror, m.part = True, 1
    k.drum(H, side, r * 1.35, r * 1.1)
    m.cyl(H, K, r * .74, r * .62, 8, "metal", GUN)
    k.plate(H.lerp(K, .02) + side * r * .15, H.lerp(K, .94) + side * r * .15, r * 1.25, r * 1.0, (0, .25, 1), r * .05, r * 1.75, col=tint(1.04), panel=.018)
    k.plate(H.lerp(K, .06) + side * r * .15, H.lerp(K, .72) + side * r * .15, r * 1.1, r * .8, (0, .1, -1), r * .2, r * 1.35, col=tint(.90), panel=.018)
    k.ram(H + Vector((-r * .9, -r * .4, -r * 1.0)), K + Vector((-r * .9, r * .4, -r * .9)), r * .36)
    m.part = 3
    k.drum(K, side, r * 1.12, r * 1.25)
    m.cyl(K, A, r * .60, r * .52, 8, "metal", GUN)
    k.plate(K + Vector((0, r * .9, r * .3)), K.lerp(A, .92), r * 1.15, r * .78, (0, .5, 1), r * .1, r * 1.45, "accent" if claw > 1.1 else "paint", W, .016)
    k.drum(A, side, r * .80, r * .95)
    k.ram(K.lerp(A, .30) - up * r * 1.2, A.lerp(F, .45) - up * r * .8, r * .32)
    k.plate(A, A.lerp(F, .86), r * .74, r * .66, (0, .3, 1), -r * .5, r * .95, col=tint(.92), panel=.014)
    m.ball(F + Vector((0, r * .55, 0)), r * .72, "metal", GUN)
    for t in (-26, 0, 26):
        c, s = math.cos(math.radians(t)), math.sin(math.radians(t))
        at = lambda d, w, y: tuple(F + Vector((s * d + c * w, y, c * d - s * w)))
        q = r * claw
        m.hull([at(0, x * q * .42, y) for x in (-1, 1) for y in (0, q * .95)] + [at(q * 1.7, x * q * .36, y) for x in (-1, 1) for y in (0, q * .72)], "metal", (.44, .43, .42), .005)
        m.hull([at(q * 1.6, x * q * .24, y) for x in (-1, 1) for y in (0, q * .60)] + [at(q * 2.9, 0, 0)], "metal", (.66, .65, .62), .002)
    m.hull([tuple(F + Vector((x * r * .4, y, z))) for x in (-1, 1) for y, z in ((0, 0), (r * .8, 0), (0, -r * 1.7), (r * .5, -r * 1.3))], "metal", (.44, .43, .42), .004)
    m.part, m.mirror = 0, False


def hopper():
    """Stalker: lean hunter with a long crest, thorns on its back and blades for hands."""
    m = Mesh(5)
    k = Kit(m)
    _runner_legs(k, (.17, .74, 0), (.21, .45, .14), (.215, .22, -.14), (.215, 0, .0), .068)
    # Pelvis and spine.
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.12, .66, .10), (.12, .66, -.12), (.15, .80, .09), (.15, .80, -.13))], "metal", GUN, .012)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.07, .60, .11), (.05, .56, .02), (.13, .80, .13), (.13, .80, .04))], "accent", W, .008, .014)
    m.cyl((0, .78, -.02), (0, .96, .02), .085, .10, 12, "metal", STEEL)
    for y in (.82, .87, .92):
        m.cyl((0, y, 0), (0, y + .018, 0), .108, None, 12, "metal", GUN)
    # Chest: keel, ribs, armoured collar.
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.11, .90, .13), (.13, .90, -.12), (.25, 1.12, .19), (.25, 1.14, -.19), (.17, 1.27, .16), (.17, 1.29, -.18))], "metal", GUN, .014)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.035, .90, .19), (.03, 1.06, .33), (.20, 1.05, .20), (.22, 1.20, .19), (.09, 1.22, .28), (.10, .94, .15))], "paint", tint(1.06), .012, .022)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.25, 1.16, .14), (.27, 1.18, -.18), (.12, 1.33, .12), (.14, 1.36, -.20), (.10, 1.25, .22), (.24, 1.08, -.22))], "paint", W, .014, .024)
    m.mirror = True
    for y in (.96, 1.02, 1.08):
        k.plate((.10, y, .17), (.235, y + .035, .09), .016, .014, (.4, 0, 1), .0, .026, "metal", STEEL, 0, .004)
    for x, y, z, dx, dy, dz in ((.07, 1.33, -.16, .03, .22, -.20), (.15, 1.31, -.16, .10, .20, -.20), (.21, 1.24, -.18, .16, .13, -.20), (.12, 1.20, -.20, .06, .10, -.24)):
        m.spike((x, y, z), (dx, dy, dz), .026, (.36, .345, .33))
    m.tube([(.11, .78, -.12), (.19, .88, -.20), (.18, 1.02, -.24), (.11, 1.12, -.22)], .020, 6, "metal", HOSE)
    m.tube([(.06, .82, .10), (.12, .92, .17), (.10, 1.02, .22)], .016, 6, "metal", HOSE)
    m.tube([(.05, 1.24, -.02), (.09, 1.34, .02), (.06, 1.40, .06)], .018, 6, "metal", HOSE)
    m.mirror = False
    m.vent((0, 1.10, -.10), (0, 0, -1), (0, 1, 0), .16, .14, 4, "amber")
    # Skull on a short neck: brow, jaw, one long eye.
    m.cyl((0, 1.24, .10), (0, 1.33, .20), .062, .055, 10, "metal", GUN)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.085, 1.30, .10), (.055, 1.26, .34), (.10, 1.40, .08), (.07, 1.35, .33))], "metal", GUN, .008)
    # A long crest that sweeps back, the visor cut into its front.
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.115, 1.375, .16), (.10, 1.40, -.06), (.035, 1.36, .43), (.085, 1.50, .06), (.045, 1.50, -.20), (.030, 1.42, .36), (.03, 1.46, -.26))], "paint", tint(1.06), .012, .018)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.070, 1.215, .16), (.028, 1.195, .38), (.078, 1.275, .16), (.036, 1.255, .41))], "metal", STEEL, .005)
    m.mirror = True
    m.hull([(.0, 1.285, .425), (.0, 1.345, .435), (.108, 1.320, .20), (.116, 1.378, .20), (.05, 1.30, .20), (.05, 1.36, .20)], "glow", RED, .003)
    # Arms.
    m.part = 5
    m.hull([(x, y, z) for x, y, z in ((.24, 1.10, .13), (.24, 1.10, -.14), (.24, 1.27, .12), (.24, 1.27, -.14), (.42, 1.10, .10), (.42, 1.10, -.12), (.35, 1.30, .10), (.35, 1.30, -.12), (.46, 1.16, 0))], "paint", tint(1.05), .014, .020)
    m.spike((.40, 1.22, -.02), (.12, .10, -.04), .035)
    m.cyl((.35, 1.12, 0), (.42, .92, -.05), .046, .042, 8, "metal", GUN)
    k.ram((.31, 1.10, -.05), (.385, .93, -.09), .020)
    k.drum((.42, .91, -.05), (1, 0, 0), .058, .058)
    m.cyl((.42, .91, -.05), (.44, .76, .14), .042, .036, 8, "metal", GUN)
    k.plate((.44, .93, -.05), (.455, .74, .18), .060, .046, (.55, .75, .4), .005, .062, col=tint(1.02), panel=.014)
    k.blade([(.45, .82, .10), (.46, .62, .30), (.465, .38, .46), (.46, .10, .58)], (.085, .095, .080, .004), .014, (0, -.5, -1), col=(.60, .60, .61))
    for q in (-.03, .0, .03):
        m.tube([(.44 + q, .77, .15), (.44 + q * 1.4, .72, .23), (.44 + q * 1.2, .66, .22)], .013, 6, "metal", STEEL)
    m.mirror, m.part = False, 0
    return m


def _dent(at, r):
    """A hit that did not go through: crater with a raised lip."""
    from clay import ellipsoid

    def make(s, side):
        s.c.add(ellipsoid((at[0], at[1], at[2] - .012), (r * 1.25, r * 1.25, .012)), "metal", .006)
        s.c.cut(ellipsoid(at, (r, r, .030)), "metal", .004)
    return make


def brute(shield):
    """Two brothers on one chassis: a domed helmet deep in the collar, legs like pillars. The bearer has
    thorns on its shoulders and a slab of tank armour, the burner carries boilers and fire lances."""
    m = Mesh(6 if shield else 9)
    k = Kit(m)
    up, side = Vector((0, 1, 0)), Vector((1, 0, 0))
    # Legs: thigh 1, shin and boot 3.
    m.mirror, m.part = True, 1
    H, K = Vector((.22, .66, 0)), Vector((.26, .38, .05))
    k.drum(H, side, .125, .11)
    m.cyl(H, K, .075, .070, 10, "metal", GUN)
    m.hull([tuple(p) for p in [H + Vector((x, y, z)) for x, y, z in ((-.09, .02, .13), (.13, .06, .13), (-.09, .02, -.12), (.13, .06, -.12))] + [K + Vector((x, y, z)) for x, y, z in ((-.095, .07, .12), (.115, .07, .12), (-.095, .06, -.12), (.115, .06, -.12))]], "paint", W, .016, .026)
    m.hull([tuple(H + Vector((x, y, z))) for x, y, z in ((-.05, .02, .12), (.09, .04, .12), (-.06, -.17, .165), (.08, -.17, .165), (-.05, .0, .165), (.08, .02, .165))], "paint", tint(1.08), .008, .014)
    m.part = 3
    k.drum(K, side, .098, .118)
    m.hull([tuple(K + Vector((x, y, z))) for x, y, z in ((-.085, .08, .10), (.085, .08, .10), (-.095, -.07, .15), (.095, -.07, .15), (-.075, .06, .15), (.075, .06, .15))], "paint", tint(1.10), .010, .016)
    m.hull([tuple(K + Vector((x, y, z))) for x, y, z in ((-.09, -.07, .09), (.10, -.07, .09), (-.09, -.07, -.10), (.10, -.07, -.10), (-.125, -.22, .13), (.14, -.22, .13), (-.125, -.22, -.13), (.14, -.22, -.13), (-.10, -.30, .10), (.115, -.30, .10), (-.10, -.30, -.11), (.115, -.30, -.11))], "paint", W, .016, .028)
    k.ram(K + Vector((.0, -.03, -.125)), Vector((.265, .08, -.10)), .030)
    m.hull([(.265 + x, y, z) for x, y, z in ((-.10, 0, .12), (.11, 0, .12), (-.10, 0, -.11), (.11, 0, -.11), (-.08, .12, .09), (.09, .12, .09), (-.08, .12, -.08), (.09, .12, -.08))], "paint", tint(.90), .012, .020)
    for x in (-.072, .006, .084):
        m.hull([(.265 + x + d, y, z) for d in (-.034, .034) for y, z in ((0, .10), (.095, .10), (0, .27), (.05, .26), (.09, .17))], "metal", (.40, .39, .38), .006)
    m.hull([(.265 + x, y, z) for x in (-.06, .07) for y, z in ((0, -.08), (.08, -.08), (0, -.20), (.04, -.19))], "metal", (.40, .39, .38), .006)
    m.part = 0
    # Hips and a waist of hoses.
    m.mirror = False
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.10, .56, .12), (.10, .56, -.13), (.18, .70, .14), (.18, .70, -.15), (.16, .76, .10), (.16, .76, -.12))], "metal", GUN, .014)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.05, .50, .13), (.05, .50, .08), (.13, .72, .19), (.13, .72, .10), (.12, .60, .17))], "paint", tint(1.05), .010, .018)
    m.cyl((0, .74, 0), (0, .88, .01), .15, .17, 14, "metal", GUN)
    m.mirror = True
    for x, z in ((.08, .13), (.15, .06)):
        m.tube([(x, .74, z), (x * 1.18, .81, z * 1.25), (x * 1.1, .90, z * 1.15)], .022, 6, "metal", HOSE)
    m.mirror = False
    # Chest: broad facets, a keel in front, a hump behind.
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.16, .84, .20), (.18, .84, -.20), (.36, 1.04, .22), (.38, 1.06, -.24), (.37, 1.26, .16), (.38, 1.30, -.26), (.20, 1.38, .06), (.24, 1.42, -.26))], "paint", W, .020, .034)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.11, .86, .24), (.07, .84, .16), (.17, 1.00, .345), (.14, 1.16, .335), (.24, 1.08, .24), (.20, .90, .18), (.20, 1.20, .20))], "paint", tint(1.08), .014, .026)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.24, .94, -.18), (.24, .94, -.33), (.27, 1.40, -.18), (.27, 1.36, -.36))], "metal", GUN, .018)
    m.mirror = True
    m.hull([(.20, 1.04, .30), (.20, 1.12, .29), (.32, 1.06, .22), (.32, 1.14, .21), (.21, 1.05, .20), (.31, 1.12, .12)], "metal", GUN, .008)
    m.cyl((.255, 1.10, .24), (.27, 1.105, .285), .038, .034, 12, "metal", STEEL)
    m.bolts([(.10, 1.15, .335), (.13, 1.00, .345), (.09, .90, .26)], .014, (0, 0, 1))
    # Collar around the helmet.
    m.hull([(.13, 1.22, .24), (.22, 1.22, .18), (.14, 1.40, .18), (.23, 1.42, .10), (.15, 1.44, -.10), (.24, 1.46, -.12), (.15, 1.26, -.10), (.24, 1.28, -.10)], "paint", tint(1.05), .012, .020)
    m.mirror = False
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.09, 1.18, .27), (.12, 1.22, .10))] + [(s * x, y, z) for s in (-1, 1) for x, y, z in ((.08, 1.26, .29), (.12, 1.28, .10))], "metal", GUN, .008)
    m.ball((0, 1.36, .14), .142, "paint", tint(1.12), 2, (1, 1.05, 1.08))
    m.hull([(-.016, 1.42, .27), (.016, 1.42, .27), (-.016, 1.52, .12), (.016, 1.52, .12), (-.014, 1.46, -.02), (.014, 1.46, -.02), (0, 1.36, .10)], "metal", STEEL, .004)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.05, 1.235, .275), (.035, 1.23, .20), (.085, 1.30, .255), (.10, 1.29, .16), (.04, 1.30, .295))], "metal", STEEL, .006)
    m.mirror = True
    if shield:
        m.hull([(.0, 1.315, .290), (.0, 1.360, .305), (.125, 1.355, .200), (.120, 1.412, .195), (.06, 1.33, .18), (.06, 1.39, .18)], "glow", RED, .003)
        k.stack((.18, 1.38, -.20), (.21, 1.62, -.26), .052)
    else:
        for x, y, z, r in ((.050, 1.385, .278, .030), (.048, 1.325, .290, .022)):
            m.cyl((x, y, z - .03), (x * 1.05, y, z + .006), r * 1.35, None, 12, "metal", GUN)
            m.ball((x * 1.05, y, z + .008), r, "glow", RED)
        # Boilers behind the shoulders.
        m.ball((.20, 1.56, -.24), .165, "metal", (.36, .36, .37), 2, (1, .92, 1))
        m.cyl((.20, 1.30, -.24), (.20, 1.56, -.24), .155, .160, 20, "metal", (.36, .36, .37), .010)
        m.cyl((.20, 1.545, -.24), (.20, 1.575, -.24), .172, None, 20, "metal", GUN)
        m.cyl((.20, 1.69, -.24), (.20, 1.76, -.24), .045, None, 12, "metal", STEEL)
        m.cyl((.20, 1.745, -.24), (.20, 1.77, -.24), .068, None, 12, "metal", GUN)
        m.tube([(.20, 1.74, -.20), (.10, 1.74, -.12), (.08, 1.60, -.08), (.09, 1.46, -.06)], .024, 6, "metal", (.36, .17, .12))
        m.tube([(.33, 1.50, -.22), (.42, 1.44, -.24), (.46, 1.28, -.22)], .026, 6, "metal", HOSE)
        m.tube([(.12, .92, .26), (.22, .86, .30), (.32, .90, .24), (.34, 1.02, .24)], .030, 6, "metal", HOSE)
    # Arms, part 5: shoulder cap, forearm, gun.
    m.part = 5
    S = Vector((.48, 1.16, -.02))
    m.ball(S, .13, "metal", GUN, 2)
    if shield:
        m.ball(S + Vector((.06, .045, 0)), .205, "paint", tint(1.04), 2, (.92, .88, 1))
        m.cyl(S + Vector((.01, -.05, -.21)), S + Vector((.01, -.05, .21)), .055, None, 8, "metal", GUN)
        for a, b in ((20, 0), (20, 55), (20, -55), (58, 25), (58, -40), (70, 90), (-8, 28), (-8, -30)):
            c = math.cos(math.radians(a))
            d = Vector((c * math.cos(math.radians(b)), math.sin(math.radians(a)), c * math.sin(math.radians(b))))
            m.spike(S + Vector((.06, .045, 0)) + Vector((d.x * .17, d.y * .16, d.z * .185)), d * .125, .034, (.36, .345, .33))
    else:
        m.hull([tuple(S + Vector(q)) for q in ((-.12, .16, .17), (-.12, .17, -.17), (.10, .15, .16), (.10, .15, -.16), (.21, .02, .17), (.21, .02, -.17), (.22, -.10, .14), (.22, -.10, -.14), (-.10, .02, .21), (-.10, .02, -.21), (.10, .0, .21), (.10, .0, -.21))], "paint", tint(1.04), .016, .030)
        m.bolts([tuple(S + Vector(q)) for q in ((.13, .12, .10), (.13, .12, -.10), (.215, -.02, .11), (.215, -.02, -.11))], .016, (1, .6, 0))
    E = Vector((.565, .84, -.03))
    m.cyl(S, E, .070, .064, 10, "metal", GUN)
    k.plate(S.lerp(E, .30) + side * .01, S.lerp(E, .92) + side * .01, .085, .075, (1, .2, 0), .02, .095, col=tint(.96), panel=.016)
    k.drum(E, side, .088, .092)
    G = Vector((.575, .60, .30))
    d = (G - E).normalized()
    n = side.cross(d).normalized()
    if n.y < 0:
        n = -n
    at = lambda f, x, y: tuple(E + d * f + side * x + n * y)
    m.hull([at(f, x * w, y * h) for f, w, h in ((.02, .085, .085), (.12, .110, .115), (.30, .105, .105), (.36, .080, .085)) for x, y in ((-1, .55), (1, .55), (-1, -.7), (1, -.7), (-.55, 1), (.55, 1))], "paint", W, .014, .024)
    for f in (.14, .24):
        m.hull([at(f + e, x, y) for e in (0, .045) for x, y in ((-.115, .03), (.115, .03), (-.115, -.05), (.115, -.05), (-.06, .125), (.06, .125))], "metal", GUN, .005)
    if shield:
        m.cyl(at(.34, 0, 0), at(.46, 0, 0), .070, .066, 14, "metal", GUN, .006)
        m.cyl(at(.44, 0, 0), at(.62, 0, 0), .056, .060, 14, "metal", (.44, .33, .27), hole=.62)
        for e in (.12, .20, .28):
            m.spike(at(e, .06, .10), n * .10 + side * .03, .026, (.36, .345, .33))
    else:
        m.cyl(at(.34, 0, 0), at(.42, 0, 0), .086, None, 14, "metal", STEEL, .006)
        m.cyl(at(.40, 0, 0), at(.56, 0, 0), .050, None, 12, "metal", GUN)
        for a in range(6):
            q = math.tau * a / 6
            m.cyl(at(.40, math.cos(q) * .058, math.sin(q) * .058), at(.58, math.cos(q) * .058, math.sin(q) * .058), .013, None, 6, "metal", STEEL)
        m.cyl(at(.54, 0, 0), at(.68, 0, 0), .076, .070, 14, "metal", (.50, .33, .25), hole=.70)
        m.ball(at(.63, 0, 0), .040, "glow", AMBER)
        m.tube([at(.10, -.09, -.06), at(.18, -.17, -.14), at(.02, -.24, -.10), at(-.10, -.20, .02)], .028, 6, "metal", HOSE)
    m.part, m.mirror = 0, False
    if shield:
        _slab(k)
    return m


def _slab(k):
    """The shield: a door of rolled plates with a slot to look through, shot up all over."""
    m = k.m
    # Leans a little, stands before the left half of the body.
    z = lambda x: .60 - abs(x - .20) * .10
    def slab(ring, near, far, *look):
        m.hull([(x, y, z(x) + q) for x, y in ring for q in (near, far)], *look)
    slab([(-.17, .22), (-.10, .12), (.56, .12), (.63, .22), (.63, 1.38), (.55, 1.47), (-.09, 1.47), (-.17, 1.38)], -.045, .0, "paint", tint(.92), .010, .030)
    slab([(-.13, .92), (.59, .92), (.59, 1.36), (.52, 1.43), (-.06, 1.43), (-.13, 1.36)], -.01, .030, "paint", tint(1.05), .010, .030)
    slab([(-.19, .50), (.20, .50), (.30, .62), (.30, .84), (-.19, .84)], -.01, .036, "paint", W, .010, .030)
    slab([(.33, .46), (.67, .46), (.67, .88), (.33, .88)], -.02, .026, "paint", tint(.97), .010, .030)
    slab([(-.12, .17), (.55, .17), (.58, .42), (.24, .42), (.16, .45), (-.13, .45)], -.01, .030, "paint", tint(1.03), .010, .030)
    slab([(.02, 1.13), (.44, 1.13), (.44, 1.31), (.02, 1.31)], .0, .056, "metal", GUN, .008)
    m.cutout([(x, y, z(x) + q) for x in (.06, .40) for y in (1.17, 1.27) for q in (.030, .09)])
    for x, y, q in ((-.10, .97, .03), (.56, .97, .03), (-.10, 1.33, .03), (.56, 1.33, .03), (.23, .97, .03), (-.15, .54, .036), (.17, .54, .036), (-.15, .80, .036), (.26, .80, .036), (.37, .50, .026), (.63, .50, .026), (.37, .84, .026), (.63, .84, .026), (-.08, .22, .03), (.50, .22, .03), (-.09, .41, .03), (.53, .38, .03), (.23, .22, .03)):
        m.bolts([(x, y, z(x) + q)], .017, (0, 0, 1))
    for x, y, r in ((.10, .70, .040), (.48, .66, .046), (.52, 1.05, .034), (.06, 1.03, .030), (.34, .31, .040), (.02, .30, .028), (.55, .74, .026)):
        m.sheet(_dent((x, y, z(x) + .040), r))
    m.cyl((.46, .74, .30), (.40, .78, .57), .034, None, 8, "metal", STEEL)
    m.cyl((.52, .90, .10), (.44, 1.02, .57), .030, None, 8, "metal", STEEL)


def scorcher():
    return brute(False)


def quadcannon():
    """Battery: an angular turret on four jointed pillars, two long guns, brass belts."""
    m = Mesh(11)
    k = Kit(m)
    for part, z in ((1, .24), (3, -.24)):
        s = 1 if z > 0 else -1
        m.part, m.mirror = part, True
        h, n, f = Vector((.2, .50, z)), Vector((.56, .66, z + s * .30)), Vector((.70, 0, z + s * .44))
        out = Vector((n.x - h.x, 0, n.z - h.z)).normalized()
        side, up = Vector((0, 1, 0)).cross(out).normalized(), Vector((0, 1, 0))
        k.drum(h, side, .105, .10)
        m.cyl(h, n, .062, None, 10, "metal", GUN)
        k.ram(h + out * .04 - up * .10, n - up * .09 - out * .08, .030)
        k.plate(h.lerp(n, .22), h.lerp(n, .98), .100, .115, up, -.02, .13, col=tint(1.05), panel=.022)
        k.drum(n, side, .108, .115)
        low = n.lerp(f, .74)
        m.hull([n + side * q * .105 + out * e + up * y for q in (-1, 1) for e, y in ((-.05, -.04), (.10, .06), (.15, -.06))] + [n.lerp(f, .45) + side * q * .105 + out * e for q in (-1, 1) for e in (-.06, .12)] + [low + side * q * .070 + out * e for q in (-1, 1) for e in (-.05, .07)], "paint", W, .014, .026)
        k.ram(n - out * .07 - up * .08, low - out * .06, .026)
        k.drum(low, side, .062, .080)
        m.cyl(low, f + up * .05, .050, .058, 10, "metal", GUN)
        m.hull([f + side * a * .10 + out * b * .10 + up * y for a in (-1, 1) for b in (-1, 1) for y in (0, .055)] + [f + side * a * .06 + out * b * .06 + up * .10 for a in (-1, 1) for b in (-1, 1)], "paint", tint(.92), .010)
        for a, b in ((-.7, 1), (.7, 1), (-.7, -1), (.7, -1)):
            w = (side * a + out * b).normalized()
            v = up.cross(w)
            m.hull([f + w * r + v * q * .034 + up * y for q in (-1, 1) for r, y in ((.07, 0), (.07, .065), (.22, 0), (.20, .03))], "metal", (.42, .41, .40), .005)
        m.part, m.mirror = 0, False
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.14, .38, .28), (.14, .38, -.28), (.25, .44, .24), (.25, .44, -.24), (.23, .60, .27), (.23, .60, -.27), (.13, .62, .30), (.13, .62, -.30))], "paint", tint(.94), .016, .028)
    m.vent((0, .50, .10), (0, 0, 1), (0, 1, 0), .14, .10, 4)
    m.cyl((0, .60, 0), (0, .72, 0), .19, .21, 20, "metal", GUN, .008)
    for y in (.63, .67):
        m.cyl((0, y, 0), (0, y + .02, 0), .225, None, 20, "metal", STEEL)
    # Turret: wedge in the middle, a gun house on each side.
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.17, .72, .30), (.19, .72, -.32), (.13, .78, .42), (.16, .90, .34), (.20, .98, .06), (.20, .98, -.34), (.13, 1.04, .04), (.13, 1.04, -.28))], "paint", tint(1.06), .016, .028)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.055, .77, .44), (.055, .93, .36), (.075, .76, .36), (.075, .94, .28))], "metal", GUN, .006)
    m.ball((0, .885, .385), .042, "glow", RED)
    m.ball((0, .805, .435), .028, "glow", RED)
    m.mirror = True
    m.hull([(x, y, z) for x, y, z in ((.19, .78, .20), (.19, .78, -.28), (.19, .98, .18), (.19, 1.00, -.28), (.42, .78, .18), (.42, .78, -.26), (.42, .92, .20), (.40, .99, .08), (.40, 1.00, -.26))], "paint", W, .014, .028)
    m.hull([(.41, .82, .10), (.41, .82, -.20), (.41, .95, .08), (.41, .95, -.20), (.445, .84, .07), (.445, .84, -.17), (.445, .93, .05), (.445, .93, -.17)], "metal", GUN, .006)
    m.cyl((.30, .88, .16), (.30, .88, .30), .066, .058, 14, "metal", GUN, .006)
    for z in (.30, .335, .37, .405, .44):
        m.cyl((.30, .88, z), (.30, .88, z + .020), .048, None, 12, "metal", STEEL)
    m.cyl((.30, .88, .28), (.30, .88, 1.00), .033, .027, 12, "metal", GUN)
    m.cyl((.30, .88, .97), (.30, .88, 1.13), .046, .048, 12, "metal", STEEL, hole=.55)
    m.cutout([(x, .88 + d, z) for x in (.24, .36) for d in (-.012, .012) for z in (1.01, 1.035)])
    m.cutout([(x, .88 + d, z) for x in (.24, .36) for d in (-.012, .012) for z in (1.06, 1.085)])
    # Belt: cartridge by cartridge.
    for i in range(9):
        q = i / 8
        x, y = .40 + math.sin(q * math.pi) * .085, .82 - q * .22
        m.cyl((x, y, .02), (x, y, .13), .0155, .011, 6, "metal", (.62, .47, .22))
    m.mirror = False
    m.hull([(x, y, z) for x in (.04, .15) for y, z in ((1.02, -.02), (1.02, -.16), (1.11, .0), (1.11, -.14))], "metal", GUN, .008)
    m.ball((.095, 1.07, .0), .030, "glow", RED)
    m.cyl((-.13, 1.02, -.22), (-.15, 1.46, -.26), .013, .009, 5, "metal", GUN)
    m.vent((0, .86, -.20), (0, 0, -1), (0, 1, 0), .24, .12, 4)
    return m


def beast():
    """Ram: a bull made of plates. No face, only a wedge of tank armour; jointed legs, thorns along the back.
    Parts: 1 front thighs, 3 rear thighs, 5 front shins, 7 rear shins."""
    m = Mesh(15)
    k = Kit(m)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.18, .42, .40), (.18, .44, -.60), (.26, .56, .40), (.24, .56, -.62), (.20, .80, .34), (.18, .74, -.64))], "metal", GUN, .02)
    # The back: big facets, high over the shoulders, falling to the rump.
    shells = ((-.58, .22, .25, .80, .87), (-.32, .24, .30, .92, .94), (-.02, .24, .335, 1.02, 1.0), (.27, .22, .33, 1.04, 1.07))
    for z, l, w, h, f in shells:
        a, b = l * .72, -l * .62
        m.hull([(s * x, y, z + q) for s in (-1, 1) for x, y, q in ((w * .86, h * .50, a), (w * .84, h * .52, b), (w * 1.08, h * .70, a), (w * 1.04, h * .73, b), (w * .62, h * .94, a), (w * .60, h * .97, b), (w * .10, h, a), (w * .10, h + .03, b))], "paint", tint(f), .014, .032)
        m.mirror = True
        for x, y, q in ((w * .34, h * 1.0, 0), (w * .84, h * .85, -.03)):
            m.spike((x, y - .015, z + q), (x * .22, .15, -.05), .032, (.36, .345, .33))
        m.bolts([(w * .95, h * .66, z + a * .6), (w * .93, h * .67, z + b * .5)], .015, (1, .2, 0))
        m.mirror = False
        m.spike((0, h - .01, z - .04), (0, .15, -.07), .034, (.36, .345, .33))
    # The mask.
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.18, .40, .42), (.14, .38, .74), (.22, .84, .42), (.15, .74, .74))], "metal", GUN, .014)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.27, .94, .40), (.30, .66, .44), (.07, .99, .50), (.24, .86, .66), (.05, .82, .90), (.27, .50, .62), (.04, .26, 1.00), (.22, .24, .74), (.10, .60, .98))], "paint", tint(1.12), .014, .034)
    for s in (-1, 1):
        m.hull([(s * x, y, z) for x, y, z in ((.02, .24, 1.03), (.02, .34, 1.02), (.24, .21, .74), (.26, .33, .72), (.02, .24, .95), (.22, .23, .68))], "metal", STEEL, .008)
        m.rivets((s * .06, .78, .84), (s * .24, .82, .62), 4, (s * .5, .4, 1), .014)
        m.rivets((s * .07, .42, .92), (s * .24, .44, .66), 4, (s * .8, 0, 1), .014)
    m.mirror = True
    m.hull([(.115, .665, .900), (.115, .705, .885), (.235, .690, .690), (.240, .735, .680), (.12, .67, .80), (.20, .71, .66)], "glow", RED, .003)
    k.blade([(.24, .80, .56), (.36, .84, .62), (.43, .94, .74), (.42, 1.08, .86)], (.12, .10, .06, .004), .030, (0, 1, -.4), col=(.36, .345, .33))
    m.tube([(.18, .46, .50), (.26, .44, .40), (.26, .52, .30)], .024, 6, "metal", HOSE)
    m.mirror = False
    m.vent((0, .62, -.50), (0, 0, -1), (0, 1, 0), .24, .16, 5, "amber")
    side = Vector((1, 0, 0))
    for thigh, shin, hip, knee, foot, back in ((1, 5, (.33, .70, .26), (.38, .38, .16), (.38, 0, .28), 1), (3, 7, (.31, .66, -.46), (.36, .38, -.34), (.36, 0, -.54), -1)):
        h, n, f = Vector(hip), Vector(knee), Vector(foot)
        m.mirror, m.part = True, thigh
        k.drum(h, side, .140, .085)
        m.hull([h + Vector((x, y, z)) for x in (-.03, .10) for y, z in ((.10, -.10), (.10, .10), (-.04, .15), (-.04, -.15))] + [n + Vector((x, y, z)) for x in (-.05, .085) for y, z in ((.05, -.085), (.05, .085))], "paint", W, .016, .028)
        k.drum(h + side * .075, side, .080, .045)
        k.ram(h + Vector((.0, -.06, -back * .13)), n + Vector((0, .04, -back * .10)), .030)
        m.part = shin
        k.drum(n, side, .092, .098)
        a = n.lerp(f, .66)
        m.hull([n + Vector((x, y, z)) for x in (-.070, .078) for y, z in ((.03, -.07), (.03, .085), (-.10, .11), (-.10, -.09))] + [a + Vector((x, 0, z)) for x in (-.058, .062) for z in (-.065, .070)], "paint", tint(1.04), .012, .022)
        k.ram(n + Vector((0, -.05, -back * .10)), a.lerp(f, .3) + Vector((0, .02, -back * .07)), .026)
        k.drum(a, side, .056, .072)
        m.cyl(a, f + Vector((0, .05, 0)), .050, .060, 10, "metal", GUN)
        m.hull([f + Vector((x, y, z)) for x, y, z in ((-.095, 0, .09), (.095, 0, .09), (-.095, 0, -.10), (.095, 0, -.10), (-.07, .11, .07), (.07, .11, .07), (-.07, .11, -.07), (.07, .11, -.07))], "paint", tint(.90), .010, .018)
        for x in (-.066, .0, .066):
            m.hull([f + Vector((x + d, y, z)) for d in (-.028, .028) for y, z in ((0, .07), (.085, .07), (.07, .15), (0, .20), (.03, .20))], "metal", (.42, .41, .40), .005)
    m.part, m.mirror = 0, False
    return m


def drone():
    """Hornet: a wedge between four ducted rotors (parts 1 to 4), one red eye, a rotary gun below."""
    m = Mesh(7)
    k = Kit(m)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.10, .50, .34), (.05, .54, .46), (.16, .52, .02), (.13, .54, -.32), (.05, .56, -.46), (.15, .62, .06), (.10, .60, .36))], "metal", GUN, .012)
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.12, .60, .34), (.04, .585, .48), (.19, .60, .04), (.14, .60, -.34), (.09, .72, .12), (.08, .72, -.22), (.05, .67, .32), (.04, .64, -.44))], "paint", tint(1.06), .012, .022)
    m.hull([(-.018, .66, .30), (.018, .66, .30), (-.018, .72, -.10), (.018, .72, -.10), (0, .86, -.40), (0, .84, -.48), (-.012, .64, -.42), (.012, .64, -.42)], "accent", W, .005)
    m.cyl((0, .555, .38), (0, .55, .475), .082, .074, 14, "metal", GUN, .006)
    m.ball((0, .55, .47), .060, "glow", RED)
    m.box((0, .625, .43), (.19, .022, .10), "paint", W, .006, rot=(8, 0, 0))
    # Rotary gun.
    m.cyl((0, .50, .10), (0, .43, .10), .055, None, 12, "metal", STEEL)
    m.cyl((0, .40, -.06), (0, .40, .20), .062, None, 12, "metal", GUN, .008)
    for a in range(5):
        t = math.tau * a / 5
        m.cyl((math.cos(t) * .034, .40 + math.sin(t) * .034, .18), (math.cos(t) * .034, .40 + math.sin(t) * .034, .52), .013, None, 6, "metal", STEEL)
    m.cyl((0, .40, .44), (0, .40, .47), .054, None, 12, "metal", GUN)
    m.vent((0, .60, -.10), (0, .3, -1), (0, 1, 0), .12, .06, 3, "amber")
    for i in range(8):
        q = i / 7
        m.cyl((.05 + math.sin(q * math.pi) * .10, .52 - q * .12, -.04), (.05 + math.sin(q * math.pi) * .10, .52 - q * .12, .05), .013, .010, 6, "metal", (.62, .47, .22))
    m.mirror = True
    m.ball((.085, .60, .40), .030, "glow", RED)
    for z, y in ((.27, .62), (-.29, .64)):
        c = (.43, y, z)
        # The duct is a ring of plates.
        for a in range(14):
            t0, t1 = math.tau * a / 14, math.tau * (a + 1.02) / 14
            m.hull([(c[0] + math.cos(t) * r, y + h, z + math.sin(t) * r) for t in (t0, t1) for r, h in ((.225, -.055), (.250, -.055), (.225, .050), (.262, .030))], "paint" if a % 7 else "accent", tint(.96), .003)
        for t in (0, 60, 120):
            q = math.radians(t + 20)
            d = Vector((math.cos(q), 0, math.sin(q))) * .235
            m.cyl(Vector(c) - d - Vector((0, .042, 0)), Vector(c) + d - Vector((0, .042, 0)), .012, None, 6, "metal", STEEL)
        m.cyl((c[0], y - .06, z), (c[0], y - .01, z), .052, .046, 12, "metal", GUN)
        m.cyl((.12, y - .03, z * .55), (.24, y - .02, z * .85), .036, .032, 8, "metal", GUN)
        m.part = 1 if z > 0 else 3
        m.cyl((c[0], y - .012, z), (c[0], y + .030, z), .044, .030, 10, "metal", STEEL)
        for a in range(4):
            q = math.tau * a / 4
            u, w = Vector((math.cos(q), 0, math.sin(q))), Vector((-math.sin(q), 0, math.cos(q)))
            m.hull([Vector(c) + u * r + w * b + Vector((0, h, 0)) for r, b, h in ((.03, -.022, .018), (.03, .022, .004), (.215, -.034, .016), (.215, .030, -.004))] + [Vector(c) + u * r + w * b + Vector((0, h + .008, 0)) for r, b, h in ((.03, -.022, .018), (.03, .022, .004), (.215, -.034, .016), (.215, .030, -.004))], "metal", (.34, .34, .35), .001)
        m.part = 0
    m.mirror = False
    return m
