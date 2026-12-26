"""The two pilots, sculpted: anatomy first, then the suit with its folds, then plates, straps and gear."""
from clay import *

SIDES = (1, -1)

# Joints of the figure as it is sculpted, arms a little away from the body.
JOINTS = {
    "m": {"hip": (.098, .935, .0), "knee": (.118, .505, .012), "ankle": (.132, .092, -.018),
          "shoulder": (.198, 1.462, -.012), "elbow": (.352, 1.212, -.026), "wrist": (.462, .985, .040), "hand": (.500, .900, .066),
          "neck": (0, 1.545, -.012), "head": (0, 1.712, .014)},
    "f": {"hip": (.092, .925, .0), "knee": (.108, .500, .012), "ankle": (.120, .090, -.018),
          "shoulder": (.172, 1.428, -.012), "elbow": (.312, 1.186, -.026), "wrist": (.412, .966, .036), "hand": (.446, .888, .058),
          "neck": (0, 1.508, -.012), "head": (0, 1.668, .012)},
}


def creases(scale, amp, along=(0, 1, 0), tilt=0.0, seed=0.0, sharp=2.4):
    """Folds of cloth: round between, sharp in the valleys. They run across `along`, `tilt` slants them."""
    m = frame(along)

    def f(x, y, z):
        u, h, v = turn(m, x, y, z)
        h = h + tilt * u
        warp = noise(u * 9 + seed, h * 7, v * 9) * .5
        a = noise(u * scale * .24 + seed * 3.1, h * scale + warp, v * scale * .24 + seed)
        b = noise(u * scale * .5 + 11 + seed, h * scale * 1.9 - warp, v * scale * .5)
        return amp * (np.minimum(np.abs(a) * sharp, 1) - .55) + amp * .35 * (np.minimum(np.abs(b) * sharp, 1) - .5)
    return f


def fade(f, a, b, width=.05):
    """Restricts folds to heights between a and b."""
    return lambda x, y, z: f(x, y, z) * np.clip((y - a) / width, 0, 1) * np.clip((b - y) / width, 0, 1)


def blend(*fs):
    return lambda x, y, z: sum(f(x, y, z) for f in fs)


def strap(points, half, steps=8):
    """Region around a line that lies on the body: flat band, `half` wide to each side."""
    return wire(curve(points, steps), half)


def strap_on(c, base, points, half, core=None):
    """The same, with the line pulled onto the surface first."""
    line = curve(points, 7)
    if core is None:
        # Below the crotch the straps belong to a leg.
        core = lambda p: np.stack([np.where(p[:, 1] < .93, np.sign(p[:, 0]) * .10, 0), p[:, 1], np.full(len(p), -.01)], 1)
    return wire(c.snap(base, line, core), half)


def slab(points, soft=.004):
    return hull(points, soft)


def ring(a, b, low, high, reach=.16):
    """Everything around the axis a-b between two distances from a."""
    a, b = vec(a), vec(b)
    d = (b - a) / np.linalg.norm(b - a)

    def f(x, y, z):
        t = (x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]
        rad = np.sqrt((x - a[0] - d[0] * t) ** 2 + (y - a[1] - d[1] * t) ** 2 + (z - a[2] - d[2] * t) ** 2)
        return np.maximum(np.maximum(low - t, t - high), rad - reach)
    c0, c1 = a + d * low, a + d * high
    return f, np.minimum(c0, c1) - reach, np.maximum(c0, c1) + reach


def lerp(a, b, t):
    return vec(a) * (1 - t) + vec(b) * t


# -- head -----------------------------------------------------------------------------------------
def head(who, style):
    f = who == "f"
    H = vec(JOINTS[who]["head"])
    c = Clay(H + vec((-.150, -.215, -.215)), H + vec((.150, .175, .165)), .00125)
    s = .945 if f else 1.0

    def at(p):
        return H + vec(p) * s

    def r(v):
        return vec(v) * s

    def both(make, mat, k=0.0, cut=False):
        for side in SIDES:
            solid = make(side)
            c.cut(solid, mat, k) if cut else c.add(solid, mat, k)

    # Skull, then one flowing mass for cheeks, jaw and chin.
    c.add(ellipsoid(at((0, .040, -.014)), r((.0735, .084, .096))), "skin")
    c.add(ellipsoid(at((0, .006, .026)), r((.0640, .072, .062))), "skin", .040)
    jaw = .036 if f else .0455
    c.add(ellipsoid(at((0, -.044, .032)), r((.0460 if f else .0500, .054, .052))), "skin", .040)
    both(lambda i: rod(at((i * (jaw + .009), -.030, -.004)), at((i * .020, -.082, .056)), .0165 * s, .0150 * s), "skin", .040)
    both(lambda i: ellipsoid(at((i * .0330, -.030, .049)), r((.0210, .034, .0270))), "skin", .034)
    c.add(ellipsoid(at((0, -.0885 if f else -.0960, .0660)), r((.0175 if f else .0255, .0165, .0190))), "skin", .028)
    c.add(ellipsoid(at((0, -.082, .022)), r((.038, .020, .044))), "skin", .030)
    # Forehead, brow, cheekbones: broad and shallow.
    c.add(ellipsoid(at((0, .046, .050)), r((.054, .038, .040))), "skin", .034)
    both(lambda i: rod(at((i * .010, .0200, .0835)), at((i * .044, .0225, .0640)), (.0060 if f else .0086) * s, (.0055 if f else .0075) * s), "skin", .020)
    both(lambda i: ellipsoid(at((i * .0400, -.0140, .0560)), r((.0200, .0130, .0230)), (0, i * 34, i * -14)), "skin", .032)
    c.soften(.0038)
    # Eye sockets, eyes, lids.
    both(lambda i: ellipsoid(at((i * .0305, .0040, .0910)), r((.0205, .0125, .0140))), None, .016, True)
    big = .0158 if f else .0146
    for i in SIDES:
        eye = at((i * .0305, .0040, .0668))
        c.add(ball(eye, big * s), "white")
        look = vec((-.10 * i, -.03, 1.0))
        look /= np.linalg.norm(look)
        lid = ball(eye, (big + .0021) * s)
        for up, edge, tip in ((1, .0056 if f else .0038, .0012), (-1, .0058, -.0003)):
            normal = vec((i * tip * 90 * -up * .35, up, .16 * up))
            normal = normal / np.linalg.norm(normal)
            d0 = float(np.dot(normal, eye + vec((0, up * edge * s, 0))))
            region = (lambda g, n, q: (lambda x, y, z: smax(g(x, y, z), q - (n[0] * x + n[1] * y + n[2] * z), .0012)))(lid[0], normal, d0)
            c.add((region, lid[1], lid[2]), "lid" if up > 0 else "skin", .003)
        # Lashes and the shadow in the inner corner.
        arc = [at((i * (.0305 + q), .0040 + (edge_y), .0682 + zz)) for q, edge_y, zz in ((-.0140, .0000, .0085), (-.0070, .0056 - (0 if f else .0012), .0140), (.0010, .0078 - (0 if f else .0014), .0152), (.0085, .0062 - (0 if f else .0012), .0128), (.0155, .0014, .0070))]
        c.add(wire(curve(arc, 5), (.0015 if f else .0010) * s), "lash", 0)
        # Brow: a flat bow, thick inside.
        lift = .0050 if f else .0015
        line = c.snap(c.d, curve([at((i * .0105, .0170 + lift * .3, .0935)), at((i * .0260, .0225 + lift, .0880)), at((i * .0410, .0255 + lift, .0740)), at((i * .0490, .0205 + lift, .0630))], 6), None, .0004)
        c.add(wire(line, (.0022 if f else .0034) * s, (.0008 if f else .0016) * s), "brow", .0015)
    # Nose.
    w = .86 if f else 1.0
    c.add(rod(at((0, .0140, .0855)), at((0, -.0225, .1050)), .0072 * w * s, .0082 * w * s), "skin", .012)
    c.add(ellipsoid(at((0, -.0265, .1055)), r((.0098 * w, .0085, .0100))), "skin", .008)
    both(lambda i: ellipsoid(at((i * .0118 * w, -.0290, .0955)), r((.0070 * w, .0068, .0098))), "skin", .006)
    both(lambda i: ellipsoid(at((i * .0056 * w, -.0358, .1015)), r((.0032, .0024, .0046))), "hollow", .002, True)
    # Mouth: round over the teeth, lips with a clear line between them.
    c.add(ellipsoid(at((0, -.0560, .0720)), r((.0300, .0230, .0225))), "skin", .016)
    full = .98 if f else .70
    half = .0205 if f else .0235
    c.add(wire(curve([at((-half, -.0580, .0830)), at((-.0100, -.0528, .0938)), at((-.0032, -.0514, .0963)), at((0, -.0526, .0966)), at((.0032, -.0514, .0963)), at((.0100, -.0528, .0938)), at((half, -.0580, .0830))], 5), .0034 * full * s), "lip", .004)
    c.add(wire(curve([at((-half * .86, -.0600, .0840)), at((-.0090, -.0638, .0925)), at((0, -.0650, .0950)), at((.0090, -.0638, .0925)), at((half * .86, -.0600, .0840))], 5), .0043 * full * s), "lip", .004)
    c.cut(wire(curve([at((-half * 1.10, -.0588, .0855)), at((-.0100, -.0577, .0972)), at((0, -.0586, .1003)), at((.0100, -.0577, .0972)), at((half * 1.10, -.0588, .0855))], 5), .0012 * s), None, .0016)
    c.cut(ellipsoid(at((0, -.0755, .0910)), r((.0150, .0045, .0060))), None, .010)
    # Ears.
    for i in SIDES:
        c.add(ellipsoid(at((i * .0770, -.0020, -.0100)), r((.0070, .0290, .0180)), (12, i * 22, i * -8)), "skin", .008)
        c.cut(ellipsoid(at((i * .0850, .0010, -.0060)), r((.0050, .0170, .0090)), (12, i * 22, i * -8)), "hollow2", .005)
        c.add(ellipsoid(at((i * .0765, -.0285, .0000)), r((.0050, .0080, .0070))), "skin", .006)
    # Neck with its two cords.
    neck = .047 if f else .057
    c.add(tube(at((0, -.030, -.020)), at((0, -.215, -.036)), [(-.03, neck * .9, neck * .95), (.06, neck, neck * .98), (.13, neck * .96, neck * .95)]), "skin", .022)
    both(lambda i: rod(at((i * .056, -.040, -.012)), at((i * .026, -.140, .012)), .0110 * s, .0075 * s), "skin", .016)
    if not f:
        c.add(ellipsoid(at((0, -.132, .0235)), r((.0085, .013, .0085))), "skin", .018)
    base = c.keep()
    hair(c, base, who, style, at, s)
    if not (style == "desert" and who == "m"):
        headset(c, who, style, at, s)
    return c


def lock(points, r0, r1, flat=.55):
    """One tuft of hair."""
    return wire(curve(points, 5), r0, r1)


def hair(c, base, who, style, at, s):
    rng = np.random.default_rng(12)
    f = who == "f"
    if style == "desert":
        turban(c, base, who, at, s)
        return

    def scalp(low):
        """Where the short hair grows: above a line that dips behind the ears."""
        def g(x, y, z):
            x, y, z = (x - at((0, 0, 0))[0]) / s, (y - at((0, 0, 0))[1]) / s, (z - at((0, 0, 0))[2]) / s
            # Forehead, a step in front of the ear, the nape.
            ahead = np.clip((z - .018) / .022, 0, 1)
            ahead = ahead * ahead * (3 - 2 * ahead)
            front = (.071 if f else .069) - .10 * np.maximum(np.abs(x) - .028, 0)
            line = front * ahead + (-.012 - (.010 - z) * .55) * (1 - ahead)
            line = np.maximum(line, -.072)
            return (line + low - y + .0045 * noise(x * 90, 0 * y, z * 90)) * .7
        return g, at((-.10, -.09, -.12)), at((.10, .14, .10))

    fuzz = lambda x, y, z: noise(x * 420, y * 150, z * 300) * .0010
    c.lay(base, scalp(0.0), .0022 if f else .0034, "shaved" if f else "hair_short", .003, .002, fuzz)

    # Tufts from the hairline over the crown.
    if f:
        # Combed back over a full crown, in strands.
        c.add(ellipsoid(at((0, .058, -.010)), vec((.066, .066, .086)) * s), "hair", .010)
        c.paint(((lambda x, y, z: np.maximum(np.maximum(at((0, .052, 0))[1] - y, at((0, 0, .010))[2] - z), np.abs(x) - .052 * s)), at((-.09, 0, 0)), at((.09, .14, .12))), "hair", ["shaved"])
        c.add(rod(at((0, .100, -.060)), at((0, .072, -.108)), .034 * s, .017 * s), "hair", .02)
        for q in range(54):
            u = (q + rng.uniform(0, 1)) / 54 * 2 - 1
            x0 = u * .060
            puff = .0045 * (1 - u * u) + rng.uniform(0, .004)
            pts = []
            for z0 in (.082, .068, .046, .010, -.040, -.080, -.112):
                k = 1 - .82 * max(0.0, (.010 - z0) / .122) ** 1.5
                px = x0 * k * (1 + .06 * math.sin(z0 * 60 + q))
                top = .058 + .068 * math.sqrt(max(.02, 1 - (px / .069) ** 2 - ((z0 + .010) / .090) ** 2))
                if z0 < -.09:
                    top = .072 + .012 * (1 - abs(u))
                if z0 > .06:
                    top = (.071 if z0 > .08 else .096) - abs(px) * .28
                pts.append(at((px, top + puff * (1 if -.09 < z0 < .06 else .3), z0 - 8.0 * px * px * (z0 > .04))))
            # They grow out of the hairline.
            pts[:2] = c.snap(base, pts[:2], None, .002)
            c.add(lock(pts, .0052 * s, .0042 * s), "hair" if q % 3 else "hair_light", .0018)
        # Braided side, band, tail.
        for i in SIDES:
            path = c.snap(base, curve([at((i * .048, .074, .058)), at((i * .070, .066, .020)), at((i * .074, .062, -.030)), at((i * .050, .066, -.085)), at((i * .012, .070, -.112))], 6), None, .004)
            for q, p in enumerate(path):
                way = path[min(q + 1, len(path) - 1)] - path[max(q - 1, 0)]
                way = way / np.linalg.norm(way) + vec((0, .75 if q % 2 else -.75, 0))
                way /= np.linalg.norm(way)
                c.add(rod(p - way * .0052, p + way * .0052, .0040 * s), "hair" if q % 2 else "hair_light", .0006)
        c.add(ellipsoid(at((0, .070, -.115)), vec((.019, .017, .012)) * s), "band", .004)
        for q in range(22):
            a, b = rng.uniform(-1, 1), rng.uniform(-1, 1)
            long = rng.uniform(.75, 1.15)
            c.add(lock([at((a * .008, .070 + b * .008, -.118)), at((a * .024, .078 + b * .018, -.150)), at((a * .034, .040 + b * .016, -.172 - .010 * abs(b))), at((a * .030, .070 - .100 * long, -.168 + b * .018))], .0068 * s, .0010 * s), "hair" if q % 3 else "hair_light", .003)
        # Loose strands at the temples.
        c.add(lock([at((.034, .088, .076)), at((.050, .074, .080)), at((.058, .040, .076)), at((.057, .008, .070))], .0040 * s, .0008 * s), "hair", .002)
        c.add(lock([at((-.040, .086, .070)), at((-.054, .064, .072)), at((-.060, .036, .064))], .0032 * s, .0008 * s), "hair", .002)
    else:
        # Combed forward and up from the crown, a short crest above the forehead.
        def crown(x, z):
            return .040 + .0865 * math.sqrt(max(0.03, 1 - (x / .080) ** 2 - ((z + .014) / .101) ** 2))
        c.add(ellipsoid(at((0, .068, -.004)), vec((.060, .061, .076)) * s), "hair", .010)
        c.add(ellipsoid(at((0, .076, .050)), vec((.050, .024, .029)) * s), "hair", .014)
        for q in range(170):
            u = rng.uniform(-1, 1)
            v = rng.uniform(0, 1) ** .8
            x = u * (.044 + .016 * min(1, v * 4) - .012 * v)
            z = .050 - v * .134
            front = max(0.0, 1 - v * 3.2)
            long = .030 + .014 * rng.uniform(0, 1)
            drift = .10 + rng.uniform(-.16, .16) - u * .10
            pts = []
            for t in (0, .4, .75, 1.0):
                px, pz = x + drift * long * t, z + long * t * (1 - .25 * front)
                up = crown(px, min(pz, .066)) + (.0070 + .0030 * t) * (1 - (px / .066) ** 2) + (.004 * t * t) * front
                pts.append(at((px, up, pz)))
            c.add(lock(pts, .0078 * s, .0016 * s), "hair" if q % 3 else "hair_light", .0026)


def turban(c, base, who, at, s):
    if who == "f":
        wrap = lambda x, y, z: .0052 * (np.minimum(np.abs(np.sin((y + .38 * x + .10 * z) * 150 + noise(x * 14, y * 14, z * 14) * 1.6)) * 1.8, 1) - .3)
        c.lay(base, (lambda x, y, z: (at((0, .046, 0))[1] - y) - .10 * (at((0, 0, .02))[2] - z), at((-.12, -.03, -.14)), at((.12, .16, .13))), .0135, "scarf", .008, .002, wrap)
        c.add(ellipsoid(at((.004, .030, -.118)), vec((.020, .017, .013)) * s), "scarf", .006, creases(60, .002))
        for i, long in ((-1, .125), (1, .095)):
            pts = [at((i * .006, .026, -.122)), at((i * .030, .008, -.150)), at((i * .046, -.040, -.160)), at((i * .062, -long, -.150 - .020 * i))]
            c.add(merge([hull([q + vec((e * .012, u * .012, u * .003)) for q in seg for e in (-1, 1) for u in (-.15, .15)], .003) for seg in zip(pts, pts[1:])], .006), "scarf", .003, creases(38, .0024, (1, 0, 0)))
    else:
        # Cloth cap, dust goggles on the forehead.
        c.lay(base, (lambda x, y, z: at((0, .054, 0))[1] - y - .16 * (at((0, 0, .03))[2] - z), at((-.12, -.03, -.14)), at((.12, .17, .13))), .010, "scarf", .006, .002, creases(22, .0032, (0, 1, 0), .4))
        c.lay(base, strap_on(c, (base), [at((0, .070, .100)), at((.075, .062, .040)), at((.082, .050, -.030)), at((.050, .040, -.100)), at((0, .036, -.118)), at((-.050, .040, -.100)), at((-.082, .050, -.030)), at((-.075, .062, .040)), at((0, .070, .100))], .0110), .0155, "strap", .002)
        goggles(c, at((0, .074, .100)), s, -18)


def goggles(c, mid, s, pitch=0):
    m = matrix((pitch, 0, 0)).T
    for i in SIDES:
        for z0, z1, r, mat in ((-.014, .014, .0270, "metal"), (.012, .0185, .0285, "copper")):
            a, b = mid + m @ vec((i * .0300, 0, z0)), mid + m @ vec((i * .0325, 0, z1))
            c.add(disc(a, b, r * s, None, .003), mat, .001)
        a, b = mid + m @ vec((i * .0320, 0, .010)), mid + m @ vec((i * .0325, 0, .0300))
        c.cut(disc(a, b, .0225 * s), None, .001)
        c.add(ellipsoid(mid + m @ vec((i * .0322, 0, .0120)), vec((.0225, .0225, .0060)) * s, (-pitch, 0, 0)), "lens", 0)
    c.add(rod(mid + m @ vec((-.008, .002, .006)), mid + m @ vec((.008, .002, .006)), .0055 * s), "metal", .002)


def headset(c, who, style, at, s):
    f = who == "f"
    ears = SIDES if style in ("standard", "blackops") else ()
    shell = "plate" if style == "standard" else "gun"
    for i in ears:
        c.add(disc(at((i * .073, -.002, -.008)), at((i * .087, -.002, -.009)), .0350 * s, .0360 * s, .006), "rubber", .001)
        c.add(disc(at((i * .085, -.002, -.009)), at((i * .107, -.002, -.010)), .0330 * s, .0265 * s, .008), shell, .001)
        c.cut(ring(at((i * .08, -.002, -.009)), at((i * .11, -.002, -.010)), .0060, .0072, .05), None, 0)
        c.add(disc(at((i * .104, -.002, -.010)), at((i * .1115, -.002, -.010)), .0120 * s, .0110 * s, .003), "gun")
    if not ears:
        c.add(ellipsoid(at((-.086, -.004, -.004)), vec((.009, .013, .013)) * s), "gun", .001)
    if ears and not f:
        band = [at((i * .092 * math.cos(a), .010 + .1325 * math.sin(a), -.012)) for i, a in [(1, .10), (1, .5), (1, .95), (1, 1.3), (1, 1.571), (-1, 1.3), (-1, .95), (-1, .5), (-1, .10)]]
        line = curve(band, 5)
        for a, b in zip(line, line[1:]):
            c.add(hull([q + vec((0, 0, e * .0095)) + n * u for q in (a, b) for e in (-1, 1) for u in (-.0026, .0026) for n in [np.append((q - at((0, .010, -.012)))[:2] / np.linalg.norm((q - at((0, .010, -.012)))[:2]), 0).astype(np.float32)]], .0006), "gun", 0)
    elif ears:
        for i in SIDES:
            c.add(wire(curve([at((i * .094, .024, -.010)), at((i * .091, .050, -.050)), at((i * .058, .046, -.095)), at((0, .040, -.112))], 5), .0036 * s), "gun", .001)
    # Microphone in front of the left corner of the mouth.
    c.add(wire(curve([at((.098, -.018, .004)), at((.092, -.050, .040)), at((.066, -.074, .082)), at((.046, -.070, .104))], 6), .0026 * s), "gun", 0)
    c.add(ellipsoid(at((.042, -.069, .107)), vec((.0095, .0060, .0060)) * s, (0, 25, 0)), "rubber", .001)


# -- body -----------------------------------------------------------------------------------------
def body(who, style):
    f = who == "f"
    J = {k: vec(v) for k, v in JOINTS[who].items()}
    c = Clay((-.62, -.005, -.30), (.62, 1.72 if not f else 1.68, .30), .0024)
    suit = {"hazard": "suit", "desert": "suit", "arctic": "suit", "blackops": "suit"}.get(style, "suit")
    y0 = J["neck"][1] - 1.545
    w = .885 if f else 1.0
    lean = .86 if f else 1.0

    def side(i, p):
        return vec((p[0] * i, p[1], p[2]))

    # Torso: hips, waist, ribs, shoulders.
    t = [(0.00, .118 * (1.04 if f else 1), .090), (.05, .160 * (1.02 if f else .98), .112), (.12, .166 * (1.0 if f else .98), .116, 0, -.004), (.20, .152 * lean, .106, 0, .002), (.27, .146 * lean, .103, 0, .006),
         (.36, .160 * w, .112, 0, .008), (.47, .192 * w, .132, 0, .008), (.57, .200 * w, .132, 0, .002), (.64, .176 * w, .108, 0, -.008), (.695, .110 * w, .080, 0, -.012), (.73, .070, .066, 0, -.012)]
    top = vec((0, 1.555 + y0, 0))
    low = vec((0, .825 if not f else .815, 0))
    k = (top[1] - low[1]) / .73
    belly = blend(fade(creases(15, .0062, (0, 1, 0), .35, 2.0), 1.00, 1.30 + y0, .06), fade(creases(12, .0050, (.5, 1, 0), -.5, 7.0), .80, .98, .05))
    c.add(tube(low, top, [(q[0] * k, *q[1:]) for q in t], square=2.35), suit, 0, belly)
    # Muscles under the cloth: chest, shoulders to neck, back.
    for i in SIDES:
        c.add(ellipsoid(side(i, (.078 * w, 1.372 + y0, .072 if not f else .078)), (.084 * w, .066, .060 if not f else .064), (0, i * 14, 0)), suit, .05)
        c.add(rod(side(i, (.052, 1.560 + y0, -.022)), side(i, J["shoulder"] + vec((-.010, .018, 0))), .034, .052), suit, .05)
        c.add(ellipsoid(side(i, (.078 * w, 1.36 + y0, -.080)), (.082 * w, .125, .055)), suit, .05)
        c.add(ellipsoid(side(i, (.070, .895, -.066)), (.082, .085, .072)), suit, .05)
    # Legs.
    legs = [("thigh", J["hip"], J["knee"]), ("shin", J["knee"], J["ankle"])]
    for i in SIDES:
        hip, knee, ankle = (side(i, J[n]) for n in ("hip", "knee", "ankle"))
        q = .94 if f else 1.0
        wid = 1.05 if f else 1.0
        c.add(tube(hip, knee, [(-.06, .078 * wid, .092), (.02, .097 * wid, .108, 0, -.002), (.12, .096 * wid, .106, 0, .002), (.24, .084 * q, .096, 0, .006), (.34, .073 * q, .083, 0, .004), (.43, .068 * q, .076), (.50, .060, .066)], square=2.15), suit, .035,
              blend(creases(12, .0058, knee - hip, .8 * i, 3.0 + i), fade(creases(24, .0050, knee - hip, .2, 5.0 + i), .47, .66, .05)))
        # Bulging cloth over the boot.
        c.add(tube(knee, ankle, [(-.06, .060, .066), (.02, .067 * q, .072), (.09, .073 * q, .080, 0, -.008), (.17, .080 * q, .090, 0, -.014), (.225, .074 * q, .084, 0, -.012), (.262, .050, .058, 0, -.008)], square=2.1), suit, .03,
              blend(creases(17, .0085, ankle - knee, .5 * i, 9.0 + i), creases(34, .0036, ankle - knee, -.3, 4.0)))
    # Sleeves.
    for i in SIDES:
        sh, el, wr = (side(i, J[n]) for n in ("shoulder", "elbow", "wrist"))
        a = .88 if f else 1.10
        c.add(ellipsoid(sh + vec((i * .010, -.010, 0)), (.066 * a, .074 * a, .066 * a)), suit, .05)
        c.add(tube(sh, el, [(-.03, .058 * a, .060 * a), (.05, .066 * a, .068 * a), (.13, .064 * a, .068 * a, 0, .004), (.22, .055 * a, .060 * a), (.30, .050 * a, .055 * a), (.34, .044 * a, .046 * a)], square=2.1), suit, .03,
              blend(creases(16, .0060, el - sh, .7 * i, 1.0 + i), fade(creases(30, .0045, el - sh, .3, 6.0), 1.13 + y0, 1.32 + y0, .05)))
        c.add(tube(el, wr, [(-.04, .044 * a, .046 * a), (.03, .055 * a, .057 * a), (.10, .053 * a, .056 * a), (.18, .044 * a, .047 * a), (.245, .037 * a, .040 * a)], square=2.1), suit, .025,
              creases(24, .0055, wr - el, -.6 * i, 8.0 + i))
    if f and style == "standard":
        c.paint(((lambda x, y, z: np.maximum(np.abs(x) - (.135 + .02 * np.sin(y * 40)), np.maximum(1.02 - y, y - 1.40))), vec((-.2, 1.0, -.2)), vec((.2, 1.42, .2))), "suit2", ["suit"])
        for i in SIDES:
            hip, knee = side(i, J["hip"]), side(i, J["knee"])
            c.paint(hull([(i * x, y, z) for x, y in ((.0, .93), (.085, .90), (.090, .70), (.050, .62), (.0, .62)) for z in (-.2, .2)], .004), "suit2", ["suit"])
            sh, el = side(i, J["shoulder"]), side(i, J["elbow"])
            c.paint(ring(sh, el, .045, .175, .12), "suit2", ["suit"])
    base = c.keep()
    zipper(c, base, y0, style)
    boots(c, J, who, style, side)
    gloves(c, J, who, style, side)
    collar(c, base, who, style, y0)
    armour(c, base, J, who, style, side, y0, w)
    harness(c, base, J, who, style, side, y0, w)
    knees(c, base, J, who, style, side)
    pack(c, who, style, y0, w)
    return c


def zipper(c, base, y0, style):
    c.lay(base, slab([(e * .0125, y, z) for e in (-1, 1) for y in (.965, 1.25 + y0) for z in (.02, .20)]), .0022, "seam", .001)
    for q in range(64):
        y = 1.06 + q * .0062
        if y > 1.24 + y0:
            break
        c.lay(base, slab([(e * .0052, yy, z) for e in (-1, 1) for yy in (y - .0021, y + .0021) for z in (.02, .20)], .001), .0044, "metal", .001)
    # Seams of the suit.
    for i in SIDES:
        c.lay(base, strap_on(c, (base), [(i * .155, 1.30 + y0, .040), (i * .150, 1.15, .050), (i * .150, 1.02, .050)], .0016), .0018, "seam", .0005)


def finger(c, points, r, mat, tip=None):
    c.add(wire(curve(points, 4), r, r * .86), mat, .0045)
    if tip:
        c.paint((lambda x, y, z: np.sqrt((x - points[-1][0]) ** 2 + (y - points[-1][1]) ** 2 + (z - points[-1][2]) ** 2) - .026, vec(points[-1]) - .03, vec(points[-1]) + .03), tip, [mat])


def gloves(c, J, who, style, side):
    a = .94 if who == "f" else 1.08
    bare = style in ("standard", "desert")
    for i in SIDES:
        wr, hd = side(i, J["wrist"]), side(i, J["hand"])
        m = frame(hd - wr, (0, 0, 1))
        X, Y, Z = m[0] * -i, m[1], m[2]   # X away from the body, Y to the fingers, Z ahead (thumb)

        def P(x, y, z):
            return wr + (X * x + Y * y + Z * z) * a
        c.add(tube(wr - Y * .03, hd, [(0, .034 * a, .038 * a), (.03, .030 * a, .036 * a), (.055, .029 * a, .038 * a)]), "glove", .006)
        c.add(hull([P(x, y, z) for x, y, z in ((-.014, .012, -.026), (.014, .012, -.026), (-.014, .012, .026), (.014, .012, .026), (-.015, .092, -.038), (.012, .094, -.038), (-.016, .096, .036), (.013, .098, .036))], .012), "glove", .012)
        c.add(ellipsoid(P(-.012, .045, .024), vec((.016, .030, .018)) * a, m.T if False else None), "glove", .014)
        # Fingers bent as around a grip.
        for q, (z, long) in enumerate(((.029, .92), (.0095, 1.0), (-.0105, .95), (-.029, .78))):
            pts = [P(.002, .088, z), P(.004, .088 + .036 * long, z * 1.02), P(-.012, .088 + .060 * long, z), P(-.032, .088 + .062 * long, z * .96)]
            finger(c, pts, .0098 * a, "glove", "skin" if bare else None)
            c.add(ellipsoid(P(.014, .092, z), vec((.0085, .0105, .0085)) * a), "knuckle", .002)
        finger(c, [P(-.010, .030, .030), P(-.014, .058, .052), P(-.018, .084, .058), P(-.026, .104, .050)], .0112 * a, "glove", "skin" if bare else None)
        # Plate on the back of the hand, wrist strap.
        c.add(hull([P(x, y, z) for y, z in ((.030, -.020), (.030, .022), (.074, .027), (.078, -.026)) for x in (.012, .024)], .004), "plate" if style != "arctic" else "glove2", .001)
        keep = c.keep()
        c.lay(keep, ring(wr - Y * .03, hd, .026, .046, .07), .0040, "strap", .002)


def boots(c, J, who, style, side):
    q = .93 if who == "f" else 1.0
    for i in SIDES:
        an, kn = side(i, J["ankle"]), side(i, J["knee"])
        up = (kn - an) / np.linalg.norm(kn - an)
        out = vec((i * .13, 0, 1))
        out /= np.linalg.norm(out)
        aside = vec((out[2], 0, -out[0]))

        def P(x, y, z):
            return vec((an[0], 0, an[2])) + aside * x * q + vec((0, y, 0)) + out * z * q
        # Shaft, heel, instep, toe cap.
        c.add(tube(an - up * .05, kn, [(0, .042 * q, .050 * q, 0, .004), (.05, .044 * q, .056 * q), (.13, .049 * q, .061 * q, 0, -.004), (.21, .054 * q, .066 * q, 0, -.006), (.232, .056 * q, .068 * q, 0, -.006)], square=2.2), "boot", .01, creases(30, .0024, up, .3, 2.0 + i))
        c.add(ellipsoid(P(0, .058, -.030), (.040 * q, .052, .046)), "boot", .02)
        c.add(rod(P(0, .082, .020), P(0, .052, .105), .040 * q, .034 * q), "boot", .025, creases(40, .0020, (0, .4, 1), 0, 3.0))
        c.add(ellipsoid(P(0, .046, .130), (.0475 * q, .034, .054)), "boot" if style not in ("hazard", "arctic") else "cap", .016)
        # Sole with its welt and tread.
        sole = [(-.034, -.072), (.034, -.072), (.043, -.030), (.040, .030), (.050, .105), (.046, .150), (.026, .182), (-.022, .184), (-.043, .155), (-.048, .105), (-.038, .030), (-.043, -.030)]
        c.add(hull([P(x, y, z) for x, z in sole for y in (.004, .026)], .004), "sole", .001)
        c.add(hull([P(x * 1.03, y, z * 1.01) for x, z in sole for y in (.024, .031)], .002), "sole", .001)
        for z in (-.058, -.036, .040, .066, .092, .118, .144):
            c.cut(box(P(0, .004, z), (.16, .017, .0075), .001, frame((0, 1, 0), out)), "seam", .001)
        for z in (-.02, .010):
            c.cut(box(P(0, .002, z), (.16, .012, .022), .001, frame((0, 1, 0), out)), "seam", .001)
        keep = c.keep()
        # Straps over the instep, laces.
        c.lay(keep, strap_on(c, (keep), [P(-.062, .052, .018), P(-.040, .098, .050), P(0, .112, .062), (P(.040, .098, .050)), P(.062, .052, .018)], .0150), .0060, "plate" if style in ("standard", "hazard", "blackops") else "strap", .003)
        c.add(box(P(.050, .070, .032), (.010, .020, .022), .003, frame(up, out)), "metal")
        c.lay(keep, ring(an, kn, .040, .064, .10), .0048, "strap", .002)
        if style in ("standard", "blackops"):
            for d0 in (.100, .140, .180):
                c.lay(keep, ring(an, kn, d0, d0 + .020, .10), .0042, "strap", .002)
            # Shin guard.
            def G(x, t, z):
                return an + up * t + aside * x * q + out * z
            guard = [(-.034, .055), (.034, .055), (.048, .115), (.052, .215), (.036, .245), (-.036, .245), (-.052, .215), (-.048, .115)]
            region = hull([G(x, t2, z) for x, t2 in guard for z in (.022, .14)], .006)
            c.lay(keep, region, .0170, "plate", .006)
            c.lay(keep, hull([G(x * .60, .150 + (t2 - .150) * .74, z) for x, t2 in guard for z in (.022, .14)], .006), .0215, "plate", .006)
            for x, t2 in ((-.040, .205), (.040, .205), (-.034, .085), (.034, .085)):
                rivet(c, keep, G(x * .92, t2, .060), out + aside * x * 9, .0175)
        elif style == "desert":
            bands(c, keep, an, kn, .062, .236, 6, i)
        elif style == "hazard":
            c.lay(keep, ring(an, kn, .185, .222, .12), .0060, "strap", .003)
        elif style == "arctic":
            fur(c, an + up * .222, up, .070 * q, .080 * q, .021, 15)


def rivet(c, base, near, way, lift):
    """Bolt on whatever lies in direction `way` from `near`."""
    way = vec(way) / np.linalg.norm(way)
    line = np.array([near + way * t for t in np.linspace(-.05, .07, 121)], dtype=np.float32)
    d = c.sample(c.d, line)
    hit = np.nonzero(d > 0)[0]
    if len(hit) == 0:
        return
    p = line[hit[0]]
    c.add(ellipsoid(p, (.0046, .0046, .0046)), "metal", .0008)


def bands(c, base, a, b, low, high, count, seed=0):
    """Strips of cloth wound around a limb, each over the last."""
    a, b = vec(a), vec(b)
    step = (high - low) / count
    d = (b - a) / np.linalg.norm(b - a)
    m = frame(d)
    for q in range(count):
        t0 = low + q * step
        tilt = .22 * (1 if q % 2 else -1)

        def g(x, y, z, t0=t0, tilt=tilt):
            u, h, v = turn(m, x - a[0], y - a[1], z - a[2])
            h = h + tilt * u
            return np.maximum(np.maximum(t0 - h, h - t0 - step * 1.12), np.sqrt(u * u + v * v) - .11)
        lo = np.minimum(a + d * (t0 - .03), a + d * (t0 + step + .03)) - .11
        hi = np.maximum(a + d * (t0 - .03), a + d * (t0 + step + .03)) + .11
        c.lay(base, (g, lo, hi), .0046 + .0016 * (q % 2), "scarf", .0024, 0, creases(60, .0010, d, .5, seed + q))


def fur(c, mid, axis, rx, rz, r, count, mat="fur"):
    m = frame(axis)
    rng = np.random.default_rng(int(count))
    for ringno in range(2):
        for q in range(count * 2):
            a = math.tau * (q + ringno * .5) / (count * 2)
            out = m[0] * math.cos(a) * rx + m[2] * math.sin(a) * rz
            n = out / np.linalg.norm(out)
            p = mid + out + m[1] * (ringno - .5) * r * .8
            way = n * .9 + m[1] * rng.uniform(-.9, .9) + np.cross(n, m[1]) * rng.uniform(-.7, .7)
            c.add(wire([p - n * r * .3, p + way * r * .55, p + way * r * 1.05 + m[1] * rng.uniform(-.4, .1) * r], r * .55, r * .10), mat, r * .22)


def collar(c, base, who, style, y0):
    f = who == "f"
    nk = vec(JOINTS[who]["neck"])
    r = .062 if f else .074
    # Roll-neck shirt.
    c.add(tube(nk + vec((0, -.03, -.004)), nk + vec((0, .075, -.012)), [(0, r * 1.05, r * 1.02), (.05, r, r * .98), (.085, r * .95, r * .95), (.10, r * .88, r * .88)]), "shirt", .004, creases(46, .0030, (0, 1, 0), .15, 3.0))
    if style == "arctic":
        fur(c, nk + vec((0, .010, -.010)), (0, 1, -.35), r * 1.75, r * 1.60, .043, 17)
        for i in SIDES:
            c.add(hull([nk + vec(p) * vec((i, 1, 1)) for p in ((.010, -.120, .108), (.060, -.020, .080), (.020, -.105, .124), (.085, -.030, .070), (.050, .010, .080), (.030, -.05, .10))], .006), "suit2", .004)
    elif style == "desert":
        # Scarf in thick loops with a pointed end on the chest.
        for q, (dy, rr, tilt, thick) in enumerate(((-.040, 1.72, -.30, .030), (-.010, 1.52, .20, .028), (.022, 1.30, -.12, .025), (.048, 1.12, .10, .020))):
            pts = [nk + vec((math.cos(a) * r * rr, dy + tilt * .10 * math.cos(a) - .028 * max(math.sin(a), 0) * (1.6 - q * .3), math.sin(a) * r * rr * .96 + .008)) for a in np.linspace(0, math.tau, 17)]
            c.add(wire(pts, thick), "scarf", .006, creases(30, .0040, (.3, 1, .2), .5, q * 2.0))
        c.lay(base, hull([nk + vec(p) for p in ((-.115, -.050, .02), (.115, -.050, .02), (.005, -.215, .02), (-.115, -.050, .30), (.115, -.050, .30), (.005, -.215, .30))], .004), .0170, "scarf", .006, .004, creases(17, .0060, (0, 1, 0), .5, 6.0))
    else:
        # Stiff collar, open at the front.
        def g(x, y, z):
            x0, y1, z1 = x, y - nk[1], z - nk[2]
            open_ = np.arctan2(np.abs(x0), z1)
            tall = .055 + .026 * np.clip((open_ - .5) / 1.2, 0, 1) - .10 * np.clip(.55 - open_, 0, 1)
            rad = np.sqrt((x0 / 1.04) ** 2 + z1 ** 2)
            grow = r * 1.30 + .16 * np.clip(y1 + .02, -.05, .1)
            d = np.abs(rad - grow) - .0078
            d = smax(d, y1 - tall, .004)
            d = smax(d, -.075 - y1, .004)
            return smax(d, (.26 - open_) * .08, .004)
        c.add((g, nk + vec((-.15, -.10, -.15)), nk + vec((.15, .11, .16))), "suit", .008, creases(20, .0018, (0, 1, 0), .2, 1.0))


def armour(c, base, J, who, style, side, y0, w):
    f = who == "f"
    front = lambda pts, z=(.03, .24): hull([(x * w, y + y0, q) for x, y in pts for q in z], .006)
    if style in ("standard", "desert", "blackops"):
        # Breast plate: broad wings, raised middle, collar notch, lower tab with its lamp.
        plate = [(-.172, 1.400), (-.128, 1.446), (.128, 1.446), (.172, 1.400), (.168, 1.318), (.112, 1.262), (-.112, 1.262), (-.168, 1.318)]
        c.lay(base, front(plate), .0190, "plate", .007)
        c.lay(base, front([(-.124, 1.404), (-.082, 1.430), (.082, 1.430), (.124, 1.404), (.106, 1.312), (.058, 1.284), (-.058, 1.284), (-.106, 1.312)]), .0265, "plate", .008)
        c.lay(base, front([(-.052, 1.436), (.052, 1.436), (.040, 1.412), (-.040, 1.412)]), .0295, "gun", .003)
        c.lay(base, front([(-.036, 1.430), (.036, 1.430), (.030, 1.418), (-.030, 1.418)]), .0325, "seam", .002)
        c.lay(base, front([(-.058, 1.290), (.058, 1.290), (.044, 1.236), (.020, 1.214), (-.020, 1.214), (-.044, 1.236)]), .0290, "plate", .006)
        c.lay(base, front([(-.024, 1.272), (.024, 1.272), (.030, 1.258), (.022, 1.244), (-.022, 1.244), (-.030, 1.258)]), .0350, "gun", .003)
        c.lay(base, front([(-.014, 1.265), (.014, 1.265), (.017, 1.258), (.013, 1.251), (-.013, 1.251), (-.017, 1.258)]), .0372, "seam", .002)
        for i in SIDES:
            c.lay(base, front([(i * .070, 1.254), (i * .134, 1.284), (i * .146, 1.250), (i * .104, 1.212), (i * .068, 1.224)]), .0150, "plate", .005)
            for p in ((.146, 1.392), (.144, 1.322), (.098, 1.250)):
                rivet(c, base, vec((i * p[0] * w, p[1] + y0, .10)), (i * .5, 0, 1), .02)
            # Scratched grooves.
            c.cut(rod((i * .098 * w, 1.410 + y0, .150), (i * .118 * w, 1.330 + y0, .150), .0016), "seam", 0)
        if style != "desert":
            decal = front([(-.002, 1.392), (.060, 1.392), (.060, 1.366), (-.002, 1.366)])
            c.paint(decal, "stripes" if style == "standard" else "mark", ["plate"])
    if style == "blackops":
        # Belly armour in tiles.
        for row, (y, a, b) in enumerate(((1.185, .105, .100), (1.140, .100, .092), (1.095, .092, .086))):
            for i in SIDES:
                c.lay(base, hull([(i * x * w, yy + y0 * .5, z) for x, yy in ((.006, y + .020), (a, y + .020), (b, y - .020), (.006, y - .020)) for z in (.03, .20)], .005), .0100, "plate2", .004)
                c.lay(base, hull([(i * x * w, yy + y0 * .5, z) for x, yy in ((.022, y + .012), (a * .78, y + .012), (b * .74, y - .012), (.022, y - .012)) for z in (.03, .20)], .005), .0135, "plate2", .003)
    # Shoulders.
    for i in SIDES:
        sh, el = side(i, J["shoulder"]), side(i, J["elbow"])
        d = (el - sh) / np.linalg.norm(el - sh)
        out = np.cross(d, vec((0, 0, 1))) * i
        out = out / np.linalg.norm(out)
        out = out if out[0] * i > 0 else -out
        a = .86 if f else 1.0

        def P(t, x, z):
            return sh + d * t * a + out * x * a + vec((0, 0, z * a))
        if style in ("standard", "desert", "blackops"):
            cap = [(-.066, -.010, .046), (-.060, .040, .062), (-.014, .086, .086), (.060, .100, .086), (.108, .094, .068), (.126, .082, .034)]
            pts = [P(t, x, z * e) for t, x, z in cap for e in (-1, 1)] + [P(-.074, -.020, 0), P(.03, .020, .090), P(.03, .020, -.090), P(.096, .036, .074), P(.096, .036, -.074)]
            c.add(hull(pts, .009), "plate", .002)
            rim = [P(t, x, z * e) for t, x, z in ((.036, .1055, .070), (.098, .1005, .054), (-.010, .0930, .060)) for e in (-1, 1)] + [P(.03, .06, .05), P(.03, .06, -.05)]
            c.add(hull(rim, .006), "plate", .002)
            lower = [P(t, x, z * e) for t, x, z in ((.106, .090, .068), (.152, .080, .056), (.164, .070, .036), (.106, .056, .070), (.152, .052, .058)) for e in (-1, 1)]
            c.add(hull(lower, .006), "plate", .001)
            for t, x, z in ((-.016, .062, .058), (-.016, .062, -.058), (.082, .080, .056), (.082, .080, -.056)):
                rivet(c, base, P(t, x * .5, z * .9), out, .0)
            if style == "standard":
                sign(c, P(.044, .112, .006), out, -d, .040, "triangle")
            elif style == "blackops":
                c.paint(box(P(.006, .085, .030), (.030, .030, .030), .002, frame(d, out)), "mark", ["plate"])
        elif style == "hazard":
            sign(c, sh + d * .055 + out * .075, out, -d, .036, "round")
            c.lay(base, ring(sh, el, .150, .196, .12), .0030, "stripes", .002)
        elif style == "arctic":
            c.lay(base, hull([P(t, x, z) for t in (.030, .066) for x in (.0, .14) for z in (-.030, .030)], .002), .0030, "mark", .001)
        # Pocket on the upper arm with its strap.
        if style != "hazard":
            m = frame(-d, out)
            at_ = P(.200, .070, .012)
            pouch(c, at_, (.066 * a, .078 * a, .028), m, "pouch" if style != "arctic" else "suit", style == "standard")
            c.lay(base, ring(sh, el, .180, .206, .12), .0040, "strap", .002)
    # Bracer with a screen on the right forearm.
    if style in ("standard", "blackops"):
        el, wr = side(-1, J["elbow"]), side(-1, J["wrist"])
        bracer(c, base, el, wr, .88 if f else 1.0)
    if style == "blackops" or style == "standard":
        el, wr = side(1, J["elbow"]), side(1, J["wrist"])
        c.lay(base, ring(el, wr, .100, .215, .10), .0090, "plate" if style == "standard" else "plate2", .005)
        c.lay(base, ring(el, wr, .150, .162, .10), .0125, "strap", .003)
    if style == "desert":
        for i in SIDES:
            bands(c, base, side(i, J["elbow"]), side(i, J["wrist"]), .070, .235, 7, i)
    if style == "hazard":
        for i in SIDES:
            el, wr = side(i, J["elbow"]), side(i, J["wrist"])
            c.lay(base, ring(el, wr, .045, .110, .10), .0030, "suit2", .002)
            c.lay(base, ring(el, wr, .150, .240, .10), .0050, "suit", .004)
            c.lay(base, ring(el, wr, .165, .205, .10), .0062, "stripes", .002)
    if style == "arctic":
        for i in SIDES:
            el, wr = side(i, J["elbow"]), side(i, J["wrist"])
            d = (wr - el) / np.linalg.norm(wr - el)
            fur(c, el + d * .222, d, .046, .048, .021, 11)


def bracer(c, base, el, wr, a):
    d = (wr - el) / np.linalg.norm(wr - el)
    out = vec((-1, .15, .45))
    out = out - d * np.dot(out, d)
    out /= np.linalg.norm(out)
    aside = np.cross(d, out)

    def P(t, x, z):
        return el + d * t + (out * x + aside * z) * a
    c.lay(base, ring(el, wr, .078, .232, .10), .0085, "gun", .005)
    c.add(hull([P(t, x, z) for t, z in ((.070, .026), (.070, -.026), (.090, .036), (.090, -.036), (.215, .032), (.215, -.032), (.232, .022), (.232, -.022)) for x in (.030, .066)], .005), "gun", .002)
    c.add(hull([P(t, x, z) for t, z in ((.084, .024), (.084, -.024), (.206, .023), (.206, -.023)) for x in (.05, .0715)], .003), "metal", .001)
    c.cut(hull([P(t, x, z) for t in (.092, .176) for z in (-.0175, .0175) for x in (.0695, .09)], .002), None, 0)
    c.add(hull([P(t, x, z) for t in (.093, .175) for z in (-.0165, .0165) for x in (.05, .0700)], .001), "screen", 0)
    for z, mat in ((-.010, "red"), (.004, "amber")):
        c.add(ellipsoid(P(.192, .0715, z), (.0046, .0046, .0046)), mat)


def pouch(c, at, size, m, mat, striped=False):
    """Bag with a flap and a snap. m: rows are its right, up and out."""
    at = vec(at)
    sx, sy, sz = size
    P = lambda x, y, z: at + m[0] * x + m[1] * y + m[2] * z
    c.add(box(at, size, min(.0075, sz * .3), m), mat, .002, creases(26, .0014, (0, 1, 0), .3, float(at[0] * 40)))
    c.add(box(P(0, sy * .26, sz * .10), (sx * 1.07, sy * .50, sz * 1.02), .0055, m), mat + "2" if mat == "pouch" else mat, .001)
    c.cut(box(P(0, sy * -.005, sz * .62), (sx * 1.2, .0022, .008), .0005, m), "seam", 0)
    c.add(box(P(0, sy * .02, sz * .60), (sx * .20, sy * .38, .0050), .0018, m), "strap", .0005)
    c.add(ellipsoid(P(0, sy * -.08, sz * .60 + .0030), (.0042, .0042, .0042)), "metal")
    if striped:
        c.paint(box(P(0, sy * -.28, sz * .5), (sx * .86, sy * .26, .02), .001, m), "stripes", [mat])


def sign(c, at, out, up, size, kind):
    m = frame(up, out)
    at = vec(at)

    def local(x, y, z):
        return turn(m, x - at[0], y - at[1], z - at[2])
    lo, hi = at - size * 1.6, at + size * 1.6
    limit = .035

    def outer(x, y, z):
        u, v, n = local(x, y, z)
        d = np.maximum(np.abs(u) * .866 + v * .5, -v) - size * .52 if kind == "triangle" else np.sqrt(u * u + v * v) - size
        return np.maximum(d, np.abs(n) - limit)
    c.paint((outer, lo, hi), "sign_yellow" if kind == "triangle" else "sign_black", ["plate", "suit"])

    def fan(x, y, z):
        u, v, n = local(x, y, z)
        rad = np.sqrt(u * u + v * v) / size
        a = np.arctan2(u, v)
        blades = np.cos(3 * a) if kind == "triangle" else -np.cos(3 * a)
        big = .34 if kind == "triangle" else .86
        return np.where(((rad < big) & (rad > big * .32) & (blades < 0)) | (rad < big * .20), -1.0, 1.0) + np.where(np.abs(n) < limit, 0, 2)
    c.paint((fan, lo, hi), "sign_black" if kind == "triangle" else "suit", ["sign_yellow"] if kind == "triangle" else ["sign_black"])


def buckle(c, at, m, sx, sy):
    at = vec(at)
    P = lambda x, y, z: at + m[0] * x + m[1] * y + m[2] * z
    c.add(box(at, (sx, sy, .0115), .003, m), "metal", .0005)
    for i in SIDES:
        c.cut(box(P(i * sx * .28, 0, .007), (sx * .10, sy * .62, .008), .001, m), "seam", 0)
    c.add(box(P(0, 0, .004), (sx * .32, sy * .60, .0080), .0025, m), "gun", .0005)


def harness(c, base, J, who, style, side, y0, w):
    f = who == "f"
    now = c.keep()   # straps cross the plates, too
    leather = "strap"
    waist = 1.030 if not f else 1.022
    # Shoulder straps with their adjusters.
    for i in SIDES:
        path = [(i * .082 * w, 1.300 + y0, -.150), (i * .086 * w, 1.460 + y0, -.110), (i * .100 * w, 1.532 + y0, -.030), (i * .112 * w, 1.500 + y0, .050), (i * .112 * w, 1.425 + y0, .110), (i * .104 * w, 1.340 + y0, .135)]
        if style in ("hazard", "arctic"):
            path += [(i * .100 * w, 1.200, .125), (i * .090, waist + .02, .110)]
        c.lay(now, strap_on(c, (now), path, .0215), .0085, leather, .003)
        # Padding with loops on the shoulder.
        c.lay(now, strap_on(c, (now), path[1:4], .0265), .0130, "strap2", .005)
        for t in range(5):
            p = lerp(path[2], path[3], .1 + t * .22) if t > 1 else lerp(path[1], path[2], .55 + t * .3)
            c.lay(now, box(p, (.056, .080, .0105), .002, frame(vec(path[3]) - vec(path[1]), (0, 1, .4)) if False else (0, 0, 0)), .0165, leather, .002)
        for (y, z), big in (((1.448, .112), 1.0), ((1.352, .150), .92)):
            m = frame((i * -.06, 1, -.32 if y > 1.4 else -.05), (0, .1, 1))
            hit = onto(c, (i * (.112 if y > 1.4 else .106) * w, y + y0, .02), (0, 0, 1))
            buckle(c, hit, m, .046 * big, .032 * big)
        if style in ("standard", "blackops", "desert"):
            c.lay(base, strap_on(c, (base), [(i * .088 * w, 1.235 + y0, .12), (i * .092, 1.14, .11), (i * .084, waist + .015, .11)], .0135), .0052, leather, .002)
            hit = onto(c, (i * .092 * (.92 if f else 1), 1.135 + y0 * .4, .02), (0, 0, 1))
            buckle(c, hit, frame((0, 1, 0), (0, 0, 1)), .036, .020)
    # Straps from the plate around the ribs.
    if style == "standard" and not f:
        for i in SIDES:
            c.lay(base, strap_on(c, (base), [(i * .055, 1.232 + y0, .13), (i * .110, 1.188 + y0, .11), (i * .165, 1.168 + y0, .03), (i * .150, 1.165 + y0, -.08), (0, 1.165 + y0, -.13)], .0170), .0075, leather, .003)
            hit = onto(c, (i * .112, 1.190 + y0, .02), (i * .5, 0, 1))
            buckle(c, hit, frame((i * -.35, 1, 0), (i * .5, 0, 1)), .040, .034)
    if style in ("hazard", "arctic") or f:
        y = 1.246 + y0 if style != "arctic" else 1.372 + y0
        c.lay(now if style in ("hazard", "arctic") else base, strap([(math.sin(a) * .20 * w, y, math.cos(a) * .15) for a in np.linspace(0, math.tau, 17)], .0165 if style != "arctic" else .0125), .0085, leather, .003)
        hit = onto(c, (0, y, .02), (0, 0, 1))
        buckle(c, hit, frame((0, 1, 0), (0, 0, 1)), .070 if style != "arctic" else .050, .038 if style != "arctic" else .028)
    # Magazine pouches on the chest.
    if (f and style in ("standard", "desert", "hazard")) or (not f and style in ("hazard", "blackops", "desert")):
        spots = {"m": (-.082, -.030, .030, .082), "f": (-.106, -.060, .092)}[who]
        if style == "desert" and not f:
            spots = ()
        for x in spots:
            y = 1.232 + y0 if style != "blackops" else 1.160 + y0
            hit = onto(c, (x * (.95 if f else 1), y, .02), (x * 2.2, 0, 1))
            n = vec((x * 2.2, 0, 1))
            pouch(c, hit + n / np.linalg.norm(n) * .010, (.046, .070, .034), frame((0, 1, 0), n), "pouch")
    # Belt, buckle, bags.
    c.lay(base, strap_on(c, (base), [(math.sin(a) * .20, waist - .012 * math.cos(a), math.cos(a) * .15) for a in np.linspace(0, math.tau, 25)], .0225), .0100, leather, .004)
    for i in SIDES:
        c.lay(base, slab([(i * x, y, z) for x in (.052, .068) for y in (waist - .034, waist + .022) for z in (.03, .2)], .002), .0135, "strap2", .002)
    hit = onto(c, (0, waist - .012, .02), (0, 0, 1))
    buckle(c, hit, frame((0, 1, 0), (0, 0, 1)), .076, .050)
    bags = [(-62, .062, .082, .040), (-98, .062, .082, .040), (62, .058, .072, .036), (105, .060, .078, .038), (150, .070, .070, .040), (-150, .070, .070, .040)]
    if f:
        bags = [(-44, .056, .080, .040), (-82, .060, .082, .040), (70, .054, .072, .036), (112, .060, .078, .038), (152, .064, .070, .040), (-140, .064, .070, .040)]
    for a, sx, sy, sz in bags:
        n = vec((math.sin(math.radians(a)), 0, math.cos(math.radians(a))))
        hit = onto(c, (n[0] * .05, waist - .034, n[2] * .02), n)
        pouch(c, hit + n * sz * .42, (sx, sy, sz), frame((0, 1, 0), n), "pouch" if style != "arctic" else "suit")
    # Climbing harness around the thighs.
    legs = base
    for i in SIDES:
        hip, knee = side(i, J["hip"]), side(i, J["knee"])
        d = (knee - hip) / np.linalg.norm(knee - hip)
        if style != "blackops" or True:
            c.lay(legs, strap_on(c, (legs), [(i * .072, waist - .04, .12), (i * .062, .930, .13), (i * .030, .860, .12), (i * .018, .815, .06), (i * .030, .800, -.04), (i * .090, .850, -.13), (i * .150, .930, -.09), (i * .178, .975, .0)], .0120), .0055, leather, .002)
            c.lay(legs, strap_on(c, (legs), [(i * .062, .930, .13), (i * .120, .905, .12), (i * .172, .900, .05), (i * .185, .905, -.02)], .0120), .0055, leather, .002)
            p = onto(c, (i * .064, .938, .02), (0, 0, 1))
            c.add(carabiner(p + vec((0, .004, .006)), i, .030), "metal", 0)
        # Two thigh straps with buckles, holster outside.
        for t0 in (.145, .215):
            c.lay(legs, ring(hip, knee, t0, t0 + .026, .16), .0062, leather, .003)
            hit = onto(c, hip + d * (t0 + .013) + vec((i * .02, 0, .02)), (i * .30, 0, 1))
            buckle(c, hit, frame(-d, (i * .30, 0, 1)), .042, .034)
        if style != "arctic" or i < 0:
            holster(c, hip, d, i, style)
        else:
            cargo(c, hip, d, i)
    if style == "arctic":
        cargo(c, side(-1, J["hip"]), (side(-1, J["knee"]) - side(-1, J["hip"])) / .44, -1, .30)
    if style == "desert":
        bandolier(c, base, w, y0)
        c.lay(base, ring((0, .9, 0), (0, 1.3, 0), .150, .245, .25), .0060, "scarf", .004, 0, creases(26, .0045, (0, 1, 0), .4, 4.0))
        c.lay(base, strap_on(c, (base), [(-.17, .985, .0), (-.10, .955, .11), (.02, .975, .13), (.14, .950, .06), (.17, .93, -.03)], .0170), .0090, "strap2", .003)
    if style == "hazard":
        goggles(c, onto(c, (0, 1.452 + y0, .02), (0, .15, 1)) + vec((0, .004, .014)), 1.0, 14)
        c.lay(now, strap_on(c, (now), [(-.060, 1.452 + y0, .13), (-.100, 1.490 + y0, .06), (-.105, 1.53 + y0, -.03)], .010), .010, "copper", .003)
        c.lay(now, strap_on(c, (now), [(.060, 1.452 + y0, .13), (.100, 1.490 + y0, .06), (.105, 1.53 + y0, -.03)], .010), .010, "copper", .003)


def onto(c, start, way):
    """Where a ray leaves the figure for good."""
    start, way = vec(start), vec(way) / np.linalg.norm(way)
    line = np.array([start + way * t for t in np.arange(0, .30, .0015)], dtype=np.float32)
    d = c.sample(c.d, line)
    inside = np.nonzero(d < 0)[0]
    return line[inside[-1]] if len(inside) else start


def carabiner(p, i, r):
    pts = [p + vec((math.sin(a) * r * .50 + math.sin(a * 2) * .002, math.cos(a) * r - r, .003)) for a in np.linspace(0, math.tau, 13)]
    return wire(pts, .0036)


def holster(c, hip, d, i, style):
    out = vec((i, 0, .12))
    out = out - d * np.dot(out, d)
    out /= np.linalg.norm(out)
    front = np.cross(out, d) * i
    front = front if front[2] > 0 else -front

    def P(t, x, z):
        return hip + d * t + out * x + front * z
    big = 1.0 if i < 0 else .80
    x0 = np.dot(onto(c, P(.17, .02, -.008), out) - hip, out)
    c.add(hull([P(t, x0 + x, z * big) for t, z in ((.055, -.040), (.055, .030), (.120, .040), (.255, .026), (.262, -.022), (.120, -.044)) for x in (-.006, .032)], .007), "holster", .002)
    c.add(hull([P(t, x0 + x, z * big) for t, z in ((.062, -.034), (.062, .024), (.112, .032), (.112, -.038)) for x in (.0, .0365)], .005), "holster2", .001)
    c.cut(hull([P(t, x0 + x, z * big) for t in (.128, .236) for z in (-.0035, .0035) for x in (.0295, .05)], .001), "seam", 0)
    if i < 0:
        # Grip of the pistol.
        c.add(hull([P(t, x0 + x, z) for t, z in ((.070, -.018), (.070, .016), (.010, -.040), (.004, -.010)) for x in (.004, .026)], .006), "gun", .001)
        c.add(hull([P(t, x0 + x, z) for t, z in ((.060, -.014), (.060, .012), (.018, -.034), (.012, -.012)) for x in (.002, .029)], .004), "holster2", .001)
    else:
        for z in (-.018, .014):
            c.add(box(P(.052, x0 + .015, z), (.024, .030, .026), .003, frame(-d, out)), "gun", .001)
    for t in (.082, .100):
        c.add(ellipsoid(P(t, x0 + .0370, -.022 * big), (.0040, .0040, .0040)), "metal")


def cargo(c, hip, d, i, t=.27):
    hit = onto(c, hip + d * t, (i, 0, .45))
    n = vec((i, 0, .45)) / math.sqrt(1.2025)
    pouch(c, hit + n * .004, (.096, .118, .030), frame(-d, n), "suit")


def bandolier(c, base, w, y0):
    a, b = vec((.118 * w, 1.420 + y0, .02)), vec((-.120 * w, 1.120 + y0 * .5, .02))
    path = [(.120 * w, 1.500 + y0, .03), (.080 * w, 1.400 + y0, .13), (.0, 1.285 + y0, .15), (-.080 * w, 1.185 + y0 * .6, .13), (-.150, 1.100, .05)]
    c.lay(c.keep(), strap(path, .0270), .0080, "strap2", .003)
    line = curve(path, 10)[6:-6]
    for q in range(1, len(line) - 1, 2):
        way = line[q + 1] - line[q - 1]
        across = np.cross(way / np.linalg.norm(way), vec((0, 0, 1)))
        across /= np.linalg.norm(across)
        hit = onto(c, (line[q][0], line[q][1], .02), (0, 0, 1)) + vec((0, 0, .004))
        c.add(rod(hit - across * .020, hit + across * .016, .0088), "brass", .001)
        c.add(rod(hit + across * .018, hit + across * .028, .0070, .0030), "copper", .001)
        c.add(rod(hit - across * .004, hit + across * .006, .0100), "strap", .001)


def knees(c, base, J, who, style, side):
    q = .93 if who == "f" else 1.0
    for i in SIDES:
        hip, knee, ankle = (side(i, J[n]) for n in ("hip", "knee", "ankle"))
        out = vec((i * .10, 0, 1))
        out /= np.linalg.norm(out)
        aside = vec((out[2], 0, -out[0]))

        def P(x, y, z):
            return knee + aside * x * q + vec((0, y, 0)) + out * z
        for dy in (.036, -.052):
            c.lay(base, ring(P(0, dy - .5, 0), P(0, dy, 0), .488, .512, .13), .0055, "strap", .002)
        shape = [(-.030, .076), (.030, .076), (.056, .040), (.058, -.034), (.034, -.084), (-.034, -.084), (-.058, -.034), (-.056, .040)]
        c.add(hull([P(x * 1.10, y * 1.08, z) for x, y in shape for z in (.030, .086)], .008), "rubber", .004)
        c.add(hull([P(x, y, z) for x, y in shape for z in (.05, .094)] + [P(x * .62, y * .60, .112) for x, y in shape], .006), {"hazard": "stripes"}.get(style, "plate"), .001)
        for x, y in ((-.036, .044), (.036, .044), (-.034, -.052), (.034, -.052)):
            rivet(c, base, P(x, y, .06), out, 0)


def pack(c, who, style, y0, w):
    z = -.185
    c.add(box((0, 1.345 + y0, z), (.260 * w, .300, .120), .030), "suit" if style != "blackops" else "plate2", .010, creases(11, .0045, (0, 1, 0), .4, 5.0))
    c.add(box((0, 1.470 + y0, z - .004), (.250 * w, .080, .130), .026), "suit2" if style in ("hazard", "arctic") else "pouch2", .004, creases(18, .0030, (0, 1, 0), .2, 8.0))
    c.add(box((0, 1.285 + y0, z - .066), (.170 * w, .130, .045), .014), "pouch", .004)
    for i in SIDES:
        c.add(box((i * .078 * w, 1.345 + y0, z - .008), (.022, .330, .136), .006), "strap", .002)
        c.add(box((i * .078 * w, 1.400 + y0, z - .076), (.034, .026, .010), .002), "metal", 0)
    c.add(rod((-.120 * w, 1.215 + y0, z), (.120 * w, 1.215 + y0, z), .036), "scarf" if style in ("standard", "desert") else "strap2", .004, creases(20, .0030, (1, 0, 0), .2))
    # Radio with its aerial.
    c.add(box((-.128 * w, 1.420 + y0, z + .010), (.044, .130, .056), .006), "gun", .002)
    c.add(disc((-.128 * w, 1.480 + y0, z + .010), (-.130 * w, 1.515 + y0, z + .008), .0100, .0075), "gun", .001)
    c.add(rod((-.130 * w, 1.510 + y0, z + .008), (-.142 * w, 1.700 + y0, z - .006), .0048, .0036), "gun", 0)
