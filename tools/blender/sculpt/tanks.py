"""Three tanks the pilot can find. World metres: a mech stands two metres tall.
Every piece is modelled around its own pivot; scripts/tank_3d.gd puts them together."""
from shop import *


def lerp(a, b, t):
    return vec(a) * (1 - t) + vec(b) * t


# -- light recon tank -----------------------------------------------------------------------------
def recon_hull():
    s = Shop((-.80, .10, -1.35), (.80, 1.02, 1.36), .0074)
    # Tub, glacis, deck.
    s.block([(.375, .20, -1.02), (.375, .20, .82), (.375, .42, 1.12), (.375, .56, 1.08), (.375, .60, -1.10), (.375, .40, -1.14)])
    s.block([(.60, .52, -1.12), (.60, .52, 1.02), (.46, .70, .46), (.46, .735, .20), (.46, .735, -.98), (.56, .60, -1.14)])
    # Fenders with folded noses.
    for i in SIDES:
        s.add(hull([(i * x, y, z) for x in (.36, .735) for y, z in ((.520, -1.16), (.545, -1.16), (.545, 1.10), (.520, 1.10))], .004), "armour")
        s.add(hull([(i * x, y, z) for x in (.385, .735) for y, z in ((.545, 1.09), (.520, 1.09), (.385, 1.305), (.403, 1.320))], .004), "armour")
        s.add(hull([(i * x, y, z) for x in (.385, .735) for y, z in ((.545, -1.15), (.520, -1.15), (.440, -1.28), (.460, -1.29))], .004), "armour")
        s.stripes(hull([(i * x, y, z) for x in (.42, .705) for y, z in ((.56, 1.105), (.50, 1.105), (.355, 1.295), (.425, 1.33))], .002))
        s.lamps((i * .545, .600, 1.015), .036)
        for z in (-.85, -.45, 0, .45, .85):
            s.add(box((i * .722, .532, z), (.020, .040, .070), .004), "armour")
        # Boxes, rolls and tools along the side.
        s.crate((i * .650, .625, .42), (.13, .13, .30))
        s.panel((i * .50, .63, .10), (i, .55, 0), (0, 1, 0), .30, .10, .010)
        s.groove((i * .612, .56, -.10), (i * .612, .56, .30))
    s.cylinder_bag((.635, .625, -1.00), (.635, .625, -.36), .078)
    s.cylinder_bag((-.635, .620, -.98), (-.635, .620, -.52), .072)
    s.cylinder_bag((-.40, .815, -.98), (.40, .815, -.98), .082, straps=3)
    s.add(box((.13, .775, -.80), (.52, .060, .16), .010), "armour")
    s.add(rod((-.72, .600, .05), (-.72, .600, .62), .011), "holster2")
    s.add(box((-.72, .600, .68), (.055, .022, .13), .006), "metal")
    # Drivers' hoods and hatches on the glacis.
    s.slit((.20, .700, .56), .20)
    s.slit((-.20, .700, .56), .20)
    for x in (-.20, .20):
        s.add(disc((x, .70, .30), (x, .752, .30), .105, None, .006), "armour")
        s.groove((x - .07, .752, .30), (x + .07, .752, .30), .003)
        s.handle((x - .03, .75, .355), (x + .03, .75, .355), (0, .022, 0))
    s.groove((-.42, .592, .90), (.42, .592, .90))
    for x in (-.30, .30):
        s.hook((x, .47, 1.095), .040)
        s.hook((x * .9, .66, .82), .030, (0, .6, .8))
    s.row((-.33, .35, .5), (.33, .35, .5), 8, (0, 0, 1), .0115)
    s.row((-.40, .60, .5), (.40, .60, .5), 9, (0, .55, 1), .0105)
    for i in SIDES:
        s.row((i * .44, .55, -.90), (i * .44, .55, .90), 15, (i * .0 + i, .9, 0), .0100)
    # Engine deck.
    for x in (-.24, 0, .24):
        s.vent((x, .60, -.62), (0, 1, 0), (0, 0, 1), .16, .17, 5)
    s.vent((0, .48, -.9), (0, 0, -1), (0, 1, 0), .44, .12, 4)
    for i in SIDES:
        s.add(disc((i * .30, .44, -1.10), (i * .30, .46, -1.22), .042, None, .004), "gun")
        s.cut(disc((i * .30, .455, -1.18), (i * .30, .465, -1.30), .030), "seam")
    s.add(disc((0, .70, .02), (0, .765, .02), .40, None, .006), "gun")
    return s.c


def recon_turret():
    s = Shop((-.62, -.03, -.72), (.62, 1.12, .60), .0072)
    s.add(disc((0, -.02, 0), (0, .03, 0), .345, None, .004), "gun")
    s.block([(.25, .02, .46), (.41, .02, .16), (.41, .02, -.30), (.25, .02, -.50), (.19, .235, .32), (.29, .265, .10), (.30, .265, -.24), (.20, .250, -.40)], soft=.012)
    # Mantlet.
    s.add(hull([(i * x, y, z) for i in SIDES for x, y, z in ((.20, .05, .38), (.20, .20, .34), (.17, .07, .50), (.17, .175, .48))], .010), "gun")
    s.hatch((-.02, .270, -.02), .135)
    for i in SIDES:
        s.add(hull([(i * x, y, z) for x in (.13, .22) for y, z in ((.24, .15), (.315, .16), (.320, .24), (.24, .28))], .005), "armour")
        p = s.surface((i * .175, .285, .20), Z)
        s.cut(box(p, (.070, .046, .026), .003), "seam")
        s.add(box(p - Z * .008, (.062, .036, .012), .002), "cyan")
        # Side plates, rails, stripes.
        s.panel((i * .20, .14, -.13), (i, .55, 0), (0, 1, 0), .20, .15, .010)
        s.row((i * .22, .055, -.28), (i * .22, .055, .14), 6, (i, .35, 0), .0095)
        s.add(wire([(i * .29, .12, -.36), (i * .37, .16, -.50), (i * .30, .16, -.66)], .0095), "metal")
        s.add(wire([(i * .29, .24, -.30), (i * .37, .275, -.46), (i * .30, .275, -.66)], .0095), "metal")
        for a, b in (((i * .37, .16, -.50), (i * .37, .275, -.47)), ((i * .30, .16, -.66), (i * .30, .275, -.66))):
            s.add(rod(a, b, .0085), "metal")
    for y in (.16, .275):
        s.add(rod((-.30, y, -.66), (.30, y, -.66), .0095), "metal")
    s.add(rod((0, .16, -.66), (0, .275, -.66), .0085), "metal")
    s.cylinder_bag((-.24, .145, -.555), (.24, .145, -.555), .068)
    s.stripes(hull([(x, y, z) for x in (.24, .60) for y, z in ((.05, -.02), (.05, .12), (.26, .06), (.26, -.08))], .001))
    # Searchlight, smoke tubes, aerials.
    s.add(rod((.20, .26, -.18), (.20, .37, -.18), .014), "gun")
    s.lamp((.20, .425, -.165), .062)
    for i in SIDES:
        s.add(rod((.20 + i * .078, .425, -.18), (.20 + i * .070, .36, -.18), .009), "gun")
    for q in range(3):
        a = vec((-.33 - q * .012, .165 + q * .002, .14 - q * .062))
        s.add(disc(a, a + vec((-.060, .055, .055)), .021, None, .003), "gun")
        s.cut(disc(a + vec((-.05, .046, .046)), a + vec((-.08, .073, .073)), .014), "seam")
    s.aerial((-.18, .262, -.32), .62)
    s.aerial((.24, .255, -.36), .80, (.02, 0, -.08))
    return s.c


def recon_gun():
    s = Shop((-.20, -.09, -.12), (.20, .09, .98), .0058)
    s.add(box((0, 0, 0), (.30, .115, .14), .018), "gun")
    for i in SIDES:
        x = i * .085
        s.add(disc((x, 0, .04), (x, 0, .90), .0195, None, .002), "steel")
        s.add(disc((x, 0, .05), (x, 0, .15), .040, .034, .004), "gun")
        for q in range(9):
            z = .165 + q * .023
            s.add(disc((x, 0, z), (x, 0, z + .013), .0335, None, .004), "gun")
        s.add(disc((x, 0, .37), (x, 0, .40), .030, None, .003), "metal")
        s.add(disc((x, 0, .84), (x, 0, .94), .029, None, .003), "gun")
        s.cut(disc((x, 0, .88), (x, 0, 1.0), .0145), "seam")
        for a in range(0, 360, 90):
            d = vec((math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
            s.cut(disc(vec((x, 0, .885)) + d * .016, vec((x, 0, .885)) + d * .05, .0100), "seam")
    s.add(box((0, .0, .42), (.17, .022, .030), .004), "gun")
    return s.c


# -- heavy siege tank -----------------------------------------------------------------------------
def siege_hull():
    s = Shop((-1.10, .06, -1.62), (1.10, 1.42, 1.72), .0092)
    s.block([(.47, .20, -1.20), (.47, .20, .92), (.47, .46, 1.24), (.47, .66, 1.18), (.47, .74, -1.28), (.47, .44, -1.32)])
    # Glacis and deck.
    s.block([(.80, .62, -1.30), (.80, .62, 1.10), (.58, .90, .60), (.62, .93, .40), (.62, .93, -1.16), (.76, .74, -1.32)], soft=.012)
    for i in SIDES:
        # Fenders and heavy skirts.
        s.add(hull([(i * x, y, z) for x in (.44, .87) for y, z in ((.60, 1.16), (.70, 1.10), (.70, .60), (.60, .60), (.44, 1.42), (.50, 1.44), (.64, 1.28))], .008), "armour")
        s.stripes(hull([(i * x, y, z) for x in (.48, .84) for y, z in ((.72, 1.16), (.60, 1.18), (.42, 1.42), (.52, 1.48))], .002))
        for z0, z1 in ((-1.26, -.66), (-.64, -.06), (-.04, .50), (.52, 1.02)):
            s.add(hull([(i * x, y, z) for x, y in ((.80, .74), (.80, .34), (.875, .74), (.90, .60), (.90, .34)) for z in (z0, z1)], .008), "armour")
            for y in (.38, .68):
                s.row((i * .5, y, z0 + .05), (i * .5, y, z1 - .05), 6, (i, 0, 0), .0125)
        s.lamps((i * .60, .775, 1.03), .044)
        # Sponson with its own gun.
        s.add(disc((i * .84, .52, .22), (i * .84, .90, .22), .165, None, .008), "gun")
        for y in (.50, .86):
            s.add(disc((i * .84, y, .22), (i * .84, y + .05, .22), .215, None, .008), "armour")
            for a in range(0, 360, 40):
                s.add(ellipsoid((i * .84 + math.cos(math.radians(a)) * .185, y + .05, .22 + math.sin(math.radians(a)) * .185), (.011, .011, .011)), "metal")
        s.add(box((i * .87, .70, .36), (.17, .17, .12), .012), "gun")
        s.add(disc((i * .87, .70, .38), (i * .87, .70, .62), .040, None, .003), "steel")
        s.add(disc((i * .87, .70, .56), (i * .87, .70, .66), .055, None, .004), "gun")
        s.cut(disc((i * .87, .70, .60), (i * .87, .70, .72), .030), "seam")
        s.add(disc((i * .84, .91, .22), (i * .84, .94, .22), .10, None, .006), "armour")
    for x in (.34, .56):
        s.add(disc((x, .88, -1.08), (x, 1.18, -1.08), .056, None, .005), "gun")
        for y in (.96, 1.02, 1.08, 1.14):
            for a in range(0, 360, 45):
                d = vec((math.cos(math.radians(a)), 0, math.sin(math.radians(a))))
                s.cut(ball(vec((x, y, -1.08)) + d * .056, .013), "seam")
        s.add(wire(curve([(x, 1.16, -1.08), (x, 1.27, -1.08), (x, 1.33, -1.12), (x, 1.345, -1.20)], 6), .034), "steel")
        s.cut(disc((x, 1.345, -1.19), (x, 1.35, -1.30), .025), "seam")
    s.cylinder_bag((-.62, 1.02, -1.10), (.10, 1.02, -1.10), .105, "drum", 3, "gun")
    # Drivers, hooks, seams.
    s.slit((.24, .865, .72), .22)
    s.slit((-.24, .865, .72), .22)
    s.groove((-.52, .80, .99), (.52, .80, .99))
    for x in (-.34, .34):
        s.hook((x, .55, 1.215), .050)
    s.row((-.42, .40, .6), (.42, .40, .6), 9, (0, 0, 1), .0140)
    s.row((-.52, .74, .6), (.52, .74, .6), 11, (0, .55, 1), .0135)
    for i in SIDES:
        s.row((i * .55, .80, -1.05), (i * .55, .80, .45), 16, (i, 1, 0), .0125)
    for x in (-.30, 0, .30):
        s.vent((x, .80, -.76), (0, 1, 0), (0, 0, 1), .20, .20, 5)
    s.vent((0, .56, -1.0), (0, 0, -1), (0, 1, 0), .56, .16, 5)
    # Arms of the blade.
    for i in SIDES:
        s.add(hull([(i * x, y, z) for x in (.28, .36) for y, z in ((.30, 1.05), (.44, 1.05), (.34, 1.62), (.24, 1.62))], .008), "gun")
        s.add(disc((i * .26, .37, 1.12), (i * .38, .37, 1.12), .070, None, .006), "gun")
        s.add(disc((i * .32, .52, 1.16), (i * .32, .42, 1.60), .030, None, .004), "steel")
    s.add(disc((0, .90, .06), (0, .965, .06), .52, None, .008), "gun")
    return s.c


def siege_blade():
    s = Shop((-1.12, -.36, -.18), (1.12, .36, .26), .0080)
    # Curved sheet: a slice of a tube.
    def sheet(x, y, z):
        d = np.abs(np.sqrt((z - .34) ** 2 + (y - .02) ** 2) - .42) - .020
        d = smax(d, z - .10 - .18 * np.abs(y), .01)
        return smax(smax(d, np.abs(y - .0) - .28, .006), np.abs(x) - 1.02, .006)
    s.add((sheet, vec((-1.03, -.29, -.12)), vec((1.03, .29, .20))), "steel")
    for i in SIDES:
        s.add(hull([(i * x, y, z) for x in (1.00, 1.045) for y, z in ((-.30, .14), (.31, .16), (.31, -.02), (0, -.12), (-.30, .0))], .006), "gun")
    s.add(box((0, .295, .055), (2.04, .045, .060), .008), "gun")
    s.add(hull([(x, y, z) for x in (-1.02, 1.02) for y, z in ((-.24, .02), (-.24, .055), (-.325, .12), (-.325, .145))], .004), "gun")
    for q in range(7):
        x = -.90 + q * .30
        s.add(hull([(x + a, y, z) for a in (-.060, .060) for y, z in ((-.22, .03), (-.20, .085), (-.345, .13), (-.345, .19))], .005), "metal")
        s.add(ellipsoid((x, -.245, .10), (.016, .016, .016)), "gun")
    for x in (-.70, -.35, 0, .35, .70):
        s.c.cut(rod((x, .27, -.07), (x, -.05, -.10), .005), "seam")
        s.add(box((x, 0, -.125), (.050, .50, .050), .006), "gun")
    s.row((-.95, .22, -.3), (.95, .22, -.3), 20, (0, 0, 1), .0120, "gun")
    return s.c


def siege_turret():
    s = Shop((-.76, -.04, -.82), (.76, 1.30, .72), .0088)
    s.add(disc((0, -.03, 0), (0, .04, 0), .47, None, .005), "gun")
    s.block([(.34, .03, .56), (.56, .03, .22), (.56, .03, -.42), (.38, .03, -.66), (.24, .42, .36), (.40, .47, .12), (.42, .47, -.34), (.30, .45, -.54)], soft=.014)
    s.add(disc((0, .235, .36), (0, .235, .60), .215, .190, .012), "gun")
    for a in range(0, 360, 30):
        d = vec((math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
        s.add(ellipsoid(vec((0, .235, .602)) + d * .165, (.013, .013, .013)), "metal")
    s.hatch((.06, .475, .00), .165)
    s.machine_gun((-.27, .535, .10), .40)
    # Dish.
    s.add(rod((.32, .45, -.20), (.32, .62, -.20), .020), "gun")
    s.add(ellipsoid((.32, .70, -.15), (.125, .125, .050), frame((0, 1, .2), (.1, .25, 1))), "gun")
    s.cut(ellipsoid((.325, .715, -.085), (.112, .112, .062), frame((0, 1, .2), (.1, .25, 1))), None)
    s.add(rod((.32, .70, -.16), (.33, .73, -.05), .008), "metal")
    s.add(ball((.33, .73, -.045), .016), "metal")
    s.aerial((.36, .46, -.42), .82, (.02, 0, -.04))
    for x in (-.36, .30):
        s.add(hull([(x + a * .05, y, z) for a in SIDES for y, z in ((.43, .10), (.52, .11), (.525, .19), (.42, .24))], .006), "armour")
        p = s.surface((x, .485, .15), Z)
        s.cut(box(p, (.070, .046, .030), .003), "seam")
        s.add(box(p - Z * .010, (.060, .036, .014), .002), "cyan")
    for i in SIDES:
        for z in (-.36, -.10, .14):
            s.row((i * .28, .09, z), (i * .28, .40, z), 5, (i, .3, 0), .0130)
        for y in (.15, .24, .33):
            s.handle(s.surface((i * .2, y, .00), (i, .25, 0)), s.surface((i * .2, y, -.22), (i, .25, 0)), (i * .035, .01, 0), .0085)
        # Stowage at the back.
        for q in range(3):
            p = s.surface((i * .2, .27, -.36 - q * .10), (i, .1, -.35))
            s.crate(p + vec((i * .02, 0, 0)), (.10, .17, .085), "canvas")
    s.row((-.30, .10, .2), (.30, .10, .2), 7, (0, .1, 1), .0130)
    s.vent((0, .24, -.4), (0, .2, -1), (0, 1, 0), .34, .16, 5)
    return s.c


def siege_gun():
    s = Shop((-.20, -.20, -.16), (.20, .20, 1.52), .0074)
    s.add(disc((0, 0, -.12), (0, 0, .16), .150, None, .012), "gun")
    s.add(disc((0, 0, .10), (0, 0, .46), .118, .108, .008), "steel")
    s.add(disc((0, 0, .34), (0, 0, .39), .128, None, .006), "drum")
    s.add(disc((0, 0, .44), (0, 0, .50), .118, .092, .006), "gun")
    s.add(disc((0, 0, .46), (0, 0, 1.20), .080, .072, .006), "steel")
    for z in (.62, .92):
        s.add(disc((0, 0, z), (0, 0, z + .035), .090, None, .005), "gun")
    s.add(disc((0, 0, 1.16), (0, 0, 1.44), .112, .106, .010), "gun")
    s.add(disc((0, 0, 1.20), (0, 0, 1.235), .122, None, .005), "gun")
    s.add(disc((0, 0, 1.40), (0, 0, 1.45), .120, None, .006), "gun")
    s.cut(disc((0, 0, 1.0), (0, 0, 1.6), .058), "seam")
    for z in (1.270, 1.345):
        for i in SIDES:
            s.cut(box((i * .10, 0, z + .012), (.12, .105, .042), .008), "seam")
    return s.c


# -- hover tank -----------------------------------------------------------------------------------
def hover_hull():
    s = Shop((-1.02, -.02, -1.50), (1.02, .98, 1.50), .0086)
    # Wedge in two prongs.
    s.block([(.40, .24, -1.16), (.40, .20, .60), (.40, .36, 1.16), (.40, .44, 1.18), (.40, .74, .10), (.40, .74, -1.14)], soft=.012)
    for i in SIDES:
        s.add(hull([(i * x, y, z) for x, y, z in ((.32, .24, -1.2), (.70, .30, -1.24), (.74, .30, .50), (.34, .24, .60), (.36, .36, 1.40), (.66, .38, 1.36), (.68, .50, 1.30), (.36, .52, 1.32), (.40, .76, .16), (.66, .72, .10), (.66, .74, -1.10), (.38, .78, -1.16))], .012), "armour")
        # Bumper blocks, lights.
        s.add(hull([(i * x, y, z) for x in (.38, .67) for y, z in ((.34, 1.30), (.52, 1.27), (.52, 1.42), (.36, 1.44))], .010), "gun")
        s.lamps((i * .525, .630, 1.02), .042, "cyan")
        # Side intake and shell.
        s.add(hull([(i * x, y, z) for x, y, z in ((.60, .32, -.52), (.84, .36, -.46), (.84, .36, .22), (.60, .32, .34), (.60, .74, -.52), (.76, .70, -.46), (.76, .70, .16), (.60, .74, .26))], .012), "armour")
        s.vent((i * .5, .53, .06), (i, .20, 0), (0, 1, 0), .22, .22, 7)
        s.panel((i * .5, .53, -.28), (i, .20, 0), (0, 1, 0), .24, .24, .010)
        s.stripes(hull([(i * x, y, z) for x in (.5, 1.0) for y, z in ((.32, -.62), (.32, -.92), (.80, -.78), (.80, -.50))], .001))
        for q in range(4):
            z = .46 + q * .06
            s.cut(hull([(i * x, y, z + a) for x in (.60, .90) for y, a in ((.44, 0), (.44, .022), (.56, -.008), (.56, -.030))], .002), "seam")
        # Four pods, light below.
        for z0 in (.62, -.92):
            pod = lambda k, lo, hi: hull([(i * (.80 + x * k), y, z0 + z * k) for x, z in ((-.17, -.30), (.13, -.27), (.18, -.10), (.18, .14), (.12, .30), (-.17, .32)) for y in (lo, hi)], .010)
            s.add(pod(1.0, .20, .34), "gun")
            s.add(pod(.84, .16, .40), "armour")
            s.add(pod(.92, .115, .20), "gun")
            s.cut(pod(.78, .06, .135), "seam")
            s.add(pod(.76, .108, .150), "cyan")
            p = s.surface((i * .80, .29, z0), (i, .25, 0))
            s.cut(box(p, (.030, .040, .30), .004), "seam")
            s.add(box(p - X * i * .006, (.012, .022, .27), .002), "cyan")
            s.add(hull([(i * x, y, z0 + z) for x in (.58, .74) for y in (.26, .42) for z in (-.14, .14)], .010), "gun")
        s.row((i * .5, .66, -1.05), (i * .5, .66, .0), 9, (i, .6, 0), .0110)
        s.groove((i * .40, .775, -1.10), (i * .40, .765, .10))
        s.hook((i * .22, .47, 1.12), .036)
        s.hook((i * .30, .60, .82), .030, (0, .6, .8))
    s.slit((0, .735, .46), .24)
    s.add(disc((-.02, .73, .22), (-.02, .762, .22), .12, None, .006), "armour")
    s.groove((-.38, .60, .66), (.38, .60, .66))
    s.add(box((0, .49, 1.04), (.26, .030, .05), .006, (-25, 0, 0)), "seam")
    for x in (-.22, .22):
        s.vent((x, .60, -.78), (0, 1, 0), (0, 0, 1), .28, .30, 6)
    s.vent((0, .50, -1.0), (0, 0, -1), (0, 1, 0), .70, .20, 5, glow="cyan")
    for i in SIDES:
        s.vent((i * .54, .52, -1.0), (0, 0, -1), (0, 1, 0), .16, .16, 3, glow="cyan")
    s.add(disc((0, .73, -.16), (0, .795, -.16), .42, None, .008), "gun")
    return s.c


def hover_turret():
    s = Shop((-.66, -.04, -.86), (.66, 1.05, .62), .0078)
    s.add(disc((0, -.03, 0), (0, .03, 0), .39, None, .005), "gun")
    s.block([(.26, .03, .50), (.48, .03, .10), (.46, .05, -.52), (.30, .07, -.76), (.18, .20, .34), (.30, .285, .02), (.30, .30, -.44), (.22, .27, -.66)], soft=.012)
    # Slots for the guns.
    for i in SIDES:
        s.cut(box((i * .175, .150, .46), (.15, .135, .34), .012), "gun")
        s.add(box((i * .175, .150, .26), (.15, .13, .10), .008), "gun")
        s.add(hull([(i * x, y, z) for x, y, z in ((.40, .10, -.10), (.40, .10, -.56), (.52, .10, -.18), (.52, .10, -.48), (.34, .25, -.14), (.34, .25, -.52), (.44, .23, -.20), (.44, .23, -.46))], .010), "armour")
        s.vent((i * .3, .165, -.33), (i, .45, 0), (0, 1, 0), .18, .09, 4)
        s.row((i * .2, .07, -.02), (i * .2, .07, -.02 + .001), 2, (i, .3, 0), .0100)
        s.add(hull([(i * .22 + a * .042, y, z) for a in SIDES for y, z in ((.25, .06), (.335, .07), (.34, .14), (.22, .18))], .005), "armour")
        p = s.surface((i * .22, .30, .10), Z)
        s.cut(box(p, (.062, .042, .026), .003), "seam")
        s.add(box(p - Z * .008, (.054, .032, .012), .002), "cyan")
    s.hatch((.03, .300, -.12), .140)
    s.machine_gun((-.20, .350, -.18), .28)
    s.add(box((.14, .285, -.54), (.18, .040, .20), .008), "armour")
    s.aerial((.22, .27, -.62), .66)
    return s.c


def hover_gun():
    s = Shop((-.28, -.10, -.14), (.28, .10, .98), .0060)
    for i in SIDES:
        x = i * .175
        s.add(disc((x, 0, -.10), (x, 0, .22), .058, None, .006), "gun")
        for z in (.02, .07, .12):
            s.add(disc((x, 0, z), (x, 0, z + .024), .065, None, .004), "gun")
        s.add(disc((x, 0, .18), (x, 0, .80), .036, None, .003), "cyan")
        for a in range(0, 360, 90):
            d = vec((math.cos(math.radians(a + 45)), math.sin(math.radians(a + 45)), 0)) * .046
            s.add(rod(vec((x, 0, .18)) + d, vec((x, 0, .62)) + d, .013), "gun")
        s.add(disc((x, 0, .33), (x, 0, .36), .060, None, .003), "gun")
        s.add(disc((x, 0, .56), (x, 0, .84), .064, None, .008), "gun")
        for q in range(4):
            for a in (0, 90, 180, 270):
                d = vec((math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
                s.cut(box(vec((x, 0, .62 + q * .038)) + d * .064, (.030, .030, .016), .003), "seam")
        s.cut(disc((x, 0, .79), (x, 0, .90), .046), None)
        s.add(ellipsoid((x, 0, .80), (.044, .044, .030)), "cyan")
    return s.c


# -- running gear, shared ----------------------------------------------------------------------------
def wheel():
    """Road wheel, radius 0.17, axle along x."""
    s = Shop((-.13, -.19, -.19), (.13, .19, .19), .0046)
    for i in SIDES:
        a, b = i * .020, i * .105
        s.add(disc((a, 0, 0), (b, 0, 0), .170, None, .010), "rubber")
        s.add(disc((a, 0, 0), (i * .108, 0, 0), .135, None, .005), "armour")
        s.cut(disc((i * .088, 0, 0), (i * .13, 0, 0), .118, None, .004), None)
        s.add(disc((0, 0, 0), (i * .112, 0, 0), .052, .044, .006), "armour")
        for q in range(8):
            t = math.tau * q / 8
            d = vec((0, math.cos(t), math.sin(t)))
            s.cut(disc(vec((i * .07, 0, 0)) + d * .088, vec((i * .13, 0, 0)) + d * .088, .0185, None, .003), "seam")
            s.add(ellipsoid(vec((i * .112, 0, 0)) + d * .033, (.007, .007, .007)), "metal")
    s.add(disc((-.03, 0, 0), (.03, 0, 0), .06), "gun")
    return s.c


def sprocket():
    s = Shop((-.13, -.19, -.19), (.13, .19, .19), .0046)
    for i in SIDES:
        s.add(disc((i * .055, 0, 0), (i * .085, 0, 0), .148, None, .004), "steel")
        for q in range(12):
            t = math.tau * q / 12
            d, e = vec((0, math.cos(t), math.sin(t))), vec((0, -math.sin(t), math.cos(t)))
            s.add(hull([vec((x, 0, 0)) + d * r + e * w * u for x in (i * .057, i * .083) for r, w in ((.13, .022), (.178, .010)) for u in SIDES], .003), "steel")
            if q % 2:
                s.cut(disc(vec((i * .04, 0, 0)) + d * .100, vec((i * .10, 0, 0)) + d * .100, .020, None, .003), "seam")
        s.add(disc((0, 0, 0), (i * .110, 0, 0), .060, .050, .006), "armour")
        for q in range(6):
            t = math.tau * q / 6
            s.add(ellipsoid((i * .110, math.cos(t) * .036, math.sin(t) * .036), (.008, .008, .008)), "metal")
    s.add(disc((-.08, 0, 0), (.08, 0, 0), .075), "gun")
    return s.c


def link():
    """One track link: 0.26 wide, pitch 0.092 along z, the ground side is -y."""
    s = Shop((-.15, -.05, -.062), (.15, .08, .062), .0032)
    s.add(box((0, 0, 0), (.258, .026, .074), .006), "tread")
    for i in SIDES:
        s.add(hull([(i * x, y, z) for x, z0 in ((.020, .012), (.124, -.016)) for y, w in ((-.010, .016), (-.040, .010)) for z in (z0 - w, z0 + w)], .003), "tread")
        s.add(box((i * .112, .0, 0), (.026, .040, .080), .006), "tread")
        s.cut(box((i * .066, .016, 0), (.050, .020, .040), .004), "seam")
    s.add(disc((-.126, 0, .042), (.126, 0, .042), .0120, None, .002), "steel")
    s.add(disc((-.126, 0, -.042), (.126, 0, -.042), .0120, None, .002), "steel")
    s.add(hull([(x, y, z) for x, y, z in ((-.016, .01, -.026), (.016, .01, -.026), (-.016, .01, .026), (.016, .01, .026), (-.007, .060, -.008), (.007, .060, -.008), (-.007, .060, .008), (.007, .060, .008))], .004), "steel")
    return s.c


# -- what the liveries hang onto a mech ---------------------------------------------------------------
def wrap():
    """Strips of cloth wound around a limb of 0.1 m radius."""
    s = Shop((-.16, -.13, -.16), (.16, .13, .16), .0036)
    for q in range(5):
        y, lean = -.082 + q * .041, (-1) ** q * .16
        ring = lambda x, yy, z, y=y, lean=lean: smax(np.abs(np.sqrt(x * x + z * z) - .104 - .004 * noise(x * 20, yy * 20, z * 20 + y * 90)) - .009, np.abs(yy - y - x * lean) - .027, .008)
        s.add((ring, vec((-.13, y - .06, -.13)), vec((.13, y + .06, .13))), "scarf" if q % 2 else "wrap")
    s.add(hull([(.06, -.02, .085), (.085, -.03, .07), (.06, -.12, .10), (.095, -.125, .082), (.065, -.02, .10), (.07, -.12, .11)], .004), "scarf")
    return s.c


def rag():
    """Torn cloth that hangs from the hips. Pivot at its upper edge."""
    s = Shop((-.19, -.44, -.06), (.19, .06, .08), .0040)

    def cloth(x, y, z):
        edge = -.27 - .10 * noise(x * 30 + 2, x * 0 + .5, x * 0) - .06 * noise(x * 80, x * 0 + 3.1, x * 0)
        fold = .016 * np.sin(x * 46 + 2.2 * noise(x * 6, y * 4, z * 0)) * np.clip(-y * 5, 0, 1)
        return smax(smax(np.abs(z - fold - .01 + y * .10) - .0062, np.abs(x) - .14 + .10 * y, .006), smax(y - .01, edge - y, .004), .004)
    s.add((cloth, vec((-.18, -.43, -.05)), vec((.18, .03, .07))), "wrap")
    s.add(wire(curve([(-.16, .02, .0), (-.06, -.012, .022), (.06, -.012, .022), (.16, .02, .0)], 6), .013), "strap2")
    return s.c


def floodlight():
    """Work lamp in a cage; pivot at the foot."""
    s = Shop((-.11, -.02, -.10), (.11, .24, .11), .0038)
    s.add(disc((0, -.01, 0), (0, .05, 0), .030, .024, .004), "gun")
    for i in SIDES:
        s.add(box((i * .085, .105, .0), (.012, .11, .030), .004), "gun")
    s.add(box((0, .052, 0), (.18, .014, .030), .004), "gun")
    s.add(box((0, .125, -.01), (.150, .125, .110), .016), "gun")
    s.cut(box((0, .125, .055), (.122, .098, .040), .010), "seam")
    s.add(box((0, .125, .036), (.118, .094, .012), .004), "lamp")
    for i in (-1, 0, 1):
        s.add(rod((i * .034, .072, .055), (i * .034, .178, .055), .0048), "metal")
    for y in (.16, .125, .09):
        s.add(box((0, y, -.070), (.130, .012, .020), .003), "gun")
    return s.c


def scrap_spikes():
    """Welded scrap with three spikes; pivot on the plate."""
    s = Shop((-.13, -.03, -.13), (.13, .20, .13), .0040)
    s.add(hull([(x, y, z) for y in (-.012, .012) for x, z in ((-.10, -.07), (.07, -.10), (.10, .05), (-.04, .10), (-.11, .04))], .004), "drum")
    for x, z, tx, tz, h in ((-.045, .02, -.06, .03, .16), (.045, -.03, .05, -.07, .13), (.03, .05, .07, .10, .11)):
        s.add(disc((x, .0, z), (x + (tx - x) * .1, .022, z), .032, .028, .003), "gun")
        s.add(rod((x, .01, z), (tx, h, tz), .022, .0045), "metal")
    s.rivets([(-.08, 0, -.05), (.06, 0, -.075), (.08, 0, .03)], (0, 1, 0), .009)
    return s.c


SETS = {
    "tank_recon": (2048, [("hull", recon_hull, 15000), ("turret", recon_turret, 11000), ("gun", recon_gun, 2600)]),
    "tank_siege": (2048, [("hull", siege_hull, 17000), ("blade", siege_blade, 4000), ("turret", siege_turret, 11000), ("gun", siege_gun, 2200)]),
    "tank_hover": (2048, [("hull", hover_hull, 16000), ("turret", hover_turret, 10000), ("gun", hover_gun, 3000)]),
    "livery_gear": (1024, [("wrap", wrap, 1500), ("rag", rag, 1200), ("floodlight", floodlight, 1100), ("spikes", scrap_spikes, 900)]),
    "tank_gear": (1024, [("wheel", wheel, 1500), ("sprocket", sprocket, 1500), ("link", link, 260)]),
}
