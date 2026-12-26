"""Workshop furniture for the hangar: assembly arms, railing, gantry, cabinets. Run through build.py."""
from kit import *

W = (1, 1, 1)
YELLOW = (.78, .56, .16)
WALL = (.36, .41, .44)
SCREEN = (.35, .85, .95)
LAMP = (.72, .92, 1.0)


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
