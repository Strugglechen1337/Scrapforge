"""The pilots' helmet after the concept sheet: panelled shell, lit visor, breathing mask. Worn during a
run. The origin is the middle of the head, as in people.py."""
from people import *


def helmet(who, style):
    f = who == "f"
    c = Clay((-.185, -.185, -.30 if f else -.20), (.185, .195, .215), .0014)

    def both(make, mat, k=0.0):
        for i in SIDES:
            c.add(make(i), mat, k)
    # Shell: skull, neck guard, cheeks.
    c.add(ellipsoid((0, .030, -.012), (.118, .125, .135)), "plate")
    c.add(ellipsoid((0, -.030, -.045), (.108, .080, .098)), "plate", .030)
    c.cut(ellipsoid((0, -.130, .010), (.088, .070, .110)), "seam", .010)
    base = c.keep()
    # Raised crown plate, temple plates; deep joints between them.
    ridge = hull([(x, y, z) for x, z in ((-.036, .16), (.036, .16), (.046, .02), (.040, -.16), (-.040, -.16), (-.046, .02)) for y in (.05, .20)], .004)
    c.lay(base, ridge, .0085, "plate", .004)
    for i in SIDES:
        side = hull([(i * x, y, z) for x in (.05, .16) for y, z in ((.118, .062), (.122, -.050), (.075, -.118), (.032, -.110), (.030, .030), (.062, .085))], .004)
        c.lay(base, side, .0070, "plate", .004)
        c.lay(base, hull([(i * x, y, z) for x in (.05, .16) for y, z in ((.108, .036), (.110, -.034), (.080, -.080), (.056, -.074), (.054, .022))], .004), .0110, "plate", .004)
        for y, z in ((.105, .045), (.106, -.040), (.050, -.098), (.045, .025)):
            rivet(c, base, vec((i * .06, y, z)), (i, .35, 0), 0)
        # Short vents beside the crown.
        for z in (.050, .022):
            c.cut(rod((i * .052, .152, z + .010), (i * .068, .141, z - .006), .0036), "seam")
    c.lay(base, hull([(x, y, z) for x in (-.09, .09) for y, z in ((.00, -.10), (-.05, -.09), (-.05, -.20), (.0, -.20))], .004), .0075, "plate", .004)
    # Mount on the forehead.
    c.add(box((0, .108, .108), (.052, .046, .030), .005, (-38, 0, 0)), "gun")
    c.cut(box((0, .114, .124), (.030, .026, .020), .003, (-38, 0, 0)), "seam")
    c.add(box((0, .111, .116), (.024, .020, .010), .002, (-38, 0, 0)), "metal")
    # Visor: dark frame, bright glass in one sweep.
    frame_ = [(-.098, .040), (-.060, .062), (.060, .062), (.098, .040), (.094, -.004), (.056, -.024), (.024, -.012), (-.024, -.012), (-.056, -.024), (-.094, -.004)]
    c.add(profile_in(frame_, ellipsoid((0, .020, -.004), (.122, .108, .143))), "gun", .002)
    glass = [(x * .87, .020 + (y - .020) * .78) for x, y in frame_]
    c.cut(profile_in(glass, ellipsoid((0, .020, .010), (.140, .125, .150))), "seam")
    c.add(profile_in([(x * 1.03, .020 + (y - .020) * 1.03) for x, y in glass], ellipsoid((0, .020, -.006), (.1185, .105, .139))), "visor")
    # Brow plate above it.
    c.add(profile_in([(-.104, .050), (-.062, .076), (.062, .076), (.104, .050), (.100, .040), (.060, .062), (-.060, .062), (-.100, .040)], ellipsoid((0, .022, -.002), (.128, .114, .151))), "plate", .001)
    # Breathing mask with two filters.
    c.add(hull([(i * x, y, z) for i in SIDES for x, y, z in ((.030, -.004, .132), (.052, -.030, .112), (.050, -.084, .096), (.024, -.112, .104), (.020, -.020, .162), (.026, -.060, .168), (.018, -.098, .148))], .008), "plate", .004)
    c.add(hull([(i * x, y, z) for i in SIDES for x, y, z in ((.014, -.024, .160), (.018, -.056, .178), (.013, -.092, .162), (.012, -.050, .130))], .005), "gun", .001)
    for y in (-.044, -.056, -.068, -.080):
        c.cut(box((0, y, .176), (.022, .0045, .020), .001), "seam")
    for i in SIDES:
        a, d = vec((i * .046, -.066, .118)), vec((i * .72, -.22, .66))
        d /= np.linalg.norm(d)
        c.add(disc(a - d * .01, a + d * .044, .0270, .0265, .003), "gun")
        c.add(disc(a + d * .040, a + d * .052, .0300, None, .003), "metal")
        c.cut(disc(a + d * .046, a + d * .070, .0225), "seam")
        for q in range(4):
            m = frame(d, (0, 1, .01))
            c.add(box(a + d * .049, (.044, .004, .0040), .001, frame(m[0] * math.cos(q * .785) + m[2] * math.sin(q * .785), d)), "metal")
        c.add(wire(curve([(i * .032, -.022, .146), (i * .058, -.030, .134), (i * .076, -.052, .100), (i * .086, -.058, .060)], 6), .0062), "copper", .001)
        c.lay(c.keep(), hull([(i * x, y, z) for x in (.05, .14) for y, z in ((-.030, .092), (-.034, .048), (-.056, .050), (-.052, .092))], .002), .0016, "stripes" if style in ("standard", "hazard") else "mark", .001)
    # Ear cups with their lamps.
    for i in SIDES:
        c.add(disc((i * .098, -.012, -.022), (i * .128, -.012, -.022), .0440, .0410, .005), "gun")
        c.add(disc((i * .124, -.012, -.022), (i * .139, -.012, -.022), .0350, .0300, .005), "plate")
        c.cut(ring((i * .12, -.012, -.022), (i * .15, -.012, -.022), .0140, .0160, .024), None)
        c.add(disc((i * .134, -.012, -.022), (i * .1435, -.012, -.022), .0125, None, .002), "gun")
        c.add(box((i * .122, .046, .018), (.026, .030, .052), .005), "gun")
        c.add(disc((i * .124, .048, .040), (i * .124, .048, .058), .0110, None, .002), "metal")
        c.add(ellipsoid((i * .124, .048, .057), (.0092, .0092, .0060)), "cyan")
    c.add(disc((-.124, .022, .040), (-.124, .022, .054), .0085, None, .002), "metal")
    c.add(ellipsoid((-.124, .022, .053), (.0070, .0070, .0050)), "cyan")
    c.add(rod((.134, .010, -.050), (.146, .130, -.075), .0032), "gun")
    if f:
        rng = np.random.default_rng(3)
        c.add(ellipsoid((0, .010, -.150), (.021, .021, .014)), "band", .004)
        for q in range(26):
            a, b = rng.uniform(-1, 1), rng.uniform(-1, 1)
            long = rng.uniform(.8, 1.15)
            c.add(lock([(a * .008, .010 + b * .009, -.150), (a * .026, .022 + b * .016, -.190), (a * .038, -.018 + b * .016, -.222), (a * .034, .010 - .130 * long, -.214 + b * .018)], .0078, .0016), "hair" if q % 3 else "hair_light", .003)
    return c


def profile_in(poly, body):
    """The part of a solid that shows behind a polygon seen from the front."""
    f, lo, hi = body
    p = np.array(poly)

    def g(x, y, z):
        return smax(smax(f(x, y, z), outline(poly, x, y), .003), .02 - z, .002)
    return g, vec((p[:, 0].min(), p[:, 1].min(), .0)), vec((p[:, 0].max(), p[:, 1].max(), hi[2]))
