"""Heads of the player mechs: domed helmets with a lit visor, dark cameras and a breathing mask."""
from kit import *

W = (1, 1, 1)
GLASS = (.08, .36, .46)
LENS = (.20, .74, .88)
COPPER = (.66, .38, .24)


def _shell(rx, ry, rz, cy, cz, grow=1.0, n=16):
    """Upper half of an ellipsoid as a point cloud."""
    pts = []
    for lift in (0, 22, 43, 63, 80):
        a = math.radians(lift)
        for i in range(n):
            b = math.tau * (i + .5) / n
            pts.append((math.cos(b) * math.cos(a) * rx * grow, cy + math.sin(a) * ry * grow, cz + math.sin(b) * math.cos(a) * rz * grow))
    return pts


def _ridge(h, half, ry, rz, cy, cz, start, stop, lift, cls="paint", col=W, steps=5, x=0.0, panel=0.0):
    """Raised band that follows the dome from front (0 deg) to back (180 deg)."""
    for i in range(steps):
        pts = []
        for t in (i + .03, i + .97):
            a = math.radians(start + (stop - start) * t / steps)
            for g in (.93, lift):
                for s in (-1, 1):
                    taper = 1.0 if g < 1 else .84
                    pts.append((x + s * half * taper, cy + math.sin(a) * ry * g, cz + math.cos(a) * rz * g))
        h.hull(pts, cls, col, .005, panel)


def _lens(h, at, r, axis=(0, 0, 1)):
    """Camera without any light of its own: only the visor glows."""
    c, d = Vector(at), Vector(axis).normalized()
    h.cyl(c - d * r * .9, c + d * r * .30, r * 1.45, r * 1.28, 12, "metal", GUN, r * .14)
    h.cyl(c, c + d * r * .42, r * 1.02, r * .92, 12, "dark", INK)
    h.ball(c + d * r * .10, r * .80, "metal", (.16, .30, .35), 2)


def _decal(h, face, area, cls, col=W, lift=.003):
    """Thin plate on a four-cornered face (corners in order); area = u0, u1, v0, v1 on it."""
    a, b, c, d = (Vector(p) for p in face)
    n = (b - a).cross(d - a).normalized()
    if n.z < 0:
        n = -n
    u0, u1, v0, v1 = area
    at = lambda u, v: a.lerp(b, u).lerp(d.lerp(c, u), v)
    h.hull([at(u, v) + n * k for u in (u0, u1) for v in (v0, v1) for k in (-.004, lift)], cls, col, 0)


def _visor(h, wide=.142, low=.012, high=.10, front=.196):
    """Dark frame, glass that wraps round the sides."""
    for grow, back, cls, col in ((.016, -.012, "metal", GUN), (0.0, 0.0, "glow", GLASS)):
        pts = []
        for s in (-1, 1):
            pts += [(s * (wide + grow), high + grow, .085 + back), (s * (wide + grow), low + .024 - grow, .085 + back),
                    (s * (wide - .022 + grow), high + grow, .158 + back), (s * (wide - .024 + grow), low + .010 - grow, .160 + back),
                    (s * (.060 + grow), high + grow, front + back), (s * (.062 + grow), low - grow, front + back),
                    (s * .05, high, .02), (s * .05, low, .02)]
        h.hull(pts, cls, col, .004)
    # Reading lines on the glass.
    for y, a, b in ((high - .012, -.045, .045), (low + .012, -.030, .030), (low + .020, -.040, -.012)):
        h.box(((a + b) / 2, y, front + .0005), (b - a, .003, .003), "glow", LENS, 0)
    # Two slanted reflections.
    for x, w in ((-.034, .016), (-.012, .006)):
        h.hull([(x + k + (.016 if y > low + .02 else -.012), y, z) for k in (0, w) for y in (low + .008, high - .004) for z in (front - .004, front + .0012)], "glow", (.16, .58, .70), 0)
    for s in (-1, 1):
        h.hull([(s * x, y, z) for x, z in ((wide + .0005, .10), (wide - .020, .1595)) for y in (high - .012, high - .016)] + [(s * wide * .8, high - .014, .09)], "glow", LENS, 0)


def _neck(h, collar=1.0):
    h.cyl((0, -.19, -.03), (0, -.05, -.03), .082, .074, 14, "dark", DARK)
    for y in (-.155, -.125, -.095):
        h.cyl((0, y, -.03), (0, y + .013, -.03), .091, None, 14, "metal", GUN)
    h.mirror = True
    h.cyl((.10, -.18, .08), (.075, -.075, .085), .017, None, 8, "metal", STEEL)
    h.cyl((.10, -.18, .08), (.09, -.13, .082), .025, None, 8, "metal", GUN)
    # Collar plates standing round the neck.
    k = collar
    h.hull([(.03, -.20, .20 * k), (.03, -.13, .215 * k), (.125 * k, -.20, .155 * k), (.13 * k, -.125, .17 * k), (.03, -.20, .175 * k), (.03, -.13, .19 * k), (.105 * k, -.20, .14 * k), (.11 * k, -.125, .15 * k)], "paint", shade(W, .94), .006)
    h.hull([(.135 * k, -.20, .15 * k), (.142 * k, -.115, .16 * k), (.185 * k, -.20, -.03), (.195 * k, -.105, -.03), (.115 * k, -.20, .13 * k), (.12 * k, -.115, .14 * k), (.16 * k, -.20, -.03), (.17 * k, -.105, -.03)], "paint", W, .006, .010)
    h.hull([(.185 * k, -.20, -.045), (.195 * k, -.10, -.045), (.12 * k, -.20, -.19), (.125 * k, -.09, -.20), (.16 * k, -.20, -.045), (.17 * k, -.10, -.045), (.10 * k, -.20, -.17), (.105 * k, -.09, -.18)], "paint", shade(W, .9), .006)
    h.bolts([(.075 * k, -.165, .198 * k)], .008, (.35, 0, 1))
    h.mirror = False


def _ear(h, r=.074, y=.075, z=-.055, x=.142):
    """Round drive housing at the side of the skull."""
    h.mirror = True
    h.cyl((x - .02, y, z), (x + .018, y, z), r * 1.10, None, 18, "metal", GUN, .004)
    h.cyl((x + .012, y, z), (x + .048, y, z), r, r * .90, 18, "metal", STEEL, .006)
    h.hull([(x + .042, y + a * r, z + b * r) for a, b in ((.62, -.3), (.62, .25), (.1, .62), (-.55, .42), (-.68, -.05), (-.2, -.62))]
           + [(x + .058, y + a * r * .86, z + b * r * .86) for a, b in ((.62, -.3), (.62, .25), (.1, .62), (-.55, .42), (-.68, -.05), (-.2, -.62))], "paint", shade(W, 1.05), .003)
    h.bolts([(x + .058, y + a * r, z + b * r) for a, b in ((.34, 0), (-.34, .1))], .006, (1, 0, 0))
    h.mirror = False


def aerials(h, x, y, z):
    h.box((x, y, z), (.034, .06, .044), "metal", GUN, .006)
    for dz, tall in ((-.010, .30), (.016, .19)):
        h.cyl((x, y + .02, z + dz), (x + .006, y + .075, z + dz - .004), .010, .008, 8, "metal", STEEL)
        h.cyl((x + .006, y + .07, z + dz - .004), (x + .02, y + tall, z + dz - .03), .0045, .0035, 5, "metal", GUN)
        h.cyl((x + .018, y + tall - .05, z + dz - .025), (x + .021, y + tall + .012, z + dz - .031), .007, None, 6, "metal", GUN)


def heavy(style):
    """Colossus and bastion: brow like a visor cap, camera in the forehead, vented jaws."""
    h = Mesh(63)
    big = style == "bastion_mech"
    dome = dict(ry=.198, rz=.205, cy=.105, cz=-.025)
    h.hull(_shell(.168, .198, .205, .105, -.025), "paint", W, 0)
    h.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.152, .12, -.14), (.152, .12, .07), (.14, -.05, .06), (.13, -.06, -.15), (.09, .12, -.215), (.08, -.05, -.20))], "paint", shade(W, .9), .010)
    # Dark joints between the plates of the dome, then the raised centre band.
    _ridge(h, .068, **dome, start=20, stop=165, lift=1.012, cls="dark", col=DARK, steps=8)
    _ridge(h, .056, **dome, start=62, stop=160, lift=1.10, steps=3, panel=.009)
    h.mirror = True
    h.box((.108, .262, -.045), (.030, .014, .055), "metal", GUN, .003, rot=(0, 0, -44))
    # Brow: two side blocks with hazard plates.
    face = [(.066, .196, .178), (.066, .116, .240), (.156, .116, .146), (.134, .196, .106)]
    h.hull(face + [(.066, .094, .234), (.154, .094, .140), (.170, .116, .050), (.166, .094, .050), (.150, .196, .030), (.066, .205, .060)], "paint", W, .007, .0)
    _decal(h, face, (.12, .72, .34, .84), "hazard")
    h.bolts([(.082, .106, .226), (.140, .106, .160)], .009, (.55, 0, 1))
    h.hull([(.140, .165, .060), (.176, .160, -.020), (.176, .098, -.020), (.176, .098, .055), (.120, .13, -.02), (.120, .13, .05)], "paint", shade(W, 1.06), .006, .008)
    # Sensor boxes.
    h.hull([(x, y, z) for x in (.138, .206) for y in (.180, .250) for z in (-.055, .088)], "paint", shade(W, 1.04), .009, .010)
    h.box((.172, .215, .090), (.050, .052, .012), "dark", DARK, .004)
    _lens(h, (.172, .224, .096), .0175)
    _lens(h, (.172, .197, .096), .006)
    h.mirror = False
    h.hull([(-.062, .245, .115), (.062, .245, .115), (-.062, .10, .262), (.062, .10, .262), (-.062, .128, .262), (.062, .128, .262), (-.05, .088, .235), (.05, .088, .235), (-.062, .19, .08), (.062, .19, .08)], "paint", shade(W, 1.05), .009, .014)
    h.box((0, .207, .176), (.066, .040, .012), "metal", GUN, .003, rot=(-46, 0, 0))
    h.bolts([(-.043, .116, .264), (.043, .116, .264)], .009, (0, 0, 1))
    # Forehead camera under a hood.
    h.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.054, .306, .098), (.062, .250, .125), (.054, .318, .01), (.064, .250, .01))], "paint", shade(W, 1.04), .007)
    h.box((0, .274, .1165), (.098, .040, .012), "dark", DARK, .002, rot=(-26, 0, 0))
    for s in (-1, 1):
        _lens(h, (s * .028, .275, .121), .0120, (0, .35, 1))
    _visor(h)
    # Muzzle and steel chin.
    h.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.036, .022, .222), (.052, -.052, .238), (.030, -.078, .232), (.128, -.002, .150), (.118, -.082, .140), (.05, .0, .06), (.06, -.09, .06))], "paint", W, .008, .012)
    h.box((0, -.012, .234), (.034, .014, .014), "metal", GUN, .002)
    h.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.034, -.045, .262), (.046, -.095, .270), (.040, -.130, .245), (.052, -.050, .20), (.056, -.128, .19))], "metal", STEEL, .007)
    h.box((0, -.10, .272), (.056, .038, .012), "metal", GUN, .004)
    for x in (-.016, 0, .016):
        h.box((x, -.10, .280), (.007, .026, .006), "dark", INK, 0)
    h.mirror = True
    for a, b, r in ((.0, .0, .0085), (.018, -.012, .006)):
        h.tube([(.128, -.03 + b, .150 + a * .4), (.112, -.062 + b, .200), (.082, -.082 + b, .230), (.050, -.092 + b, .238)], r, 7, "metal", COPPER if a else GUN)
    h.cyl((.092, -.082, .212), (.104, -.084, .240), .022, .019, 12, "metal", STEEL, .003)
    h.tube([(.100, -.088, .240), (.094, -.128, .248), (.108, -.132, .238), (.114, -.092, .230)], .0045, 6, "metal", STEEL)
    # Jaw pods with a grille.
    k = 1.16 if big else 1.0
    h.hull([(x * k, y, z) for x, y, z in ((.128, .035, .125), (.128, -.085, .110), (.128, .035, -.12), (.128, -.075, -.13), (.186, .020, .085), (.190, -.075, .080), (.186, .015, -.10), (.186, -.065, -.10))], "paint", W, .010, .013)
    h.hull([(.128 * k, .024, .134), (.180 * k, .012, .098), (.128 * k, -.078, .122), (.184 * k, -.070, .092), (.128 * k, .024, .118), (.180 * k, .012, .084), (.128 * k, -.078, .106), (.184 * k, -.070, .078)], "metal", STEEL, .004)
    h.hull([(.136 * k, .014, .136), (.173 * k, .005, .110), (.136 * k, -.068, .125), (.176 * k, -.061, .104), (.136 * k, .014, .120), (.173 * k, .005, .096)], "dark", INK, 0)
    for y in (-.006, -.026, -.046):
        h.hull([(.132 * k, y + .003, .139), (.178 * k, y + .003, .106), (.132 * k, y - .003, .139), (.178 * k, y - .003, .106), (.134 * k, y, .124), (.174 * k, y, .094)], "metal", GUN, 0)
    h.box((.190 * k, -.025, -.045), (.006, .062, .036), "hazard", W, .001)
    h.tube([(.18, .16, -.10), (.215, .11, -.13), (.205, .04, -.14), (.16, .0, -.12)], .010, 7, "metal", GUN)
    h.tube([(.17, .14, -.11), (.195, .10, -.15), (.19, .04, -.16), (.15, .01, -.14)], .007, 7, "metal", COPPER)
    h.mirror = False
    _ear(h)
    if big:
        # Crest and cheek armour.
        _ridge(h, .024, **dome, start=70, stop=150, lift=1.24, cls="accent", steps=3)
        h.mirror = True
        h.hull([(.150, .09, .135), (.150, .045, .140), (.200, .09, .03), (.206, .040, .03), (.150, .09, .115), (.182, .09, .02), (.186, .040, .02)], "accent", W, .006)
        h.mirror = False
    _neck(h, 1.14 if big else 1.0)
    return h


def scout(fin=False):
    """Round pilot's helmet with a wide visor and a gas mask."""
    h = Mesh(64)
    dome = dict(ry=.185, rz=.195, cy=.090, cz=-.020)
    h.hull(_shell(.160, .185, .195, .090, -.020), "paint", W, 0)
    h.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.154, .10, -.13), (.154, .10, .05), (.130, -.06, .05), (.120, -.06, -.14), (.09, .10, -.205), (.07, -.05, -.19))], "paint", shade(W, .92), .010)
    # Seams: thin dark hoops lying in the dome.
    for lift in (30, 62):
        a = math.radians(lift)
        for i in range(24):
            q, w = math.tau * i / 24, math.tau * (i + 1) / 24
            h.hull([(math.cos(k) * math.cos(e) * .160 * g, .090 + math.sin(e) * .185 * g, -.020 + math.sin(k) * math.cos(e) * .195 * g) for k in (q, w) for e in (a, a + .022) for g in (.96, 1.006)], "dark", INK, 0)
    _ridge(h, .040, **dome, start=70, stop=165, lift=1.085, steps=4, panel=.008)
    if fin:
        _ridge(h, .009, **dome, start=95, stop=160, lift=1.32, cls="accent", steps=3)
    h.mirror = True
    h.box((.092, .232, -.03), (.022, .014, .075), "metal", GUN, .003, rot=(0, 0, -34))
    h.box((.125, .198, .03), (.020, .012, .055), "metal", GUN, .003, rot=(10, 0, -52))
    h.hull([(.045, .118, .206), (.142, .118, .128), (.156, .118, .05), (.045, .104, .212), (.146, .104, .134), (.160, .104, .05), (.045, .11, .10)], "paint", shade(W, 1.05), .004)
    h.mirror = False
    # Hinge in the forehead, twin lens beside it.
    h.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.034, .235, .120), (.040, .140, .205), (.030, .110, .222), (.034, .22, .09), (.04, .12, .15))], "paint", shade(W, 1.06), .006, .008)
    h.box((0, .185, .180), (.040, .052, .012), "metal", GUN, .003, rot=(-40, 0, 0))
    h.cyl((-.030, .143, .212), (.030, .143, .212), .011, None, 10, "metal", STEEL, .002)
    _lens(h, (.072, .190, .152), .0135, (.35, .45, 1))
    _lens(h, (.090, .160, .162), .0105, (.40, .35, 1))
    _visor(h, .146, .000, .100, .200)
    for s in (-1, 1):
        h.box((s * .105, .040, .188), (.030, .005, .004), "glow", (1.0, .55, .12), 0, rot=(0, s * 42, 0))
        h.box((s * .110, .078, .184), (.024, .004, .004), "glow", LENS, 0, rot=(0, s * 42, 0))
    # Mask with two filters.
    h.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.030, .012, .222), (.050, -.050, .240), (.110, -.010, .160), (.100, -.085, .140), (.040, -.110, .215), (.05, -.10, .06))], "paint", W, .008, .011)
    h.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.022, -.020, .258), (.036, -.050, .268), (.030, -.125, .262), (.040, -.040, .22), (.040, -.128, .21))], "metal", GUN, .006)
    for y in (-.052, -.066, -.080):
        h.box((0, y, .270), (.036, .006, .006), "dark", INK, 0)
    h.box((0, -.112, .268), (.044, .026, .014), "metal", STEEL, .004)
    h.mirror = True
    h.cyl((.070, -.068, .185), (.118, -.080, .238), .043, .043, 14, "paint", W, .004)
    h.cyl((.112, -.0785, .232), (.146, -.087, .270), .048, .046, 16, "metal", STEEL, .005)
    h.cyl((.125, -.082, .246), (.131, -.0835, .253), .0495, None, 16, "metal", COPPER)
    h.cyl((.144, -.0865, .268), (.151, -.088, .276), .034, .030, 14, "metal", GUN, .003)
    h.cyl((.148, -.0875, .273), (.154, -.089, .279), .014, .012, 10, "dark", INK)
    h.tube([(.128, -.002, .140), (.104, -.020, .200), (.082, -.036, .222)], .010, 7, "metal", COPPER)
    h.tube([(.082, -.096, .232), (.062, -.112, .252), (.036, -.106, .258)], .008, 7, "metal", COPPER)
    h.hull([(x, y, z) for x in (.128, .172) for y, z in ((.025, .100), (-.060, .090), (.025, -.04), (-.050, -.05))], "paint", shade(W, .97), .009, .010)
    h.box((.150, .004, .106), (.036, .020, .008), "hazard", W, .001, rot=(0, 20, 0))
    h.tube([(.10, -.09, .10), (.135, -.13, .13), (.13, -.17, .16), (.10, -.20, .17)], .011, 8, "dark", DARK)
    h.mirror = False
    _ear(h, .070, .070, -.050, .146)
    _neck(h, .96)
    return h


def inside_hood(h, size=.64):
    """The helmet sits small and deep in the armour."""
    h.verts = [v * size for v in h.verts]
    return h
