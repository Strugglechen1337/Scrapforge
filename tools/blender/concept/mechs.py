"""Player mechs and weapon modules of the comic look. Run through build.py.

The part names and the hierarchy are the ones scripts/robot_3d.gd animates."""
import helmets
from kit import *

W = (1, 1, 1)
CYAN = (.25, .95, .92)
RED = (1.0, .18, .1)


def _slots(m, c, w, n, step, rot=(0, 0, 0), height=.010):
    """Louvre: dark field with bright slats on top of a plate."""
    m.box(c, (w, .010, n * step + .012), "dark", INK, .001, rot=rot)
    q = Euler([math.radians(a) for a in rot], "XYZ").to_matrix()
    for i in range(n):
        at = Vector(c) + q @ Vector((0, .005, (i - (n - 1) / 2) * step))
        m.box(at, (w * .92, height, step * .42), "metal", STEEL, 0, rot=rot)


def _disc(m, a, b, r):
    """Joint cap with a screw slot; b is the outer end."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    m.cyl(a, b, r, None, 16, "metal", GUN, .006)
    m.cyl(b - d * .004, b + d * .010, r * .74, r * .68, 14, "metal", STEEL, .003)
    c = b + d * .011
    m.box(c, (.006, r * .22, r * 1.05), "dark", INK, 0, rot=(35, 0, 0))


def mech(w=1.0, bulk=1.0, legs=1.0, style="colossus"):
    """w = torso width, bulk = thickness of the armour, legs = leg width."""
    P = {}
    t = Mesh(61)
    # Pelvis: a plated keel between two skirts.
    t.cyl((-.27 * w, -.02, 0), (.27 * w, -.02, 0), .066, None, 12, "metal", GUN)
    t.hull([(s * x * w, y, z) for s in (-1, 1) for x, y, z in ((.105, .10, .17), (.120, .02, .215), (.085, -.20, .165), (.060, -.235, .10), (.105, .10, -.15), (.09, -.18, -.13))], "paint", W, .012, .016)
    t.box((0, .085, .185), (.10 * w, .05, .06), "metal", STEEL, .008)
    t.box((0, -.10, .197), (.085 * w, .075, .016), "paint", shade(W, 1.06), .004, rot=(-13, 0, 0))
    t.bolts([(s * x * w, y, z) for s in (-1, 1) for x, y, z in ((.088, .045, .206), (.068, -.165, .182))], .010, (0, 0, 1))
    t.mirror = True
    t.hull([(.10 * w, .12, .17), (.10 * w, .055, .19), (.31 * w, .17, .10), (.32 * w, .085, .12), (.10 * w, .12, .13), (.31 * w, .17, .05), (.32 * w, .085, .06), (.10 * w, .055, .14)], "paint", shade(W, .96), .008, .010)
    t.hull([(.30 * w, .17, .10), (.32 * w, .07, .11), (.30 * w, .17, -.12), (.32 * w, .07, -.13), (.27 * w, .16, .08), (.28 * w, .07, .08), (.27 * w, .16, -.10), (.28 * w, .07, -.10)], "paint", shade(W, .92), .008, .010)
    t.mirror = False
    # Waist: ribbed bellows and four pistons.
    for i in range(4):
        t.cyl((0, .105 + i * .040, 0), (0, .137 + i * .040, 0), (.135 - i * .004) * w, None, 14, "metal" if i % 2 else "dark", GUN)
    t.mirror = True
    for z in (.10, -.10):
        t.cyl((.13 * w, .10, z), (.17 * w, .29, z * 1.2), .015, None, 8, "metal", (.74, .74, .72))
        t.cyl((.148 * w, .185, z * 1.1), (.17 * w, .29, z * 1.2), .024, None, 9, "metal", BURNT)
    t.mirror = False
    # Chest: broad prow with a chin plate, two heavy flanks.
    t.hull([(s * x * w, y, z) for s in (-1, 1) for x, y, z in ((.120, .270, .270), (.175, .390, .400), (.150, .590, .405), (.130, .620, .360), (.20, .30, -.18), (.24, .60, -.20))], "paint", W, .014, .020)
    t.hull([(s * x * w, y, z) for s in (-1, 1) for x, y, z in ((.110, .335, .365), (.085, .225, .255), (.115, .355, .30), (.09, .215, .18))], "paint", shade(W, .90), .008, .012)
    t.bolts([(s * x * w, y, z) for s in (-1, 1) for x, y, z in ((.125, .415, .405), (.110, .560, .407))], .012, (0, 0, 1))
    t.mirror = True
    flank = [(.165 * w, .590, .385), (.185 * w, .400, .375), (.430 * w, .450, .240), (.420 * w, .640, .230)]
    t.hull(flank + [(.150 * w, .680, .300), (.400 * w, .720, .170), (.210 * w, .290, .200), (.390 * w, .350, .130), (.470 * w, .540, .080), (.450 * w, .710, -.200), (.440 * w, .400, -.200), (.20 * w, .30, -.22), (.16 * w, .72, -.24)], "paint", shade(W, 1.03), .014, .020)
    helmets._decal(t, flank, (.60, .82, .62, .72), "dark", INK, .003)
    helmets._decal(t, flank, (.62, .80, .645, .695), "glow", (.16, .80, .92), .005)
    helmets._decal(t, flank, (.62, .80, .14, .26), "dark", INK, .003)
    for u in (.64, .70, .76):
        helmets._decal(t, flank, (u, u + .035, .165, .235), "glow", (.16, .80, .92), .005)
    t.bolts([(.215 * w, .560, .372), (.225 * w, .425, .364), (.395 * w, .615, .262)], .011, (.45, 0, 1))
    _slots(t, (.330 * w, .345, .215), .10, 4, .020, (118, 24, 0))
    # Feed hose from the flank to the waist.
    t.cyl((.250 * w, .325, .235), (.285 * w, .295, .290), .046, .038, 12, "metal", STEEL, .004)
    t.tube([(.285 * w, .295, .290), (.330 * w, .235, .300), (.390 * w, .245, .230), (.410 * w, .310, .120)], .024, 9, "metal", (.30, .24, .20))
    # Decks between hood and shoulders, latches along the front edge.
    t.hull([(.215 * w, .700, .270), (.215 * w, .840, .150), (.400 * w, .700, .210), (.395 * w, .815, .110), (.215 * w, .860, -.220), (.395 * w, .830, -.220), (.215 * w, .700, -.24), (.41 * w, .700, -.23)], "paint", W, .010, .014)
    _slots(t, (.305 * w, .848, -.060), .090, 5, .022, (0, 0, -8))
    for x in (.250, .350):
        t.box((x * w, .700, .262 - (x - .25) * .5), (.026, .075, .030), "metal", GUN, .004, rot=(-28, 14, 0))
    # Collar and side posts of the hood.
    t.hull([(.0, .590, .400), (.0, .640, .385), (.130 * w, .590, .390), (.125 * w, .640, .375), (.0, .590, .330), (.0, .640, .330), (.13 * w, .59, .32), (.125 * w, .640, .32)], "paint", shade(W, 1.06), .006)
    t.hull([(.125 * w, .590, .392), (.120 * w, .640, .377), (.205 * w, .690, .330), (.165 * w, .710, .330), (.125 * w, .59, .32), (.12 * w, .64, .32), (.205 * w, .69, .25), (.165 * w, .71, .25)], "paint", W, .006)
    t.hull([(.205 * w, .690, .330), (.165 * w, .705, .330), (.205 * w, .860, .270), (.165 * w, .850, .270), (.215 * w, .69, .10), (.165 * w, .705, .10), (.215 * w, .87, .05), (.165 * w, .86, .05)], "paint", W, .006)
    t.hull([(.205 * w, .855, .272), (.165 * w, .845, .272), (.115 * w, .950, .225), (.100 * w, .915, .235), (.215 * w, .86, -.05), (.165 * w, .85, .0), (.125 * w, .965, -.05), (.10 * w, .92, .0)], "paint", W, .006)
    t.bolts([(.186 * w, .735, .322), (.186 * w, .820, .292)], .008, (0, .3, 1))
    t.tube([(.40 * w, .62, -.2), (.44 * w, .52, -.30), (.36 * w, .40, -.34)], .022, 8, "dark", GUN)
    t.mirror = False
    # Roof of the hood runs back into the engine cover, darkness inside.
    t.hull([(s * x * w, y, z) for s in (-1, 1) for x, y, z in ((.115, .950, .228), (.100, .915, .236), (.125, .985, .080), (.150, .975, -.240), (.21, .86, -.26), (.21, .87, -.04), (.10, .92, .0))], "paint", shade(W, 1.05), .009, .016)
    t.box((0, .958, .165), (.085 * w, .012, .075), "metal", GUN, .004, rot=(12, 0, 0))
    t.box((0, .760, .010), (.36 * w, .34, .06), "dark", INK, 0)
    t.box((0, .635, .16), (.34 * w, .02, .30), "dark", INK, 0)
    helmets.aerials(t, .185 * w, .955, -.06)
    # Engine: block with cooling slots, two stacks, two thrusters pointing down.
    t.box((0, .600, -.300), (.50 * w, .44, .18), "paint", shade(W, .86), .020, .026)
    for y in (.50, .57, .64, .71):
        t.box((0, y, -.395), (.30 * w, .036, .03), "dark", DARK, .004)
    t.mirror = True
    t.cyl((.250 * w, .74, -.300), (.265 * w, .97, -.335), .052, None, 14, "metal", GUN, .004)
    t.cyl((.262 * w, .92, -.328), (.285 * w, 1.13, -.375), .064, .060, 14, "metal", BURNT, .004)
    for row in range(3):
        for i in range(8):
            a = math.tau * (i + row * .5) / 8
            c = Vector((.267 * w, .965 + row * .050, -.338 - row * .011)) + Vector((math.cos(a), 0, math.sin(a))) * .0610
            t.cyl(c, c + Vector((math.cos(a), 0, math.sin(a))) * .004, .012, None, 7, "dark", INK)
    t.cyl((.283 * w, 1.12, -.372), (.297 * w, 1.24, -.415), .046, .044, 12, "metal", shade(BURNT, .8), .003, hole=.74)
    t.cyl((.190 * w, .400, -.360), (.200 * w, .270, -.430), .070, .085, 14, "metal", BURNT, .005, hole=.78)
    t.mirror = False
    # Searchlight on the left deck.
    t.cyl((.300 * w, .830, .100), (.300 * w, .880, .100), .030, None, 10, "metal", GUN, .003)
    t.cyl((.300 * w, .930, .030), (.300 * w, .930, .135), .052, .060, 14, "metal", GUN, .006, hole=.80)
    t.cyl((.300 * w, .930, .100), (.300 * w, .930, .116), .047, None, 14, "glow", (.60, .42, .16))
    t.box((.300 * w, .990, .100), (.105, .012, .110), "metal", GUN, .004)
    if style == "bastion_mech":
        t.mirror = True
        t.hull([(.19, .30, .39), (.19, .30, .34), (.44, .36, .25), (.44, .36, .20), (.20, .46, .41), (.20, .46, .36), (.47, .50, .24), (.47, .50, .19)], "accent", W, .012, .02)
        t.mirror = False
    P["torso"] = (t, None, (0, .95, 0))
    head = helmets.heavy(style) if style == "bastion_mech" else helmets.scout(style == "vanguard")
    P["head"] = (helmets.inside_hood(head, .66 if style == "bastion_mech" else .70), "torso", (0, .745, .175))

    for s, n in ((1, "l"), (-1, "r")):
        p = Mesh(65)
        k = bulk
        at = lambda pts: [(s * x * k, y * k, z * k) for x, y, z in pts]
        # Pauldron: inner band, slanted outer shell with hazard paint, a skirt over the arm.
        front = at([(-.030, .175, .215), (.170, .110, .200), (.205, -.090, .190), (-.030, -.090, .235)])
        p.hull(front + at([(-.040, .245, .130), (.120, .205, .110), (-.040, .245, -.150), (.120, .205, -.150), (.255, .040, .110), (.255, .040, -.130), (.245, -.110, .110), (.245, -.110, -.130), (.170, .110, -.215), (.205, -.090, -.205), (-.030, .175, -.230), (-.030, -.090, -.240)]), "paint", W, .014, .0)
        helmets._decal(p, front, (.10, .92, .34, .80), "hazard", lift=.003)
        p.hull(at([(-.095, .270, .150), (-.030, .270, .150), (-.095, .185, .250), (-.030, .185, .250), (-.095, -.105, .262), (-.030, -.105, .262), (-.095, -.105, .180), (-.030, -.105, .180), (-.095, .20, .120), (-.030, .20, .120)]), "paint", shade(W, 1.06), .009)
        p.hull(at([(-.095, .270, .152), (-.030, .270, .152), (-.095, .270, -.170), (-.030, .270, -.170), (-.095, .20, .12), (-.030, .20, .12), (-.095, .19, -.24), (-.030, .19, -.24)]), "paint", shade(W, 1.06), .009, .010)
        p.hull(at([(.225, -.060, .150), (.262, -.060, .120), (.262, -.060, -.140), (.225, -.060, -.170), (.215, -.235, .110), (.250, -.235, .085), (.250, -.235, -.105), (.215, -.235, -.130)]), "paint", shade(W, .92), .010, .013)
        p.tube(at([(.020, .235, .055), (.020, .290, .040), (.020, .290, -.075), (.020, .235, -.090)]), .013, 8, "metal", STEEL)
        p.bolts(at([(-.062, .272, .10), (-.062, .272, -.12), (.090, .225, .07), (.090, .225, -.11)]), .013)
        p.bolts([tuple(Vector(q)) for q in at([(-.062, .13, .254), (-.062, -.06, .262)])], .012, (0, 0, 1))
        if style == "bastion_mech":
            p.box((s * .13, .245, .0), (.22, .05, .44), "accent", W, .014, .022, rot=(0, 0, -s * 22))
        P["shoulder_" + n] = (p, "torso", (s * .585 * w, .600, 0))
        a = Mesh(67)
        a.ball((0, 0, 0), .105, "metal", GUN, 2)
        _disc(a, (0, -.035, .06), (0, -.040, .135), .066)
        a.cyl((0, 0, 0), (s * .02, -.27, .02), .062, .066, 10, "metal", STEEL)
        a.hull([(s * .012 + x * .105, -.10, z * .105) for x in (-1, 1) for z in (-1, 1)] + [(s * .02 + x * .092, -.245, .02 + z * .092) for x in (-1, 1) for z in (-1, 1)], "paint", shade(W, .95), .014, .018)
        P["upper_arm_" + n] = (a, "torso", (s * .610 * w, .470, 0))
        f = Mesh(69)
        f.cyl((-.115, 0, 0), (.115, 0, 0), .078, None, 14, "metal", STEEL, .008)
        _disc(f, (s * .11, 0, 0), (s * .135, 0, 0), .070)
        f.hull([(x * .125, y, z) for x in (-1, 1) for y, z in ((.080, -.110), (-.115, -.120), (.115, .040), (-.155, .030), (.095, .240), (-.140, .250))], "paint", W, .016, .022)
        f.hull([(x * .138, y, z) for x in (-1, 1) for y, z in ((.090, .130), (.082, .245), (-.120, .130), (-.115, .252))], "paint", shade(W, .94), .010)
        f.box((s * .135, -.02, .06), (.03, .11, .16), "metal", GUN, .008)
        f.box((0, .116, .055), (.09, .026, .15), "paint", shade(W, 1.07), .007, .010)
        # Clenched fist: the weapon is bolted on in front of it.
        f.box((0, -.02, .285), (.165, .165, .090), "metal", GUN, .016)
        for i in range(4):
            f.box((-.060 + i * .040, -.045, .325), (.034, .105, .050), "metal", STEEL, .008)
        f.tube([(s * .10, .085, -.09), (s * .165, .110, -.02), (s * .170, .060, .10), (s * .130, .01, .16)], .020, 9, "metal", (.30, .24, .20))
        P["forearm_" + n] = (f, "upper_arm_" + n, (s * .02, -.29, .03))
        th = Mesh(71)
        q = legs
        th.cyl((-.085 * q, 0, 0), (.115 * q, 0, 0), .100, None, 14, "metal", GUN, .008)
        _disc(th, (s * .110 * q, 0, 0), (s * .145 * q, 0, 0), .098)
        th.cyl((0, 0, 0), (s * .02, -.35, .1), .058, None, 10, "dark", DARK)
        face = [(-.112 * q, .035, .150), (.112 * q, .035, .150), (s * .02 + .128 * q, -.235, .215), (s * .02 - .128 * q, -.235, .215)]
        th.hull(face + [(x * .105 * q, .070, z) for x in (-1, 1) for z in (.09, -.09)] + [(x * .115 * q, .0, -.130) for x in (-1, 1)] + [(s * .02 + x * .125 * q, -.270, z) for x in (-1, 1) for z in (-.045, .175)], "paint", W, .014, .0)
        helmets._decal(th, face, (.05, .95, .40, .68), "hazard", lift=.003)
        th.bolts([(x * .085 * q, .010, .158) for x in (-1, 1)] + [(s * .02 + x * .095 * q, -.205, .212) for x in (-1, 1)], .011, (0, 0, 1))
        for x in (-.05, .05):
            th.cyl((s * .02 + x * q, -.25, .150), (s * .02 + x * q, -.33, .160), .020, None, 8, "metal", STEEL)
        P["thigh_" + n] = (th, "torso", (s * .245 * w, -.02, 0))
        c = Mesh(73)
        c.cyl((-.125 * q, 0, 0), (.125 * q, 0, 0), .080, None, 14, "metal", STEEL, .008)
        _disc(c, (s * .12 * q, 0, 0), (s * .148 * q, 0, 0), .078)
        # Knee guard, flared shin, calf blocks.
        c.hull([(x * a * q, y, z) for x in (-1, 1) for a, y, z in ((.105, .110, .060), (.095, .100, .150), (.118, -.010, .170), (.085, -.100, .160), (.110, -.060, .07))], "paint", shade(W, 1.06), .013, .018)
        c.box((0, -.095, .165), (.070 * q, .075, .020), "metal", GUN, .005)
        c.hull([(x * a * q, y, z) for x in (-1, 1) for a, y, z in ((.095, -.080, .110), (.085, -.080, -.080), (.125, -.340, .140), (.125, -.370, .110), (.120, -.360, -.100), (.115, -.20, -.120))], "paint", W, .014, .020)
        c.hull([(s * x * q, y, z) for x, y, z in ((.095, -.070, .055), (.165, -.130, .040), (.170, -.250, .030), (.115, -.320, .050), (.095, -.070, -.110), (.165, -.130, -.120), (.165, -.250, -.110), (.115, -.320, -.10))], "paint", shade(W, .95), .012, .014)
        c.hull([(x * a * q, y, z) for x in (-1, 1) for a, y, z in ((.070, -.080, -.120), (.085, -.150, -.190), (.075, -.290, -.165), (.07, -.32, -.10))], "paint", shade(W, .88), .012, .014)
        c.cyl((s * .03, -.28, -.155), (s * .03, -.43, -.175), .016, None, 8, "metal", (.74, .74, .72))
        # Foot: ankle guard, two toes, heel and spurs.
        c.ball((0, -.42, -.03), .080, "metal", GUN, 2)
        _disc(c, (s * .07 * q, -.42, -.03), (s * .118 * q, -.42, -.03), .058)
        c.hull([(x * a * q, y, z) for x in (-1, 1) for a, y, z in ((.105, -.385, .150), (.135, -.440, .185), (.140, -.475, .170), (.12, -.40, .06), (.14, -.47, .04))], "paint", shade(W, 1.03), .010, .013)
        c.box((0, -.500, .02), (.21 * q, .110, .30), "metal", GUN, .014)
        for x in (-1, 1):
            c.hull([(x * a * q, y, z) for a, y, z in ((.030, -.455, .150), (.135, -.460, .140), (.030, -.500, .300), (.120, -.505, .290), (.020, -.5575, .330), (.140, -.5575, .315), (.020, -.5575, .120), (.155, -.5575, .110))], "paint", shade(W, .96), .009, .011)
            c.hull([(x * a * q, y, z) for a, y, z in ((.095, -.470, -.060), (.130, -.480, -.150), (.095, -.5575, -.050), (.185, -.5575, -.200), (.110, -.5575, -.210), (.17, -.5575, -.08))], "metal", STEEL, .008)
        c.box((0, -.515, .245), (.050 * q, .070, .13), "metal", STEEL, .008, taper=(.8, .5), shift=(0, -.03))
        c.box((0, -.510, -.165), (.13 * q, .095, .14), "paint", shade(W, .85), .012, taper=(.75, .5), shift=(0, .02))
        P["shin_" + n] = (c, "thigh_" + n, (s * .02, -.37, .10))
    return P


# -- weapon modules: muzzle towards -z, like the old ones -------------------------------------
def _flip(m):
    m.verts = [Vector((-v.x, v.y, -v.z)) for v in m.verts]
    return m


def _mount(m, z=-.12):
    m.box((0, 0, z), (.2, .22, .035), "metal", GUN, .01)
    m.bolts([(x, y, z + .02) for x in (-.075, .075) for y in (-.085, .085)], .012, (0, 0, 1))


BRASS = (.80, .58, .24)
BLUED = (.44, .48, .58)
BURNT = (.46, .37, .31)
COPPER = (.72, .40, .24)


def _round(m, at, a, size=1.0):
    """One cartridge of a belt, lying along z; a = direction of the belt."""
    x, y, z = at
    m.cyl((x, y, z - .034 * size), (x, y, z - .012 * size), .0105 * size, None, 8, "metal", BRASS)
    m.cyl((x, y, z - .012 * size), (x, y, z + .016 * size), .0112 * size, None, 8, "dark", GUN)
    m.cyl((x, y, z + .016 * size), (x, y, z + .036 * size), .0105 * size, .0090 * size, 8, "metal", BRASS)


def gatling_body():
    m = Mesh(81)
    # Square flange with corner bolts and the bearing the gun hangs from.
    m.hull([(x * a, y * b, z) for x in (-1, 1) for y in (-1, 1) for a, b in ((.110, .082), (.082, .110)) for z in (-.150, -.122)], "metal", STEEL, .006)
    m.bolts([(x, y, -.120) for x in (-.080, .080) for y in (-.080, .080)], .015, (0, 0, 1))
    m.cyl((0, 0, -.124), (0, 0, -.098), .088, .084, 18, "metal", GUN, .005)
    m.cyl((0, 0, -.100), (0, 0, -.050), .058, None, 14, "dark", DARK)
    for i in range(6):
        a = math.tau * i / 6
        m.cyl((math.cos(a) * .068, math.sin(a) * .068, -.100), (math.cos(a) * .068, math.sin(a) * .068, -.052), .009, None, 7, "metal", STEEL)
    m.cyl((0, 0, -.060), (0, 0, -.030), .086, .090, 18, "metal", GUN, .005)
    # Housing: roof with sloping shoulders, grilles and hazard plates.
    ring = ((-.095, -.030), (-.095, .035), (-.052, .108), (.052, .108), (.095, .035), (.095, -.030))
    m.hull([(x, y, -.045) for x, y in ring] + [(x, y, .085) for x, y in ring] + [(x * .84, y * .88, .128) for x, y in ring], "paint", W, .009, .012)
    for s in (-1, 1):
        # Grille on the slope, bright slats on black.
        m.box((s * .0775, .0745, .010), (.012, .052, .078), "dark", INK, .001, rot=(0, 0, s * 30))
        for i in range(6):
            m.box((s * .0805, .0760, -.021 + i * .0125), (.012, .050, .0045), "metal", STEEL, 0, rot=(0, 0, s * 30))
        m.box((s * .072, .072, .106), (.006, .046, .030), "hazard", W, .001, rot=(0, s * -15, s * 30))
    m.box((0, .104, .104), (.060, .008, .030), "hazard", W, .001, rot=(14, 0, 0))
    m.box((.012, .113, -.010), (.050, .012, .044), "metal", STEEL, .003)
    m.bolts([(.012 + x, .118, -.010 + z) for x in (-.018, .018) for z in (-.015, .015)], .0045)
    # Front bearing and its side lugs.
    m.cyl((0, 0, .080), (0, 0, .134), .110, .104, 22, "metal", GUN, .008)
    m.cyl((0, 0, .130), (0, 0, .142), .092, .090, 20, "metal", BURNT, .003)
    for s in (-1, 1):
        m.box((s * .112, -.012, .098), (.040, .068, .056), "paint", shade(W, .95), .008, .009)
        m.box((s * .134, -.016, .104), (.010, .030, .026), "metal", GUN, .003)
        m.cyl((s * .108, .020, .098), (s * .108, .028, .098), .011, None, 9, "metal", STEEL)
    # Sight on the left shoulder.
    m.hull([(-.094 + x * a, .126 + y * b, z) for x in (-1, 1) for y in (-1, 1) for a, b in ((.030, .018), (.018, .030)) for z in (-.040, .058)], "paint", shade(W, 1.05), .005, .008)
    m.box((-.094, .126, -.054), (.044, .044, .034), "metal", GUN, .006)
    m.box((-.094, .088, .010), (.026, .030, .050), "metal", GUN, .005)
    m.cyl((-.094, .126, .055), (-.094, .126, .092), .026, .028, 14, "metal", GUN, .002, hole=.80)
    m.cyl((-.094, .126, .070), (-.094, .126, .084), .0215, None, 14, "glow", (.10, .62, .66))
    m.ball((-.099, .132, .085), .0075, "glow", (.62, 1, 1), 2)
    m.tube([(-.094, .126, -.07), (-.090, .150, -.090), (-.060, .140, -.100), (-.045, .100, -.075)], .009, 8, "metal", GUN)
    # Ammunition window, drum and belts.
    m.box((.098, .004, .010), (.012, .050, .096), "metal", STEEL, .005)
    m.box((.102, .004, .010), (.012, .036, .080), "dark", INK, .002)
    m.cyl((.088, -.142, -.070), (.088, -.142, .070), .092, None, 20, "paint", W, .010)
    for z in (-.062, .000, .050):
        m.cyl((.088, -.142, z), (.088, -.142, z + .012), .0965, None, 20, "paint", shade(W, .84), .002)
    m.cyl((.088, -.142, .068), (.088, -.142, .080), .074, .068, 18, "paint", shade(W, 1.06), .003)
    m.cyl((.088, -.142, .078), (.088, -.142, .092), .038, .034, 14, "metal", GUN, .003)
    m.cyl((.088, -.142, .090), (.088, -.142, .108), .020, .016, 12, "metal", STEEL, .002)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        m.box((.088 + math.cos(a) * .056, -.142 + math.sin(a) * .056, .080), (.034, .014, .008), "metal", GUN, .002, rot=(0, 0, math.degrees(a)))
    for i in range(6):
        _round(m, (.108 + math.sin(i * .5) * .022, .012 - i * .0215, .010), 0, 1.05)
    m.box((.150, -.110, .010), (.040, .030, .090), "metal", GUN, .005, rot=(0, 0, -50))
    # Second belt swings from the bearing down to the drum axle.
    path = [Vector(p) for p in ((-.050, -.085, .118), (-.072, -.140, .130), (-.052, -.195, .140), (.000, -.222, .142), (.052, -.196, .134), (.086, -.160, .118))]
    for a, b in zip(path, path[1:]):
        for k in range(3):
            q = a.lerp(b, k / 3)
            _round(m, q, 0, .95)
    m.cyl((-.030, -.092, .070), (-.030, -.092, .126), .030, None, 14, "metal", GUN, .004)
    m.cyl((-.030, -.092, .124), (-.030, -.092, .134), .015, None, 10, "metal", STEEL, .002)
    m.tube([(.075, .020, -.055), (.135, .000, -.090), (.165, -.070, -.095), (.140, -.120, -.070)], .011, 8, "dark", GUN)
    m.tube([(-.070, .000, -.055), (-.115, -.040, -.080), (-.090, -.095, -.050), (-.030, -.090, .070)], .009, 8, "metal", COPPER)
    return _flip(m)


def gatling_barrels():
    """Six blued barrels: perforated jackets, three clamp discs and knurled muzzles."""
    m = Mesh(82)
    ring = .064
    spots = [(math.cos(math.tau * i / 6) * ring, math.sin(math.tau * i / 6) * ring, math.tau * i / 6) for i in range(6)]
    m.cyl((0, 0, .12), (0, 0, .50), .020, None, 10, "dark", DARK)
    m.cyl((0, 0, .138), (0, 0, .150), .090, .088, 20, "metal", GUN, .003)
    for i, (x, y, a) in enumerate(spots):
        # Jacket with rows of holes on the outside.
        m.cyl((x, y, .146), (x, y, .285), .0225, None, 14, "metal", shade(BLUED, 1.12), .001)
        for row in range(5):
            b = a + math.radians(-104 + row * 52)
            d = Vector((math.cos(b), math.sin(b), 0))
            for k in range(4):
                c = Vector((x, y, .166 + k * .027 + (row % 2) * .013)) + d * .0216
                m.cyl(c, c + d * .0022, .0066, None, 7, "dark", INK)
        # The tube glowed hot once: blue, burnt band, blue.
        for z0, z1, c in ((.300, .345, BLUED), (.345, .385, BURNT), (.385, .425, BLUED), (.440, .515, shade(BLUED, .92))):
            m.cyl((x, y, z0), (x, y, z1), .0190, None, 14, "metal", c)
        for z in (.292, .444):
            m.cyl((x, y, z), (x, y, z + .018), .0235, .0220, 14, "metal", GUN, .002)
        m.cyl((x, y, .528), (x, y, .578), .0245, None, 14, "metal", STEEL if i % 2 else BURNT, .002, hole=.60)
        for z in (.538, .548, .558):
            m.cyl((x, y, z), (x, y, z + .004), .0258, None, 14, "metal", GUN)
    # Clamp with bolted ears, plain disc, front disc with the bore in the middle.
    m.cyl((0, 0, .278), (0, 0, .304), .098, None, 24, "metal", BURNT, .004)
    for a in (.52, 2.62, 4.71):
        c, s = math.cos(a), math.sin(a)
        m.box((c * .098, s * .098, .291), (.026, .046, .034), "metal", STEEL, .004, rot=(0, 0, math.degrees(a)))
        m.bolts([(c * .100 - s * o, s * .100 + c * o, .308) for o in (-.013, .013)], .006, (0, 0, 1))
    m.cyl((0, 0, .424), (0, 0, .442), .095, None, 24, "metal", GUN, .004)
    m.cyl((0, 0, .508), (0, 0, .530), .098, None, 24, "metal", BURNT, .005)
    m.cyl((0, 0, .526), (0, 0, .536), .030, None, 14, "metal", STEEL, .002, hole=.78)
    return _flip(m)


def _launcher(m, cx, tips):
    """One box of sixteen tubes with its cowl and exhausts."""
    side = 1 if cx > 0 else -1
    cut = ((-.100, .072), (-.072, .100), (.072, .100), (.100, .072), (.100, -.072), (.072, -.100), (-.072, -.100), (-.100, -.072))
    cy = .070

    def slab(z0, z1, grow, cls, col, bevel=.005, panel=0.0):
        m.hull([(cx + x * grow, cy + y * grow, z) for x, y in cut for z in (z0, z1)], cls, col, bevel, panel)
    slab(-.215, .100, 1.0, "paint", W, .007, .012)
    slab(-.120, -.100, 1.035, "paint", shade(W, .88), .003)
    slab(.056, .082, 1.06, "metal", STEEL, .004)
    slab(.098, .150, .96, "metal", GUN, .003)
    m.bolts([(cx + x, cy + .107, .069) for x in (-.055, .055)], .009)
    # Tubes, some with a warhead showing.
    for a in range(4):
        for b in range(4):
            x, y = cx + (a - 1.5) * .0465, cy + (b - 1.5) * .0465
            z = .230 + .008 * ((a * 3 + b) % 2)
            m.cyl((x, y, .140), (x, y, z), .0222, None, 12, "metal", (.66, .66, .64), .0015, hole=.80)
            if (a, b) in tips:
                m.cyl((x, y, .165), (x, y, z + .010), .0150, None, 10, "paint", shade(W, 1.05))
                m.cyl((x, y, z + .010), (x, y, z + .040), .0150, .0060, 10, "metal", (.80, .78, .70))
                m.cyl((x, y, z + .040), (x, y, z + .054), .0072, .0040, 8, "metal", (.90, .38, .16))
    # Cowl: roof, floor and the four folded corners.
    for s in (-1, 1):
        m.hull([(cx + s * x, cy + y, z) for x, y in ((.0, .098), (.0, .110), (.080, .098), (.084, .110)) for z in (.095, .238)], "paint", shade(W, 1.04), .003)
        m.hull([(cx + s * x, cy + y, z) for x, y in ((.076, .098), (.082, .110), (.100, .076), (.112, .080)) for z in (.095, .238)], "paint", W, .003)
        m.hull([(cx + s * x, cy + y, z) for x, y in ((.100, .080), (.112, .082)) for z in (.095, .232)] + [(cx + s * x, cy + .030, z) for x in (.100, .112) for z in (.095, .205)], "paint", shade(W, .96), .003)
        m.hull([(cx + s * x, cy + y, z) for x, y in ((.076, -.098), (.082, -.110), (.100, -.076), (.112, -.080)) for z in (.095, .222)], "paint", shade(W, .95), .003)
        m.hull([(cx + s * x, cy + y, z) for x, y in ((.100, -.080), (.112, -.082)) for z in (.095, .222)] + [(cx + s * x, cy - .045, z) for x in (.100, .112) for z in (.095, .195)], "paint", shade(W, .92), .003)
    m.hull([(cx + x, cy + y, z) for x in (-.080, .080) for y in (-.110, -.099) for z in (.095, .215)], "paint", shade(W, .92), .003)
    # Hazard plates, louvres and hinges on the roof, status lights.
    for x in (-.045, .045):
        m.box((cx + x, cy + .1115, .172), (.050, .004, .030), "hazard", W, 0)
    for z in (-.165, .020):
        m.box((cx + side * .0875, cy + .0885, z), (.040, .004, .036), "hazard", W, 0, rot=(0, 0, -side * 45))
    m.box((cx, cy + .101, -.020), (.052, .008, .110), "dark", INK, .001)
    for i in range(8):
        m.box((cx, cy + .104, -.066 + i * .0132), (.050, .008, .005), "metal", GUN, 0, rot=(30, 0, 0))
    for x in (-.048, .048):
        m.box((cx + x, cy + .106, -.104), (.022, .014, .048), "metal", GUN, .003)
        m.box((cx + x, cy + .104, -.180), (.030, .010, .018), "metal", STEEL, .002)
    for y in (.012, -.024):
        m.box((cx + side * .1125, cy + y, .150), (.006, .024, .008), "glow", (.20, .92, .96), 0)
    m.box((cx + side * .102, cy + .030, -.060), (.008, .012, .040), "glow", (.20, .92, .96), 0)
    # Exhausts, burnt black at the mouth.
    for x in (-.046, .046):
        m.cyl((cx + x, cy + .060, -.190), (cx + x, cy + .128, -.268), .036, .034, 6, "metal", BURNT, .004, hole=.74)
    m.box((cx, cy - .030, -.238), (.150, .110, .060), "metal", GUN, .012)
    for i in range(4):
        m.box((cx, cy - .066 + i * .024, -.270), (.110, .009, .006), "dark", INK, 0)


def missile_pod():
    """Twin launcher on folding arms over a squat power pack."""
    m = Mesh(83)
    _launcher(m, -.112, {(1, 2), (2, 1), (1, 0), (3, 3)})
    _launcher(m, .112, {(1, 2), (1, 1), (2, 0), (0, 3)})
    # Power pack: three olive cells in front, radiators at the sides.
    m.box((0, -.115, -.030), (.250, .130, .250), "metal", GUN, .012)
    for x, w in ((-.088, .080), (0, .082), (.088, .080)):
        m.hull([(x + s * w / 2, y, z) for s in (-1, 1) for y, z in ((-.056, .060), (-.075, .125), (-.165, .130), (-.190, .100), (-.190, .02), (-.056, .02))], "paint", W, .008, .010)
    m.box((0, -.090, .132), (.046, .014, .012), "dark", INK, .002)
    m.mirror = True
    m.tube([(.030, -.110, .130), (.030, -.112, .146), (.030, -.150, .146), (.030, -.152, .130)], .0045, 7, "metal", STEEL)
    m.box((.142, -.112, -.050), (.040, .092, .120), "metal", STEEL, .007)
    m.box((.162, -.112, -.050), (.006, .068, .092), "dark", INK, .001)
    for i in range(6):
        m.box((.165, -.140 + i * .0112, -.050), (.006, .0045, .090), "metal", STEEL, 0)
    # Arm in two links with a piston beside it.
    links = ((.232, .078, -.150), (.232, -.045, .035), (.232, -.170, -.020))
    for (x, y0, z0), (_, y1, z1) in zip(links, links[1:]):
        d = Vector((0, y1 - y0, z1 - z0)).normalized()
        q = Vector((0, -d.z, d.y))
        m.hull([(x + o, y + q.y * r * k, z + q.z * r * k) for o in (-.011, .011) for y, z, r in ((y0, z0, .026), (y1, z1, .021)) for k in (-1, 1)], "paint", shade(W, .94), .004, .007)
    for (x, y, z), r in zip(links, (.036, .027, .024)):
        m.cyl((x - .030, y, z), (x + .016, y, z), r, None, 14, "metal", GUN, .004)
        m.cyl((x + .014, y, z), (x + .022, y, z), r * .62, None, 10, "metal", STEEL, .002)
    m.cyl((.226, .050, -.165), (.220, -.040, -.135), .016, None, 10, "metal", BURNT, .002)
    m.cyl((.220, -.030, -.138), (.214, -.125, -.110), .0095, None, 8, "metal", (.78, .78, .76))
    m.cyl((.216, .046, .040), (.216, .040, -.070), .013, None, 10, "metal", BURNT)
    # Feet on the shoulder plate.
    m.cyl((.135, -.165, .085), (.180, -.196, .110), .016, None, 9, "metal", BURNT)
    m.box((.186, -.200, .112), (.090, .016, .070), "metal", GUN, .005)
    m.box((.186, -.200, -.112), (.090, .016, .070), "metal", GUN, .005)
    m.bolts([(.186 + a, -.191, s * .112 + b) for s in (-1, 1) for a, b in ((-.032, -.022), (.032, .022))], .006)
    m.tube([(.050, -.180, .110), (.062, -.215, .130), (.110, -.215, .110), (.140, -.170, .050)], .010, 8, "dark", GUN)
    m.tube([(.120, -.090, -.140), (.150, -.130, -.190), (.120, -.170, -.170), (.080, -.150, -.130)], .009, 8, "metal", COPPER)
    m.mirror = False
    return _flip(m)


def laser():
    m = Mesh(84)
    _mount(m)
    m.box((0, .0, .02), (.15, .17, .26), "paint", W, .02, .02)
    m.box((0, .10, .02), (.07, .05, .15), "paint", shade(W, .9), .01)
    m.box((0, .118, .06), (.045, .025, .05), "glow", CYAN, .004)
    m.box((0, -.02, .33), (.10, .11, .38), "metal", STEEL, .018, .016)
    for s in (-1, 1):
        m.box((s * .053, .0, .32), (.012, .03, .28), "glow", CYAN, .003)
    m.cyl((0, -.02, .5), (0, -.02, .56), .068, .062, 12, "metal", GUN, .008)
    m.ball((0, -.02, .548), .044, "glow", CYAN, 2)
    m.tube([(.08, -.05, -.02), (.13, -.08, .06), (.12, -.06, .16), (.05, -.05, .2)], .017, 7, "glow", CYAN)
    m.box((0, -.10, .24), (.07, .05, .26), "metal", (.42, .30, .22), .01)
    return _flip(m)


def flamer():
    m = Mesh(85)
    _mount(m)
    m.box((0, .02, -.0), (.13, .15, .2), "paint", W, .016, .018)
    m.cyl((0, .02, .08), (0, .02, .42), .042, .038, 10, "metal", STEEL)
    for s in (-1, 1):
        m.cyl((s * .05, -.03, .06), (s * .05, -.03, .36), .018, None, 7, "metal", (.58, .40, .26))
    m.hull([(-.08, -.07, .1), (.08, -.07, .1), (-.08, -.07, .125), (.08, -.07, .125), (-.05, .12, .1), (.05, .12, .1), (-.05, .12, .125), (.05, .12, .125)], "metal", (.66, .46, .24), .008)
    m.cyl((0, .02, .37), (0, .02, .52), .064, .064, 12, "metal", (.70, .44, .22), hole=.66)
    for i in range(6):
        a = math.tau * i / 6
        for z in (.41, .46):
            m.ball((math.cos(a) * .064, .02 + math.sin(a) * .064, z), .013, "dark", DARK)
    m.ball((0, .02, .5), .034, "glow", (1, .5, .1))
    m.cyl((.10, -.05, .1), (.13, -.24, .02), .055, .058, 12, "metal", (.48, .47, .44), .012)
    m.box((.127, -.19, .10), (.05, .05, .012), "hazard", W, .003, rot=(-24, 0, 0))
    m.tube([(.09, -.02, .1), (.05, .02, .18), (.0, .05, .16)], .012, 6, "metal", (.6, .4, .25))
    return _flip(m)


def tesla():
    m = Mesh(86)
    _mount(m)
    m.box((0, 0, .02), (.15, .16, .24), "paint", W, .018, .02)
    m.cyl((0, 0, .13), (0, 0, .42), .045, .042, 10, "dark", DARK)
    for i in range(7):
        z = .16 + i * .036
        m.cyl((0, 0, z), (0, 0, z + .02), .064, None, 12, "metal", (.68, .40, .24))
    m.cyl((0, 0, .42), (0, 0, .46), .05, .035, 10, "metal", STEEL)
    m.ball((0, 0, .5), .05, "glow", (1, .55, .14), 2)
    for i in range(3):
        a = math.radians(90 + i * 120)
        x, y = math.cos(a) * .095, math.sin(a) * .095
        m.cyl((x, y, .08), (x, y, .44), .016, None, 7, "metal", STEEL)
        m.cyl((x, y, .43), (x * .75, y * .75, .52), .022, .012, 7, "metal", (.68, .40, .24))
    m.tube([(-.05, .08, -.04), (-.05, .14, .02), (.05, .14, .04), (.05, .08, .1)], .018, 7, "metal", (.62, .38, .24))
    return _flip(m)


def flak():
    m = Mesh(87)
    m.cyl((0, -.14, 0), (0, -.10, 0), .15, .14, 14, "metal", GUN, .008)
    m.hull([(-.08, -.1, .09), (.08, -.1, .09), (-.08, -.1, -.09), (.08, -.1, -.09), (-.05, .05, .05), (.05, .05, .05), (-.05, .05, -.05), (.05, .05, -.05)], "metal", STEEL, .012)
    m.cyl((-.14, .08, 0), (.14, .08, 0), .05, None, 12, "metal", GUN, .006)
    for s in (-1, 1):
        m.box((s * .085, .09, -.02), (.09, .12, .22), "paint", W, .014, .018)
        m.cyl((s * .085, .10, .08), (s * .085, .10, .18), .032, .028, 9, "metal", STEEL)
        m.cyl((s * .085, .10, .17), (s * .085, .10, .42), .015, None, 7, "metal", GUN)
        m.cyl((s * .085, .10, .40), (s * .085, .10, .455), .023, None, 7, "metal", STEEL, hole=.6)
    m.box((0, .15, -.02), (.05, .03, .1), "accent", W, .006)
    return _flip(m)


# -- small things ----------------------------------------------------------------------------
def missile():
    m = Mesh(91)
    m.cyl((0, 0, .20), (0, 0, -.12), .045, None, 9, "metal", (.86, .85, .82))
    m.cyl((0, 0, -.12), (0, 0, -.25), .046, .004, 9, "metal", (.80, .16, .10))
    m.cyl((0, 0, .02), (0, 0, .05), .048, None, 9, "metal", (.25, .25, .27))
    m.cyl((0, 0, .20), (0, 0, .235), .03, .04, 8, "dark", DARK)
    for i in range(4):
        q = Matrix.Rotation(math.pi / 4 + i * math.pi / 2, 3, "Z")
        m.hull([q @ Vector(p) for p in ((.04, .005, .1), (.04, -.005, .1), (.04, .005, .21), (.04, -.005, .21), (.10, .003, .18), (.10, -.003, .18), (.10, .003, .22), (.10, -.003, .22))], "metal", (.75, .20, .13), 0)
    return m


def crystal():
    """Energy crystal cluster."""
    m = Mesh(93)
    for x, z, h, r, tx, tz in ((0, 0, .46, .085, .02, .01), (.09, .03, .28, .055, .09, .03), (-.08, .05, .25, .05, -.08, .05), (.01, -.09, .22, .05, .02, -.08)):
        pts = [(x + math.cos(math.tau * i / 6) * r, .0, z + math.sin(math.tau * i / 6) * r * .8) for i in range(6)]
        pts += [(x + tx * .7 + math.cos(math.tau * i / 6) * r * .9, h * .68, z + tz * .7 + math.sin(math.tau * i / 6) * r * .7) for i in range(6)]
        m.hull(pts + [(x + tx, h, z + tz)], "glow", (.30, .78, 1.0), .006, edge=1.4)
    # Bits of scrap at its foot.
    for x, z, a in ((.10, -.05, 20), (-.11, -.03, 75), (.0, .11, 130)):
        m.box((x, .03, z), (.10, .035, .06), "metal", (.36, .24, .17), .0, rot=(a * .3, a, 24))
    return m
