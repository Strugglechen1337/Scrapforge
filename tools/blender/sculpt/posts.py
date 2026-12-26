"""What stands in the field for the tasks between the waves: a gun tower that changes sides, sandbags for
the soldiers, and the mast that goes up on a captured building. World metres: a mech stands two metres tall.
Tower: base, turret and gun each around their own pivot; scripts/allies_3d.gd puts them together."""
from shop import *


def around(count, start=0.0):
    for i in range(count):
        a = math.radians(start + 360 * i / count)
        yield math.degrees(a), vec((math.cos(a), 0, math.sin(a)))


# -- gun tower ------------------------------------------------------------------------------------
def tower_base():
    s = Shop((-.80, -.03, -.80), (.80, 1.46, .80), .0078)
    # Footing of cast concrete with chipped rims.
    foot = [d * .70 for _, d in around(8, 22.5)]
    s.add(hull([p + Y * y for p in foot for y in (-.02, .10)], .018), "concrete")
    s.add(hull([p * .86 + Y * y for p in foot for y in (.08, .20)], .014), "concrete")
    for a, d in around(8):
        s.cut(ball(d * .69 + Y * .11 + vec((.02, 0, .03)), .045 if a % 90 else .02), "concrete", .01)
        s.add(disc(d * .50 + Y * .18, d * .50 + Y * .225, .030, None, .003), "gun")
        s.add(ellipsoid(d * .50 + Y * .228, (.016, .016, .016)), "metal")
    # Column with four struts.
    s.add(disc((0, .18, 0), (0, 1.16, 0), .235, .205, .010), "gun")
    for y in (.30, .56, .84, 1.08):
        s.add(disc((0, y, 0), (0, y + .040, 0), .262, None, .006), "metal")
    for a, d in around(4, 45):
        side = np.cross(Y, d)
        s.add(hull([d * r + Y * y + side * q for r, y in ((.20, 1.10), (.27, 1.10), (.54, .19), (.42, .19)) for q in (-.050, .050)], .006), "armour")
        for y, r in ((.34, .475), (.62, .395), (.90, .315)):
            s.add(ellipsoid(d * r + Y * y, (.014, .014, .014)), "metal")
        s.stripes(hull([d * r + Y * y + side * q for r in (.30, .70) for y in (.18, .40) for q in (-.07, .07)], .001))
    # Armour plates between them, one with a cabinet, one with a ladder.
    for a, d in around(4):
        m = frame(Y, d)
        s.add(box(d * .245 + Y * .70, (.235, .46, .030), .008, m), "armour")
        for u in SIDES:
            for v in (.52, .88):
                s.add(ellipsoid(d * .262 + Y * v + m[0] * u * .095, (.0105, .0105, .0105)), "metal")
    s.crate((0, .335, .345), (.26, .24, .15))
    s.vent((0, .72, .1), Z, Y, .13, .17, 5)
    s.add(wire(curve([(.09, .46, .33), (.13, .58, .34), (.12, .74, .29), (.15, .98, .26)], 8), .012), "rubber")
    for x in (-.095, .095):
        s.add(rod((x, .16, -.36), (x, 1.24, -.335), .0125), "metal")
    for i in range(8):
        s.add(rod((-.095, .24 + i * .125, -.357), (.095, .24 + i * .125, -.357), .0105), "metal")
    # Collar with a walkway and lamps all round.
    s.add(disc((0, 1.13, 0), (0, 1.24, 0), .30, .47, .008), "gun")
    s.add(hull([d * .56 + Y * y for _, d in around(8, 22.5) for y in (1.235, 1.285)], .008), "armour")
    s.cut(disc((0, 1.268, 0), (0, 1.35, 0), .43, None, .002), "gun")
    s.add(disc((0, 1.25, 0), (0, 1.33, 0), .33, None, .005), "gun")
    for a, d in around(8):
        s.add(box(d * .528 + Y * 1.262, (.20, .036, .030), .006, frame(Y, d)), "seam")
        s.add(box(d * .538 + Y * 1.262, (.165, .020, .030), .004, frame(Y, d)), "cyan")
    for a, d in around(16, 11):
        s.add(ellipsoid(d * .475 + Y * 1.287, (.010, .010, .010)), "metal")
    # Ammunition at its foot.
    s.crate((-.44, .27, .22), (.20, .15, .30), "drum", (0, 38, 0))
    s.crate((-.43, .405, .20), (.17, .12, .25), "armour", (0, 52, 0))
    return s.c


def tower_turret():
    s = Shop((-.62, -.04, -.66), (.62, .92, .56), .0074)
    s.add(disc((0, -.03, 0), (0, .05, 0), .31, None, .005), "gun")
    s.block([(.20, .04, .30), (.34, .04, .10), (.34, .04, -.26), (.24, .04, -.44), (.17, .40, .16), (.25, .44, .00), (.26, .44, -.24), (.18, .40, -.38)], soft=.012)
    # Shield in front, open for the barrels.
    for i in SIDES:
        s.add(hull([(i * x, y, z) for x, y, z in ((.17, .02, .37), (.17, .46, .28), (.44, .06, .24), (.40, .42, .16), (.17, .02, .34), (.17, .46, .25), (.44, .06, .21), (.40, .42, .13))], .006), "armour")
        s.stripes(hull([(i * x, y, z) for x in (.31, .50) for y in (.00, .20) for z in (.0, .5)], .001))
        s.row((i * .21, .06, .1), (i * .21, .40, .1), 5, Z, .0110, "metal")
        s.row((i * .38, .09, .05), (i * .36, .38, .05), 4, Z, .0110, "metal")
        # Drums of ammunition on both sides.
        s.add(disc((i * .30, .24, -.14), (i * .47, .24, -.14), .155, None, .010), "drum")
        s.add(disc((i * .46, .24, -.14), (i * .485, .24, -.14), .095, None, .005), "gun")
        for a in range(0, 360, 60):
            q = vec((i * .474, .24 + math.sin(math.radians(a)) * .122, -.14 + math.cos(math.radians(a)) * .122))
            s.add(ellipsoid(q, (.011, .011, .011)), "metal")
        s.add(wire(curve([(i * .38, .37, -.06), (i * .33, .44, .06), (i * .22, .40, .16), (i * .13, .30, .20)], 8), .030), "brass")
        s.vent((i * .1, .22, -.33), (i, .15, -.25), Y, .14, .16, 4)
    s.add(box((0, .24, .22), (.34, .19, .12), .014), "gun")
    # Roof: hatch, eye, lamp, aerial.
    s.add(disc((-.05, .42, -.14), (-.05, .465, -.14), .125, None, .006), "armour")
    s.groove((-.13, .467, -.14), (.03, .467, -.14))
    s.handle((-.09, .462, -.09), (-.01, .462, -.09), (0, .028, 0))
    s.add(hull([(i * .060 + .13, y, z) for i in SIDES for y, z in ((.40, .10), (.40, -.06), (.52, .07), (.52, -.05))], .008), "gun")
    s.lamp((.13, .465, .10), .044, Z, "cyan")
    s.lamp((-.15, .50, .08), .058)
    s.add(rod((-.15, .40, .06), (-.15, .50, .06), .013), "gun")
    s.aerial((.17, .42, -.28), .46)
    return s.c


def tower_gun():
    s = Shop((-.20, -.10, -.10), (.20, .10, .80), .0056)
    s.add(box((0, 0, -.01), (.29, .13, .13), .016), "gun")
    for i in SIDES:
        x = i * .082
        s.add(disc((x, 0, .03), (x, 0, .70), .0205, None, .002), "steel")
        s.add(disc((x, 0, .04), (x, 0, .30), .042, .037, .004), "gun")
        for z in (.10, .15, .20, .25):
            for a in range(0, 360, 60):
                d = vec((math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
                s.cut(ball(vec((x, 0, z)) + d * .042, .0125), "seam")
        s.add(disc((x, 0, .64), (x, 0, .76), .032, .029, .003), "gun")
        s.cut(disc((x, 0, .70), (x, 0, .82), .0150), "seam")
        for z in (.675, .715):
            s.cut(box((x, 0, z), (.09, .014, .018), .002), "seam")
    s.add(box((0, 0, .36), (.17, .028, .034), .004), "metal")
    return s.c


# -- sandbags: a bow of 100 degrees, one metre from its middle -------------------------------------
def sandbags():
    s = Shop((-1.06, -.02, -.10), (1.06, .60, 1.30), .0080)
    dice = np.random.default_rng(3)
    for row, count in enumerate((7, 6, 5)):
        for i in range(count):
            a = math.radians((i - (count - 1) / 2) * 15.2 + dice.uniform(-1.5, 1.5))
            at = vec((math.sin(a) * 1.02, .070 + row * .118, math.cos(a) * 1.02 + dice.uniform(-.015, .015)))
            rot = (dice.uniform(-5, 5), math.degrees(a) + dice.uniform(-7, 7), dice.uniform(-6, 6))
            s.add(box(at, (.268, .118, .165), .056, rot), "canvas" if dice.random() < .6 else "wrap", .010)
            m = matrix(rot)
            for u in SIDES:
                s.add(ellipsoid(at + m[0] * u * .138, (.020, .030, .050), rot), "wrap", .020)
            s.cut(rod(at - m[0] * .12 + m[2] * .082, at + m[0] * .12 + m[2] * .082, .004), "seam")
    s.crate((.16, .11, .70), (.30, .20, .20), "armour", (0, 14, 0))
    s.crate((-.24, .085, .72), (.20, .15, .28), "drum", (0, -30, 0))
    return s.c


# -- mast for a captured building; the flag itself is cloth in Godot -------------------------------
def mast():
    s = Shop((-.40, -.02, -.40), (.40, 2.32, .46), .0092)
    s.add(box((0, .02, 0), (.50, .05, .50), .008), "armour")
    s.add(disc((0, .02, 0), (0, .22, 0), .095, .060, .006), "gun")
    s.add(rod((0, .15, 0), (0, 2.22, 0), .026, .018), "metal")
    s.add(ball((0, 2.25, 0), .036), "brass")
    for a, d in around(4, 45):
        s.add(ellipsoid(d * .30 + Y * .05, (.018, .018, .018)), "metal")
        s.add(rod(d * .27 + Y * .05, Y * .72, .0115), "gun")
    s.add(disc((0, .70, 0), (0, .76, 0), .046, None, .004), "gun")
    # Dish and transmitter.
    way = vec((.35, .55, 1.0)) / np.linalg.norm(vec((.35, .55, 1.0)))
    hub = vec((.06, .98, .09))
    s.add(rod((0, .92, 0), hub, .022), "gun")
    s.add(ellipsoid(hub + way * .06, (.27, .27, .095), frame(Y, way)), "steel")
    s.cut(ellipsoid(hub + way * .155, (.255, .255, .130), frame(Y, way)), "gun")
    for a in (20, 140, 260):
        f = frame(Y, way)
        q = f[0] * math.cos(math.radians(a)) + f[1] * math.sin(math.radians(a))
        s.add(rod(hub + way * .07 + q * .22, hub + way * .29, .0095), "metal")
    s.add(disc(hub + way * .25, hub + way * .32, .030, None, .004), "gun")
    s.add(box((-.03, .42, -.10), (.20, .26, .12), .010), "armour")
    s.add(box((-.03, .46, -.165), (.13, .070, .012), .003), "cyan")
    s.add(wire(curve([(.02, .30, -.10), (.09, .20, -.06), (.06, .60, .03), (.03, .90, .03)], 8), .010), "rubber")
    return s.c


# Towers of the swarm wear its red.
COATS = {"gun_tower": ("gun_tower_foe", {"armour": ((.50, .125, .085), "painted"), "drum": ((.20, .19, .18), "painted")})}
SETS = {
    "gun_tower": (2048, [("base", tower_base, 9000), ("turret", tower_turret, 6500), ("gun", tower_gun, 1800)]),
    "field_post": (1024, [("bags", sandbags, 4200), ("mast", mast, 2400)]),
}
