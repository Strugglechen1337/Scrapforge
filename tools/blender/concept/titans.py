"""Three more bosses: Void Reaper, Hellbringer and Iron Swarm. Run through build.py.

Separate nodes, animated in scripts/enemy_swarm_3d.gd. Front is +z, s = 1 is the left side."""
from kit import *

W = (1, 1, 1)
ICE = (.22, .74, 1.0)
FIRE = (1.0, .34, .05)
EMBER = (1.0, .20, .04)
AMBER = (1.0, .55, .12)
COPPER = (.58, .27, .17)
BRASS = (.70, .52, .22)


def _foot(m, x, y, z, size=1.0, toes=3):
    """Splayed toes and a heel."""
    k = size
    for i in range(toes):
        a = (i - (toes - 1) / 2) * .19 * k
        m.box((x + a, y, z + .22 * k), (.17 * k, .19 * k, .42 * k), "paint", shade(W, .92), .02, taper=(.78, .45), shift=(0, -.08 * k))
    m.box((x, y, z - .2 * k), (.30 * k, .19 * k, .28 * k), "paint", shade(W, .82), .02, taper=(.8, .5), shift=(0, .04 * k))
    m.box((x, y + .06 * k, z), (.34 * k, .16 * k, .26 * k), "metal", GUN, .02)


def _biped_legs(P, hip, wide=1.0, stripes=False, knee="paint"):
    for s, n in ((1, "l"), (-1, "r")):
        a = Mesh(201)
        a.cyl((-.19, 0, 0), (.19, 0, 0), .20, None, 14, "metal", GUN, .02)
        a.cyl((s * .19, 0, 0), (s * .23, 0, 0), .13, None, 12, "metal", STEEL, .01)
        a.hull([(x * .18 * wide, y, z) for x in (-1, 1) for y, z in ((.12, -.16), (.10, .20), (-.30, .34))] + [(s * .03 + x * .20 * wide, y, z) for x in (-1, 1) for y, z in ((-.56, .0), (-.56, .36), (-.2, -.16))], "paint", W, .03, .045)
        a.box((s * .02, -.10, .285), (.24 * wide, .2, .03), "paint", shade(W, 1.1), .01, rot=(-20, 0, 0))
        if stripes:
            a.box((s * .03, -.36, .372), (.26 * wide, .22, .03), "hazard", W, .008, rot=(-4, 0, 0))
        P["thigh_" + n] = (a, "torso", (s * hip, -.06, 0))
        b = Mesh(203)
        b.cyl((-.22 * wide, 0, 0), (.22 * wide, 0, 0), .17, None, 14, "metal", STEEL, .02)
        b.hull([(x * .19 * wide, y, z) for x in (-1, 1) for y, z in ((.24, .16), (.20, .30), (-.18, .33), (-.24, .18))], knee, shade(W, 1.08), .025, .04)
        if stripes:
            b.box((0, .02, .325), (.27 * wide, .24, .025), "hazard", W, .008, rot=(-4, 0, 0))
        b.hull([(x * .14 * wide, -.14, z) for x in (-1, 1) for z in (-.18, .14)] + [(x * .23 * wide, -.42, z) for x in (-1, 1) for z in (-.30, .20)] + [(x * .20 * wide, -.80, z) for x in (-1, 1) for z in (-.26, .10)], "paint", W, .03, .045)
        b.cyl((s * .23 * wide, -.42, -.05), (s * .26 * wide, -.42, -.05), .10, None, 12, "metal", GUN, .008)
        b.cyl((0, -.18, -.2), (0, -.66, -.32), .04, None, 7, "metal", STEEL)
        b.ball((0, -.88, -.08), .15, "metal", GUN, 2)
        _foot(b, 0, -1.04, -.04, 1.0, 2 if wide < 1.0 else 3)
        P["shin_" + n] = (b, "thigh_" + n, (s * .04, -.60, .18))


def _arm(m, s, length=.46):
    """Shoulder ball, upper arm and elbow drum. The weapon hangs below."""
    m.ball((0, 0, 0), .19, "metal", GUN, 2)
    m.cyl((0, 0, 0), (s * .08, -length, .02), .11, .10, 8, "metal", GUN)
    m.hull([(s * .05 + x * .14, -.14, z * .15) for x in (-1, 1) for z in (-1, 1)] + [(s * .08 + x * .13, -length + .02, .02 + z * .14) for x in (-1, 1) for z in (-1, 1)], "paint", shade(W, .93), .02, .032)
    m.cyl((s * .08 - .17, -length - .10, .04), (s * .08 + .17, -length - .10, .04), .13, None, 14, "metal", STEEL, .012)


def void_reaper():
    """Sniper: slim grey biped with a huge railgun on one shoulder and missiles on the other."""
    P = {}
    t = Mesh(211)
    t.hull([(-.24, .14, .24), (.24, .14, .24), (-.24, .14, -.22), (.24, .14, -.22), (-.17, -.30, .20), (.17, -.30, .20), (-.13, -.24, -.16), (.13, -.24, -.16)], "paint", shade(W, .92), .025, .035)
    t.box((0, -.08, .245), (.18, .14, .03), "paint", shade(W, 1.1), .01)
    t.cyl((0, .1, 0), (0, .36, 0), .24, .27, 14, "dark", GUN)
    # Long prow between two swept chest blocks.
    t.hull([(-.13, .30, .40), (.13, .30, .40), (-.16, .34, -.10), (.16, .34, -.10), (-.16, .62, .74), (.16, .62, .74), (-.12, .80, .62), (.12, .80, .62), (-.20, 1.10, .10), (.20, 1.10, .10), (-.22, 1.10, -.36), (.22, 1.10, -.36)], "paint", shade(W, 1.12), .025, .04)
    t.box((0, .52, .655), (.10, .09, .03), "glow", ICE, .008, rot=(30, 0, 0))
    t.box((0, .905, .46), (.16, .03, .06), "glow", ICE, .006, rot=(28, 0, 0))
    t.box((0, .72, -.40), (.66, .56, .22), "paint", shade(W, .85), .03, .045)
    t.mirror = True
    t.hull([(.17, .40, .36), (.17, .40, -.30), (.52, .46, .30), (.52, .46, -.28), (.17, .74, .60), (.60, .72, .42), (.62, .74, -.30), (.17, 1.04, .10), (.46, 1.02, .02), (.46, 1.04, -.32), (.17, 1.06, -.32)], "paint", W, .028, .045)
    t.box((.37, .70, .525), (.34, .045, .04), "glow", ICE, .008, rot=(0, 22, 0))
    t.box((.36, .575, .47), (.32, .10, .05), "paint", shade(W, .8), .012, rot=(0, 20, 0))
    t.ball((.44, .575, .47), .032, "glow", AMBER)
    t.cyl((.16, .34, .12), (.34, .34, .12), .10, None, 12, "metal", GUN, .01)
    t.cyl((.22, .50, -.5), (.24, .42, -.66), .10, .12, 12, "metal", GUN, hole=.7)
    t.ball((.24, .425, -.63), .07, "glow", ICE)
    t.cyl((.30, 1.02, -.34), (.33, 1.70, -.44), .013, .006, 5, "metal", GUN)
    t.mirror = False
    # Vented sensor tower on the left of the neck.
    t.box((.26, 1.15, .02), (.30, .26, .40), "paint", shade(W, 1.05), .025, .035, taper=(.75, .7), shift=(0, -.03))
    for y in (1.10, 1.15, 1.20):
        t.box((.26, y, .215 - (y - 1.1) * .35), (.18, .026, .03), "glow", ICE, .005)
    # Missile box on the left shoulder.
    t.cyl((.62, 1.0, -.2), (.74, 1.36, -.2), .07, None, 8, "metal", GUN)
    t.box((.80, 1.50, -.10), (.42, .50, .62), "paint", W, .04, .05)
    t.box((.80, 1.50, .215), (.34, .42, .03), "metal", GUN, .01)
    for a in range(2):
        for b in range(3):
            x, y = .72 + a * .16, 1.36 + b * .14
            t.cyl((x, y, .225), (x, y, .245), .055, None, 9, "dark", DARK)
            t.cyl((x, y, .23), (x, y, .30), .042, .014, 9, "accent", W)
    P["torso"] = (t, None, (0, 1.92, 0))

    # The railgun: its own node, so it can recoil.
    g = Mesh(213)
    g.cyl((0, -.42, 0), (0, -.12, 0), .13, .16, 12, "metal", GUN, .01)
    g.hull([(x, y, z) for x in (-.21, .21) for y, z in ((-.16, -.60), (.16, -.60), (.26, -.40), (.26, .22), (.14, .40), (-.18, .40), (-.24, .20), (-.24, -.40))], "paint", W, .03, .05)
    g.box((0, .02, -.66), (.34, .30, .14), "metal", GUN, .02, .03)
    for x in (-.225, .225):
        g.box((x, .06, -.05), (.04, .22, .42), "paint", shade(W, 1.1), .015, .025)
        g.box((x * 1.08, .06, .06), (.02, .05, .14), "glow", ICE, .004)
    g.cyl((0, .36, -.36), (0, .36, .12), .085, None, 12, "metal", STEEL, .012)
    g.cyl((0, .36, .10), (0, .36, .16), .098, .09, 12, "metal", GUN, .008)
    g.ball((0, .36, .15), .066, "glow", ICE, 2)
    for z in (.40, .52, .64):
        g.cyl((0, 0, z), (0, 0, z + .08), .13 - (z - .4) * .12, None, 14, "metal", STEEL if z != .52 else GUN, .008)
    g.cyl((0, 0, .72), (0, 0, .86), .07, .035, 10, "metal", GUN)
    for s in (1, -1):
        g.hull([(x, s * y, z) for x in (-.17, .17) for y, z in ((.12, .30), (.25, .30), (.25, 1.95), (.21, 2.02), (.13, 2.02))], "paint", shade(W, 1.05), .02, .035)
        g.box((0, s * .13, 1.10), (.20, .03, 1.44), "dark", DARK, .006)
        for i in range(8):
            g.box((0, s * .115, .92 + i * .115), (.19, .05, .06), "metal", GUN, .008)
        for x in (-.174, .174):
            g.box((x, s * .19, 1.78), (.012, .09, .30), "hazard", W, .003)
    g.cyl((0, 0, .82), (0, 0, 1.80), .032, .026, 8, "glow", ICE)
    P["rail"] = (g, "torso", (-.56, 1.46, .02))

    for s, n in ((1, "l"), (-1, "r")):
        p = Mesh(215)
        p.hull([(s * x, y, z) for x, y, z in ((-.14, .20, .24), (-.14, .20, -.24), (.16, .20, .22), (.16, .20, -.22), (.32, -.04, .26), (.32, -.04, -.26), (.30, -.32, .20), (.30, -.32, -.20), (-.02, -.14, .28), (-.02, -.14, -.28))], "paint", W, .03, .045)
        p.box((s * .10, .10, .235), (.24, .16, .04), "paint", shade(W, 1.1), .012, rot=(-12, s * 14, 0))
        p.box((s * .325, -.05, .0), (.02, .06, .16), "glow", ICE, .004)
        P["pad_" + n] = (p, "torso", (s * .76, .84, -.02))
        a = Mesh(217)
        _arm(a, s)
        x = s * .08
        if s < 0:
            # Beam carbine.
            a.box((x, -.60, .22), (.28, .30, .50), "paint", W, .03, .045)
            for q in (1, -1):
                a.hull([(x + e * .12, -.60 + q * y, z) for e in (-1, 1) for y, z in ((.05, .44), (.16, .44), (.15, 1.0), (.08, 1.04))], "paint", shade(W, 1.05), .015, .025)
            a.cyl((x, -.60, .46), (x, -.60, .84), .045, None, 10, "glow", ICE)
            for i in range(5):
                a.cyl((x, -.60, .50 + i * .07), (x, -.60, .52 + i * .07), .062, None, 10, "metal", GUN)
            a.ball((x, -.60, .92), .075, "glow", ICE, 2)
            a.tube([(x, -.75, .06), (x, -.92, .10), (x, -.92, .34), (x, -.75, .40)], .022, 6, "metal", GUN)
        else:
            # Triple plasma projector.
            a.box((x, -.60, .16), (.32, .30, .40), "paint", W, .03, .045)
            a.box((x + .15, -.58, .30), (.14, .26, .44), "paint", shade(W, .92), .02, .03)
            for px, py in ((-.07, -.70), (.07, -.70), (0, -.54)):
                a.cyl((x + px, py, .34), (x + px, py, .58), .068, .07, 10, "metal", GUN, .006)
                a.ball((x + px, py, .565), .052, "glow", ICE, 2)
            a.cyl((x + .17, -.55, .46), (x + .17, -.55, .66), .055, None, 10, "metal", COPPER, .006)
        P["arm_" + n] = (a, "torso", (s * .80, .74, -.02))
    _biped_legs(P, .34, .88)
    return P


def hellbringer():
    """Walking furnace: two flamethrowers, two fire mortars, tanks, a saw under one arm."""
    P = {}
    t = Mesh(221)
    t.hull([(-.30, .14, .28), (.30, .14, .28), (-.30, .14, -.26), (.30, .14, -.26), (-.20, -.34, .24), (.20, -.34, .24), (-.16, -.26, -.18), (.16, -.26, -.18)], "paint", shade(W, .9), .028, .04)
    t.box((0, -.16, .275), (.22, .20, .03), "paint", shade(W, 1.12), .01)
    t.cyl((0, .1, 0), (0, .40, 0), .30, .34, 14, "dark", GUN)
    # Barrel chest with a riveted centre plate and a low head.
    t.hull([(-.26, .30, .44), (.26, .30, .44), (-.34, .34, -.36), (.34, .34, -.36), (-.24, .62, .70), (.24, .62, .70), (-.24, .98, .60), (.24, .98, .60), (-.30, 1.20, .10), (.30, 1.20, .10), (-.32, 1.16, -.40), (.32, 1.16, -.40)], "paint", W, .03, .05)
    t.box((0, .72, .70), (.38, .34, .05), "paint", shade(W, 1.14), .014, .022, rot=(-8, 0, 0))
    t.bolts([(x, y, .735 - (y - .6) * .14) for x in (-.15, .15) for y in (.60, .84)], .02, (0, 0, 1))
    t.box((0, .37, .50), (.22, .16, .06), "accent", W, .012, rot=(24, 0, 0))
    t.hull([(-.20, 1.04, .62), (.20, 1.04, .62), (-.24, 1.04, .16), (.24, 1.04, .16), (-.16, 1.30, .48), (.16, 1.30, .48), (-.18, 1.32, .14), (.18, 1.32, .14)], "paint", shade(W, 1.08), .022, .035)
    t.box((0, 1.15, .565), (.27, .075, .05), "glow", AMBER, .008, rot=(-26, 0, 0))
    t.box((0, 1.215, .56), (.34, .045, .10), "paint", W, .01, rot=(-14, 0, 0))
    t.box((0, .78, -.46), (.72, .60, .24), "paint", shade(W, .85), .03, .045)
    t.mirror = True
    t.hull([(.25, .36, .46), (.25, .36, -.34), (.58, .42, .38), (.58, .42, -.32), (.25, .68, .66), (.68, .74, .50), (.70, .76, -.36), (.25, 1.12, .44), (.60, 1.12, .32), (.60, 1.14, -.34), (.25, 1.16, -.36)], "paint", W, .035, .05)
    # Furnace vents.
    t.box((.45, .55, .565), (.30, .24, .06), "dark", DARK, .015, rot=(14, 16, 0))
    for i in range(4):
        t.box((.455, .47 + i * .055, .59 + i * .010), (.24, .026, .03), "glow", EMBER, .005, rot=(14, 16, 0))
    t.box((.44, .97, .53), (.30, .16, .03), "hazard", W, .008, rot=(-34, 14, 0))
    t.ball((.34, 1.07, .47), .036, "glow", (1, .12, .05))
    t.bolts([(.32, 1.16, .2), (.54, 1.15, .18), (.32, 1.17, -.24), (.54, 1.16, -.24)], .02)
    t.tube([(.24, .34, .50), (.40, .24, .52), (.58, .26, .36), (.60, .34, .10)], .06, 8, "metal", GUN)
    t.cyl((.30, .46, -.52), (.36, .32, -.74), .13, .15, 12, "metal", GUN, hole=.72)
    t.ball((.355, .335, -.70), .10, "glow", FIRE)
    # Fire mortars.
    t.box((.44, 1.22, -.10), (.34, .14, .36), "metal", GUN, .015)
    for x in (.29, .59):
        t.hull([(x + e, y, z) for e in (-.02, .02) for y, z in ((1.24, -.26), (1.24, .08), (1.52, -.14), (1.52, .0))], "paint", shade(W, .95), .008)
    t.cyl((.44, 1.34, -.20), (.44, 1.86, .20), .13, .135, 14, "metal", (.40, .38, .37), .01, hole=.78)
    t.ball((.44, 1.76, .125), .088, "glow", FIRE)
    t.cyl((.44, 1.40, -.155), (.44, 1.46, -.108), .145, None, 14, "metal", GUN)
    t.mirror = False
    t.box((0, 1.24, -.26), (.24, .16, .26), "metal", GUN, .015, .02)
    P["torso"] = (t, None, (0, 1.92, 0))

    for s, n in ((1, "l"), (-1, "r")):
        p = Mesh(223)
        p.hull([(s * x, y, z) for x, y, z in ((-.16, .24, .30), (-.16, .24, -.30), (.18, .24, .27), (.18, .24, -.27), (.34, -.04, .30), (.34, -.04, -.30), (.32, -.40, .24), (.32, -.40, -.24), (-.02, -.18, .33), (-.02, -.18, -.33))], "paint", W, .035, .05)
        p.box((s * .14, -.02, .325), (.26, .20, .025), "hazard", W, .008, rot=(-2, s * 10, 0))
        p.bolts([(s * .0, .245, .2), (s * .14, .245, .2), (s * .0, .245, -.2), (s * .14, .245, -.2)], .02)
        if s > 0:
            # Two brass gas bottles.
            for z in (-.14, .13):
                p.cyl((.44, -.28, z), (.42, .22, z), .115, .115, 12, "metal", BRASS, .02)
                p.ball((.42, .22, z), .105, "metal", BRASS, 2)
                p.cyl((.42, .30, z), (.42, .38, z), .035, None, 8, "metal", STEEL)
                for y in (-.16, .08):
                    p.cyl((.435, y, z), (.434, y + .035, z), .122, None, 12, "metal", GUN)
            p.tube([(.42, .36, -.14), (.42, .42, .0), (.42, .36, .13)], .026, 7, "metal", STEEL)
        else:
            p.tube([(-.34, -.42, .06), (-.42, -.10, .08), (-.38, .22, .06), (-.16, .32, .02)], .07, 9, "metal", COPPER)
            p.cyl((-.42, -.12, .08), (-.42, -.05, .08), .085, None, 9, "metal", GUN)
        P["pad_" + n] = (p, "torso", (s * .88, .90, 0))
        a = Mesh(225)
        _arm(a, s)
        x = s * .08
        # Flamethrower with a perforated muzzle and a pilot light.
        a.box((x, -.60, .18), (.32, .34, .48), "paint", W, .03, .045)
        a.cyl((x, -.56, .40), (x, -.56, .52), .11, None, 12, "metal", STEEL, .01)
        a.cyl((x, -.56, .50), (x, -.56, .82), .062, None, 10, "metal", (.52, .47, .42))
        for e in (-.07, .07):
            a.cyl((x + e, -.70, .40), (x + e, -.70, .80), .036, None, 8, "metal", (.50, .44, .40))
        a.hull([(x + e * .13, y, z) for e in (-1, 1) for y, z in ((-.44, .78), (-.44, 1.08), (-.68, .80), (-.78, .80), (-.78, .94), (-.66, 1.08))], "metal", (.62, .45, .20), .02)
        for e in (-1, 1):
            for i in range(3):
                for k in range(3):
                    a.ball((x + e * .131, -.50 - k * .08, .84 + i * .085), .022, "dark", DARK)
        a.cyl((x, -.56, 1.06), (x, -.56, 1.18), .085, .08, 12, "metal", COPPER, .008, hole=.70)
        a.ball((x, -.56, 1.12), .045, "glow", FIRE)
        a.cyl((x, -.78, .96), (x, -.80, 1.10), .028, .034, 8, "metal", GUN)
        a.ball((x, -.795, 1.13), .036, "glow", AMBER)
        a.cyl((x, -.80, .10), (x, -.80, .40), .10, None, 12, "metal", COPPER, .02)
        a.tube([(x, -.42, .30), (x, -.28, .26), (x, -.27, .12), (x, -.42, .06)], .034, 8, "metal", COPPER)
        P["arm_" + n] = (a, "torso", (s * .92, .78, 0))
    b = Mesh(227)
    b.cyl((-.02, 0, 0), (.02, 0, 0), .30, None, 24, "metal", (.44, .42, .40))
    for i in range(16):
        q = math.tau * i / 16
        b.hull([(x, math.cos(q + e) * r, math.sin(q + e) * r) for x in (-.016, .016) for e, r in ((-.13, .29), (.13, .29), (.16, .385))], "metal", (.60, .57, .53), 0)
    for x in (-1, 1):
        b.cyl((x * .02, 0, 0), (x * .045, 0, 0), .12, .10, 12, "metal", GUN)
        b.cyl((x * .04, 0, 0), (x * .06, 0, 0), .045, None, 8, "metal", STEEL)
    P["saw"] = (b, "arm_l", (.30, -.80, .20))
    _biped_legs(P, .40, 1.06, True)
    return P


def iron_swarm():
    """Walking hangar: a drone bay in the chest, four twin turrets, four legs, two grabbers."""
    hub = Mesh(231)
    hub.box((0, 1.30, 0), (.60, .30, .60), "dark", GUN, .03, .04)
    P = {"body": (hub, None, (0, 0, 0))}
    t = Mesh(233)
    t.hull([(-.40, .10, .36), (.40, .10, .36), (-.40, .10, -.36), (.40, .10, -.36), (-.28, -.40, .28), (.28, -.40, .28), (-.26, -.34, -.26), (.26, -.34, -.26)], "paint", shade(W, .92), .03, .045)
    t.box((0, -.12, .335), (.30, .22, .03), "paint", shade(W, 1.12), .01, rot=(12, 0, 0))
    t.cyl((0, .06, 0), (0, .32, 0), .34, .38, 16, "dark", GUN)
    # Bay: floor, roof, back wall; the hatch is its own node.
    t.hull([(-.50, .28, .52), (.50, .28, .52), (-.52, .28, -.50), (.52, .28, -.50), (-.46, .50, .80), (.46, .50, .80), (-.62, .52, -.54), (.62, .52, -.54)], "paint", W, .035, .05)
    t.hull([(-.50, 1.06, .62), (.50, 1.06, .62), (-.60, 1.06, -.54), (.60, 1.06, -.54), (-.36, 1.34, .30), (.36, 1.34, .30), (-.40, 1.36, -.44), (.40, 1.36, -.44)], "paint", shade(W, 1.05), .035, .05)
    t.box((0, .78, -.40), (1.10, .60, .24), "paint", shade(W, .85), .03, .045)
    t.box((0, .78, -.22), (.84, .54, .03), "glow", (.16, .50, .78), .005)
    for x in (-.30, 0, .30):
        t.box((x, .78, -.195), (.05, .54, .03), "metal", GUN, .006)
    t.box((0, .98, -.19), (.84, .035, .03), "glow", (.55, .90, 1.0), .004)
    t.box((0, .515, .20), (.80, .025, .82), "metal", GUN, .006)
    for x in (-.22, .22):
        t.box((x, .532, .22), (.05, .012, .80), "glow", ICE, .003)
    t.cyl((.18, 1.34, -.20), (.21, 2.10, -.30), .014, .006, 5, "metal", GUN)
    t.cyl((.30, 1.34, -.24), (.34, 1.86, -.32), .012, .006, 5, "metal", GUN)
    t.box((0, 1.37, -.06), (.36, .05, .40), "paint", shade(W, 1.1), .012, .02)
    t.mirror = True
    # Side blocks with lattice windows and sensors.
    t.hull([(.43, .30, .56), (.43, .30, -.50), (.78, .40, .44), (.78, .40, -.46), (.43, .54, .84), (.80, .62, .60), (.86, .70, -.48), (.43, 1.08, .66), (.78, 1.12, .40), (.78, 1.14, -.44), (.43, 1.18, .44), (.43, 1.2, -.46)], "paint", W, .035, .05)
    t.box((.615, .86, .64), (.24, .26, .04), "dark", DARK, .012, rot=(-22, 22, 0))
    for r in (45, -45):
        for o in (-.07, .0, .07):
            t.box((.62 + o, .86, .658), (.016, .24, .014), "metal", STEEL, .002, rot=(-22, 22, r))
    t.box((.62, .55, .70), (.20, .10, .05), "metal", GUN, .01, rot=(16, 22, 0))
    t.ball((.58, .55, .745), .036, "glow", AMBER)
    t.ball((.67, .55, .708), .036, "glow", ICE)
    t.cyl((.36, .40, -.56), (.40, .28, -.76), .13, .15, 12, "metal", GUN, hole=.7)
    t.ball((.395, .295, -.72), .10, "glow", FIRE)
    t.bolts([(.50, 1.2, .3), (.72, 1.13, .3), (.50, 1.2, -.34), (.72, 1.14, -.34)], .022)
    t.mirror = False
    P["torso"] = (t, None, (0, 1.46, 0))
    h = Mesh(235)
    h.hull([(-.47, -.02, .0), (.47, -.02, .0), (-.47, .05, .02), (.47, .05, .02), (-.44, -.54, .10), (.44, -.54, .10), (-.44, -.54, .17), (.44, -.54, .17), (-.45, -.24, .20), (.45, -.24, .20)], "paint", shade(W, 1.06), .02, .035)
    h.box((0, -.30, .195), (.40, .10, .02), "hazard", W, .005)
    P["hatch"] = (h, "torso", (0, 1.07, .66))
    for s, n in ((1, "l"), (-1, "r")):
        p = Mesh(239)
        p.hull([(s * x, y, z) for x, y, z in ((-.18, .26, .32), (-.18, .26, -.32), (.24, .26, .28), (.24, .26, -.28), (.42, .02, .32), (.42, .02, -.32), (.40, -.22, .26), (.40, -.22, -.26), (-.04, -.18, .35), (-.04, -.18, -.35))], "paint", W, .035, .05)
        p.box((s * .14, .03, .338), (.28, .16, .025), "hazard", W, .008, rot=(-6, s * 10, 0))
        P["pad_" + n] = (p, "torso", (s * 1.02, .86, 0))
        a = Mesh(241)
        _arm(a, s, .42)
        x = s * .10
        a.hull([(x + e * .17, y, z) for e in (-1, 1) for y, z in ((-.42, -.12), (-.42, .22), (-.98, -.02), (-1.0, .36), (-.70, .40), (-.80, -.12))], "paint", W, .03, .045)
        a.box((x + s * .19, -.72, .14), (.07, .36, .26), "paint", shade(W, 1.05), .015, .025)
        a.cyl((x, -.98, .18), (x, -1.10, .22), .13, .11, 10, "metal", GUN, .01)
        for e, z in ((-.11, .30), (.0, .36), (.11, .30), (.0, .10)):
            back = z < .2
            q = -1 if back else 1
            k0, k1, k2 = Vector((x + e * .8, -1.10, .22 + (z - .22) * .6)), Vector((x + e * 1.35, -1.24, .22 + q * .20)), Vector((x + e * 1.0, -1.44, .22 + q * .12))
            a.cyl(k0, k1, .042, .04, 7, "metal", STEEL)
            a.ball(k1, .052, "metal", GUN)
            a.cyl(k1, k2, .042, .010, 7, "metal", STEEL)
        P["arm_" + n] = (a, "torso", (s * 1.04, .74, .02))
    i = 0
    for sx in (1, -1):
        for far in (False, True):
            u = Mesh(237)
            k = .82 if far else 1.0
            u.cyl((0, -.06, 0), (0, .03, 0), .20 * k, .19 * k, 16, "metal", GUN, .01)
            u.hull([(x * k, y * k, z * k) for x in (-.20, .20) for y, z in ((.02, -.24), (.02, .16), (.24, .10), (.30, -.04), (.28, -.22))], "paint", shade(W, 1.05), .025, .035)
            for x in (-.09, .09):
                u.cyl((x * k, .16 * k, .10 * k), (x * k, .20 * k, .30 * k), .058 * k, .05 * k, 10, "metal", GUN, .006)
                u.cyl((x * k, .195 * k, .28 * k), (x * k, .30 * k, .78 * k), .035 * k, .033 * k, 9, "metal", STEEL, hole=.55)
            P["turret_%d" % i] = (u, ("pad_l" if sx > 0 else "pad_r") if far else "torso", (sx * .16, .34, 0) if far else (sx * .55, 1.24, -.14))
            i += 1
    i = 0
    for sx in (1, -1):
        for sz in (1, -1):
            a = Mesh(243)
            a.cyl((0, 0, -.15), (0, 0, .15), .20, None, 14, "metal", GUN, .015)
            k = Vector((sx * .54, .26, sz * .40))
            a.cyl((sx * .04, .0, sz * .04), k, .10, .09, 8, "metal", GUN)
            d = k.normalized()
            side = Vector((0, 1, 0)).cross(d).normalized()
            top = d.cross(side).normalized()
            a.hull([d * u + side * v + top * w for u in (.18, .58) for v in (-.11, .11) for w in (-.09, .12)], "paint", W, .025, .035)
            a.cyl(k - side * .16, k + side * .16, .16, None, 14, "metal", STEEL, .015)
            out = Vector((sx * .74, 0, sz * .67)).normalized()
            f = k + out * .20
            ax = Vector((0, 1, 0)).cross(out).normalized()
            a.hull([Vector((k.x, 0, k.z)) + ax * e * w + out * o + Vector((0, y, 0)) for e in (-1, 1) for w, o, y in ((.14, -.08, .30), (.14, .16, .40), (.19, .24, -.10), (.19, -.04, -.20), (.23, .32, -.72), (.23, .02, -.74))], "paint", W, .035, .05)
            a.box((f.x + out.x * .07, .12, f.z + out.z * .07), (.20, .10, .03), "hazard", W, .006, rot=(0, math.degrees(math.atan2(out.x, out.z)), 0))
            a.cyl((f.x, -.62, f.z), (f.x, -1.12, f.z), .10, .11, 9, "metal", GUN)
            for r in (-46, 0, 46, 180):
                q = Matrix.Rotation(math.radians(r), 3, "Y") @ out
                a.box((f.x + q.x * .22, -1.21, f.z + q.z * .22), (.20, .20, .36), "paint", shade(W, .92), .02, taper=(.75, .4), shift=(0, -.06), rot=(0, math.degrees(math.atan2(q.x, q.z)), 0))
            P["leg_%d" % i] = (a, "body", (sx * .30, 1.32, sz * .26))
            i += 1
    return P
