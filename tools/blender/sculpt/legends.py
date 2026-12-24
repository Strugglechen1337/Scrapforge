"""The three mechs that lie hidden on the map: a salvaged one and two legends with weapons of their own."""
import recast
from recast import Cast, _decal
from kit import *
import helmets
import mechs
import squad
from squad import SIDES, W, bellows, hinge, hose, plate, seg, sym
from clay import disc, ellipsoid, hull, noise, vec, wire

CYAN = (.25, .95, .92)
RED = (1.0, .18, .1)


def _reach(job, axis, top=True):
    kind, _, side, kw = job
    if "pts" in kw:
        v = [p[axis] for p in kw["pts"]]
    elif "a" in kw and "r0" in kw:
        v = [kw["a"][axis], kw["b"][axis]]
    else:
        v = [kw["c"][axis]]
    return max(v) if top else min(v)


def _keep(cast, test):
    out = Cast()
    out.jobs = [j for j in cast.jobs if j[0] != "free" and test(j)]
    return out


def cockpit(t, low, high, w, z, back=-.02, flap=True):
    """Open cabin: lit screens, seat, console; the hatch below folded out as a step."""
    t.cutout([(s * a, y, d) for s in (-1, 1) for a, y, d in ((w * .74, low, z + .25), (w, high - .07, z + .25), (w * .80, high, z + .20), (w * .62, low + .04, back), (w * .86, high - .07, back), (w * .70, high - .01, back))], .012, "metal", GUN)
    mid = (low + high) / 2
    t.box((0, mid, back + .012), (w * 1.3, (high - low) * .80, .02), "metal", (.34, .35, .36), .004)
    # Seat with cushions.
    t.box((0, low + .055, back + .085), (w * .80, .045, .14), "dark", DARK, .014)
    t.box((0, mid - .01, back + .035), (w * .70, (high - low) * .56, .040), "dark", DARK, .014, rot=(-6, 0, 0))
    t.box((0, high - .075, back + .045), (w * .42, .060, .040), "dark", DARK, .012)
    for s in (-1, 1):
        # Screens left and right of the pilot.
        r = (6, s * -24, 0)
        t.box((s * w * .58, mid + .055, back + .085), (w * .52, .100, .018), "metal", GUN, .005, rot=r)
        t.box((s * w * .57, mid + .055, back + .096), (w * .42, .076, .010), "glow", CYAN, .002, rot=r)
        t.box((s * w * .60, mid - .055, back + .105), (w * .34, .050, .10), "metal", GUN, .006)
        t.box((s * w * .60, mid - .028, back + .115), (w * .22, .010, .05), "glow", CYAN if s > 0 else (1.0, .62, .12), .001)
        t.tube([(s * w * .30, low + .08, back + .14), (s * w * .30, low + .15, back + .15)], .010, 8, "metal", STEEL)
    if flap:
        pts = [(s * a, y, d) for s in (-1, 1) for a, y, d in ((w * .66, low - .002, z - .02), (w * .66, low - .026, z - .03), (w * .92, low - .055, z + .150), (w * .92, low - .080, z + .142))]
        t.hull(pts, "accent", W, .005)
        t.hull([(s * a, y, d) for s in (-1, 1) for a, y, d in ((w * .54, low + .006, z + .005), (w * .54, low - .020, z), (w * .76, low - .044, z + .128), (w * .76, low - .070, z + .122))], "metal", (.30, .42, .46), .003)
        for s in (-1, 1):
            t.tube([(s * w * .70, low + .07, z - .01), (s * w * .90, low - .050, z + .13)], .008, 8, "metal", STEEL)


# -- salvaged ---------------------------------------------------------------------------------------
def _net(low, ragged=.05):
    """A camouflage net thrown over whatever is there."""
    def make(s, side):
        c = s.c
        base = c.keep()
        lo, hi = c.lo, c.lo + c.n * c.h

        def region(x, y, z):
            edge = low + ragged * noise(x * 22 + 3, z * 22, y * 0 + side) + .6 * ragged * noise(x * 60, z * 60, y * 0)
            return edge - y
        cells = lambda x, y, z: np.minimum(np.abs(((x * 1.0 + z + y * .9) * 21) % 1 - .5), np.abs(((x - z + y * .8) * 21) % 1 - .5)) * 2
        c.lay(base, (region, lo, hi), .013, "net", .004, 0.0, lambda x, y, z: .003 * noise(x * 9, y * 5, z * 9) + .005 * np.clip((.30 - cells(x, y, z)) * 6, 0, 1))
        c.paint((lambda x, y, z: .26 - cells(x, y, z) + .5 * (noise(x * 9, y * 9, z * 9) < -.12), lo, hi), "net2", ["net"])
    return make


def salvaged():
    P = mechs.mech(w=.90, bulk=.80, legs=.92)
    old = P["torso"][0]
    t = _keep(old, lambda j: _reach(j, 1) < .30 or _reach(j, 2) < -.24 and _reach(j, 1) < .85)
    # Potbelly hull out of a few big plates.
    sym(t, [(.17, .235, .170), (.25, .330, .300), (.29, .520, .315), (.26, .700, .235), (.19, .245, -.20), (.36, .36, -.10), (.385, .58, -.04), (.33, .74, .02), (.33, .62, -.22), (.25, .76, -.20), (.36, .40, .12), (.375, .58, .14)], "paint", W, .030, .030)
    t.mirror = True
    t.hull([(.300, .335, .235), (.330, .335, .160), (.375, .520, .180), (.330, .530, .275), (.345, .690, .100), (.300, .690, .200), (.30, .34, .14), (.31, .69, .06)], "paint", (1.05,) * 3, .012, .016)
    t.cyl((.300, .400, .22), (.318, .398, .262), .044, .040, 14, "metal", GUN, .005)
    t.cyl((.310, .399, .25), (.322, .398, .270), .022, None, 12, "metal", STEEL, .002)
    t.cyl((.36, .56, -.02), (.42, .56, -.02), .120, None, 16, "metal", GUN, .008)
    t.mirror = False
    t.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.130, .270, .235), (.150, .380, .325), (.13, .28, .19), (.15, .38, .27))], "paint", (.90,) * 3, .008, .012)
    cockpit(t, .415, .770, .200, .31, .02, flap=False)
    # Frame of the canopy.
    t.mirror = True
    t.tube([(.150, .415, .325), (.205, .500, .335), (.222, .680, .275), (.190, .780, .150)], .017, 9, "paint", (1.06,) * 3)
    t.bolts([(.155, .310, .325), (.215, .400, .335), (.245, .560, .315), (.10, .330, .315)], .012, (.2, 0, 1))
    t.mirror = False
    t.tube([(-.150, .413, .325), (.150, .413, .325)], .016, 9, "paint", (1.06,) * 3)
    t.box((.0, .755, -.13), (.34, .07, .20), "paint", (.92,) * 3, .012, .016)
    for x in (-.10, .10):
        t.box((x, .795, -.13), (.10, .035, .12), "metal", GUN, .006)
    t.cyl((.14, .77, -.18), (.146, 1.12, -.21), .008, .005, 6, "metal", GUN)
    P["torso"] = (t, None, (0, .95, 0))
    # The lid stands open, a display inside it.
    h = Cast()
    h.hull([(s * a, y, z) for s in (-1, 1) for a, y, z in ((.150, .0, .010), (.150, -.006, -.030), (.185, .260, -.055), (.185, .260, -.095), (.140, .330, -.040), (.140, .335, -.085))], "paint", W, .010, .014)
    h.hull([(s * a, y, z) for s in (-1, 1) for a, y, z in ((.150, .300, -.05), (.150, .335, -.085), (.170, .300, .080), (.165, .325, .080))], "paint", (1.06,) * 3, .008)
    h.hull([(s * a, y, z) for s in (-1, 1) for a, y, z in ((.112, .040, .016), (.112, .036, -.01), (.138, .240, -.036), (.138, .240, -.06))], "metal", GUN, .005)
    h.hull([(s * a, y, z) for s in (-1, 1) for a, y, z in ((.060, .105, .016), (.060, .101, -.01), (.068, .190, .002), (.068, .190, -.03))], "glow", CYAN, .002)
    for s in (-1, 1):
        h.cyl((s * .11 - .025, -.005, -.01), (s * .11 + .025, -.005, -.01), .022, None, 12, "metal", GUN, .003)
        h.tube([(s * .165, .16, -.05), (s * .175, -.02, .07)], .009, 8, "metal", STEEL)
    P["head"] = (h, "torso", (0, .790, .030))
    for s, n in SIDES:
        p, parent, at = P["shoulder_" + n]
        p.jobs = [j for j in p.jobs if j[1][0] != "hazard" and j[0] != "decal"]
        p.sheet(_net(-.075))
        P["shoulder_" + n] = (p, parent, (s * .52, .600, 0))
        a, parent, at = P["upper_arm_" + n]
        P["upper_arm_" + n] = (a, parent, (s * .545, .470, 0))
    return P


# -- weapons of the legends: pivot at the mount, barrel towards +z ------------------------------------
def _mount(m, y=-.16):
    m.cyl((0, y, 0), (0, -.03, 0), .050, .040, 14, "metal", GUN, .006)
    m.cyl((0, y, 0), (0, y + .03, 0), .080, None, 16, "metal", STEEL, .005)
    m.box((0, -.02, 0), (.13, .07, .13), "metal", GUN, .010)


def gatling():
    m = Cast()
    _mount(m)
    m.hull([(x * a, y, z) for x in (-1, 1) for a, y, z in ((.075, .02, -.22), (.085, .02, .10), (.075, .18, -.20), (.070, .19, .08), (.060, .07, .20), (.055, .16, .20))], "metal", (.34, .34, .35), .014, .014)
    m.hull([(x * a, y, z) for x in (-1, 1) for a, y, z in ((.095, .06, -.14), (.095, .06, .04), (.088, .15, -.12), (.088, .15, .02))], "accent", W, .008, .010)
    m.cyl((0, .10, .16), (0, .10, .29), .098, .092, 18, "metal", GUN, .008)
    m.cyl((0, .10, .22), (0, .10, .245), .104, None, 18, "accent", W, .003)
    for i in range(8):
        a = math.tau * i / 8
        x, y = math.cos(a) * .064, .10 + math.sin(a) * .064
        m.cyl((x, y, .27), (x, y, .92), .0195, None, 10, "metal", STEEL, .002, hole=.62)
    m.cyl((0, .10, .27), (0, .10, .80), .030, None, 10, "metal", GUN)
    for z in (.46, .66, .84):
        m.cyl((0, .10, z), (0, .10, z + .032), .094, None, 18, "metal", GUN, .005)
    m.cyl((0, .235, -.10), (0, .235, .10), .034, None, 14, "metal", GUN, .006)
    m.cyl((0, .235, .10), (0, .235, .112), .026, None, 14, "glow", CYAN, .002)
    m.box((0, .205, 0), (.03, .04, .08), "metal", GUN, .004)
    m.tube([(.08, .06, -.16), (.15, .0, -.20), (.12, -.10, -.22), (.03, -.14, -.20)], .024, 9, "metal", (.30, .24, .20))
    return m


def railgun():
    m = Cast()
    _mount(m)
    m.hull([(x * a, y, z) for x in (-1, 1) for a, y, z in ((.080, .01, -.30), (.095, .01, .12), (.080, .20, -.28), (.080, .22, .08), (.070, .05, .26), (.070, .19, .26))], "paint", (.94,) * 3, .014, .016)
    m.hull([(x * a, y, z) for x in (-1, 1) for a, y, z in ((.105, .05, -.18), (.105, .05, .04), (.098, .17, -.16), (.098, .17, .02))], "metal", GUN, .009, .010)
    for q in range(3):
        for x in (-1, 1):
            m.box((x * .106, .110, -.14 + q * .065), (.012, .060, .034), "glow", CYAN, .004)
    for y, k in ((.190, 1), (.045, -1)):
        m.hull([(x * a, .118 + k * b, z) for x in (-1, 1) for a, b, z in ((.066, .038, .20), (.070, .092, .20), (.060, .034, 1.02), (.058, .080, .98), (.048, .070, 1.10), (.050, .036, 1.12))], "paint", (.86,) * 3, .010, .012)
        m.hull([(x * a, .118 + k * b, z) for x in (-1, 1) for a, b, z in ((.072, .046, .96), (.066, .088, .96), (.066, .046, 1.06), (.060, .084, 1.05))], "accent", W, .006)
    m.box((0, .118, .60), (.030, .036, .86), "glow", CYAN, .006)
    for z in (.34, .50, .66, .82):
        m.box((0, .118, z), (.120, .076, .024), "metal", GUN, .004)
    m.cyl((0, .27, -.08), (0, .27, .12), .036, None, 14, "metal", GUN, .006)
    m.cyl((0, .27, .12), (0, .27, .132), .027, None, 14, "glow", CYAN, .002)
    m.box((0, .235, .02), (.04, .05, .10), "metal", GUN, .005)
    m.tube([(-.08, .05, -.24), (-.15, .0, -.26), (-.12, -.10, -.24), (-.03, -.14, -.18)], .024, 9, "metal", (.30, .24, .20))
    return m


def missiles(n, glow):
    m = Cast()
    _mount(m)
    w = .075 * n + .030
    y0 = .030
    c = y0 + w / 2 + .02
    k = w / 2 + .030
    m.hull([(x * a, c + b, z) for x in (-1, 1) for a, b, z in ((k, k * .62, -.17), (k * .62, k, -.17), (k, -k * .62, -.17), (k * .62, -k, -.17), (k, k * .62, .17), (k * .62, k, .17), (k, -k * .62, .17), (k * .62, -k, .17), (k * .8, k * .5, -.23), (k * .8, -k * .5, -.23))], "paint", W, .010, .016)
    m.hull([(x * a * 1.05, c + b * 1.05, z) for x in (-1, 1) for a, b, z in ((k, k * .62, .125), (k * .62, k, .125), (k, -k * .62, .125), (k * .62, -k, .125), (k, k * .62, .185), (k * .62, k, .185), (k, -k * .62, .185), (k * .62, -k, .185))], "accent", W, .006)
    m.cutout([(x * k * .86, c + y * k * .86, z) for x in (-1, 1) for y in (-1, 1) for z in (.160, .3)], .010)
    for i in range(n):
        for j in range(n):
            at = ((i - (n - 1) / 2) * .078, c + (j - (n - 1) / 2) * .078)
            m.cyl((*at, .13), (*at, .172), .034, None, 14, "metal", GUN, .003)
            m.ball((*at, .166), .025, "glow", glow, 2)
    for x in (-1, 1):
        m.box((x * k, c, -.03), (.018, k * .9, .10), "metal", GUN, .005)
    return m


# -- prototype --------------------------------------------------------------------------------------
def _horned(h, big=False):
    """Two swept horns and lit cheeks for the pilot's helmet."""
    h.mirror = True
    h.hull([(.112, .200, .02), (.140, .190, .02), (.115, .165, -.08), (.145, .155, -.08), (.150, .330, -.03), (.158, .328, -.05), (.168, .470, -.09), (.172, .468, -.10)], "accent", W, .004)
    h.hull([(.060, .255, .06), (.090, .235, .07), (.060, .262, -.08), (.095, .236, -.08), (.065, .285, -.02), (.085, .275, -.03)], "accent", W, .004)
    h.cyl((.150, .075, -.055), (.200, .075, -.055), .030, None, 14, "glow", CYAN, .003)
    h.mirror = False
    return h


def _chest(t, k=1.0, wide=1.0):
    """Two breast plates beside an open cabin."""
    sym(t, [(.140 * wide, .250, .165), (.175 * wide, .360, .265), (.180 * wide, .600, .220), (.13 * wide, .690, .11), (.20 * wide, .27, -.14), (.24 * wide, .66, -.16)], "paint", (.94,) * 3, .012, .018)
    t.mirror = True
    face = [(.150 * wide, .355, .285 * k), (.160 * wide, .600, .235 * k), (.385 * wide, .640, .110), (.375 * wide, .430, .150)]
    t.hull(face + [(.140 * wide, .680, .145), (.340 * wide, .710, .050), (.170 * wide, .270, .150), (.290 * wide, .300, .080), (.410 * wide, .580, .0), (.375 * wide, .690, -.170), (.340 * wide, .340, -.160), (.13 * wide, .69, -.18), (.16 * wide, .28, -.15)], "paint", W, .013, .018)
    # Golden rims: along the cabin and under the breast.
    t.hull([(.148 * wide, .350, .296 * k), (.172 * wide, .350, .290 * k), (.160 * wide, .605, .246 * k), (.184 * wide, .605, .238 * k), (.148 * wide, .350, .26), (.160 * wide, .605, .20), (.18 * wide, .36, .26), (.186 * wide, .60, .21)], "accent", W, .004)
    t.hull([(.165 * wide, .345, .292 * k), (.170 * wide, .372, .290 * k), (.378 * wide, .420, .158), (.382 * wide, .445, .154), (.17 * wide, .34, .26), (.37 * wide, .42, .13), (.17 * wide, .372, .25), (.375 * wide, .445, .12)], "accent", W, .004)
    for q in (0, 1, 2):
        _decal(t, face, (.30 + q * .15, .39 + q * .15, .66, .90), "glow", CYAN)
    # Sensor blocks on the collar.
    t.hull([(.180 * wide, .660, .215), (.290 * wide, .670, .160), (.180 * wide, .770, .170), (.280 * wide, .775, .120), (.18 * wide, .66, .06), (.29 * wide, .67, .03), (.185 * wide, .775, .05), (.28 * wide, .775, .02)], "paint", (1.05,) * 3, .008, .011)
    f2 = [(.180 * wide, .660, .215), (.290 * wide, .670, .160), (.280 * wide, .775, .120), (.180 * wide, .770, .170)]
    _decal(t, f2, (.24, .76, .22, .78), "dark", INK)
    _decal(t, f2, (.32, .68, .30, .70), "glow", CYAN)
    t.bolts([(.225 * wide, .610, .215), (.345 * wide, .620, .140), (.350 * wide, .455, .160)], .011, (.4, 0, 1))
    t.cyl((.36 * wide, .55, -.01), (.44 * wide, .55, -.01), .110, None, 18, "metal", GUN, .008)
    t.mirror = False


def prototype():
    P = squad.assault()
    old = P["torso"][0]
    t = _keep(old, lambda j: _reach(j, 1) < .285 or _reach(j, 2) < -.14 and _reach(j, 1) < .66)
    _chest(t)
    cockpit(t, .345, .690, .150, .27, -.03)
    t.mirror = True
    t.hull([(.235, .10, .118), (.110, .150, .165), (.235, .06, .124), (.115, .105, .172), (.235, .10, .08), (.11, .15, .12)], "accent", W, .004)
    t.mirror = False
    # Coolant line in glass.
    t.tube([(.270, .330, .130), (.310, .265, .190), (.240, .215, .215), (.150, .235, .185)], .024, 9, "glow", CYAN)
    for p in ((.292, .293, .163), (.278, .235, .208), (.195, .220, .205)):
        t.ball(p, .031, "metal", GUN, 2)
    t.box((0, .700, -.05), (.24, .05, .20), "metal", GUN, .010)
    t.cyl((.13, .69, -.17), (.136, 1.04, -.21), .008, .005, 6, "metal", GUN)
    P["torso"] = (t, None, (0, .95, 0))
    head = _horned(squad.helm(aerial=0, wide=1.0))
    P["head"] = (helmets.inside_hood(head, .92), "torso", (0, .815, .050))
    for s, n in SIDES:
        at = lambda pts: [(s * x, y, z) for x, y, z in pts]
        p = Cast()
        # Three plates over each other, the lowest a golden skirt.
        p.hull(at([(-.02, .05, .175), (.190, -.02, .150), (.255, -.150, .110), (.06, -.150, .175), (-.02, .05, -.175), (.190, -.02, -.150), (.255, -.150, -.110), (.06, -.150, -.175), (.10, .08, .0), (.275, -.16, .0)]), "accent", W, .010, .013)
        p.hull(at([(-.055, .165, .165), (.130, .125, .160), (.235, -.030, .110), (-.045, -.090, .185), (.10, -.075, .175), (-.055, .165, -.165), (.130, .125, -.160), (.235, -.030, -.110), (-.045, -.090, -.185), (.10, -.075, -.175), (-.05, .205, .08), (.10, .175, .08), (-.05, .205, -.10), (.10, .175, -.10)]), "paint", W, .013, .018)
        p.hull(at([(-.075, .185, .175), (-.030, .195, .170), (-.075, -.095, .200), (-.030, -.095, .200), (-.075, .220, .08), (-.03, .225, .08), (-.075, .220, -.10), (-.03, .225, -.10), (-.075, -.095, -.200), (-.03, -.095, -.200), (-.075, .185, -.175), (-.03, .195, -.17)]), "accent", W, .007)
        p.box((s * .040, .215, .0), (.080, .060, .13), "accent", W, .010, .012)
        p.cyl((s * .045, .010, .165), (s * .048, .008, .212), .066, .060, 18, "metal", GUN, .006)
        p.cyl((s * .048, .008, .205), (s * .049, .008, .222), .044, None, 16, "metal", STEEL, .003)
        p.box((s * .049, .008, .223), (.012, .070, .008), "dark", INK, 0, rot=(0, 0, 38))
        p.bolts(at([(.115, .145, .10), (.115, .145, -.10), (.190, .040, .12)]), .012, (s * .5, 1, 0))
        P["shoulder_" + n] = (p, "torso", (s * .500, .600, -.01))
        f = P["forearm_" + n][0]
        # Projector on the outside, two blades of light.
        f.hull([(s * x, y, z) for x, y, z in ((.105, .085, -.060), (.160, .070, -.050), (.105, .090, .270), (.160, .075, .260), (.105, -.085, -.060), (.160, -.070, -.050), (.105, -.090, .270), (.160, -.075, .260))], "accent", W, .010, .013)
        f.hull([(s * x, y, z) for x, y, z in ((.150, .045, .02), (.176, .040, .02), (.150, .045, .20), (.176, .040, .20), (.150, -.045, .02), (.176, -.040, .02), (.150, -.045, .20), (.176, -.040, .20))], "metal", GUN, .006, .008)
        for y in (-.050, .050):
            f.cyl((s * .135, y, .24), (s * .135, y, .345), .034, .030, 14, "metal", GUN, .005)
            f.hull([(s * x, y + b, z) for x, b, z in ((.128, .030, .335), (.142, .030, .335), (.128, -.030, .335), (.142, -.030, .335), (.130, .034, .60), (.140, .034, .60), (.130, -.030, .72), (.140, -.030, .72), (.135, -.024 if y < 0 else .024, .86))], "glow", CYAN, .002)
        hose(f, [(s * .135, .060, -.05), (s * .190, .110, -.02), (s * .200, .060, -.10), (s * .110, .010, -.12)], .014)
        for part, face in (("thigh_", [(-.085, -.225, .176), (.105, -.225, .176), (.105, -.262, .176), (-.085, -.262, .176)]), ("shin_", [(-.080, .105, .090), (.080, .105, .090), (.080, .070, .142), (-.080, .070, .142)])):
            m = P[part + n][0]
            m.hull([(x, y, z + q) for x, y, z in face for q in (-.05, .006)], "accent", W, .005)
    P["gun_r"] = (gatling(), "torso", (-.330, .930, -.100))
    P["gun_l"] = (missiles(2, CYAN), "torso", (.330, .930, -.080))
    return P


# -- titan -------------------------------------------------------------------------------------------
def titan():
    P = squad.juggernaut()
    old = P["torso"][0]
    t = _keep(old, lambda j: _reach(j, 1) < .275 or _reach(j, 2) < -.24 and _reach(j, 1) < .80)
    _chest(t, 1.12, 1.16)
    cockpit(t, .345, .680, .172, .30, -.03)
    # Collar around the squat head, engine cover behind.
    sym(t, [(.150, .690, .200), (.170, .800, .120), (.150, .69, -.20), (.190, .870, -.05), (.180, .860, -.24), (.24, .70, -.02), (.24, .70, -.24)], "paint", (.93,) * 3, .013, .018)
    t.mirror = True
    hose(t, [(.330, .330, .140), (.330, .255, .215), (.230, .205, .235), (.140, .235, .200)], .021)
    t.hull([(.24, .70, -.02), (.34, .72, -.02), (.24, .84, -.06), (.32, .82, -.06), (.24, .70, -.22), (.34, .72, -.22), (.24, .84, -.22), (.32, .82, -.22)], "metal", GUN, .010, .013)
    t.mirror = False
    t.cyl((.16, .86, -.16), (.166, 1.18, -.20), .008, .005, 6, "metal", GUN)
    P["torso"] = (t, None, (0, .95, 0))
    h = squad.artillery()["head"][0]
    h.mirror = True
    h.hull([(.066, .098, .064), (.088, .060, .140), (.080, .108, .060), (.102, .066, .132), (.07, .09, -.10), (.09, .098, -.10)], "accent", W, .004)
    h.mirror = False
    h.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((.030, .112, .06), (.036, .070, .158), (.030, .100, .06), (.036, .058, .155), (.03, .11, -.08))], "accent", W, .003)
    P["head"] = (h, "torso", (0, .800, .130))
    for s, n in SIDES:
        p, parent, _ = P["shoulder_" + n]
        for x, y, z, r, d in ((.105, .215, .110, .050, (.05, .16, .09)), (.175, .165, .0, .054, (.13, .15, .0)), (.105, .215, -.110, .050, (.05, .16, -.09)), (.235, .030, .110, .044, (.14, .03, .07))):
            p.cyl((s * x, y, z), (s * (x + d[0] * .12), y + d[1] * .12, z + d[2] * .12), r * 1.25, r * 1.1, 14, "accent", W, .004)
            p.spike((s * x, y, z), (s * d[0], d[1], d[2]), r)
        p.cyl((s * .02, .03, .215), (s * .02, .028, .262), .056, .050, 18, "accent", W, .006)
        p.cyl((s * .02, .028, .255), (s * .02, .028, .268), .032, None, 14, "metal", GUN, .003)
        P["shoulder_" + n] = (p, parent, (s * .580, .620, 0))
        a, parent, _ = P["upper_arm_" + n]
        P["upper_arm_" + n] = (a, parent, (s * .640, .470, 0))
        for part, face in (("thigh_", [(-.130, -.215, .206), (.150, -.215, .206), (.150, -.255, .200), (-.130, -.255, .200)]), ("shin_", [(-.130, .118, .110), (.130, .118, .110), (.130, .080, .160), (-.130, .080, .160)])):
            m = P[part + n][0]
            m.jobs = [j for j in m.jobs if not (j[0] == "decal" and j[1][0] == "hazard")]
            m.hull([(x, y, z + q) for x, y, z in face for q in (-.06, .008)], "accent", W, .006)
    P["gun_r"] = (railgun(), "torso", (-.330, .960, -.100))
    P["gun_l"] = (missiles(3, RED), "torso", (.350, .950, -.100))
    return P


import math
import numpy as np

BUILD = {"salvaged": salvaged, "prototype": prototype, "titan": titan}
