"""What the missions put on the map: convoy truck, drop ship, road block, assembly frame and mech parts.
All of it for comic.gdshader, front towards +z. Run through build.py, group "modes"."""
from grounds import OCHRE, OLIVE, RED, YELLOW, lattice
from kit import *

W = (1, 1, 1)
STONE = (.40, .41, .43)
CYAN = (.16, .72, .84)
AMBER = (1.0, .62, .20)
SAND = (.58, .50, .36)
TYRE = (.085, .085, .09)


def wheel(m, x, y, z, r=.42, w=.30):
    s = 1 if x > 0 else -1
    m.cyl((x - s * w, y, z), (x, y, z), r, None, 16, "dark", TYRE, .03)
    m.cyl((x - s * .05, y, z), (x + s * .03, y, z), r * .60, r * .50, 12, "metal", GUN, .012)
    m.cyl((x, y, z), (x + s * .06, y, z), r * .22, None, 8, "metal", STEEL, .008)
    m.bolts([(x + s * .025, y + math.cos(math.tau * i / 6) * r * .40, z + math.sin(math.tau * i / 6) * r * .40) for i in range(6)], .022, (s, 0, 0))


def convoy_truck():
    """Eight-wheeled armoured hauler, 5.2 m long, a lit container on its back."""
    m = Mesh(501)
    m.box((0, .62, -.10), (1.10, .26, 4.9), "metal", GUN, .03)
    for z in (1.72, .62, -.95, -2.0):
        for s in (-1, 1):
            wheel(m, s * .98, .44, z)
        m.cyl((-.8, .44, z), (.8, .44, z), .07, None, 8, "metal", GUN)
    for s in (-1, 1):
        for z in (1.17, -1.47):
            m.box((s * .80, .98, z), (.44, .07, 2.02), "metal", shade(SAND, .8), .02)
        m.hull([(s * .60, .96, 1.0), (s * 1.02, .96, 1.0), (s * .60, .60, .95), (s * 1.02, .60, .95), (s * .60, .96, -.45), (s * 1.02, .96, -.45), (s * .60, .60, -.38), (s * 1.02, .60, -.38)], "metal", shade(SAND, .92), .02, .03)
        m.box((s * 1.03, .78, .28), (.02, .20, .9), "hazard", W, 0)
    # Cab: sloped armour, slit windows, plough in front.
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.86, .74, 2.40), (.90, 1.10, 2.44), (.78, 1.44, 2.20), (.72, 2.06, 1.86), (.74, 2.10, .98), (.90, 1.10, .90), (.86, .74, .90))], "metal", SAND, .035, .045)
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.62, 1.52, 2.17), (.57, 1.92, 1.96), (.60, 1.52, 2.21), (.55, 1.92, 2.0))], "dark", INK, .006)
    m.box((0, 1.72, 2.085), (.07, .46, .07), "metal", shade(SAND, .8), .01, rot=(-28, 0, 0))
    for s in (-1, 1):
        m.box((s * .80, 1.66, 1.46), (.05, .32, .52), "dark", INK, .008, rot=(0, 0, s * 9))
        m.box((s * .66, 1.16, 2.45), (.26, .16, .06), "metal", GUN, .012)
        m.box((s * .66, 1.16, 2.485), (.20, .11, .012), "glow", AMBER, 0)
        m.cyl((s * .84, 1.95, .86), (s * .84, 2.55, .80), .07, .06, 10, "metal", GUN, .008, hole=.7)
        m.box((s * .92, 1.86, 2.02), (.05, .28, .12), "metal", GUN, .01)
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((1.12, .16, 2.52), (1.12, .86, 2.50), (.30, .14, 2.92), (.30, .74, 2.70), (.9, .3, 2.34), (.9, .8, 2.34))], "metal", shade(GUN, 1.1), .022)
    for i in range(-3, 4):
        m.box((i * .28, .49, 2.78 - abs(i) * .085), (.10, .56, .03), "metal", YELLOW, .006, rot=(-14, 0, 0))
    m.box((0, 2.15, 1.35), (.9, .08, .5), "metal", GUN, .015)
    for i in range(4):
        m.ball((-.33 + i * .22, 2.24, 1.55), .075, "glow", AMBER if i in (0, 3) else (.95, .92, .80))
    # Container: ribs, clamps, a glowing seam down both sides.
    m.box((0, 1.55, -1.02), (1.66, 1.14, 3.10), "metal", OLIVE, .05, .05, taper=(.93, .98))
    for z in (-2.42, -1.72, -1.02, -.32, .36):
        m.box((0, 1.55, z), (1.80, 1.24, .13), "metal", shade(OLIVE, .72), .02, taper=(.93, 1))
    for s in (-1, 1):
        for z in (-2.07, -1.37, -.67, .02):
            m.box((s * .845, 1.62, z), (.03, .10, .46), "glow", CYAN, .003, rot=(0, 0, s * 3.6))
            m.box((s * .84, 1.62, z), (.03, .20, .54), "dark", DARK, .003, rot=(0, 0, s * 3.6))
        for z in (-2.0, -.1):
            m.box((s * .88, 1.02, z), (.14, .26, .22), "metal", YELLOW, .015)
    m.cyl((0, 2.12, -1.02), (0, 2.26, -1.02), .38, .34, 14, "metal", GUN, .02)
    m.cyl((0, 2.26, -1.02), (0, 2.30, -1.02), .24, None, 14, "glow", CYAN)
    m.box((0, 1.5, -2.62), (1.3, .92, .06), "metal", shade(OLIVE, .85), .02, .03)
    m.box((0, .92, -2.66), (1.5, .14, .05), "hazard", W, 0)
    for s in (-1, 1):
        m.box((s * .66, .74, -2.58), (.18, .10, .05), "glow", (1.0, .16, .08), .004)
    return m


def drop_ship():
    """Lander on four legs, the ramp down in front. About 6 m long."""
    m = Mesh(502)
    body = shade(OLIVE, .92)
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.95, 1.15, 1.7), (1.15, 1.7, 1.5), (.80, 2.55, 1.2), (.80, 2.65, -1.9), (1.15, 1.75, -2.2), (.95, 1.15, -2.0))], "metal", body, .05, .06)
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.72, 1.35, 3.05), (.80, 1.75, 2.9), (.50, 2.30, 2.2), (.78, 2.60, 1.0), (1.0, 1.6, 1.3), (.8, 1.15, 1.5))], "metal", shade(body, 1.12), .045, .05)
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.56, 1.84, 2.93), (.40, 2.32, 2.30), (.60, 1.86, 2.97), (.40, 2.36, 2.33))], "dark", INK, .01)
    for s in (-1, 1):
        m.box((s * .25, 2.10, 2.66), (.04, .62, .05), "metal", body, .008, rot=(-52, 0, 0))
        # Wing with an engine at both ends of each side.
        for z in (1.15, -1.55):
            m.hull([(s * x, y, z + d) for x, y in ((.9, 1.75), (.9, 2.25), (2.0, 2.05), (2.0, 2.28)) for d in (-.42, .42)], "metal", shade(body, .85), .03, .03)
            m.cyl((s * 2.35, 1.60, z), (s * 2.35, 2.62, z), .50, .46, 14, "metal", GUN, .04)
            m.cyl((s * 2.35, 2.62, z), (s * 2.35, 2.76, z), .52, .44, 14, "metal", YELLOW, .03, hole=.8)
            m.cyl((s * 2.35, 1.60, z), (s * 2.35, 1.34, z), .42, .50, 14, "metal", shade(STEEL, .8), .02)
            m.cyl((s * 2.35, 1.335, z), (s * 2.35, 1.325, z), .38, None, 14, "glow", CYAN)
            m.box((s * 2.86, 2.1, z), (.05, .42, .30), "hazard", W, .004)
        for z in (1.35, -1.75):
            m.cyl((s * .85, 1.35, z), (s * 1.28, .16, z + (.12 if z > 0 else -.12)), .085, .07, 9, "metal", STEEL)
            m.cyl((s * .55, 1.20, z), (s * 1.10, .62, z), .05, None, 8, "metal", GUN)
            m.box((s * 1.30, .07, z + (.12 if z > 0 else -.12)), (.46, .14, .60), "metal", GUN, .03, taper=(.7, .7))
        for i in range(4):
            m.box((s * 1.09, 1.98, .75 - i * .62), (.05, .22, .40), "glow" if i in (0, 3) else "dark", CYAN if i in (0, 3) else INK, .006, rot=(0, 0, s * 20))
        m.hull([(s * (.45 + a), y, z) for a in (0, .10) for y, z in ((2.6, -1.0), (2.6, -2.2), (3.45, -2.35), (3.40, -1.85))], "metal", shade(body, .8), .02, .02)
        m.box((s * .50, 3.42, -2.08), (.13, .10, .5), "glow", (1.0, .20, .10), .006)
    # Ramp and the lit hold behind it.
    m.box((0, 1.30, 1.72), (1.30, .75, .06), "glow", shade(CYAN, .55), .004)
    m.box((0, .62, 2.55), (1.36, .10, 1.95), "metal", GUN, .02, .03, rot=(32, 0, 0))
    for i in range(5):
        m.box((0, .28 + i * .21, 3.14 - i * .335), (1.2, .03, .07), "hazard" if i == 0 else "metal", W if i == 0 else STEEL, .004, rot=(32, 0, 0))
    m.box((0, 2.72, -.5), (.95, .20, 1.7), "metal", GUN, .04, .04)
    for z in (-.95, -.45, .05):
        m.box((0, 2.835, z), (.7, .03, .24), "dark", INK, .004)
    m.cyl((0, 1.5, -2.2), (0, 1.5, -2.55), .46, .40, 14, "metal", GUN, .03, hole=.8)
    return m


def road_block():
    """Rusty barrier across the road, five metres along x."""
    m = Mesh(503)
    rust = (.42, .27, .19)
    for x in (-1.9, 0, 1.9):
        for r in ((38, 0, 45), (-38, 0, -45), (0, 45, 62)):
            m.box((x, .62, 0), (.17, 1.75, .17), "metal", shade(rust, m.rng.uniform(.85, 1.2)), .012, rot=r)
    for i, (x, h) in enumerate(((-.95, 1.35), (.95, 1.15))):
        m.box((x, h / 2, .12), (1.45, h, .14), "metal", shade(rust, 1.1 if i else .9), .015, .03, rot=(-10, 0, 0))
        m.box((x, h * .62, .235), (1.3, .20, .02), "hazard", W, 0, rot=(-10, 0, 0))
        for k in range(4):
            m.spike((x - .5 + k * .33, h * .95, .08), (m.rng.uniform(-.1, .1), .42, .16), .045)
    for i in range(9):
        a = i / 8
        m.cyl((-2.4 + a * 4.6, 1.02 + .16 * math.sin(i * 2.1), .34), (-1.9 + a * 4.6, 1.02 + .16 * math.sin(i * 2.1 + 2), .20), .014, None, 5, "metal", STEEL)
    for x in (-2.35, 2.35):
        m.cyl((x, 0, .2), (x, .78, .2), .26, None, 12, "metal", RED, .02)
        m.cyl((x, .78, .2), (x, .92, .2), .07, None, 8, "glow", (1.0, .24, .06))
    return m


def mech_frame():
    """Assembly stand: a deck, two lattice masts and a crane beam. Open towards +z."""
    m = Mesh(504)
    m.box((0, .07, 0), (3.6, .14, 3.0), "metal", GUN, .03, .05)
    m.box((0, .15, 1.44), (3.4, .03, .10), "hazard", W, 0)
    m.cyl((0, .14, 0), (0, .20, 0), 1.05, 1.0, 20, "metal", shade(STONE, .8), .02)
    m.cyl((0, .20, 0), (0, .21, 0), .92, None, 20, "dark", DARK)
    for s in (-1, 1):
        x = s * 1.55
        lattice(m, (x, .14, -.95), (x, 4.15, -.95), .34, YELLOW)
        m.box((x, .32, -.95), (.62, .36, .62), "metal", GUN, .03, .03)
        m.box((x, 2.35, -.62), (.16, .16, .72), "metal", STONE, .02)
        m.box((s * 1.25, 2.35, -.24), (.62, .13, .16), "metal", STONE, .02)
        m.cyl((s * .98, 2.35, -.24), (s * .86, 2.35, -.24), .10, .13, 8, "metal", GUN, .01)
        m.box((x, 3.4, -.74), (.26, .16, .12), "glow", AMBER, .008)
        m.box((s * 1.62, .52, .75), (.36, .74, .80), "metal", RED if s < 0 else shade(OLIVE, .9), .025, .03)
        for i in range(3):
            m.box((s * 1.43, .36 + i * .20, .75), (.02, .03, .58), "metal", STEEL, .003)
    lattice(m, (-1.75, 4.2, -.95), (1.75, 4.2, -.95), .34, YELLOW)
    m.box((0, 4.2, -.55), (.50, .30, .9), "metal", GUN, .03, .03)
    m.cyl((0, 4.05, -.2), (0, 3.55, -.2), .02, None, 5, "metal", STEEL)
    m.tube([(0, 3.55, -.2), (.09, 3.44, -.2), (0, 3.33, -.2), (-.08, 3.40, -.2)], .03, 6, "metal", STEEL)
    m.tube([(-1.5, .3, .2), (-1.0, .22, .5), (-.4, .24, .75)], .035, 7)
    return m


def pallet(m):
    for x in (-.5, 0, .5):
        m.box((x, .05, 0), (.14, .10, 1.2), "metal", GUN, .01)
    for z in (-.48, 0, .48):
        m.box((0, .12, z), (1.3, .04, .30), "metal", shade(YELLOW, .75), .008)


def part_reactor():
    m = Mesh(505)
    pallet(m)
    m.cyl((0, .16, 0), (0, .34, 0), .50, .44, 12, "metal", GUN, .03)
    m.cyl((0, .34, 0), (0, 1.10, 0), .27, None, 16, "glow", CYAN)
    for i in range(4):
        y = .42 + i * .20
        m.cyl((0, y, 0), (0, y + .07, 0), .37, None, 16, "metal", STEEL, .012)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        m.box((math.cos(a) * .40, .72, math.sin(a) * .40), (.13, .84, .13), "metal", OCHRE, .02, rot=(0, -math.degrees(a), 0))
    m.cyl((0, 1.10, 0), (0, 1.30, 0), .46, .36, 12, "metal", GUN, .03)
    m.cyl((0, 1.30, 0), (0, 1.38, 0), .14, .10, 10, "metal", STEEL, .01)
    m.tube([(.2, 1.28, 0), (.5, 1.42, .1), (.62, 1.0, .2), (.55, .3, .3)], .045, 8)
    return m


def part_legs():
    m = Mesh(506)
    pallet(m)
    for s in (-1, 1):
        x = s * .32
        m.box((x, .22, .16), (.36, .16, .72), "metal", GUN, .03, taper=(.8, .8))
        m.hull([(x + a * w, y, z) for a in (-1, 1) for w, y, z in ((.13, .30, .10), (.13, .30, -.16), (.19, .78, .14), (.17, .86, -.16))], "metal", OLIVE, .025, .03)
        m.cyl((x - .20, .92, 0), (x + .20, .92, 0), .13, None, 12, "metal", STEEL, .012)
        m.hull([(x + a * w, y, z) for a in (-1, 1) for w, y, z in ((.14, .98, .10), (.14, .98, -.12), (.20, 1.42, .20), (.18, 1.46, -.18))], "metal", shade(OLIVE, 1.1), .025, .03)
        m.cyl((x, .4, -.24), (x, 1.2, -.22), .04, None, 8, "metal", STEEL)
        m.box((x, 1.2, .215), (.20, .12, .03), "hazard", W, 0, rot=(-12, 0, 0))
    m.box((0, 1.50, 0), (.86, .20, .36), "metal", GUN, .03, .02)
    m.cyl((0, 1.6, 0), (0, 1.72, 0), .18, None, 12, "metal", STEEL, .012)
    return m


def part_cockpit():
    m = Mesh(507)
    pallet(m)
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.38, .16, .30), (.42, .16, -.42), (.56, .62, .48), (.56, .70, -.50), (.36, 1.22, .20), (.40, 1.26, -.40))], "metal", OLIVE, .04, .045)
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.40, .70, .475), (.29, 1.12, .27), (.40, .70, .51), (.29, 1.14, .30))], "glow", shade(CYAN, .62), .008)
    m.box((0, .92, .42), (.05, .50, .05), "metal", GUN, .01, rot=(-26, 0, 0))
    m.box((0, 1.30, -.12), (.52, .10, .42), "metal", GUN, .02)
    for s in (-1, 1):
        m.cyl((s * .52, .72, -.05), (s * .72, .72, -.05), .17, .14, 12, "metal", STEEL, .015)
        m.box((s * .36, .40, .42), (.16, .10, .06), "glow", AMBER, .006, rot=(20, 0, 0))
    m.cyl((.26, 1.34, -.24), (.26, 1.80, -.28), .012, None, 5, "metal", STEEL)
    return m


def part_gun():
    m = Mesh(508)
    pallet(m)
    for z in (-.40, .30):
        m.box((0, .34, z), (.62, .40, .10), "metal", GUN, .015, taper=(.55, 1))
    m.box((0, .74, -.28), (.40, .42, .80), "metal", OLIVE, .035, .035)
    m.box((0, .98, -.30), (.22, .10, .52), "metal", GUN, .015)
    m.cyl((0, .74, .12), (0, .74, .24), .20, .20, 14, "metal", GUN, .015)
    for i in range(6):
        a = math.tau * i / 6
        m.cyl((math.cos(a) * .105, .74 + math.sin(a) * .105, .2), (math.cos(a) * .105, .74 + math.sin(a) * .105, 1.16), .040, None, 8, "metal", STEEL, 0, hole=.6)
    for z in (.55, .98):
        m.cyl((0, .74, z), (0, .74, z + .05), .165, None, 14, "metal", GUN, .008)
    m.box((.24, .72, -.28), (.10, .26, .42), "hazard", W, .008)
    m.tube([(-.2, .7, -.5), (-.42, .5, -.4), (-.40, .3, -.1), (-.2, .24, .1)], .06, 8, "metal", OCHRE)
    return m


ALL = {"convoy_truck": convoy_truck, "drop_ship": drop_ship, "road_block": road_block, "mech_frame": mech_frame,
       "part_reactor": part_reactor, "part_legs": part_legs, "part_cockpit": part_cockpit, "part_gun": part_gun}
