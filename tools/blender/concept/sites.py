"""Power plant, ice waste, army base, underground factory and mech graveyard: what stands on the field and around it.
Built like grounds.py: kit meshes that Site.adopt() sorts into chunks. x is always the long side."""
from grounds import CONCRETE, LAMP, OLIVE, RED, RUSTY, SHEET, STEEL, YELLOW, W, FIRE, crate, lattice, railing, site
from kit import *

ACID = (.45, 1.0, .25)
ICE, SNOW, DEEP = (.62, .80, .90), (.86, .90, .94), (.30, .52, .68)
SAND = (.55, .48, .35)
ARMY = (.34, .38, .24)
ROCK = (.23, .21, .20)
BONE = (.52, .47, .40)
IRON = (.30, .31, .32)


def drum(m, x, y, z, col=YELLOW, r=.24, h=.68):
    m.cyl((x, y, z), (x, y + h, z), r, None, 12, "metal", col, .012)
    for k in (.33, .66):
        m.cyl((x, y + h * k - .02, z), (x, y + h * k + .02, z), r + .015, None, 12, "metal", shade(col, .8))
    m.cyl((x, y + h, z), (x, y + h + .02, z), r * .8, None, 12, "dark", DARK)


# -- power plant ----------------------------------------------------------------------------
def drums():
    m = Mesh(601)
    for i in range(4):
        for k in range(2):
            drum(m, -.72 + i * .48, 0, -.26 + k * .52, YELLOW if (i + k) % 3 else (.36, .47, .42))
    drum(m, -.48, .70, -.05)
    drum(m, .05, .70, .1, YELLOW)
    m.box((.72, .012, .1), (.7, .02, .9), "glow", ACID, 0)
    m.cyl((.45, .92, -.1), (1.02, .84, -.05), .24, None, 12, "metal", YELLOW, .012)
    return site(m)


def pump():
    m = Mesh(602)
    m.box((0, .12, 0), (2.5, .24, 1.5), "concrete", CONCRETE, .03)
    m.cyl((-.75, .85, 0), (.35, .85, 0), .52, None, 18, "metal", (.34, .48, .50), .03)
    for x in (-.7, -.2, .3):
        m.cyl((x - .04, .85, 0), (x + .04, .85, 0), .57, None, 18, "metal", GUN, .01)
    m.cyl((.35, .85, 0), (.75, .85, 0), .34, .26, 14, "metal", STEEL, .02)
    m.cyl((.95, .24, 0), (.95, 1.5, 0), .30, None, 14, "metal", YELLOW, .02)
    m.cyl((.95, 1.5, 0), (.95, 1.68, 0), .36, None, 14, "metal", GUN, .02)
    m.tube([(.95, 1.68, 0), (.95, 2.0, 0), (.2, 2.0, 0), (-.8, 2.0, 0), (-1.05, 1.7, 0), (-1.05, .2, 0)], .13, 10, "metal", (.36, .47, .42))
    m.cyl((-.4, 1.3, .3), (-.4, 1.62, .36), .05, None, 8, "metal", STEEL)
    m.cyl((-.4, 1.62, .36), (-.4, 1.66, .37), .20, None, 12, "metal", RED)
    for x in (-.55, .15):
        m.box((x, .4, 0), (.16, .4, 1.0), "metal", GUN, .02)
    m.box((.1, .9, .53), (.5, .14, .03), "glow", ACID, 0)
    m.box((-1.0, .3, .6), (.4, .3, .04), "hazard", W, 0)
    return site(m)


def transformer():
    m = Mesh(603)
    m.box((0, .1, 0), (2.7, .2, 1.8), "concrete", CONCRETE, .03)
    m.box((0, .85, 0), (1.5, 1.3, .9), "metal", (.42, .46, .47), .04, .05)
    for s in (-1, 1):
        for i in range(7):
            m.box((-.66 + i * .22, .82, s * .60), (.06, 1.1, .30), "metal", (.36, .40, .41), .006)
        m.box((s * 1.05, .7, 0), (.4, .9, .7), "metal", GUN, .03, .03)
    for x in (-.5, 0, .5):
        for i in range(4):
            m.cyl((x, 1.5 + i * .15, 0), (x, 1.58 + i * .15, 0), .15 - i * .012, None, 10, "metal", (.50, .27, .20))
        m.cyl((x, 2.08, 0), (x, 2.3, 0), .04, None, 6, "metal", STEEL)
        m.ball((x, 2.33, 0), .08, "glow", ACID)
    m.tube([(-.5, 2.2, 0), (0, 2.12, .1), (.5, 2.2, 0)], .02, 5)
    m.box((0, .9, .47), (.4, .3, .02), "hazard", W, 0)
    return site(m)


def reactor_pod():
    """Small open reactor: a ring wall and the glowing core in it."""
    m = Mesh(604)
    n = 12
    for i in range(n):
        a = math.tau * (i + .5) / n
        if i in (2, 3):
            continue
        m.box((math.cos(a) * 1.4, .75, math.sin(a) * 1.4), (.30, 1.5, .76), "concrete", shade(CONCRETE, m.rng.uniform(.85, 1.05)), .03, rot=(0, -math.degrees(a), 0))
        m.box((math.cos(a) * 1.4, 1.54, math.sin(a) * 1.4), (.36, .10, .78), "hazard" if i % 3 == 0 else "metal", W if i % 3 == 0 else GUN, .01, rot=(0, -math.degrees(a), 0))
    m.cyl((0, 0, 0), (0, .3, 0), 1.0, .9, 16, "metal", GUN, .03)
    m.cyl((0, .3, 0), (0, 1.7, 0), .42, None, 14, "glow", ACID)
    for i in range(6):
        a = math.tau * i / 6
        m.cyl((math.cos(a) * .55, .3, math.sin(a) * .55), (math.cos(a) * .55, 1.9, math.sin(a) * .55), .07, None, 8, "metal", STEEL)
    m.cyl((0, 1.7, 0), (0, 2.05, 0), .68, .5, 14, "metal", (.34, .48, .50), .03)
    for s in (-1, 1):
        m.tube([(s * .4, 1.95, 0), (s * .9, 2.2, 0), (s * 1.4, 1.6, 0)], .09, 8, "metal", YELLOW)
    return site(m)


def cooling_tower():
    m = Mesh(605)
    rings = [(0, 4.6), (1.6, 4.05), (3.4, 3.5), (5.4, 3.1), (7.2, 3.0), (8.8, 3.2), (9.8, 3.45)]
    n = 26
    for (y0, r0), (y1, r1) in zip(rings, rings[1:]):
        for i in range(n):
            if y0 > 7 and i in (4, 5, 6, 7, 11, 19):
                continue
            a, b = math.tau * i / n, math.tau * (i + 1) / n
            pts = [(math.cos(t) * (r + d), y, math.sin(t) * (r + d)) for t in (a, b) for y, r in ((y0, r0), (y1, r1)) for d in (0, -.22)]
            m.hull(pts, "concrete", shade((.60, .58, .54), m.rng.uniform(.93, 1.05)), 0)
    for i in range(n):
        a = math.tau * i / n
        if i % 2:
            m.box((math.cos(a) * 4.62, .45, math.sin(a) * 4.62), (.24, .9, .3), "concrete", CONCRETE, 0, rot=(0, -math.degrees(a), 0))
    for y, r in ((6.2, 3.14), (3.0, 3.72)):
        for i in range(n):
            a = math.tau * (i + .5) / n
            m.box((math.cos(a) * r, y, math.sin(a) * r), (.08, .42, .76), "rust", (.62, .20, .15), 0, rot=(0, -math.degrees(a), 0))
    return site(m)


def reactor_dome():
    m = Mesh(606)
    m.cyl((0, 0, 0), (0, 3.4, 0), 3.8, None, 24, "concrete", (.58, .57, .54), .03)
    for y0, r0, y1, r1 in ((3.4, 3.8, 4.7, 3.3), (4.7, 3.3, 5.7, 2.2), (5.7, 2.2, 6.2, .6)):
        m.cyl((0, y0, 0), (0, y1, 0), r0, r1, 24, "concrete", (.64, .63, .59), .02)
    m.cyl((0, 3.3, 0), (0, 3.55, 0), 3.9, None, 24, "metal", YELLOW)
    m.cyl((0, 6.2, 0), (0, 6.9, 0), .3, .2, 10, "metal", GUN)
    m.ball((0, 7.0, 0), .16, "glow", (1.0, .2, .1))
    for i in range(12):
        a = math.tau * i / 12
        m.box((math.cos(a) * 3.85, 1.7, math.sin(a) * 3.85), (.24, 3.4, .34), "concrete", CONCRETE, 0, rot=(0, -math.degrees(a), 0))
        if i % 3 == 0:
            m.box((math.cos(a + .26) * 3.82, 2.3, math.sin(a + .26) * 3.82), (.05, .5, .7), "glow", ACID, 0, rot=(0, -math.degrees(a + .26), 0))
    return site(m)


# -- ice waste ------------------------------------------------------------------------------
def crystal(m, x, z, h, r, lean=(0, 0), col=ICE):
    n = 6
    a0 = m.rng.uniform(0, 1)
    ring = [(math.cos(math.tau * i / n + a0), math.sin(math.tau * i / n + a0)) for i in range(n)]
    pts = [(x + c * r, 0, z + s * r) for c, s in ring] + [(x + c * r * .8 + lean[0] * .7, h * .7, z + s * r * .8 + lean[1] * .7) for c, s in ring] + [(x + lean[0], h, z + lean[1])]
    m.hull(pts, "wood", shade(col, m.rng.uniform(.85, 1.1)), .02)


def ice_block():
    m = Mesh(611)
    for x, z, h, r, lean in ((0, 0, 2.3, .5, (.15, .1)), (-.7, .2, 1.5, .4, (-.35, .1)), (.68, -.15, 1.7, .42, (.4, -.1)), (.3, .5, 1.0, .3, (.1, .35)), (-.35, -.5, 1.1, .32, (-.1, -.3)), (1.0, .4, .7, .24, (.2, .15))):
        crystal(m, x, z, h, r, lean, ICE if h > 1.2 else DEEP)
    m.hull([(-1.2, 0, -.7), (1.2, 0, -.7), (1.25, 0, .8), (-1.2, 0, .8), (-.7, .3, -.4), (.7, .3, -.4), (.7, .28, .5), (-.7, .3, .5)], "fixed", SNOW, .03)
    return site(m)


def ice_hut():
    """Round arctic shelter on short legs."""
    m = Mesh(612)
    R = 1.0
    for i in range(6):
        x = -1.25 + i * .5
        for k in range(5):
            a, b = math.pi * k / 5, math.pi * (k + 1) / 5
            pts = [(x + d, .35 + math.sin(t) * (R + e), math.cos(t) * (R + e)) for d in (-.25, .25) for t in (a, b) for e in (0, -.06)]
            m.hull(pts, "ribbed", shade(RED if i in (1, 4) else (.72, .73, .72), m.rng.uniform(.92, 1.06)), 0)
        m.box((x, .3, 0), (.5, .12, 2.0), "metal", GUN, 0)
    for s in (-1, 1):
        pts = [(s * 1.5 + d, .35 + math.sin(math.pi * k / 8) * .98, math.cos(math.pi * k / 8) * .98) for d in (-.03, .03) for k in range(9)]
        m.hull(pts, "metal", (.62, .62, .60), 0)
        for z in (-.8, .8):
            m.box((s * 1.2, .13, z), (.2, .26, .2), "metal", GUN, 0)
    m.box((1.54, .85, 0), (.05, .95, .55), "metal", RED, .01)
    m.box((1.57, 1.05, 0), (.03, .2, .3), "glow", (1.0, .75, .35), 0)
    m.box((0, 1.37, 0), (2.6, .12, .8), "fixed", SNOW, .04, taper=(.95, .5))
    m.cyl((-.8, 1.3, .3), (-.8, 1.9, .3), .08, None, 8, "metal", GUN)
    return site(m)


def ice_dish():
    m = Mesh(613)
    m.box((0, .15, 0), (1.9, .3, 1.9), "concrete", CONCRETE, .03)
    for s in (-1, 1):
        m.hull([(s * .5 + a * .08, y, z) for a in (-1, 1) for y, z in ((.3, -.5), (.3, .5), (1.5, -.12), (1.5, .12))], "metal", (.70, .70, .68), .015)
    m.cyl((-.62, 1.45, 0), (.62, 1.45, 0), .12, None, 10, "metal", GUN)
    n, tilt = 16, math.radians(48)

    def at(r, d, t):
        x, y, z = math.cos(t) * r, math.sin(t) * r, d
        return (x, 1.75 + y * math.cos(tilt) + z * math.sin(tilt), .15 - y * math.sin(tilt) + z * math.cos(tilt))
    for (r0, d0), (r1, d1) in (((0.05, 0), (.65, .10)), ((.65, .10), (1.2, .38))):
        for i in range(n):
            a, b = math.tau * i / n, math.tau * (i + 1) / n
            if r1 > 1 and i in (3, 4):
                continue
            m.hull([at(r, d + e, t) for t in (a, b) for r, d in ((r0, d0), (r1, d1)) for e in (0, -.05)], "metal", shade((.78, .79, .78), m.rng.uniform(.92, 1.05)), 0)
    m.cyl(at(0, 0, 0), at(0, 1.0, 0), .03, None, 6, "metal", GUN)
    m.ball(at(0, 1.02, 0), .10, "glow", (1.0, .25, .15))
    m.hull([(-.95, .3, .5), (.95, .3, .5), (.95, .3, .95), (-.95, .3, .95), (-.6, .5, .75), (.6, .5, .75)], "fixed", SNOW, .02)
    return site(m)


def ice_cliff():
    """Four metres of the glacier's edge."""
    m = Mesh(614)
    for i, (x, h, d) in enumerate(((-1.6, 4.6, 1.5), (-.6, 6.0, 1.9), (.5, 5.0, 1.6), (1.5, 6.6, 2.0))):
        w = .72
        pts = [(x - w, 0, d * .75), (x + w, 0, d * .8), (x - w, 0, -1.6), (x + w, 0, -1.6), (x - w * .9, h * .55, d * .42), (x + w * .95, h * .5, d * .5),
               (x - w * .7, h, -.1), (x + w * .6, h * .93, .1), (x - w * .8, h * .96, -1.6), (x + w * .8, h * .9, -1.6)]
        m.hull(pts, "wood", shade(ICE if i % 2 else DEEP, m.rng.uniform(.9, 1.08)), .05)
        m.hull([(x + a * w, h * .93 + e, z) for a in (-.85, .75) for z in (.05, -1.6) for e in (0, .28)], "fixed", SNOW, .06)
    for x in (-2.0, -.9, .2, 1.2, 1.9):
        crystal(m, x, 1.75 + m.rng.uniform(-.2, .3), m.rng.uniform(.6, 1.6), .32, (m.rng.uniform(-.2, .2), .2))
    m.hull([(-2.1, 0, 1.0), (2.1, 0, 1.0), (2.1, 0, 2.7), (-2.1, 0, 2.6), (-2.0, .7, 1.2), (2.0, .55, 1.2)], "fixed", SNOW, .04)
    return site(m)


def ice_low():
    m = Mesh(615)
    for i in range(4):
        x = -1.5 + i
        m.hull([(x - .6, 0, -.7), (x + .6, 0, -.7), (x + .6, 0, .7), (x - .6, 0, .7), (x - .3, m.rng.uniform(.4, .9), -.2), (x + .35, m.rng.uniform(.4, .8), .2)], "wood" if i % 2 else "fixed", ICE if i % 2 else SNOW, .04)
    return site(m)


# -- army base ------------------------------------------------------------------------------
def sandbags():
    m = Mesh(621)
    for layer in range(4):
        n = 7 - layer % 2
        for i in range(n):
            x = (i - (n - 1) / 2) * .38
            z = -.18 + (abs(x) * .28)
            m.box((x, .10 + layer * .17, z), (.40, .19, .30), "concrete", shade(SAND, m.rng.uniform(.82, 1.1)), .055, rot=(0, m.rng.uniform(-6, 6) + (-14 if x > 0 else 14), 0))
    crate(m, (-.55, 0, -.62), .42, OLIVE)
    m.box((.1, .86, -.2), (.16, .14, .5), "metal", GUN, .015)
    m.cyl((.1, .88, .0), (.1, .92, .75), .04, None, 8, "metal", GUN)
    m.box((.1, .9, .1), (.5, .36, .04), "metal", ARMY, .01, rot=(-8, 0, 0))
    return site(m)


def barracks():
    m = Mesh(622)
    L, R = 3.8, 1.25
    for i in range(6):
        x = -L / 2 + (i + .5) * L / 6
        for k in range(6):
            a, b = math.pi * k / 6, math.pi * (k + 1) / 6
            m.hull([(x + d, math.sin(t) * (R * 1.1 + e), math.cos(t) * (R + e)) for d in (-L / 12, L / 12) for t in (a, b) for e in (0, -.06)], "ribbed", shade(ARMY, m.rng.uniform(1.0, 1.35)), 0)
    for s in (-1, 1):
        m.hull([(s * L / 2 + d, math.sin(math.pi * k / 10) * R * 1.07, math.cos(math.pi * k / 10) * R * .97) for d in (-.04, .04) for k in range(11)], "metal", shade(SAND, .9), 0)
        m.box((s * (L / 2 + .04), .55, 0), (.05, 1.1, .7), "metal", ARMY, .01)
        m.box((s * (L / 2 + .06), 1.2, 0), (.06, .08, .4), "glow", LAMP, 0)
        for z in (-.75, .75):
            m.box((s * (L / 2 + .04), .8, z), (.04, .3, .3), "dark", INK, 0)
    for x in (-1.0, .9):
        m.box((x, 1.42, 0), (.5, .2, .5), "metal", GUN, .02)
    return site(m)


def fuel_truck():
    m = Mesh(623)
    m.box((0, .42, 0), (3.2, .16, .7), "metal", GUN, .02)
    for x in (-1.2, -.6, 1.05):
        for s in (-1, 1):
            m.cyl((x, .30, s * .34), (x, .30, s * .56), .30, None, 14, "dark", (.09, .09, .09), .03)
            m.cyl((x, .30, s * .56), (x, .30, s * .58), .15, None, 8, "metal", STEEL)
    m.cyl((-1.55, 1.0, 0), (.45, 1.0, 0), .52, None, 16, "metal", shade(ARMY, 1.3), .04)
    for x in (-1.3, -.55, .2):
        m.cyl((x - .03, 1.0, 0), (x + .03, 1.0, 0), .55, None, 16, "metal", GUN)
    m.box((-.55, 1.54, 0), (1.6, .06, .3), "metal", GUN, .01)
    m.box((-.55, 1.0, .53), (.9, .22, .02), "hazard", W, 0)
    m.box((1.05, .85, 0), (.95, .75, 1.05), "metal", ARMY, .06, .04, taper=(.85, .92))
    m.box((1.2, 1.08, 0), (.62, .26, 1.0), "dark", INK, .02)
    m.box((1.1, 1.26, 0), (.72, .07, .96), "metal", ARMY, .02)
    for s in (-1, 1):
        m.box((1.53, .62, s * .36), (.04, .12, .18), "glow", (1.0, .85, .5), 0)
    return site(m)


def army_tank():
    m = Mesh(624)
    for s in (-1, 1):
        m.hull([(x, y, s * z) for z in (.52, .86) for x, y in ((-1.4, .28), (-1.15, .02), (1.1, .02), (1.42, .34), (1.25, .56), (-1.3, .56))], "dark", (.11, .11, .11), .03)
        for i in range(6):
            m.cyl((-1.05 + i * .42, .24, s * .84), (-1.05 + i * .42, .24, s * .90), .19, None, 12, "metal", GUN, .01)
        m.box((0, .62, s * .70), (2.7, .06, .42), "metal", ARMY, .015)
    m.hull([(x, y, z) for z in (-.52, .52) for x, y in ((-1.35, .3), (-1.35, .74), (.8, .74), (1.4, .5), (1.2, .22))], "metal", shade(ARMY, 1.2), .03, .04)
    m.hull([(x, y, s * z) for s in (-1, 1) for x, y, z in ((-.75, .76, .5), (.45, .76, .52), (.72, .92, .34), (.35, 1.16, .32), (-.65, 1.18, .36))], "metal", shade(ARMY, 1.35), .03, .035)
    m.cyl((.6, .98, 0), (1.9, 1.06, 0), .065, None, 10, "metal", GUN, 0)
    m.cyl((1.72, 1.05, 0), (1.95, 1.065, 0), .10, None, 10, "metal", GUN, .01, hole=.6)
    m.cyl((-.2, 1.16, .1), (-.2, 1.26, .1), .18, None, 12, "metal", GUN, .01)
    m.box((-1.38, .62, 0), (.05, .16, .6), "hazard", W, 0)
    return site(m)


def watchtower():
    m = Mesh(625)
    for x in (-.8, .8):
        for z in (-.8, .8):
            m.box((x, 2.2, z), (.18, 4.4, .18), "wood", (.42, .32, .22), .01)
    for y in (.4, 2.0):
        for s in (-1, 1):
            m.cyl((-.8, y, s * .8), (.8, y + 1.5, s * .8), .05, None, 6, "wood", (.45, .34, .23))
            m.cyl((s * .8, y, -.8), (s * .8, y + 1.5, .8), .05, None, 6, "wood", (.45, .34, .23))
    m.box((0, 4.4, 0), (2.3, .14, 2.3), "wood", (.45, .34, .23), .01)
    for s in (-1, 1):
        m.box((0, 4.85, s * 1.1), (2.3, .75, .08), "ribbed", ARMY, 0)
        m.box((s * 1.1, 4.85, 0), (.08, .75, 2.3), "ribbed", ARMY, 0)
        for z in (-1, 1):
            m.box((s * 1.05, 5.6, z * 1.05), (.1, .9, .1), "wood", (.42, .32, .22), 0)
    m.box((0, 6.2, 0), (2.7, .4, 2.7), "ribbed", shade(ARMY, 1.3), 0, taper=(.3, .3))
    m.cyl((0, 5.35, 1.0), (0, 5.3, 1.35), .16, .24, 12, "metal", GUN, 0)
    m.cyl((0, 5.3, 1.35), (0, 5.295, 1.38), .21, None, 12, "glow", LAMP)
    return site(m)


# -- underground factory --------------------------------------------------------------------
def press():
    m = Mesh(631)
    m.box((0, .25, 0), (2.4, .5, 1.7), "metal", IRON, .04, .05)
    for x in (-.95, .95):
        for z in (-.6, .6):
            m.cyl((x, .5, z), (x, 2.6, z), .13, None, 12, "metal", STEEL, .01)
    m.box((0, 2.75, 0), (2.5, .5, 1.8), "metal", YELLOW, .05, .05)
    m.box((0, 1.65, 0), (1.9, .42, 1.4), "metal", GUN, .04, .04)
    m.cyl((0, 1.86, 0), (0, 2.6, 0), .28, None, 14, "metal", STEEL, .02)
    m.box((0, 1.42, 0), (1.5, .08, 1.0), "glow", FIRE, 0)
    m.box((0, .56, 0), (1.2, .12, .8), "glow", shade(FIRE, .8), 0)
    m.box((0, 2.75, .92), (1.8, .16, .02), "hazard", W, 0)
    for s in (-1, 1):
        m.tube([(s * .4, 3.0, -.4), (s * .7, 3.25, -.7), (s * 1.15, 2.6, -.8), (s * 1.15, .5, -.8)], .06, 8, "metal", RUSTY)
    return site(m)


def belt():
    m = Mesh(632)
    for i in range(8):
        m.box((-1.93 + i * .55, .62, 0), (.53, .07, .9), "dark", (.10, .10, .10) if i % 2 else (.13, .13, .13), .008)
        m.cyl((-1.93 + i * .55, .52, -.46), (-1.93 + i * .55, .52, .46), .06, None, 8, "metal", STEEL)
    for s in (-1, 1):
        m.box((0, .56, s * .52), (4.5, .2, .08), "metal", YELLOW, .01)
        for x in (-1.9, -.65, .65, 1.9):
            m.box((x, .25, s * .48), (.12, .5, .12), "metal", GUN, 0)
    for x, c in ((-1.4, OLIVE), (.1, RED), (1.5, IRON)):
        m.box((x, .88, .05), (.62, .42, .5), "metal", c, .03, .03, rot=(0, m.rng.uniform(-15, 15), 0))
        m.cyl((x - .2, 1.1, .05), (x + .2, 1.1, .05), .1, None, 8, "metal", STEEL)
    m.box((2.1, 1.0, .5), (.24, .5, .2), "metal", GUN, .02)
    m.box((2.1, 1.1, .61), (.14, .1, .02), "glow", FIRE, 0)
    return site(m)


def vat():
    m = Mesh(633)
    m.box((0, .15, 0), (2.4, .3, 1.9), "metal", IRON, .04)
    for s in (-1, 1):
        m.hull([(s * 1.05 + a * .12, y, z) for a in (-1, 1) for y, z in ((.3, -.6), (.3, .6), (1.7, -.2), (1.7, .2))], "metal", YELLOW, .03, .03)
        m.cyl((s * .85, 1.5, 0), (s * 1.25, 1.5, 0), .16, None, 12, "metal", STEEL, .01)
    m.cyl((0, .5, 0), (0, 1.75, 0), .62, .84, 18, "metal", (.27, .22, .20), .03)
    m.cyl((0, 1.75, 0), (0, 1.9, 0), .90, None, 18, "metal", RUSTY, .02)
    m.cyl((0, 1.9, 0), (0, 1.915, 0), .74, None, 18, "glow", (1.0, .45, .10))
    for i in range(5):
        a = math.tau * i / 5
        m.box((math.cos(a) * .72, .95, math.sin(a) * .72), (.05, .5, .16), "glow", FIRE, 0, rot=(0, -math.degrees(a), 0))
    m.hull([(x, y, z) for x in (-.16, .16) for y, z in ((1.7, .8), (1.92, .8), (1.88, 1.05), (1.8, 1.05))], "metal", RUSTY, .01)
    return site(m)


def rock_wall():
    """Six metres of the cavern, propped up with steel."""
    m = Mesh(634)
    for i in range(5):
        x = -2.4 + i * 1.2
        for y0, y1, d0, d1 in ((0, 2.0, .6, .3), (2.0, 4.0, .3, .55), (4.0, 6.2, .55, .9)):
            j = m.rng.uniform(-.25, .25)
            pts = [(x + a * .68, y, z) for a in (-1, 1) for y, z in ((y0, -1.4), (y1, -1.4))] + [(x + a * m.rng.uniform(.5, .72), y, d + j + m.rng.uniform(-.18, .18)) for a in (-1, 1) for y, d in ((y0, d0), (y1, d1))] + [(x, (y0 + y1) / 2, (d0 + d1) / 2 + .35 + j)]
            m.hull(pts, "concrete", shade(ROCK, m.rng.uniform(.8, 1.25)), .05)
    for x in (-3, 0, 3):
        m.box((x, 3.0, .85), (.26, 6.0, .26), "metal", RUSTY, .02)
        m.box((x, 4.9, 1.05), (.2, .2, .7), "metal", RUSTY, .01, rot=(-35, 0, 0))
    m.box((0, 5.6, .95), (6, .3, .3), "metal", RUSTY, .02)
    for y, r, c in ((1.1, .16, (.33, .35, .36)), (1.55, .11, YELLOW), (2.9, .20, RUSTY)):
        m.cyl((-3, y, 1.05), (3, y, 1.05), r, None, 10, "metal", c)
        for x in (-1.6, 1.4):
            m.cyl((x - .05, y, 1.05), (x + .05, y, 1.05), r + .05, None, 10, "metal", GUN)
    m.box((1.5, 4.2, 1.1), (.9, .1, .3), "metal", GUN, .01)
    m.box((1.5, 4.13, 1.12), (.8, .05, .22), "glow", FIRE, 0)
    return site(m)


# -- mech graveyard -------------------------------------------------------------------------
def dead_torso():
    m = Mesh(641)
    c = (.46, .36, .26)
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.9, 0, .7), (.9, 0, -.8), (1.35, .8, .75), (1.3, .9, -.8), (.85, 1.55, .3), (.9, 1.6, -.6))], "rust", c, .06, .08, rot=(0, 0, 9))
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.5, .45, .82), (.6, .95, .85), (.35, 1.25, .62), (.4, .4, .5))], "dark", INK, .02, rot=(0, 0, 9))
    for i in range(4):
        m.box((0, .55 + i * .18, .84 - i * .04), (1.0, .05, .08), "rust", RUSTY, 0, rot=(0, 0, 9))
    for s in (-1, 1):
        m.cyl((s * 1.15, 1.0, -.05), (s * 1.62, 1.0 + s * .1, -.05), .38, .30, 12, "rust", shade(RUSTY, .9), .03)
    m.tube([(1.6, 1.0, .1), (1.85, .6, .3), (1.7, .15, .55)], .05, 6)
    m.tube([(1.6, 1.1, -.2), (1.95, .8, -.3), (1.9, .1, -.4)], .04, 6)
    m.cyl((-.3, 1.55, -.3), (-.42, 2.3, -.5), .09, None, 8, "rust", RUSTY)
    m.cyl((.2, 1.6, -.3), (.2, 1.95, -.4), .11, None, 8, "rust", RUSTY)
    return site(m)


def dead_head():
    m = Mesh(642)
    c = (.50, .47, .41)
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.55, 0, .55), (.6, 0, -.7), (.8, .6, .7), (.82, .7, -.75), (.5, 1.35, .3), (.52, 1.4, -.55))], "rust", c, .07, .07, rot=(-10, 0, 7))
    m.box((0.02, .72, .74), (1.15, .2, .12), "glow", (.9, .16, .08), .01, rot=(-10, 0, 7))
    m.box((0.02, .90, .72), (1.3, .12, .2), "rust", shade(c, .8), .02, rot=(-10, 0, 7))
    for s in (-1, 1):
        m.box((s * .42, .32, .72), (.30, .36, .2), "rust", shade(c, .85), .03, rot=(-10, 0, 7))
        m.cyl((s * .8, .75, -.1), (s * .98, .75, -.1), .3, .24, 12, "rust", RUSTY, .03)
    for i in range(3):
        m.box((0, .2 + i * .12, .78), (.3, .05, .08), "dark", DARK, 0, rot=(-10, 0, 7))
    m.cyl((.5, 1.3, -.4), (.72, 2.2, -.6), .035, None, 6, "metal", STEEL)
    return site(m)


def dead_hand():
    """A giant hand reaching out of the scrap."""
    m = Mesh(643)
    c = (.44, .38, .30)
    m.cyl((0, 0, 0), (.05, .7, .05), .42, .36, 12, "rust", shade(RUSTY, .9), .03)
    m.box((.05, 1.0, .05), (.95, .75, .42), "rust", c, .06, .05, rot=(-8, 0, 5))
    for i in range(4):
        x = -.33 + i * .25
        bend = (.10, .25, .18, .4)[i]
        m.box((x, 1.62, .08 + bend * .3), (.19, .55, .24), "rust", shade(c, 1.08), .03, rot=(bend * 40, 0, 4 - i * 3))
        m.cyl((x - .1, 1.36, .06), (x + .1, 1.36, .06), .11, None, 8, "metal", GUN)
        m.box((x + .01, 2.05, .2 + bend * .75), (.16, .45, .2), "rust", c, .03, rot=(bend * 85, 0, 4 - i * 3))
    m.box((.62, 1.1, .2), (.22, .6, .26), "rust", shade(c, 1.05), .03, rot=(12, 0, -42))
    m.hull([(-.9, 0, -.6), (.9, 0, -.7), (.9, 0, .7), (-.8, 0, .7), (-.3, .4, -.2), (.4, .35, .2)], "rust", shade(RUSTY, .8), .03)
    return site(m)


def dead_leg():
    m = Mesh(644)
    c = (.40, .42, .32)
    m.box((-1.25, .38, 0), (.5, .75, 1.0), "rust", shade(c, .85), .06, .05)
    m.hull([(x, y, z) for x, y, z in ((-1.0, .1, -.3), (-1.0, .1, .3), (-1.0, .7, -.3), (-1.0, .7, .3), (.2, .15, -.42), (.2, .15, .42), (.2, .95, -.4), (.2, .95, .4))], "rust", c, .05, .06)
    m.cyl((.35, .55, -.5), (.35, .55, .5), .36, None, 14, "metal", GUN, .03)
    m.hull([(x, y, z) for x, y, z in ((.5, .2, -.36), (.5, .2, .36), (.5, .9, -.36), (.5, .9, .36), (1.6, .0, -.3), (1.6, .0, .3), (1.6, .6, -.3), (1.6, .6, .3))], "rust", shade(c, 1.1), .05, .06)
    for z in (-.2, .2):
        m.cyl((-.9, .85, z), (.3, 1.08, z), .06, None, 8, "metal", STEEL)
    m.tube([(1.6, .35, 0), (1.85, .5, .2), (1.95, .1, .4)], .05, 6)
    return site(m)


def scrap_heap():
    m = Mesh(645)
    m.hull([(math.cos(t) * 1.2, 0, math.sin(t) * .85) for t in [math.tau * i / 9 for i in range(9)]] + [(-.3, .8, 0), (.4, .7, .1)], "rust", shade(RUSTY, .7), .04)
    for i in range(20):
        a, r = m.rng.uniform(0, math.tau), m.rng.uniform(.1, 1.0)
        y = (1 - r) * .85 + .08
        col = m.rng.choice([RUSTY, OLIVE, RED, IRON, YELLOW, BONE])
        rot = tuple(m.rng.uniform(-50, 50) for _ in range(3))
        at = (math.cos(a) * r * 1.1, y, math.sin(a) * r * .75)
        if i % 4 == 0:
            m.cyl(at, (at[0] + m.rng.uniform(-.5, .5), at[1] + .5, at[2] + m.rng.uniform(-.4, .4)), .06, None, 8, "metal", STEEL)
        elif i % 4 == 1:
            m.cyl(at, (at[0] + .1, at[1] + .12, at[2]), .25, None, 12, "rust", col, .01)
        else:
            m.box(at, (m.rng.uniform(.3, .6), .08, m.rng.uniform(.25, .45)), "rust", col, .012, rot=rot)
    return site(m)


def scrap_wall():
    """Four metres of pressed wrecks."""
    m = Mesh(646)
    for row in range(4):
        x = -2.0
        while x < 1.9:
            w = m.rng.uniform(.8, 1.4)
            w = min(w, 2.0 - x)
            if row < 3 or m.rng.random() < .6:
                m.box((x + w / 2, .45 + row * .9, m.rng.uniform(-.12, .12)), (w * .97, .86, 1.5), "rust", shade(m.rng.choice([RUSTY, OLIVE, RED, IRON, BONE, (.36, .47, .42)]), m.rng.uniform(.7, 1.05)), .05, .07, rot=(m.rng.uniform(-3, 3), m.rng.uniform(-5, 5), m.rng.uniform(-3, 3)))
            x += w
    for i in range(7):
        x = m.rng.uniform(-1.8, 1.8)
        m.cyl((x, m.rng.uniform(.5, 3.4), .6), (x + m.rng.uniform(-.5, .5), m.rng.uniform(.5, 3.8), 1.15), .05, None, 6, "metal", STEEL)
    return site(m)


def dead_titan():
    """Huge mech slumped against the edge, ten metres of it."""
    m = Mesh(647)
    c = (.42, .38, .32)
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((2.0, 0, 1.2), (2.2, 0, -1.6), (3.1, 3.6, .7), (3.0, 3.8, -1.8), (2.1, 5.2, -.5), (2.2, 5.3, -1.9))], "rust", c, .14, .16, rot=(-6, 0, -5))
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((1.0, 1.6, 1.25), (1.4, 3.4, 1.05), (.9, 4.2, .5), (1.0, 1.5, .4))], "dark", INK, .03, rot=(-6, 0, -5))
    for i in range(6):
        m.box((0, 1.8 + i * .4, 1.22 - i * .07), (2.5, .12, .16), "rust", RUSTY, .02, rot=(-6, 0, -5))
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.7, 5.0, .5), (.8, 5.0, -1.0), (.95, 5.8, .5), (.95, 5.9, -1.0), (.55, 6.5, .1), (.55, 6.6, -.8))], "rust", shade(c, 1.15), .08, .08, rot=(6, 0, -9))
    m.box((.75, 5.75, 1.12), (1.3, .2, .12), "glow", (.8, .14, .06), .01, rot=(6, 0, -9))
    for s, drop in ((-1, 0), (1, 1.2)):
        m.cyl((s * 2.8, 4.0, -.6), (s * 4.0, 4.0 - drop * .3, -.6), 1.0, .8, 14, "rust", RUSTY, .06)
        m.box((s * 4.1, 2.7 - drop * .5, -.3), (1.1, 2.4, 1.2), "rust", shade(c, .9), .08, .1, rot=(8, 0, s * -6))
        m.box((s * 1.4, .6, 2.6), (1.3, 1.2, 3.0), "rust", shade(c, .95), .1, .12, rot=(4, s * 10, 0))
        m.box((s * 1.75, .9, 4.3), (1.5, 1.8, .7), "rust", shade(c, .8), .08, .1, rot=(-8, s * 10, 0))
    m.cyl((-4.1, 1.5, -.1), (-4.3, .2, 2.4), .42, .3, 12, "metal", GUN, .03, hole=.7)
    return site(m)


FIELD = {
    "drums": drums, "pump": pump, "transformer": transformer, "reactor_pod": reactor_pod, "ice_block": ice_block, "ice_hut": ice_hut, "ice_dish": ice_dish,
    "sandbags": sandbags, "barracks": barracks, "fuel_truck": fuel_truck, "army_tank": army_tank, "press": press, "belt": belt, "vat": vat,
    "dead_torso": dead_torso, "dead_head": dead_head, "dead_hand": dead_hand, "dead_leg": dead_leg, "scrap_heap": scrap_heap,
}
EDGE = {
    "cooling_tower": cooling_tower, "reactor_dome": reactor_dome, "ice_cliff": ice_cliff, "ice_low": ice_low, "watchtower": watchtower,
    "rock_wall": rock_wall, "scrap_wall": scrap_wall, "dead_titan": dead_titan,
}
