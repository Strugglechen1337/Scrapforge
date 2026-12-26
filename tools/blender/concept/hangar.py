"""Workshop furniture for the hangar: assembly arms, railing, gantry, cabinets. Run through build.py."""
from kit import *

W = (1, 1, 1)
YELLOW = (.78, .56, .16)
WALL = (.33, .32, .30)
SCREEN = (.35, .85, .95)
LAMP = (1.0, .74, .36)


def arm():
    """Assembly robot, reaching towards +z."""
    m = Mesh(201)
    m.cyl((0, 0, 0), (0, .10, 0), .42, .40, 18, "metal", GUN, .01)
    m.cyl((0, .10, 0), (0, .42, 0), .30, .25, 16, "metal", YELLOW, .014)
    m.bolts([(math.cos(math.tau * i / 8) * .35, .105, math.sin(math.tau * i / 8) * .35) for i in range(8)], .024)
    m.box((0, .56, 0), (.34, .34, .36), "metal", YELLOW, .03, .03)
    m.cyl((-.24, .66, 0), (.24, .66, 0), .17, None, 16, "metal", GUN, .012)
    # Lower beam leans back, upper beam reaches forward.
    m.hull([(x * .12, .60, z) for x in (-1, 1) for z in (-.14, .14)] + [(x * .10, 1.86, -.36 + z) for x in (-1, 1) for z in (-.11, .11)], "metal", YELLOW, .02, .035)
    m.box((.125, 1.2, -.17), (.012, .7, .10), "hazard", W, .003, rot=(-16, 0, 0))
    m.cyl((-.20, 1.88, -.36), (.20, 1.88, -.36), .16, None, 16, "metal", GUN, .012)
    m.hull([(x * .11, 1.88 + y, -.42) for x in (-1, 1) for y in (-.12, .14)] + [(x * .07, 1.98 + y, .78) for x in (-1, 1) for y in (-.07, .07)], "metal", YELLOW, .018, .03)
    m.cyl((0, 1.98, .76), (0, 1.98, .92), .09, .08, 12, "metal", GUN, .008)
    m.cyl((-.10, 1.98, .98), (.10, 1.98, .98), .085, None, 12, "metal", STEEL, .008)
    m.cyl((0, 1.96, .99), (0, 1.70, 1.09), .055, .045, 10, "metal", GUN, .006)
    for s in (-1, 1):
        m.box((s * .055, 1.62, 1.12), (.03, .17, .06), "metal", STEEL, .006, rot=(-20, 0, s * 8))
    m.tube([(.14, .5, -.16), (.24, 1.0, -.42), (.20, 1.7, -.62), (.12, 2.12, -.40), (.10, 2.16, .1), (.09, 2.06, .5)], .03)
    m.tube([(-.14, .5, -.16), (-.24, 1.1, -.40), (-.18, 1.8, -.58), (-.10, 2.10, -.30)], .022)
    return m


def rail():
    """Two metres of railing along x."""
    m = Mesh(202)
    for y, r in ((.95, .028), (.55, .02)):
        m.cyl((-1, y, 0), (1, y, 0), r, None, 8, "metal", YELLOW)
    m.box((0, .07, 0), (2, .13, .02), "hazard", W, .003)
    for x in (-1, 0, 1):
        m.box((x * .97, .48, 0), (.05, .96, .05), "metal", YELLOW, .006)
        m.box((x * .97, .012, 0), (.14, .024, .14), "metal", GUN, .005)
    return m


def wall():
    """Three metres of hall wall with a girder, ducts and a lamp strip."""
    m = Mesh(203)
    m.box((0, 2.4, -.12), (3.0, 4.8, .16), "metal", WALL, .01, .02)
    for x in (-.75, .75):
        for y in (.95, 2.35, 3.75):
            m.box((x, y, -.02), (1.32, 1.26, .06), "metal", shade(WALL, .82 + .1 * ((x > 0) ^ (y > 2))), .018, .03)
            m.bolts([(x + a * .56, y + b * .53, .012) for a in (-1, 1) for b in (-1, 1)], .022, (0, 0, 1))
    m.box((-1.5, 2.4, .06), (.26, 4.8, .30), "metal", GUN, .02, .03)
    m.box((-1.5, .5, .22), (.30, 1.0, .04), "hazard", W, .004)
    m.box((0, 4.35, .10), (3.0, .24, .22), "metal", GUN, .016)
    for y, r, c in ((3.12, .10, (.46, .30, .20)), (3.40, .06, STEEL)):
        m.cyl((-1.5, y, .24), (1.5, y, .24), r, None, 10, "metal", c)
        m.cyl((.5, y, .24), (.62, y, .24), r * 1.3, None, 10, "metal", GUN)
    m.box((.1, 2.72, .06), (1.0, .10, .10), "metal", GUN, .008)
    m.box((.1, 2.665, .07), (.86, .03, .07), "glow", LAMP, .004)
    return m


def cabinet():
    """Control desk with monitors next to a tool cabinet."""
    m = Mesh(204)
    m.box((-.5, .5, 0), (.9, 1.0, .5), "accent", W, .02, .025)
    for i in range(4):
        m.box((-.5, .18 + i * .21, .255), (.8, .17, .02), "accent", shade(W, .85), .008)
        m.box((-.5, .22 + i * .21, .275), (.3, .025, .02), "metal", STEEL, .004)
    m.box((-.68, 1.05, .02), (.34, .10, .26), "metal", GUN, .01)
    m.cyl((-.36, 1.0, .05), (-.36, 1.22, .05), .07, None, 10, "metal", (.6, .2, .14))
    m.box((.55, .42, .05), (1.0, .84, .5), "metal", GUN, .02, .03)
    m.hull([(x * .5 + .55, y, z) for x in (-1, 1) for y, z in ((.84, .32), (.90, .32), (.84, -.2), (1.04, -.2))], "metal", WALL, .012)
    for i in range(5):
        m.box((.2 + i * .17, .935, .12), (.09, .02, .06), "glow", RED_KEYS[i % 3], .003, rot=(15, 0, 0))
    for x, w in ((.25, .5), (.85, .5)):
        m.box((x, 1.38, -.08), (w, .42, .06), "metal", DARK, .014)
        m.box((x, 1.39, -.045), (w - .07, .33, .012), "glow", (.05, .20, .24), .003)
        for k in range(4):
            m.box((x - .05 + .03 * (k % 2), 1.50 - k * .07, -.036), (w * (.62 - .1 * (k % 3)), .018, .006), "glow", SCREEN, 0)
        m.box((x, 1.10, -.10), (.06, .16, .06), "metal", GUN, .006)
    return m


RED_KEYS = ((1.0, .25, .1), (1.0, .7, .2), (.3, .9, .5))


def gantry():
    """Overhead crane across the bay with a hook."""
    m = Mesh(205)
    for z in (-.35, .35):
        m.box((0, 0, z), (13, .34, .16), "metal", YELLOW, .014, .03)
        m.box((0, -.18, z), (13, .05, .26), "metal", GUN, .008)
    for i in range(14):
        m.box((-6.1 + i * .94, 0, 0), (.08, .16, .6), "metal", GUN, .006)
    m.box((-2.6, -.06, 0), (1.0, .42, .9), "metal", GUN, .02, .03)
    m.box((-2.6, -.06, .46), (.8, .10, .02), "hazard", W, .003)
    for x in (-2.72, -2.48):
        m.cyl((x, -.2, 0), (x, -1.0, 0), .014, None, 6, "metal", STEEL)
    m.box((-2.6, -1.08, 0), (.36, .24, .18), "metal", YELLOW, .02, .02)
    m.tube([(-2.6, -1.2, 0), (-2.6, -1.34, 0), (-2.48, -1.44, 0), (-2.4, -1.36, 0)], .035, 8, "metal", STEEL)
    return m


def deck():
    """Turntable the mech stands on."""
    m = Mesh(206)
    m.cyl((0, -.14, 0), (0, -.05, 0), 1.62, 1.58, 48, "metal", GUN, .01)
    m.cyl((0, -.06, 0), (0, -.01, 0), 1.50, 1.48, 48, "metal", STEEL, .008)
    for i in range(24):
        a = math.tau * i / 24
        m.box((math.sin(a) * 1.36, -.004, math.cos(a) * 1.36), (.20, .012, .17), "hazard" if i % 2 else "metal", W if i % 2 else GUN, .002, rot=(0, math.degrees(a), 0))
    for i in range(8):
        a = math.tau * i / 8
        m.hull([(math.sin(a + s * .36) * r, y, math.cos(a + s * .36) * r) for s in (-1, 0, 1) for r in (.34, 1.20) for y in (-.012, .0)], "metal", shade(STEEL, .82 + .14 * (i % 2)), .008)
    m.cyl((0, -.02, 0), (0, .002, 0), .30, None, 24, "metal", GUN, .004)
    m.bolts([(math.sin(math.tau * i / 16 + .1) * 1.12, .0, math.cos(math.tau * i / 16 + .1) * 1.12) for i in range(16)], .026)
    return m


def tile():
    """Three by three metres of plated floor."""
    m = Mesh(207)
    for x in (-.75, .75):
        for z in (-.75, .75):
            m.box((x, -.05, z), (1.49, .1, 1.49), "metal", shade((.36, .37, .38), .92 + .08 * (x * z > 0)), .012, .02)
            m.bolts([(x + a * .66, .0, z + b * .66) for a in (-1, 1) for b in (-1, 1)], .02)
    return m


BROWN = (.30, .235, .185)


def truss():
    """Six metres of lattice girder along x."""
    m = Mesh(208)
    for y in (0, .62):
        for z in (-.12, .12):
            m.box((0, y, z), (6, .07, .07), "metal", BROWN, .006)
    n = 8
    for i in range(n):
        x0, x1 = -3 + 6 * i / n, -3 + 6 * (i + 1) / n
        for z in (-.12, .12):
            a, b = ((x0, .02, z), (x1, .60, z)) if i % 2 else ((x0, .60, z), (x1, .02, z))
            m.cyl(a, b, .026, None, 6, "metal", shade(BROWN, 1.1))
        m.box((x0, .31, 0), (.05, .6, .28), "metal", BROWN, .004)
    return m


def catwalk():
    """Three metres of raised walkway, floor at 1.75 m, with railing and braced posts."""
    m = Mesh(209)
    m.box((0, 1.70, 0), (3, .10, 1.3), "metal", GUN, .008, .02)
    m.box((0, 1.70, .66), (3, .16, .04), "metal", BROWN, .006)
    for i in range(14):
        m.box((-1.4 + i * .215, 1.756, 0), (.10, .012, 1.15), "dark", (.05, .05, .055), 0)
    for y, r in ((2.70, .026), (2.38, .018), (2.08, .018)):
        m.cyl((-1.5, y, .60), (1.5, y, .60), r, None, 8, "metal", (.62, .36, .15))
    for x in (-1.45, -.5, .5, 1.45):
        m.box((x, 2.23, .60), (.045, .96, .045), "metal", (.62, .36, .15), .005)
    for x in (-1.45, 1.45):
        m.box((x, .83, .45), (.13, 1.66, .13), "metal", BROWN, .012)
        m.box((x, .03, .45), (.30, .06, .30), "metal", GUN, .008)
        m.cyl((x, 1.62, .45), (x * .55, 1.62, .45), .03, None, 6, "metal", BROWN)
        m.cyl((x, 1.05, .45), (x * .60, 1.64, .45), .035, None, 6, "metal", BROWN)
    m.tube([(-1.4, 1.60, .5), (-.8, 1.36, .55), (-.1, 1.30, .55), (.6, 1.40, .55), (1.4, 1.62, .5)], .022)
    return m


def bench():
    """Workbench with vice, tool wall and a lamp above."""
    m = Mesh(210)
    grey = (.35, .37, .36)
    m.box((0, .84, 0), (2.4, .08, .72), "metal", GUN, .012)
    m.box((-.62, .42, 0), (1.05, .78, .62), "metal", grey, .016, .03)
    for i in range(4):
        m.box((-.62, .15 + i * .19, .325), (.94, .16, .02), "metal", shade(grey, 1.12), .008)
        m.box((-.62, .18 + i * .19, .345), (.36, .025, .02), "metal", STEEL, .004)
    for x in (.35, 1.1):
        m.box((x, .40, 0), (.08, .80, .60), "metal", GUN, .008)
    m.box((.73, .20, 0), (.8, .05, .56), "metal", GUN, .006)
    m.cyl((.62, .23, .05), (.62, .56, .05), .13, None, 12, "metal", (.55, .18, .10), .012)
    m.box((.9, .34, .02), (.26, .22, .3), "metal", (.62, .44, .14), .014)
    m.box((0, 1.62, -.36), (2.4, 1.16, .05), "metal", shade(grey, .85), .010, .02)
    # Spanners, hammers and saws on the wall.
    for i in range(6):
        h = .30 + .05 * i
        x = -.10 + i * .15
        m.box((x, 1.76, -.32), (.035, h, .018), "metal", STEEL, .004)
        for s in (-1, 1):
            m.cyl((x, 1.76 + s * h / 2, -.33), (x, 1.76 + s * h / 2, -.305), .045, None, 8, "metal", STEEL, .003, hole=.5)
    for i in range(4):
        x = -1.02 + i * .16
        m.box((x, 1.86, -.32), (.025, .22, .02), "metal", STEEL, .003)
        m.box((x, 1.68, -.32), (.05, .16, .035), "metal", ((.62, .20, .10), (.68, .46, .12))[i % 2], .008)
    m.box((-.62, 1.36, -.31), (.7, .10, .05), "metal", (.52, .36, .20), .006)
    m.box((.55, 1.36, -.31), (.5, .05, .04), "metal", STEEL, .004)
    m.box((-.85, .95, .02), (.36, .16, .24), "metal", (.58, .16, .10), .016)
    m.tube([(-.95, 1.03, .02), (-.95, 1.09, .02), (-.75, 1.09, .02), (-.75, 1.03, .02)], .012, 6, "metal", STEEL)
    m.box((.10, .95, .08), (.16, .14, .26), "metal", GUN, .012)
    m.cyl((.10, .97, .20), (.10, .97, .36), .03, None, 8, "metal", STEEL)
    m.box((.10, 2.36, -.10), (1.6, .07, .16), "metal", GUN, .008)
    m.box((.10, 2.315, -.10), (1.45, .03, .10), "glow", (1.0, .78, .42), .003)
    return m


def chain():
    """Two metres of chain hanging from y = 0."""
    m = Mesh(211)
    for i in range(22):
        y = -.05 - i * .092
        a, b = ((.032, 0), (0, .012)) if i % 2 else ((0, .032), (.012, 0))
        ring = [(math.cos(math.tau * k / 8), math.sin(math.tau * k / 8)) for k in range(9)]
        m.tube([(c * (.034 if i % 2 else 0), y + s * .062, c * (0 if i % 2 else .034)) for c, s in ring], .012, 5, "metal", STEEL)
    return m


def grate():
    """Three by three metres of floor with sunken gratings."""
    m = Mesh(212)
    floor = (.30, .285, .27)
    m.box((0, -.12, 0), (3, .04, 3), "dark", (.012, .012, .014), 0)
    for x in (-1.44, 0, 1.44):
        m.box((x, -.05, 0), (.12 if x else .16, .1, 3), "metal", floor, .008)
    for z in (-1.44, 0, 1.44):
        m.box((0, -.05, z), (3, .1, .12 if z else .16), "metal", floor, .008)
    for sx in (-1, 1):
        for sz in (-1, 1):
            cx, cz = sx * .72, sz * .72
            for i in range(15):
                m.box((cx - .59 + i * .0845, -.022, cz), (.036, .044, 1.28), "metal", GUN, 0)
            for k in (-.32, .0, .32):
                m.box((cx, -.026, cz + k), (1.28, .044, .05), "metal", shade(GUN, 1.15), 0)
            m.bolts([(cx + a * .66, .0, cz + b * .66) for a in (-1, 1) for b in (-1, 1)], .018)
    return m
