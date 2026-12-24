"""Swarm enemies and bosses of the comic look. Run through build.py."""
from kit import *

RUST = (0.50, 0.36, 0.25)
GREY = (0.50, 0.50, 0.45)
WARM = (0.62, 0.42, 0.29)
RED = (1.0, 0.16, 0.10)
AMBER = (1.0, 0.55, 0.12)
W = (1, 1, 1)


def leg(m, part, hip, knee, foot, r=0.07, armour=W, claw=True):
    """One rigid mirrored leg; part is the odd index of the pair (left), right gets +1."""
    m.part, m.mirror = part, True
    h, k, f = Vector(hip), Vector(knee), Vector(foot)
    m.ball(h, r * 1.35, "dark", GUN)
    m.cyl(h, k, r * 0.8, r * 0.95, 6, "metal", GUN)
    up = Vector((0, 1, 0))
    d = (k - h).normalized()
    side = d.cross(up).normalized()
    n = side.cross(d).normalized()
    a, b = h.lerp(k, 0.18), h.lerp(k, 0.95)
    m.hull([a + side * s * r * 1.1 + n * t for s in (-1, 1) for t in (r * 0.2, r * 1.3)] + [b + side * s * r * 1.35 + n * t for s in (-1, 1) for t in (-r * 0.1, r * 1.5)], "paint", armour, 0.012, 0.0)
    m.ball(k, r * 1.25, "metal", STEEL)
    d = (f - k).normalized()
    side = d.cross(Vector((0, 0, 1))).normalized() if abs(d.z) < 0.9 else Vector((1, 0, 0))
    n = side.cross(d).normalized()
    mid = k.lerp(f, 0.55)
    m.hull([k + side * s * r * 1.15 + n * t * r * 1.15 for s in (-1, 1) for t in (-1, 1)] + [mid + side * s * r * 0.95 + n * t * r * 0.95 for s in (-1, 1) for t in (-1, 1)], "paint", armour, 0.012, 0.0)
    m.cyl(mid - d * 0.02, f, r * 0.62, r * (0.12 if claw else 0.6), 6, "metal", GUN)
    m.part, m.mirror = 0, False


def crawler():
    """Raptor Crawler: low beetle body, six claw legs, red eyes."""
    m = Mesh(3)
    m.hull([(-.2, .34, .5), (.2, .34, .5), (-.3, .36, .1), (.3, .36, .1), (-.17, .60, .42), (.17, .60, .42), (-.24, .70, .12), (.24, .70, .12)], "paint", W, .02, .025)
    m.hull([(-.32, .36, .08), (.32, .36, .08), (-.27, .36, -.55), (.27, .36, -.55), (-.27, .78, .0), (.27, .78, .0), (-.3, .80, -.3), (.3, .80, -.3), (-.12, .52, -.72), (.12, .52, -.72)], "paint", shade(W, .92), .022, .03)
    for z in (-.06, -.24, -.42):
        m.box((0, .80 - abs(z + .2) * .22, z), (.40, .07, .13), "paint", shade(W, 1.12), .014, taper=(.7, .8))
    m.box((0, .33, -.1), (.44, .1, .8), "dark", DARK, .01)
    m.mirror = True
    m.ball((.115, .50, .50), .062, "glow", RED)
    m.box((.115, .575, .5), (.15, .04, .1), "paint", shade(W, .8), .008, rot=(0, 0, -18))
    m.spike((.12, .36, .5), (-.05, -.13, .16), .035)
    m.mirror = False
    leg(m, 1, (.27, .44, .30), (.74, .80, .58), (.98, 0, .86), .066)
    leg(m, 3, (.30, .44, .0), (.86, .84, .0), (1.12, 0, .0), .066)
    leg(m, 5, (.27, .44, -.32), (.72, .80, -.62), (.94, 0, -.96), .066)
    return m


def biped_legs(m, hip, knee, ankle, r=.075, col=W, foot=1.0):
    """Parts 1/2 thighs, 3/4 shins including the feet."""
    H, K, A = Vector(hip), Vector(knee), Vector(ankle)
    m.mirror = True
    m.part = 1
    m.cyl(H - Vector((r * 1.2, 0, 0)), H + Vector((r * 1.3, 0, 0)), r * 1.25, None, 10, "metal", GUN)
    m.cyl(H, K, r * .7, None, 6, "dark", DARK)
    lo, hi = H.lerp(K, .92), H.lerp(K, .12)
    m.hull([hi + Vector((x * r * 1.25, 0, z * r * 1.5)) for x in (-1, 1) for z in (-1, 1)] + [lo + Vector((x * r * 1.05, 0, z * r * 1.3)) for x in (-1, 1) for z in (-1, 1)], "paint", col, .014, .02)
    m.part = 3
    m.cyl(K - Vector((r * 1.35, 0, 0)), K + Vector((r * 1.35, 0, 0)), r * .95, None, 10, "metal", STEEL)
    m.box(K + Vector((0, r * .3, r * 1.15)), (r * 2.2, r * 2.6, r * .7), "accent", W, .012)
    m.hull([K + Vector((x * r * 1.1, -r * .4, z * r * 1.1)) for x in (-1, 1) for z in (-1, 1)] + [K.lerp(A, .5) + Vector((x * r * 1.35, 0, z * r * 1.55)) for x in (-1, 1) for z in (-1, 1)] + [A + Vector((x * r * .9, r * .5, z * r)) for x in (-1, 1) for z in (-1, 1)], "paint", col, .014, .02)
    m.ball(A, r * .85, "metal", GUN)
    f = r * foot
    for x in (-.75, .75):
        m.box((A.x + x * f, f * .55, A.z + f * 1.7), (f * 1.15, f * 1.1, f * 2.3), "paint", shade(col, .9), .01, taper=(.75, .5), shift=(0, -f * .35))
    m.box((A.x, f * .55, A.z - f * 1.2), (f * 1.3, f * 1.1, f * 1.6), "paint", shade(col, .8), .01, taper=(.7, .6))
    m.box((A.x, f * 1.0, A.z + f * .1), (f * 1.9, f * 1.1, f * 1.9), "dark", GUN, .01)
    m.part, m.mirror = 0, False


def hopper(shield=False):
    """Scrap Hopper: slim biped, one red eye, blade arms. The bearer carries a scrap wall."""
    m = Mesh(5 if not shield else 6)
    biped_legs(m, (.17, .74, 0), (.21, .45, .14), (.21, .12, -.02), .07)
    m.box((0, .78, 0), (.26, .16, .22), "dark", GUN, .015)
    m.hull([(-.13, .86, .12), (.13, .86, .12), (-.13, .86, -.12), (.13, .86, -.12), (-.27, 1.2, .15), (.27, 1.2, .15), (-.25, 1.25, -.16), (.25, 1.25, -.16), (-.17, 1.02, .22), (.17, 1.02, .22)], "paint", W, .016, .022)
    m.box((0, 1.05, -.2), (.28, .28, .12), "metal", GUN, .014, .02)
    m.hull([(-.1, 1.24, .12), (.1, 1.24, .12), (-.1, 1.24, -.1), (.1, 1.24, -.1), (-.12, 1.38, .14), (.12, 1.38, .14), (-.08, 1.47, -.06), (.08, 1.47, -.06)], "paint", shade(W, 1.08), .014)
    m.cyl((0, 1.345, .12), (0, 1.345, .165), .062, .055, 10, "dark", DARK)
    m.ball((0, 1.345, .16), .045, "glow", RED)
    m.cyl((-.07, 1.4, -.06), (-.12, 1.68, -.1), .009, .005, 4, "metal", GUN)
    m.cyl((.07, 1.4, -.06), (.11, 1.62, -.1), .009, .005, 4, "metal", GUN)
    m.mirror, m.part = True, 5
    m.hull([(.25, 1.1, .13), (.25, 1.1, -.13), (.25, 1.3, .13), (.25, 1.3, -.13), (.42, 1.08, .1), (.42, 1.08, -.1), (.38, 1.27, .1), (.38, 1.27, -.1)], "paint", shade(W, 1.05), .015, .02)
    m.cyl((.33, 1.12, 0), (.42, .92, .02), .05, .05, 6, "metal", GUN)
    m.hull([(.36, .94, .08), (.36, .94, -.08), (.5, .94, .08), (.5, .94, -.08), (.40, .68, .16), (.40, .68, .02), (.5, .68, .16), (.5, .68, .02)], "paint", W, .014, .018)
    if not shield:
        m.hull([(.44, .74, .06), (.46, .74, .06), (.44, .74, .17), (.46, .74, .17), (.45, .22, .46), (.445, .3, .28), (.455, .3, .28)], "metal", (.72, .72, .72), .006)
    m.mirror, m.part = False, 0
    if shield:
        for s in (-1, 1):
            m.hull([(s * .02, .16, .62), (s * .02, .16, .56), (s * .66, .20, .44), (s * .66, .20, .38), (s * .02, 1.36, .56), (s * .02, 1.36, .50), (s * .60, 1.22, .38), (s * .60, 1.22, .32)], "accent", W, .02, .045)
            m.box((s * .34, 1.0, .5), (.52, .09, .05), "metal", STEEL, .01, rot=(0, s * 16, 0))
            m.box((s * .34, .5, .55), (.54, .09, .05), "metal", STEEL, .01, rot=(0, s * 16, 0))
            m.bolts([(s * .14, 1.0, .57), (s * .52, 1.0, .47), (s * .14, .5, .62), (s * .52, .5, .52)], .022, (0, 0, 1))
            m.cyl((s * .42, .8, .14), (s * .3, .8, .5), .035, None, 6, "metal", GUN)
        m.box((0, .78, .62), (.10, 1.3, .07), "hazard", W, .012)
    return m


def drone():
    """Scout Drone: white pod, red lens, four blade wings (parts 1-4)."""
    m = Mesh(7)
    m.hull([(-.17, .45, .28), (.17, .45, .28), (-.17, .72, .24), (.17, .72, .24), (-.2, .42, -.1), (.2, .42, -.1), (-.18, .78, -.1), (.18, .78, -.1), (-.06, .5, -.42), (.06, .5, -.42), (-.06, .64, -.42), (.06, .64, -.42)], "paint", W, .035, .03)
    m.cyl((0, .58, .24), (0, .58, .32), .125, .11, 12, "dark", DARK)
    m.ball((0, .58, .31), .085, "glow", RED)
    m.ball((0, .41, .12), .05, "glow", RED)
    m.cyl((.06, .76, -.1), (.12, .98, -.2), .01, .006, 4, "metal", GUN)
    m.mirror = True
    m.cyl((.12, .44, .02), (.2, .3, .08), .04, None, 6, "metal", GUN)
    m.cyl((.2, .3, .0), (.2, .24, .34), .045, .03, 8, "metal", GUN, hole=.6)
    m.part = 1
    m.hull([(.16, .74, .02), (.16, .755, .02), (.5, .82, .2), (.5, .835, .2), (.95, .90, .20), (.95, .905, .20), (.9, .89, .04), (.5, .81, .0), (.5, .825, .0)], "metal", (.80, .80, .80), .004)
    m.part = 3
    m.hull([(.16, .70, -.08), (.16, .715, -.08), (.5, .74, -.06), (.5, .755, -.06), (.88, .78, -.3), (.88, .785, -.3), (.78, .77, -.4), (.45, .73, -.24), (.45, .745, -.24)], "metal", (.74, .74, .75), .004)
    m.part, m.mirror = 0, False
    return m


def scorcher():
    """Scorcher Walker: broad biped with flame arms and chimneys."""
    m = Mesh(9)
    biped_legs(m, (.24, .62, 0), (.29, .37, .12), (.29, .12, -.02), .095, W, 1.0)
    m.box((0, .66, 0), (.36, .18, .3), "dark", GUN, .02)
    m.hull([(-.24, .74, .2), (.24, .74, .2), (-.24, .74, -.22), (.24, .74, -.22), (-.34, .94, .28), (.34, .94, .28), (-.33, 1.28, .14), (.33, 1.28, .14), (-.3, 1.3, -.26), (.3, 1.3, -.26), (-.34, .94, -.28), (.34, .94, -.28)], "paint", W, .022, .032)
    m.hull([(-.11, 1.19, .205), (.11, 1.19, .205), (0, 1.03, .27), (-.11, 1.19, .18), (.11, 1.19, .18), (0, 1.03, .24)], "glow", AMBER, .004)
    m.box((0, 1.30, -.04), (.3, .08, .3), "accent", W, .015, .02)
    for x in (-.17, .17):
        m.cyl((x, 1.26, -.16), (x, 1.52, -.18), .055, .06, 8, "metal", WARM, hole=.7)
        m.ball((x, 1.50, -.18), .042, "glow", AMBER)
    m.mirror = True
    m.ball((.12, .86, .245), .035, "glow", RED)
    m.part = 5
    m.hull([(.33, 1.0, .17), (.33, 1.0, -.17), (.33, 1.34, .15), (.33, 1.34, -.15), (.58, .98, .15), (.58, .98, -.15), (.5, 1.3, .12), (.5, 1.3, -.12)], "accent", W, .02, .03)
    m.cyl((.45, 1.02, 0), (.5, .82, .04), .06, None, 8, "metal", GUN)
    m.hull([(.4, .88, -.12), (.6, .88, -.12), (.4, .7, -.12), (.6, .7, -.12), (.42, .86, .24), (.58, .86, .24), (.42, .68, .24), (.58, .68, .24)], "paint", W, .016, .025)
    m.cyl((.5, .77, .22), (.5, .77, .52), .055, .05, 8, "metal", WARM)
    m.cyl((.5, .77, .48), (.5, .77, .62), .075, .075, 8, "metal", (.68, .45, .22), hole=.7)
    m.ball((.5, .77, .61), .045, "glow", AMBER)
    m.part, m.mirror = 0, False
    return m


def quad_base(m, scale=1.0, y=.46):
    for part, z in ((1, .24), (3, -.24)):
        s = 1 if z > 0 else -1
        leg(m, part, (.2 * scale, y, z), (.66 * scale, y + .26, z + s * .38), (.88 * scale, 0, z + s * .60), .085, W, claw=True)


def quadcannon():
    """Quad Cannon Mech: turret on four legs, two twin guns."""
    m = Mesh(11)
    quad_base(m)
    m.cyl((0, .36, 0), (0, .56, 0), .24, .26, 10, "metal", GUN, .015)
    m.hull([(-.26, .58, .34), (.26, .58, .34), (-.28, .58, -.32), (.28, .58, -.32), (-.24, .78, .38), (.24, .78, .38), (-.2, 1.02, .08), (.2, 1.02, .08), (-.2, 1.0, -.26), (.2, 1.0, -.26)], "paint", W, .022, .03)
    m.box((0, 1.05, -.08), (.2, .07, .2), "accent", W, .012)
    m.mirror = True
    m.ball((.09, .67, .37), .04, "glow", RED)
    m.box((.40, .84, -.02), (.22, .24, .34), "paint", shade(W, .95), .018, .025)
    m.ball((.4, .985, .04), .035, "glow", RED)
    for x, y in ((.34, .79), (.46, .79), (.34, .90), (.46, .90)):
        m.cyl((x, y, .14), (x, y, .72), .026, .024, 6, "metal", GUN)
        m.cyl((x, y, .68), (x, y, .80), .036, .036, 6, "metal", STEEL, hole=.6)
    m.cyl((.12, 1.0, -.2), (.16, 1.42, -.26), .009, .005, 4, "metal", GUN)
    m.mirror = False
    return m


def mortar():
    """Mortar Crawler: spider with two tubes; also hauls the event crate."""
    m = Mesh(13)
    for part, hip, knee, foot in ((1, (.28, .44, .28), (.72, .72, .55), (.95, 0, .82)), (3, (.32, .44, -.02), (.84, .76, -.02), (1.08, 0, -.02)), (5, (.28, .44, -.32), (.7, .72, -.6), (.92, 0, -.9))):
        leg(m, part, hip, knee, foot, .08)
    m.hull([(-.26, .34, .46), (.26, .34, .46), (-.34, .34, -.46), (.34, .34, -.46), (-.2, .56, .54), (.2, .56, .54), (-.3, .82, .1), (.3, .82, .1), (-.3, .84, -.4), (.3, .84, -.4)], "paint", W, .024, .034)
    m.mirror = True
    m.ball((.11, .52, .53), .05, "glow", RED)
    m.spike((.1, .36, .5), (-.02, -.14, .12), .04)
    m.cyl((.17, .76, -.24), (.19, 1.22, .06), .125, .115, 12, "metal", GREY, hole=.72)
    m.cyl((.182, 1.07, -.035), (.186, 1.14, .01), .135, .135, 12, "metal", STEEL)
    m.box((.2, .8, -.3), (.24, .2, .28), "paint", shade(W, .9), .016)
    m.mirror = False
    return m


def beast():
    """Armoured ram: segmented back, dozer skull, short thick legs."""
    m = Mesh(15)
    for i, (z, w, h) in enumerate(((.42, .30, .60), (.18, .36, .72), (-.08, .38, .76), (-.34, .34, .70), (-.58, .26, .56))):
        m.hull([(s * w, .22, z + d) for s in (-1, 1) for d in (-.15, .13)] + [(s * w * 1.02, h * .66, z + d) for s in (-1, 1) for d in (-.17, .12)] + [(s * w * .45, h, z + d - .04) for s in (-1, 1) for d in (-.15, .1)], "paint", shade(W, 1.0 if i % 2 else .88), .02, .025)
        m.spike((0, h - .03, z - .06), (0, .17, -.08), .05)
        m.mirror = True
        m.spike((w * .7, h * .84, z - .04), (.09, .12, -.06), .038)
        m.mirror = False
    m.hull([(-.22, .16, .56), (.22, .16, .56), (-.25, .5, .56), (.25, .5, .56), (-.36, .1, .86), (.36, .1, .86), (-.3, .46, .84), (.3, .46, .84), (-.14, .24, .98), (.14, .24, .98)], "accent", W, .024, .035)
    m.box((0, .13, .92), (.74, .1, .08), "hazard", W, .012)
    m.mirror = True
    m.ball((.17, .44, .84), .045, "glow", RED)
    m.spike((.24, .3, .9), (.05, .05, .26), .05)
    m.mirror = False
    for part, z in ((1, .30), (3, -.40)):
        leg(m, part, (.28, .38, z), (.50, .36, z + .10), (.52, 0, z + .04), .105, W, claw=False)
    m.box((0, .4, -.76), (.2, .16, .2), "metal", GUN, .02)
    return m


def bomb():
    """Glowing tank on the back of a crawler."""
    m = Mesh(17)
    m.ball((0, 0, 0), .27, "glow", (1.0, .22, .08), 2, (1, .9, 1.1))
    for r in ((0, 0, 0), (0, 90, 0)):
        q = Euler([math.radians(a) for a in r]).to_matrix()
        for i in range(10):
            a, b = math.tau * i / 10, math.tau * (i + 1) / 10
            pa, pb = (q @ Vector((math.cos(t) * .30, math.sin(t) * .275, 0)) for t in (a, b))
            m.cyl(pa, pb, .032, None, 5, "metal", GUN)
    m.cyl((0, .24, 0), (0, .33, 0), .09, .07, 8, "metal", STEEL)
    return m


# -- bosses: separate nodes, animated in enemy_swarm_3d.gd ------------------------------------
def goliath():
    """Titan harvester: rusty biped, spiked shoulders, gatling arm, claw arm, furnace."""
    P = {}
    t = Mesh(21)
    t.box((0, .02, 0), (.7, .42, .58), "paint", shade(W, .8), .03, .04, taper=(1.15, 1.1))
    t.cyl((0, .2, 0), (0, .5, 0), .3, .34, 12, "dark", GUN)
    t.hull([(-.42, .46, .42), (.42, .46, .42), (-.46, .46, -.4), (.46, .46, -.4), (-.72, .98, .5), (.72, .98, .5), (-.74, 1.0, -.46), (.74, 1.0, -.46), (-.5, 1.42, .3), (.5, 1.42, .3), (-.52, 1.5, -.4), (.52, 1.5, -.4)], "paint", W, .04, .055)
    t.hull([(-.2, .62, .52), (.2, .62, .52), (-.27, .98, .74), (.27, .98, .74), (-.23, 1.42, .52), (.23, 1.42, .52), (-.25, .7, .3), (.25, .7, .3), (-.25, 1.45, .2), (.25, 1.45, .2)], "paint", shade(W, 1.1), .03, .04)
    t.cyl((0, .92, .66), (0, .92, .80), .17, .15, 14, "dark", DARK, .015)
    t.ball((0, .92, .775), .125, "glow", (1, .42, .08), 2)
    t.box((0, 1.47, .0), (.46, .1, .46), "glow", (1, .38, .06), .02)
    for x in (-.12, 0, .12):
        t.box((x, 1.53, .0), (.03, .05, .5), "dark", DARK, .005)
    t.mirror = True
    t.box((.46, 1.0, .52), (.26, .15, .08), "dark", DARK, .015)
    t.ball((.40, 1.0, .555), .05, "glow", AMBER)
    t.ball((.52, 1.0, .545), .05, "glow", AMBER)
    t.cyl((.34, 1.4, -.24), (.35, 1.9, -.3), .085, .095, 10, "metal", WARM, hole=.7)
    t.ball((.35, 1.86, -.3), .07, "glow", AMBER)
    for i in range(3):
        t.spike((.3 + i * .13, 1.42 - i * .07, .3), (.02, .2, .05), .042, (.62, .22, .15))
        t.spike((.32 + i * .13, 1.44 - i * .07, .1), (.03, .21, 0), .042, (.62, .22, .15))
    t.tube([(.2, .6, .5), (.34, .46, .62), (.5, .5, .5), (.52, .66, .4)], .05)
    t.cyl((.55, 1.45, -.2), (.7, 1.72, -.26), .07, None, 8, "metal", GUN)
    t.box((.78, 1.92, -.16), (.44, .42, .56), "paint", W, .035, .05)
    for a in range(3):
        for b in range(3):
            t.cyl((.66 + a * .12, 1.80 + b * .12, .1), (.66 + a * .12, 1.80 + b * .12, .14), .046, None, 8, "dark", DARK)
            t.cyl((.66 + a * .12, 1.80 + b * .12, .12), (.66 + a * .12, 1.80 + b * .12, .19), .036, .01, 8, "accent", W)
    t.mirror = False
    P["torso"] = (t, None, (0, 1.86, 0))
    for s, n in ((1, "l"), (-1, "r")):
        a = Mesh(23)
        a.hull([(s * x, y, z) for x, y, z in ((-.18, .30, .36), (-.18, .30, -.36), (.16, .36, .32), (.16, .36, -.32), (.42, .10, .34), (.42, .10, -.34), (.46, -.26, .3), (.46, -.26, -.3), (-.05, -.16, .4), (-.05, -.16, -.4))], "paint", W, .035, .05)
        for p, d in (((.12, .34, .12), (.05, .34, .05)), ((.36, .18, .0), (.26, .24, 0)), ((.42, -.04, .2), (.32, .06, .1)), ((.1, .32, -.2), (.03, .28, -.1)), ((.2, .12, .34), (.1, .1, .26))):
            a.spike((s * p[0], p[1], p[2]), (s * d[0], d[1], d[2]), .085)
        P["pad_" + n] = (a, "torso", (s * .92, 1.18, 0))
        b = Mesh(25)
        b.ball((0, 0, 0), .2, "metal", GUN, 2)
        b.cyl((0, 0, 0), (s * .1, -.5, .04), .14, .13, 8, "metal", GUN)
        b.hull([(s * .1 + x * .17, -.18, z * .18) for x in (-1, 1) for z in (-1, 1)] + [(s * .12 + x * .15, -.5, .04 + z * .17) for x in (-1, 1) for z in (-1, 1)], "paint", shade(W, .92), .025, .035)
        P["arm_" + n] = (b, "torso", (s * .90, 1.02, 0))
    g = Mesh(27)
    g.ball((0, 0, 0), .19, "metal", STEEL, 2)
    g.box((0, -.04, .3), (.40, .42, .66), "paint", W, .035, .05)
    g.box((0, .22, .28), (.18, .12, .24), "accent", W, .02)
    g.ball((0, .24, .41), .045, "glow", AMBER)
    g.cyl((0, -.04, .6), (0, -.04, .78), .2, .19, 14, "metal", GUN, .015)
    g.cyl((0, -.28, .2), (0, -.28, .5), .14, None, 12, "metal", GUN, .015)
    P["gun"] = (g, "arm_r", (-.12, -.58, .06))
    r = Mesh(29)
    for i in range(6):
        x, y = math.cos(math.tau * i / 6) * .115, math.sin(math.tau * i / 6) * .115
        r.cyl((x, y, 0), (x, y, .86), .045, .042, 7, "metal", STEEL, hole=.55)
    for z in (.3, .72):
        r.cyl((0, 0, z), (0, 0, z + .07), .19, None, 14, "metal", GUN, .01)
    P["barrels"] = (r, "gun", (0, -.04, .78))
    c = Mesh(31)
    c.ball((0, 0, 0), .18, "metal", STEEL, 2)
    c.hull([(-.17, -.02, .18), (.17, -.02, .18), (-.17, -.02, -.18), (.17, -.02, -.18), (-.2, -.5, .2), (.2, -.5, .2), (-.2, -.5, -.16), (.2, -.5, -.16)], "paint", W, .03, .045)
    c.box((.22, -.36, .04), (.14, .44, .22), "metal", GUN, .02)
    for z in (-.02, .1):
        c.cyl((.22, -.5, z), (.22, -.92, z + .02), .045, None, 8, "metal", STEEL, hole=.6)
    c.box((0, -.6, .02), (.3, .16, .26), "dark", GUN, .02)
    for x, z, dx in ((-.12, .1, -.02), (0, .14, 0), (.12, .1, .02), (0, -.12, 0)):
        c.cyl((x, -.64, z), (x + dx, -.82, z * 1.7), .045, .04, 6, "metal", GUN)
        c.cyl((x + dx, -.82, z * 1.7), (x + dx, -1.02, z * 1.1), .042, .008, 6, "metal", STEEL)
    P["claw"] = (c, "arm_l", (.12, -.56, .04))
    for s, n in ((1, "l"), (-1, "r")):
        a = Mesh(33)
        a.cyl((-.2, 0, 0), (.2, 0, 0), .21, None, 12, "metal", GUN, .02)
        a.hull([(x * .21, .06, z * .25) for x in (-1, 1) for z in (-1, 1)] + [(x * .24 + s * .04, -.58, .2 + z * .23) for x in (-1, 1) for z in (-1, 1)], "paint", W, .035, .05)
        a.box((s * .1, -.24, .34), (.2, .2, .05), "hazard", W, .01, rot=(-16, 0, 0))
        P["thigh_" + n] = (a, "torso", (s * .42, -.08, 0))
        b = Mesh(35)
        b.cyl((-.25, 0, 0), (.25, 0, 0), .19, None, 12, "metal", STEEL, .02)
        b.hull([(x * .26, y, z) for x in (-1, 1) for y, z in ((.24, .2), (.18, .34), (-.2, .34), (-.24, .16))], "accent", W, .03, .045)
        for x, y in ((-.14, .1), (.14, .1), (0, -.08)):
            b.spike((x, y, .33), (0, .02, .17), .055)
        b.hull([(x * .2, -.18, z * .18 - .02) for x in (-1, 1) for z in (-1, 1)] + [(x * .29, -.6, -.08 + z * .27) for x in (-1, 1) for z in (-1, 1)] + [(x * .24, -.86, -.12 + z * .22) for x in (-1, 1) for z in (-1, 1)], "paint", shade(W, .95), .035, .05)
        b.ball((0, -.94, -.12), .16, "metal", GUN, 2)
        for x in (-.2, 0, .2):
            b.box((x, -1.08, .22), (.18, .2, .46), "paint", shade(W, .88), .02, taper=(.8, .5), shift=(0, -.08))
        b.box((0, -1.08, -.38), (.36, .2, .3), "paint", shade(W, .8), .02, taper=(.8, .55))
        P["shin_" + n] = (b, "thigh_" + n, (s * .04, -.60, .22))
    return P


def apocalypse():
    """Four-legged juggernaut: orange-red hull, orbital laser eye, twin gatlings, rocket pods."""
    P = {"body": (_hub(), None, (0, 0, 0))}
    t = Mesh(41)
    t.box((0, .0, 0), (.62, .42, .6), "paint", shade(W, .85), .03, .045)
    t.cyl((0, .18, 0), (0, .44, 0), .34, .38, 14, "dark", GUN)
    t.hull([(-.56, .42, .5), (.56, .42, .5), (-.6, .42, -.5), (.6, .42, -.5), (-.78, .78, .56), (.78, .78, .56), (-.8, .8, -.56), (.8, .8, -.56), (-.5, 1.2, .3), (.5, 1.2, .3), (-.55, 1.26, -.42), (.55, 1.26, -.42)], "paint", W, .045, .06)
    t.hull([(-.3, .42, .54), (.3, .42, .54), (-.36, .74, .84), (.36, .74, .84), (-.24, 1.12, .6), (.24, 1.12, .6), (-.34, .5, .3), (.34, .5, .3), (-.3, 1.24, .2), (.3, 1.24, .2)], "paint", shade(W, 1.12), .03, .045)
    t.cyl((0, .76, .72), (0, .76, .94), .24, .22, 16, "metal", GUN, .02)
    t.cyl((0, .76, .92), (0, .76, .99), .19, .18, 16, "metal", STEEL, .01)
    t.ball((0, .76, .94), .155, "glow", (1, .32, .06), 2)
    t.box((0, 1.28, .02), (.42, .14, .5), "paint", shade(W, 1.05), .025, .04)
    t.box((0, 1.27, .28), (.3, .06, .03), "glow", AMBER, .008)
    t.mirror = True
    t.box((.26, .52, .72), (.18, .18, .1), "dark", DARK, .015)
    for a in range(2):
        for b in range(2):
            t.ball((.22 + a * .08, .48 + b * .08, .77), .028, "glow", RED)
    t.cyl((.34, 1.2, -.34), (.34, 1.72, -.4), .08, .08, 10, "metal", GUN, hole=.7)
    for y in (1.36, 1.46, 1.56):
        t.cyl((.34, y, -.36), (.34, y + .03, -.36), .1, None, 10, "metal", WARM)
    t.cyl((.62, 1.16, -.1), (.8, 1.42, -.1), .09, None, 8, "metal", GUN)
    t.box((.90, 1.62, .0), (.54, .5, .72), "paint", W, .04, .055)
    t.box((.90, 1.62, .345), (.46, .42, .05), "metal", GUN, .01)
    for a in range(3):
        for b in range(3):
            t.cyl((.76 + a * .14, 1.48 + b * .14, .36), (.76 + a * .14, 1.48 + b * .14, .385), .055, None, 9, "dark", DARK)
            t.cyl((.76 + a * .14, 1.48 + b * .14, .37), (.76 + a * .14, 1.48 + b * .14, .45), .042, .012, 9, "accent", W)
    t.mirror = False
    P["torso"] = (t, None, (0, 1.42, 0))
    for s, n in ((1, "l"), (-1, "r")):
        a = Mesh(43)
        a.hull([(s * x, y, z) for x, y, z in ((-.16, .26, .3), (-.16, .26, -.3), (.2, .24, .28), (.2, .24, -.28), (.32, -.2, .3), (.32, -.2, -.3), (-.1, -.2, .32), (-.1, -.2, -.32))], "paint", W, .035, .05)
        a.cyl((s * .30, .02, -.08), (s * .34, .02, -.08), .1, None, 12, "metal", STEEL, .01)
        P["pad_" + n] = (a, "torso", (s * .98, .92, 0))
        b = Mesh(45)
        b.cyl((0, 0, 0), (s * .1, -.34, .06), .13, None, 8, "metal", GUN)
        b.box((s * .12, -.46, .3), (.36, .36, .76), "paint", W, .035, .05)
        b.box((s * .12, -.24, .2), (.18, .12, .3), "accent", W, .02)
        b.ball((s * .12, -.2, .36), .04, "glow", AMBER)
        b.cyl((s * .12, -.46, .64), (s * .12, -.46, .8), .18, .17, 14, "metal", GUN, .015)
        P["arm_" + n] = (b, "torso", (s * 1.02, .72, 0))
        r = Mesh(47)
        for i in range(5):
            x, y = math.cos(math.tau * i / 5) * .10, math.sin(math.tau * i / 5) * .10
            r.cyl((x, y, 0), (x, y, .78), .043, .04, 7, "metal", STEEL, hole=.55)
        for z in (.26, .62):
            r.cyl((0, 0, z), (0, 0, z + .07), .165, None, 14, "metal", GUN, .01)
        P["barrels_" + n] = (r, "arm_" + n, (s * .12, -.46, .8))
    i = 0
    for sx in (1, -1):
        for sz in (1, -1):
            a = Mesh(49)
            a.ball((0, 0, 0), .2, "metal", GUN, 2)
            a.cyl((0, 0, 0), (sx * .42, .12, sz * .30), .13, None, 8, "metal", GUN)
            k = Vector((sx * .44, .12, sz * .32))
            a.ball(k, .2, "metal", STEEL, 2)
            a.hull([(k.x + x * .2, y, k.z + z) for x in (-1, 1) for y, z in ((.24, sz * .02), (.16, sz * .28), (-.5, sz * .5), (-.5, sz * .12), (-.1, -sz * .16))] + [(k.x + x * .27, -.62, k.z + sz * z) for x in (-1, 1) for z in (.1, .56)], "paint", W, .035, .055)
            a.cyl((k.x, -.5, k.z + sz * .3), (k.x, -1.12, k.z + sz * .28), .13, .12, 8, "metal", GUN)
            for x in (-.17, .17):
                a.box((k.x + x, -1.2, k.z + sz * .28 + .22), (.26, .22, .44), "paint", shade(W, .85), .02, taper=(.8, .5), shift=(0, -.08))
            a.box((k.x, -1.2, k.z + sz * .28 - .2), (.4, .22, .36), "paint", shade(W, .8), .02, taper=(.8, .55))
            P["leg_%d" % i] = (a, "body", (sx * .34, 1.32, sz * .26))
            i += 1
    return P


def _hub():
    m = Mesh(51)
    m.box((0, 1.3, 0), (.74, .26, .7), "dark", GUN, .03, .04)
    return m
