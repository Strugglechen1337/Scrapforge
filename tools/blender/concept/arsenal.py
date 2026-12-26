"""Heavy weapon modules: autocannon, railgun and mortar. Run through build.py.

Modelled with the muzzle towards +z and turned round at the end, like the ones in mechs.py."""
from kit import *
from mechs import W, _flip

TEAL = (.16, .95, .82)
BRASS = (.72, .50, .22)
BORE = (.02, .02, .022)


def _plate(m, z=-.16):
    """Bolted wall plate with an eight-sided collar."""
    m.box((0, 0, z), (.27, .27, .03), "metal", GUN, .02)
    m.bolts([(x, y, z + .018) for x in (-.10, .10) for y in (-.10, .10)], .015, (0, 0, 1))
    m.cyl((0, 0, z + .01), (0, 0, z + .05), .105, .10, 8, "metal", STEEL, .006)
    m.cyl((0, 0, z + .04), (0, 0, z + .09), .07, None, 10, "dark", DARK)


def autocannon():
    m = Mesh(101)
    _plate(m)
    # Receiver with a raised back and a side plate.
    m.hull([(x, y, z) for x in (-.075, .075) for y, z in ((-.09, -.09), (.075, -.09), (.095, -.04), (.095, .05), (.075, .16), (-.09, .16))], "paint", W, .014, .018)
    m.box((0, .105, -.04), (.07, .05, .13), "metal", GUN, .01, taper=(.8, .7))
    m.box((-.08, .02, -.04), (.02, .09, .10), "paint", shade(W, 1.1), .008)
    m.box((-.079, .03, .06), (.014, .035, .08), "dark", DARK, .004)
    # Sight with a green lens.
    m.box((0, .118, .115), (.055, .055, .06), "paint", shade(W, .95), .008, taper=(.8, .7))
    m.cyl((0, .118, .14), (0, .118, .152), .018, .017, 10, "glow", (.25, .95, .55))
    # Barrel: slotted jacket, tube, muzzle brake.
    m.cyl((0, .0, .15), (0, .0, .34), .056, .056, 14, "metal", STEEL, .006)
    for i in range(4):
        m.cyl((0, .0, .185 + i * .032), (0, .0, .197 + i * .032), .0585, None, 14, "dark", BORE)
    m.cyl((0, .0, .33), (0, .0, .365), .062, .05, 14, "metal", STEEL, .005)
    m.cyl((0, .0, .35), (0, .0, .60), .034, .032, 12, "metal", (.40, .39, .39))
    m.cyl((0, .0, .585), (0, .0, .615), .046, None, 12, "metal", STEEL, .005)
    m.cyl((0, .0, .61), (0, .0, .72), .054, .05, 12, "metal", (.42, .41, .40), .005, hole=.55)
    for s in (-1, 1):
        for z in (.64, .68):
            m.box((s * .047, 0, z), (.018, .05, .02), "dark", BORE, .003)
    # Recoil cylinder below the barrel.
    m.cyl((0, -.065, .15), (0, -.065, .33), .018, None, 8, "metal", STEEL)
    m.cyl((0, -.065, .31), (0, -.065, .35), .026, .02, 9, "metal", GUN)
    m.box((0, -.035, .335), (.02, .05, .02), "metal", GUN, .003)
    # Ammunition box with straps on one side, feed hose behind it.
    m.box((-.125, -.055, .045), (.10, .13, .16), "paint", shade(W, .9), .014, .016)
    for z in (.0, .09):
        m.box((-.125, -.05, z), (.108, .14, .014), "metal", GUN, .003)
    m.box((-.176, -.085, .045), (.008, .04, .10), "hazard", W, .002)
    m.tube([(-.10, -.10, -.03), (-.09, -.13, -.07), (-.03, -.10, -.11)], .016, 7, "dark", GUN)
    m.box((.079, .0, .03), (.012, .02, .14), "accent", W, .003)
    return _flip(m)


def railgun():
    m = Mesh(103)
    _plate(m)
    m.box((0, .0, -.05), (.13, .15, .10), "metal", GUN, .012, .014)
    # Housing: olive shell above and below, the coil shows in between.
    m.hull([(x, y, z) for x in (-.07, .07) for y, z in ((.035, -.02), (.115, -.02), (.14, .02), (.14, .14), (.085, .22), (.045, .22))], "paint", W, .012, .016)
    m.hull([(x, y, z) for x in (-.06, .06) for y, z in ((-.04, -.02), (-.10, .0), (-.10, .14), (-.075, .24), (-.045, .24))], "paint", shade(W, .92), .012, .014)
    m.box((0, .148, .07), (.05, .014, .12), "dark", DARK, .003)
    for i in range(5):
        m.box((0, .155, .025 + i * .023), (.054, .012, .009), "metal", STEEL, .002)
    m.box((0, .123, .172), (.055, .045, .012), "glow", TEAL, .003, rot=(-32, 0, 0))
    m.cyl((0, 0, .0), (0, 0, .03), .072, None, 14, "metal", STEEL, .005)
    m.cyl((0, 0, .03), (0, 0, .13), .044, None, 12, "glow", TEAL)
    for i in range(4):
        m.cyl((0, 0, .043 + i * .022), (0, 0, .049 + i * .022), .049, None, 12, "dark", GUN)
    for z in (.028, .13):
        m.cyl((0, 0, z), (0, 0, z + .018), .056, None, 14, "metal", BRASS, .003)
    m.cyl((0, 0, .15), (0, 0, .25), .034, .026, 10, "metal", GUN)
    # Two U-shaped rails with teeth and the glowing rod between them.
    for s in (1, -1):
        m.box((0, s * .066, .45), (.092, .022, .54), "metal", STEEL, .006)
        for x in (-.041, .041):
            m.box((x, s * .047, .45), (.013, .044, .54), "metal", (.42, .42, .43), .004)
        m.box((0, s * .066, .24), (.106, .036, .10), "metal", GUN, .008)
        for i in range(5):
            m.box((0, s * .045, .33 + i * .062), (.05, .018, .028), "dark", GUN, .004)
            m.box((0, s * .0345, .33 + i * .062), (.03, .004, .012), "glow", TEAL, .001)
        for x in (-.0485, .0485):
            m.box((x, s * .054, .655), (.004, .022, .09), "hazard", W, .001)
            m.box((x, s * .054, .33), (.004, .022, .06), "hazard", W, .001)
    m.box((0, .083, .69), (.03, .014, .05), "metal", GUN, .003)
    m.cyl((0, 0, .24), (0, 0, .62), .0095, .008, 8, "glow", TEAL)
    # Capacitor tank.
    m.cyl((0, -.135, .0), (0, -.135, .17), .042, None, 12, "metal", GUN, .008)
    m.cyl((0, -.135, .17), (0, -.135, .20), .038, .02, 12, "metal", STEEL)
    for z in (.02, .14):
        m.cyl((0, -.135, z), (0, -.135, z + .014), .045, None, 12, "metal", BRASS)
    m.tube([(0, -.13, .0), (0, -.13, -.05), (0, -.06, -.09)], .015, 7, "dark", GUN)
    m.box((.074, .06, .05), (.012, .03, .12), "accent", W, .003)
    return _flip(m)


def mortar():
    """Sits on a base plate; the tube points up and forward."""
    m = Mesh(105)
    m.box((0, -.01, 0), (.34, .035, .36), "metal", GUN, .02)
    m.bolts([(x, .01, z) for x in (-.135, .135) for z in (-.145, .145)], .018)
    for s in (-1, 1):
        # A-frame: two legs that meet at the trunnion.
        for z0 in (-.10, .12):
            m.hull([(s * x, y, z) for x in (.112, .142) for y, z in ((.0, z0 - .032), (.0, z0 + .032), (.20, z0 * .22 - .03), (.20, z0 * .22 + .03))], "paint", shade(W, .96), .006)
        m.cyl((s * .108, .20, 0), (s * .148, .20, 0), .058, None, 14, "paint", shade(W, 1.02), .006)
        m.cyl((s * .146, .20, 0), (s * .164, .20, 0), .036, .033, 12, "metal", STEEL, .004)
        m.bolts([(s * .143, .03, -.10), (s * .143, .03, .12)], .012, (s, 0, 0))
    m.cyl((-.10, .035, .12), (.10, .035, .12), .026, None, 10, "metal", STEEL)
    for x in (-.06, .06):
        m.cyl((x - .012, .035, .12), (x + .012, .035, .12), .034, None, 10, "metal", GUN)
    # Tube, 52 degrees up.
    a = math.radians(52)
    d = Vector((0, math.sin(a), math.cos(a)))
    c = Vector((0, .20, 0))
    at = lambda t: c + d * t
    m.cyl(at(-.17), at(-.12), .072, .096, 8, "metal", GUN, .008)
    m.cyl(at(-.12), at(.05), .102, None, 8, "paint", W, .010, .014)
    m.cyl(at(.04), at(.20), .088, None, 16, "paint", shade(W, 1.05))
    m.cyl(at(.195), at(.215), .0905, None, 16, "metal", BRASS)
    m.cyl(at(.21), at(.31), .089, .091, 16, "metal", (.52, .52, .53), .005, hole=.80)
    up = Vector((0, math.cos(a), -math.sin(a)))
    p, q = at(-.10) + up * .105, at(.06) + up * .105
    m.cyl(p, q, .013, None, 7, "paint", shade(W, .9))
    for e in (p, q):
        m.cyl(e - up * .02, e + up * .016, .022, None, 6, "paint", shade(W, 1.05))
    # Shell crate beside the frame.
    m.box((.245, .065, .02), (.15, .14, .24), "paint", shade(W, .92), .012, .016)
    m.box((.245, .137, .02), (.06, .008, .16), "dark", DARK, .002)
    for z in (-.045, .0, .045, .09):
        m.ball((.245, .137, z), .022, "metal", BRASS)
    m.box((.245, .138, -.075), (.13, .008, .03), "hazard", W, .002)
    return _flip(m)


def shell():
    """Mortar round, nose towards -z like the missile."""
    m = Mesh(107)
    m.cyl((0, 0, .10), (0, 0, -.06), .065, None, 10, "metal", (.36, .36, .30))
    m.cyl((0, 0, -.06), (0, 0, -.19), .065, .008, 10, "metal", (.80, .42, .14))
    m.cyl((0, 0, .02), (0, 0, .045), .068, None, 10, "metal", BRASS)
    m.cyl((0, 0, .10), (0, 0, .19), .03, .02, 8, "metal", GUN)
    for i in range(4):
        q = Matrix.Rotation(i * math.pi / 2, 3, "Z")
        m.hull([q @ Vector(p) for p in ((.015, .004, .11), (.015, -.004, .11), (.015, .004, .2), (.015, -.004, .2), (.07, .003, .15), (.07, -.003, .15), (.07, .003, .2), (.07, -.003, .2))], "metal", GUN, 0)
    return m
