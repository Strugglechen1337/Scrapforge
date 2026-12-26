"""Tesla coil, cryo thrower, mine layer, disc launcher and the four newer support modules. Run through build.py.

Weapons are modelled with the muzzle towards +z and turned round at the end, like the ones in mechs.py."""
from arsenal import BORE, BRASS, _plate
from kit import *
from mechs import W, _flip

ICE = (.35, .85, 1.0)
VOLT = (.30, .75, 1.0)
AMBER = (1.0, .48, .10)
COPPER = (.70, .36, .16)
WHITE = (.62, .66, .68)


def _torus(m, c, r, thick, cls="metal", col=STEEL, n=20, sides=8):
    """Ring lying flat round a point."""
    m.tube([(c[0] + math.cos(math.tau * i / n) * r, c[1], c[2] + math.sin(math.tau * i / n) * r) for i in range(n + 1)], thick, sides, cls, col)


def tesla_coil():
    """Stands upright on the back: transformer, copper winding, two rings and a glowing head."""
    m = Mesh(201)
    m.box((0, .05, 0), (.26, .10, .24), "paint", W, .016, .014)
    m.box((0, .11, 0), (.20, .03, .18), "metal", GUN, .008)
    m.bolts([(x, .105, z) for x in (-.105, .105) for z in (-.095, .095)], .012)
    for s in (-1, 1):
        m.box((s * .138, .05, 0), (.02, .06, .15), "dark", DARK, .004)
        for i in range(4):
            m.box((s * .149, .05, -.054 + i * .036), (.008, .05, .012), "metal", STEEL, .002)
    m.cyl((0, .12, 0), (0, .52, 0), .046, .038, 14, "dark", GUN)
    for i in range(15):
        y = .145 + i * .024
        _torus(m, (0, y, 0), .056 - i * .0006, .0105, "metal", shade(COPPER, .9 + .2 * (i % 2)), 10, 5)
    m.cyl((0, .505, 0), (0, .535, 0), .072, .06, 14, "metal", STEEL, .005)
    _torus(m, (0, .565, 0), .125, .032, "metal", (.52, .53, .55), 24)
    _torus(m, (0, .565, 0), .088, .010, "glow", VOLT, 20)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        m.cyl((0, .55, 0), (math.cos(a) * .12, .565, math.sin(a) * .12), .011, None, 6, "metal", STEEL)
    m.cyl((0, .55, 0), (0, .63, 0), .026, .018, 10, "metal", GUN)
    m.ball((0, .665, 0), .050, "glow", VOLT, 2)
    # Two insulated leads from the transformer to the foot of the winding.
    for s in (-1, 1):
        m.tube([(s * .10, .11, .06), (s * .11, .19, .05), (s * .07, .22, .02)], .012, 7, "dark", DARK)
        m.cyl((s * .09, .12, -.07), (s * .09, .20, -.07), .02, .014, 9, "paint", WHITE)
    m.box((0, .05, .123), (.12, .04, .008), "hazard", W, .002)
    return _flip(m)


def cryo():
    m = Mesh(203)
    _plate(m)
    m.hull([(x, y, z) for x in (-.07, .07) for y, z in ((-.07, -.09), (.07, -.09), (.09, -.03), (.08, .14), (-.06, .14))], "paint", W, .014, .016)
    # Two frosted tanks on top, one on the side.
    for s in (-1, 1):
        m.cyl((s * .052, .125, -.10), (s * .052, .125, .11), .045, None, 14, "paint", WHITE, .010)
        m.cyl((s * .052, .125, .11), (s * .052, .125, .135), .036, .018, 12, "metal", STEEL)
        for z in (-.07, .0, .07):
            m.cyl((s * .052, .125, z), (s * .052, .125, z + .010), .047, None, 14, "metal", GUN)
        m.cyl((s * .052, .125, .02), (s * .052, .125, .045), .0465, None, 14, "glow", ICE)
        m.tube([(s * .052, .125, .13), (s * .06, .11, .18), (s * .05, .05, .20)], .011, 7, "metal", COPPER)
    # Barrel with cooling fins, a bell at the end and the cold light inside.
    m.cyl((0, 0, .13), (0, 0, .44), .040, .040, 14, "metal", GUN)
    for i in range(8):
        m.cyl((0, 0, .17 + i * .030), (0, 0, .178 + i * .030), .066 - i * .0012, None, 14, "metal", (.50, .53, .56))
    m.cyl((0, 0, .42), (0, 0, .47), .050, .056, 16, "metal", STEEL, .005)
    m.cyl((0, 0, .47), (0, 0, .58), .056, .092, 16, "metal", (.48, .51, .54), .005, hole=.78)
    m.cyl((0, 0, .49), (0, 0, .515), .046, None, 14, "glow", ICE)
    for i in range(6):
        a = math.tau * i / 6
        m.spike((math.cos(a) * .083, math.sin(a) * .083, .545), (math.cos(a) * .018, math.sin(a) * .018, .075), .013, (.72, .86, .94))
    m.box((.076, .0, .02), (.012, .03, .14), "accent", W, .003)
    m.tube([(-.06, -.07, -.06), (-.09, -.10, .02), (-.05, -.07, .15), (0, -.045, .20)], .014, 7, "dark", GUN)
    return _flip(m)


def mine():
    """Lies on the ground: a squat drum with six pressure horns and a red eye."""
    m = Mesh(205)
    m.cyl((0, .0, 0), (0, .05, 0), .20, .19, 16, "metal", GUN, .010)
    m.cyl((0, .05, 0), (0, .11, 0), .185, .125, 16, "paint", (.36, .33, .24), .010, .012)
    m.cyl((0, .105, 0), (0, .13, 0), .095, .085, 14, "metal", STEEL, .005)
    m.ball((0, .135, 0), .052, "glow", (1.0, .16, .08), 2, (1, .7, 1))
    for i in range(6):
        a = math.tau * i / 6
        c, s = math.cos(a), math.sin(a)
        m.cyl((c * .15, .08, s * .15), (c * .20, .13, s * .20), .017, .011, 8, "metal", BRASS)
        m.box((c * .195, .024, s * .195), (.045, .03, .045), "hazard", W, .005, rot=(0, -math.degrees(a), 0))
    return m


def mine_rack():
    """Drum magazine at the hips with three mines on show and a chute."""
    m = Mesh(207)
    m.box((0, .06, 0), (.34, .05, .16), "metal", GUN, .012)
    m.bolts([(x, .088, .0) for x in (-.14, .14)], .014)
    for s in (-1, 1):
        m.hull([(s * x, y, z) for x in (.145, .175) for y, z in ((.08, -.08), (.08, .08), (-.17, .10), (-.17, -.04))], "paint", W, .008, .012)
    for i in range(3):
        y = .012 - i * .062
        m.cyl((0, y, .03), (0, y + .042, .03), .125, .115, 16, "paint", (.36, .33, .24), .006)
        m.cyl((0, y - .006, .03), (0, y + .004, .03), .130, None, 16, "metal", STEEL)
        m.ball((0, y + .022, .150), .017, "glow", (1.0, .16, .08), 1)
    m.box((0, -.185, .05), (.30, .03, .22), "metal", STEEL, .008)
    m.box((0, -.198, .15), (.24, .022, .05), "hazard", W, .004)
    return _flip(m)


def disc_launcher():
    m = Mesh(209)
    _plate(m)
    m.box((0, 0, -.05), (.15, .15, .12), "metal", GUN, .014, .012)
    # Flat clamshell with an open front, the next blade shows between the halves.
    for s in (1, -1):
        m.hull([(x, s * y, z) for y in (.034, .070) for x, z in ((-.13, -.06), (.13, -.06), (.175, .06), (.175, .24), (.12, .36), (-.12, .36), (-.175, .24), (-.175, .06))], "paint", shade(W, 1.0 if s > 0 else .9), .010, .016)
    m.cyl((0, -.010, .24), (0, .010, .24), .165, None, 24, "metal", (.60, .60, .62))
    for i in range(16):
        a = math.tau * i / 16
        c, s = math.cos(a), math.sin(a)
        m.hull([(c * .160 - s * w, y, .24 + s * .160 + c * w) for w in (-.02, .02) for y in (-.007, .007)] + [(c * .200 + s * .012, 0, .24 + s * .200 - c * .012)], "metal", (.70, .69, .67), .001)
    m.cyl((0, .068, .16), (0, .092, .16), .085, .07, 16, "metal", STEEL, .006)
    m.cyl((0, .090, .16), (0, .102, .16), .045, None, 12, "glow", AMBER)
    for s in (-1, 1):
        m.box((s * .172, 0, .15), (.028, .085, .20), "metal", GUN, .006)
        m.box((s * .188, 0, .15), (.008, .03, .15), "hazard", W, .002)
        m.cyl((s * .10, -.075, -.02), (s * .10, -.075, .20), .018, None, 9, "metal", STEEL)
    m.tube([(.07, .05, -.09), (.13, .09, -.04), (.08, .085, .08)], .014, 7, "dark", GUN)
    return _flip(m)


def disc():
    """The blade that flies, lying flat."""
    m = Mesh(211)
    m.cyl((0, -.014, 0), (0, .014, 0), .235, None, 28, "metal", (.60, .60, .62), .004)
    for i in range(14):
        a = math.tau * i / 14
        c, s = math.cos(a), math.sin(a)
        m.hull([(c * .225 - s * w, y, s * .225 + c * w) for w in (-.035, .035) for y in (-.011, .011)] + [(c * .305 + s * .035, 0, s * .305 - c * .035)], "metal", (.74, .72, .69), .002)
    _torus(m, (0, .016, 0), .165, .012, "glow", AMBER, 26)
    m.cyl((0, -.026, 0), (0, .026, 0), .085, .075, 14, "metal", GUN, .006)
    m.cyl((0, .024, 0), (0, .034, 0), .035, None, 10, "metal", BRASS)
    return m


def battery():
    m = Mesh(213)
    m.box((0, 0, 0), (.26, .26, .10), "paint", W, .016, .016)
    for x in (-.075, 0, .075):
        m.cyl((x, -.105, .055), (x, .095, .055), .032, None, 12, "dark", GUN, .004)
        m.cyl((x, -.075, .055), (x, .065, .055), .0335, None, 12, "glow", VOLT)
        for y in (-.045, -.005, .035):
            m.cyl((x, y - .006, .055), (x, y + .006, .055), .036, None, 12, "metal", STEEL)
        m.cyl((x, .095, .055), (x, .120, .055), .016, None, 8, "metal", COPPER)
    m.tube([(-.075, .12, .055), (-.04, .150, .055), (0, .12, .055), (.04, .150, .055), (.075, .12, .055)], .010, 7, "dark", (.40, .06, .04))
    m.box((0, -.13, .03), (.22, .03, .08), "metal", GUN, .006)
    m.box((0, .145, -.01), (.10, .03, .05), "metal", STEEL, .006)
    return _flip(m)


def repair_unit():
    """Tool box with a folded welding arm."""
    m = Mesh(215)
    m.box((0, -.03, 0), (.24, .20, .12), "paint", W, .016, .016)
    m.box((0, -.03, .064), (.13, .13, .012), "paint", WHITE, .006)
    m.box((0, -.03, .073), (.032, .092, .008), "glow", (.25, .95, .45), .002)
    m.box((0, -.03, .073), (.092, .032, .008), "glow", (.25, .95, .45), .002)
    m.cyl((.07, .07, 0), (.07, .11, 0), .036, .030, 12, "metal", STEEL, .004)
    m.cyl((.07, .10, 0), (-.03, .23, .02), .018, .015, 9, "paint", shade(W, 1.05))
    m.ball((.07, .11, 0), .030, "metal", GUN, 1)
    m.ball((-.03, .23, .02), .026, "metal", GUN, 1)
    m.cyl((-.03, .23, .02), (-.10, .15, .10), .014, .011, 9, "metal", STEEL)
    m.cyl((-.10, .15, .10), (-.12, .125, .125), .016, .006, 9, "metal", BRASS)
    m.ball((-.123, .121, .130), .011, "glow", AMBER, 1)
    m.bolts([(x, y, .062) for x in (-.10, .10) for y in (-.11, .05)], .010, (0, 0, 1))
    return _flip(m)


def breaker():
    """Rack with three tungsten darts."""
    m = Mesh(217)
    m.box((0, 0, 0), (.27, .16, .07), "metal", GUN, .012)
    for i, x in enumerate((-.085, 0, .085)):
        m.cyl((x, -.10, .055), (x, .07, .055), .032, None, 12, "paint", (.34, .32, .22), .004)
        m.cyl((x, -.04, .055), (x, -.018, .055), .0335, None, 12, "metal", BRASS)
        m.cyl((x, .07, .055), (x, .19, .055), .030, .003, 12, "metal", (.30, .30, .33))
        m.cyl((x, .058, .055), (x, .070, .055), .0335, None, 12, "glow", (1.0, .20, .10))
        for s in (-1, 1):
            m.box((x + s * .034, -.095, .055), (.014, .05, .006), "metal", STEEL, .002)
    for y in (-.055, .025):
        m.box((0, y, .062), (.28, .018, .070), "paint", W, .004)
    return _flip(m)


def spikes():
    """Bolted collar plate with thick spikes."""
    m = Mesh(219)
    m.hull([(x, y, z) for x, y in ((-.21, .05), (.21, .05), (.16, -.08), (-.16, -.08)) for z in (-.02, .03)], "paint", W, .012, .016)
    m.box((0, -.015, .034), (.34, .03, .012), "metal", GUN, .004)
    for x, y, lean in ((-.155, .02, -.35), (-.055, .02, -.1), (.055, .02, .1), (.155, .02, .35), (-.10, -.045, -.2), (0, -.045, 0), (.10, -.045, .2)):
        m.cyl((x, y, .025), (x, y, .048), .034, .030, 10, "metal", STEEL, .003)
        m.cyl((x, y, .045), (x + lean * .14, y + .015, .185), .025, .002, 10, "metal", (.60, .58, .56))
    return _flip(m)


ALL = {"tesla_coil": tesla_coil, "cryo": cryo, "mine": mine, "mine_rack": mine_rack, "disc_launcher": disc_launcher, "disc": disc, "battery": battery, "repair_unit": repair_unit, "breaker": breaker, "spikes": spikes}
