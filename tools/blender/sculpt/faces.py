"""Heads of the two pilots: bones and muscles first, then lids, nose, lips and ears, then the hair.
look.py paints them; hairline() and flow() tell it where hair grows and which way it lies."""
from clay import *

SIDES = (1, -1)
SIZE = {"m": 1.0, "f": .945}


def rope(points, radii):
    """Rods along a line whose thickness follows `radii` from the first to the last point."""
    n = len(points)
    r = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(radii)), radii)
    return merge([rod(points[i], points[i + 1], float(r[i]), float(r[i + 1])) for i in range(n - 1)])


def _step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def hairline(who, u, v, w):
    """Metres inside the hair, measured from its edge, in head space."""
    a = np.abs(u)
    ahead = _step(w, .012, .044)
    # Over the forehead a soft M, then down in front of the ear, around it and into the nape.
    if who == "m":
        front = .0600 + .0040 * np.cos(np.clip(a / .030, 0, 1.6) * 3.14159) * -1 + .10 * np.maximum(a - .040, 0) * -1
        back = -.018 - (.012 - w) * .62
    else:
        front = .0665 - .10 * np.maximum(a - .022, 0) + .0020 * np.cos(a * 150)
        back = -.006 - (.012 - w) * .62
    line = front * ahead + np.maximum(back, -.080) * (1 - ahead)
    line = line + .0022 * noise(u * 130, v * 40, w * 130) + .0012 * noise(u * 330, v * 90, w * 330)
    # A bay around the ear.
    ear = .0245 - np.sqrt(((v + .000) * .72) ** 2 + (w + .010) ** 2)
    return np.minimum(v - line, np.where(a > .055, -ear, 1.0))


def flow(who, u, v, w):
    """Across the strands, along the strands: both in metres."""
    if who == "m":
        # Forwards on top, down at the sides.
        side = np.abs(u) > .050 + .004 * noise(v * 90, w * 90, 0 * u)
        bend = .004 * noise(u * 30, v * 30, w * 30)
        return np.where(side, w * .92 - v * .30 + bend, u + .10 * w + bend), np.where(side, v, w * .8 + v * .7)
    # Everything runs towards the tie at the back of the head.
    x, y = u, v - .060
    r = np.sqrt(x * x + y * y) + 1e-4
    comb = np.arctan2(x, y) * (.030 + .4 * r) * .8 + .003 * noise(u * 26, v * 26, w * 26)
    # Beyond the tie the hair falls.
    loose = w < -.116
    return np.where(loose, u * .9 + w * .45 + .003 * noise(u * 40, v * 25, w * 40), comb), np.where(loose, v, -w)


def head(who, style):
    from people import JOINTS, headset
    f = who == "f"
    H = vec(JOINTS[who]["head"])
    c = Clay(H + vec((-.135, -.215, -.215)), H + vec((.135, .165, .150)), .00105)
    s = SIZE[who]

    def at(p):
        return H + vec(p) * s

    def r(v):
        return vec(v) * s

    def both(make, mat, k=0.0, cut=False):
        for i in SIDES:
            c.cut(make(i), mat, k * s) if cut else c.add(make(i), mat, k * s)

    def on(points, off=0.0, steps=5):
        """A line pulled onto the skin."""
        return c.snap(c.d, curve([at(p) for p in points], steps), None, off)

    bones(c, f, at, r, s, both)
    c.soften(.0030 if not f else .0036)
    eyes(c, f, at, r, s, both, on)
    nose(c, f, at, r, s, both, on)
    mouth(c, f, at, r, s, both, on)
    ears(c, f, at, r, s)
    throat(c, f, at, r, s, both)
    base = c.keep()
    if style == "desert":
        wraps(c, base, who, at, s)
    else:
        crop(c, base, at, s, H) if not f else tail(c, base, at, s, H)
    if not (style == "desert" and not f):
        headset(c, who, style, at, s)
    return c


def bones(c, f, at, r, s, both):
    skin = "skin"
    c.add(ellipsoid(at((0, .036, -.013)), r((.0735, .0880, .0975))), skin)
    c.add(ellipsoid(at((0, .046, .034)), r((.0560, .0480, .0470))), skin, .040 * s)
    # Cheeks and the round of the teeth.
    c.add(ellipsoid(at((0, -.018, .034)), r((.0515 if f else .0560, .0540, .0460))), skin, .035 * s)
    c.add(ellipsoid(at((0, -.052, .0540)), r((.0290 if f else .0330, .0360, .0350))), skin, .028 * s)
    both(lambda i: ellipsoid(at((i * .0455, -.0150, .0500)), r((.0215, .0125, .0230)), (0, i * 38, i * -12)), skin, .022)
    both(lambda i: rod(at((i * .0545, -.0130, .0430)), at((i * .0650, -.0060, .0000)), .0086 * s, .0070 * s), skin, .018)
    # Lower jaw: branch, angle, edge, chin; the muscle that closes it.
    wide = .0355 if f else .0475
    low = -.0610 if f else -.0680
    both(lambda i: rod(at((i * (.0560 if f else .0585), -.0100, -.0040)), at((i * wide, low + .004, .0040)), .0120 * s, .0120 * s), skin, .022)
    both(lambda i: rod(at((i * wide, low, .0050)), at((i * (.0120 if f else .0185), -.0960 if f else -.1005, .0640)), (.0100 if f else .0135) * s, (.0100 if f else .0125) * s), skin, .024)
    both(lambda i: ellipsoid(at((i * wide, -.0420, .0140)), r((.0105 if f else .0130, .0290, .0200))), skin, .024)
    both(lambda i: ellipsoid(at((i * (.0310 if f else .0360), -.0460, .0460)), r((.0160 if f else .0150, .0270, .0225))), skin, .028 if f else .022)
    c.add(ellipsoid(at((0, -.0955 if f else -.1005, .0690)), r((.0150 if f else .0200, .0115 if f else .0135, .0135))), skin, .018 * s)
    if not f:
        both(lambda i: ellipsoid(at((i * .0085, -.1020, .0735)), r((.0085, .0085, .0085))), skin, .008)
    c.add(ellipsoid(at((0, -.0850, .0240)), r((.0360, .0170, .0450))), skin, .030 * s)
    # Brow, a little hollow above it, temples.
    ridge = .0062 if f else .0092
    both(lambda i: rope(curve([at((i * .0070, .0170, .0800)), at((i * .0270, .0235, .0775)), at((i * .0460, .0190, .0610))], 4), [ridge * s, ridge * s, ridge * .8 * s]), skin, .016)
    both(lambda i: ellipsoid(at((i * .0860, .0320, .0420)), r((.0170, .0280, .0280))), None, .030, True)


def eyes(c, f, at, r, s, both, on):
    x0, y0 = .0305, .0040
    both(lambda i: ellipsoid(at((i * .0305, .0035, .0935)), r((.0200, .0120, .0150))), None, .014, True)
    big = .0142 if f else .0134
    for i in SIDES:
        eye = at((i * x0, y0, .0668 if f else .0655))
        c.add(ball(eye, big * s), "white")
        shell = ball(eye, (big + .0019) * s)
        # Lids: slices of a shell. The outer corner lies a little higher than the inner one.
        for up, edge, slope in ((1, .0062 if f else .0046, .10), (-1, .0054, .06)):
            normal = vec((-i * slope * up, up, .10 * up))
            normal = normal / np.linalg.norm(normal)
            d0 = float(np.dot(normal, eye + vec((0, up * edge * s, 0))))
            region = (lambda g, n, q: (lambda x, y, z: smax(g(x, y, z), q - (n[0] * x + n[1] * y + n[2] * z), .0012)))(shell[0], normal, d0)
            c.add((region, shell[1], shell[2]), "lid", .0026 * s)
        # Inner corner with its little red lump.
        c.add(ball(at((i * .0172, .0012, .0755)), .0019 * s), "tear", .0012)
        # Fold above the lid, heavier on the man, and the bag below.
        c.add(rope(on([(i * .0195, .0110, .0900), (i * .0310, .0160 if f else .0142, .0900), (i * .0455, .0120 if f else .0095, .0780)], -.0012), [.0022 * s, (.0030 if f else .0042) * s, .0024 * s]), "skin", .0050 * s)
        c.cut(rope(on([(i * .0205, .0088, .0900), (i * .0310, .0128 if f else .0105, .0900), (i * .0440, .0085 if f else .0062, .0780)]), [.0003, .0008 * s, .0003]), None, .0024 * s)
        c.add(rope(on([(i * .0200, -.0070, .0900), (i * .0300, -.0100, .0900), (i * .0420, -.0070, .0800)], -.0012), [.0010 * s, (.0014 if f else .0022) * s, .0010 * s]), "skin", .0060 * s)
        c.cut(rope(on([(i * .0175, -.0080, .0900), (i * .0255, -.0155, .0900), (i * .0390, -.0165, .0820)]), [.0004, .0005 if not f else .0002, .0001]), None, (.006 if f else .008) * s)
        # Lashes along the edge of the upper lid.
        arc = []
        for t in np.linspace(-1, 1, 9):
            px = t * .0136
            top = (.0062 if f else .0046) + px * .10
            py = min(top, .0122 * math.sqrt(max(0, 1 - (px / .0150) ** 2)))
            deep = math.sqrt(max(1e-8, (big + .0019) ** 2 - px * px - py * py))
            arc.append(eye + vec((i * px, py, deep)) * s)
        c.add(rope(arc, [.0004, .0010 if f else .0007, .0012 if f else .0007, .0014 if f else .0006]), "lash", 0)


def nose(c, f, at, r, s, both, on):
    w = .86 if f else 1.0
    out = -.0020 if f else .0
    c.add(rope(curve([at((0, .0150, .0820)), at((0, .0040, .0880 + out)), at((0, -.0100, .0965 + out)), at((0, -.0230, .1035 + out))], 4), [.0070 * w * s, .0058 * w * s, .0068 * w * s, .0076 * w * s]), "skin", .011 * s)
    both(lambda i: rod(at((i * .0085 * w, -.0060, .0830)), at((i * .0120 * w, -.0260, .0880)), .0062 * s, .0066 * s), "skin", .010)
    c.add(ellipsoid(at((0, -.0275, .1050 + out)), r((.0092 * w, .0080, .0086))), "skin", .0065 * s)
    both(lambda i: ellipsoid(at((i * .0128 * w, -.0310, .0945 + out)), r((.0064 * w, .0066, .0100)), (0, i * 16, 0)), "skin", .0042)
    c.add(rod(at((0, -.0335, .1030 + out)), at((0, -.0390, .0930)), .0036 * w * s, .0044 * w * s), "skin", .0040 * s)
    both(lambda i: rope([at((i * .0170 * w, -.0240, .0930)), at((i * .0202 * w, -.0310, .0905)), at((i * .0180 * w, -.0385, .0905))], [.0002 * s, .0006 * s, .0003 * s]), None, .0040, True)
    both(lambda i: ellipsoid(at((i * .0068 * w, -.0378, .0985 + out)), r((.0036 * w, .0030, .0058)), (0, i * 18, 0)), "hollow", .0014, True)


def mouth(c, f, at, r, s, both, on):
    half = .0250 if f else .0282
    # Furrow under the nose between two low ridges.
    both(lambda i: rope(on([(i * .0045, -.0420, .1000), (i * .0058, -.0510, .1000)]), [.0014 * s, .0018 * s]), "skin", .0050)
    c.cut(rope(on([(0, -.0425, .1000), (0, -.0505, .1000)]), [.0008 * s, .0014 * s]), None, .0040 * s)
    # Lips: fullest near the middle, gone at the corners.
    full = .96 if f else .66
    y = -.0580
    upper = on([(-half, y - .0004, .0900), (-.55 * half, y + .0034, .0960), (-.0046, y + .0052, .1000), (0, y + .0040, .1000), (.0046, y + .0052, .1000), (.55 * half, y + .0034, .0960), (half, y - .0004, .0900)], -.0020)
    lower = on([(-half * .94, y - .0012, .0900), (-.5 * half, y - .0052, .0960), (0, y - .0066, .1000), (.5 * half, y - .0052, .0960), (half * .94, y - .0012, .0900)], -.0022)
    c.add(rope(upper, [.0008 * s, .0030 * full * s, .0038 * full * s, .0036 * full * s, .0038 * full * s, .0030 * full * s, .0008 * s]), "lip", .0024 * s)
    c.add(rope(lower, [.0008 * s, .0040 * full * s, .0050 * full * s, .0040 * full * s, .0008 * s]), "lip", .0026 * s)
    line = on([(-half * 1.06, y - .0016, .0900), (-.5 * half, y - .0002, .0980), (0, y - .0012, .1010), (.5 * half, y - .0002, .0980), (half * 1.06, y - .0016, .0900)], -.0004)
    c.cut(rope(line, [.0010 * s, .0009 * s, .0009 * s, .0009 * s, .0010 * s]), None, .0020 * s)
    c.cut(ellipsoid(at((0, -.0745, .0960)), r((.0170, .0045, .0085))), None, .0100 * s)
    # From the wings of the nose past the mouth.
    deep = .0002 if f else .0009
    both(lambda i: rope(on([(i * .0205, -.0300, .0950), (i * .0265, -.0420, .0900), (i * .0310, -.0550, .0850), (i * .0315, -.0660, .0800)]), [deep * s, deep * s, deep * .7 * s, .0002]), None, .0070 if not f else .0050, True)
    both(lambda i: ball(on([(i * (half + .0030), y - .0012, .0900), (i * (half + .0032), y - .0016, .0900)], .0010)[0], .0016 * s), None, .0040, True)


def ears(c, f, at, r, s):
    k = .92 if f else 1.0
    for i in SIDES:
        def e(a, b, out):
            """Around the ear: a along the head, b up, out away from it."""
            return at((i * (.0715 + out + .16 * max(0.0, -a) + .05 * max(0.0, b)), -.0030 + b * k, -.0090 + a * k))
        c.add(hull([e(a, b, o) for a, b in ((.010, .018), (.004, .029), (-.012, .031), (-.022, .020), (-.021, .000), (-.010, -.020), (.003, -.028), (.009, -.016)) for o in (.0000, .0050)], .003), "skin", .0040)
        rim = curve([e(.0075, .004, .0065), e(.0095, .018, .0085), e(.0030, .0295, .0095), e(-.0110, .0315, .0100), e(-.0215, .0205, .0100), e(-.0210, .0010, .0085), e(-.0110, -.0180, .0070), e(-.0020, -.0260, .0060)], 5)
        c.add(rope(rim, [.0020 * s, .0030 * s, .0032 * s, .0030 * s, .0026 * s, .0020 * s]), "skin", .0022)
        c.add(rope(curve([e(-.0040, .0220, .0065), e(-.0125, .0110, .0085), e(-.0110, -.0050, .0085), e(-.0020, -.0130, .0070)], 5), [.0018 * s, .0026 * s, .0026 * s, .0022 * s]), "skin", .0030)
        c.cut(ellipsoid(e(-.0010, -.0010, .0085), r((.0062, .0100, .0070)), (0, i * 12, 0)), "hollow2", .0030)
        c.add(ellipsoid(e(.0065, -.0030, .0060), r((.0030, .0048, .0032))), "skin", .0030)
        c.add(ellipsoid(e(.0000, -.0250, .0040), r((.0042, .0075, .0070))), "skin", .0040)


def throat(c, f, at, r, s, both):
    n = .0465 if f else .0560
    c.add(tube(at((0, -.030, -.022)), at((0, -.215, -.036)), [(-.03, n * .9, n * .96), (.06, n * .97, n), (.13, n * .97, n * .98), (.185, n * 1.05, n * 1.02)]), "skin", .020)
    both(lambda i: rope(curve([at((i * .058, -.038, -.016)), at((i * .046, -.095, .004)), at((i * .018, -.165, .016))], 4), [.0100 * s, .0095 * s, .0065 * s]), "skin", .013)
    if not f:
        c.add(ellipsoid(at((0, -.1330, .0270)), r((.0080, .0125, .0080))), "skin", .012)
    c.add(rod(at((0, -.120, .0170)), at((0, -.200, .0120)), .0120 * s, .0130 * s), "skin", .018)


# -- hair -----------------------------------------------------------------------------------------
def coat(c, base, who, H, s, thick, mat, detail):
    """Hair that lies on the head: thin at its edge, `thick` further in."""
    lo, hi = H + vec((-.10, -.10, -.13)) * s, H + vec((.10, .145, .11)) * s
    cut, p = c.block(lo, hi)
    x, y, z = np.broadcast_arrays(*p)
    near = np.abs(base[cut]) < .025
    u, v, w = ((q[near] - h) / s for q, h in zip((x, y, z), H))
    inside = hairline(who, u, v, w)
    grow = thick(u, v, w) * _step(inside, 0.0, .026 if who == "m" else .016) + .0006 * _step(inside, -.001, .002)
    grow = grow + detail(u, v, w) * _step(inside, .004, .020)
    grow = np.where(inside < -.0005, -.004, grow)
    d = np.full(near.shape, FAR, np.float32)
    d[near] = base[cut][near] - grow * s
    old = c.d[cut]
    c.mat[cut] = np.where(d < old, c.index(mat), c.mat[cut])
    c.d[cut] = np.minimum(old, d)


def strands(who, amp, wide, long):
    def g(u, v, w):
        a, b = flow(who, u, v, w)
        return amp * (np.abs(noise(a * wide, b * long, 0 * a + 3.0)) * 1.6 - .5 + .5 * noise(a * wide * 2.3, b * long * 1.6, 0 * a + 9.0))
    return g


def crop(c, base, at, s, H):
    """Short at the sides, longer on top, combed forward and a little up."""
    rng = np.random.default_rng(21)

    def thick(u, v, w):
        top = _step(v - np.abs(u) * .55, .030, .066)
        return .0018 + .0120 * top - .0050 * top * _step(w, .03, .07)
    coat(c, base, "m", H, s, thick, "hair", strands("m", .0022, 210, 40))
    # Locks: rows from the crown to the forehead, each lies over the next.
    skin = lambda p: c.snap(base, p, None, 0.0)
    spots = []
    for row in range(15):
        w = -.082 + row * .0102
        span = .052 * math.sqrt(max(.05, 1 - ((w + .010) / .098) ** 2)) + .004
        count = int(span / .0052)
        for q in range(-count, count + 1):
            spots.append((q * .0052 + rng.uniform(-.0024, .0024), w + rng.uniform(-.004, .004)))
    rng.shuffle(spots)
    for u, w in spots:
        front = _step(np.array(w), .030, .062)
        long = .020 + .008 * rng.uniform() + .004 * front
        drift = rng.uniform(-.30, .30) - .5 * u / .06
        ground = skin([at((u, .150, w)), at((u + drift * long * .5, .150, w + long * .5)), at((u + drift * long, .150, min(w + long, .074)))])
        up = [(p - at((0, .02, -.01))) / np.linalg.norm(p - at((0, .02, -.01))) for p in ground]
        rise = (.0105 + .004 * front) * (1 - .55 * (abs(u) / .056) ** 2)
        line = [ground[0] + up[0] * rise * .55 * s, ground[1] + up[1] * rise * 1.02 * s, ground[2] + up[2] * (rise * (.98 - .42 * front) + rng.uniform(-.0015, .0035)) * s]
        c.add(rope(curve(line, 4), [.0036 * s, .0034 * s, .0024 * s, .0006 * s]), "hair" if rng.uniform() < .68 else "hair_light", .0016)


def tail(c, base, at, s, H):
    """Combed back over the crown into a loose knot, the sides shaved."""
    rng = np.random.default_rng(8)

    def side(u, v, w):
        # 0 on the shaved sides, 1 on the long hair.
        return _step(v - .042 - .10 * np.clip(-w - .02, 0, 1) * 0 - .10 * np.maximum(np.abs(u) - .050, 0), -.003, .004)

    def thick(u, v, w):
        return .0010 + side(u, v, w) * (.0100 + .0060 * _step(w, -.09, .03) * (1 - (np.clip(np.abs(u) / .070, 0, 1)) ** 2))
    coat(c, base, "f", H, s, thick, "hair", lambda u, v, w: side(u, v, w) * strands("f", .0026, 230, 16)(u, v, w))
    c.paint((lambda x, y, z: side((x - H[0]) / s, (y - H[1]) / s, (z - H[2]) / s) - .5, H + vec((-.1, -.1, -.13)) * s, H + vec((.1, .06, .1)) * s), "shaved", ["hair"])
    tie = vec((0, .066, -.112))
    # Thick strands from the hairline to the tie.
    for q in range(74):
        a = -1.25 + 2.5 * (q + rng.uniform(0, 1)) / 74
        u0, w0 = .062 * math.sin(a), .066 * math.cos(a) + .004
        v0 = .0685 - .012 * abs(math.sin(a)) ** 2
        pts = []
        for t in (0, .16, .36, .58, .80):
            u = u0 * (1 - t ** 2.2 * .86) * (1 + .06 * math.sin(t * 9 + q))
            w = w0 + (tie[2] + .010 - w0) * t
            pts.append((u, .150 if abs(u) < .055 else .10, w))
        ground = c.snap(base, [at(p) for p in pts], None, 0.0)
        lift = [.0010, .0095, .0150, .0130, .0090]
        line = []
        for p, h in zip(ground, lift):
            n = p - at((0, .02, -.02))
            line.append(p + n / np.linalg.norm(n) * (h + rng.uniform(-.0008, .0022)) * s)
        line.append(at(tie + vec((rng.uniform(-.006, .006), rng.uniform(-.006, .006), .004))))
        c.add(rope(curve(line, 5), [.0012 * s, .0030 * s, .0036 * s, .0034 * s, .0030 * s, .0022 * s]), "hair" if rng.uniform() < .70 else "hair_light", .0012)
    c.add(ellipsoid(at(tie + vec((0, .001, -.004))), vec((.0150, .0140, .0075)) * s), "band", .002)
    # A short bushy tail: out of the band, over, and down.
    for q in range(96):
        a, b = rng.uniform(-1, 1), rng.uniform(-1, 1)
        long = rng.uniform(.60, 1.15)
        curl = rng.uniform(-.014, .014)
        line = [at(tie + vec((a * .006, b * .006, -.006))), at(tie + vec((a * .024, .020 + b * .014, -.026))), at(tie + vec((a * .036 + curl, .014 + b * .018 - .012 * long, -.050 - .008 * b))), at(tie + vec((a * .040 + curl, -.036 * long + b * .016, -.060 + b * .016))), at(tie + vec((a * .032 - curl, -.088 * long + b * .014, -.050 + b * .018)))]
        c.add(rope(curve(line, 5), [.0024 * s, .0040 * s, .0042 * s, .0030 * s, .0005 * s]), "hair" if rng.uniform() < .66 else "hair_light", .0014)
    # Strands that have come loose at the temples and the nape.
    for line, thin in (([(.036, .064, .078), (.049, .058, .083), (.057, .034, .079), (.0590, .006, .073), (.0560, -.018, .070)], .0022), ([(.030, .066, .082), (.046, .064, .088), (.056, .046, .083), (.0605, .020, .075)], .0016),
                       ([(-.034, .064, .079), (-.048, .056, .083), (-.057, .030, .076), (-.0600, .002, .068)], .0020), ([(-.042, .062, .070), (-.056, .050, .070), (-.063, .026, .060)], .0015)):
        c.add(rope(curve([at(p) for p in line], 6), [thin * s, thin * 1.2 * s, .0003]), "hair", 0)


def wraps(c, base, who, at, s):
    from people import creases, goggles, strap_on
    H = at((0, 0, 0))
    if who == "m":
        coat(c, base, "m", H, s, lambda u, v, w: .0022 + 0 * u, "hair", strands("m", .0008, 330, 60))
        now = c.keep()
        c.lay(now, (lambda x, y, z: at((0, .050, 0))[1] - y - .20 * (at((0, 0, .03))[2] - z), at((-.12, -.03, -.14)), at((.12, .17, .13))), .0085, "scarf", .006, .002, creases(20, .0040, (0, 1, 0), .4))
        c.lay(now, strap_on(c, now, [at((0, .060, .100)), at((.075, .052, .040)), at((.082, .040, -.030)), at((.050, .026, -.100)), at((0, .020, -.118)), at((-.050, .026, -.100)), at((-.082, .040, -.030)), at((-.075, .052, .040)), at((0, .060, .100))], .0100), .0135, "strap", .002)
        goggles(c, at((0, .068, .098)), s, -18)
        return
    coat(c, base, "f", H, s, lambda u, v, w: .0030 + 0 * u, "hair", strands("f", .0010, 330, 26))
    now = c.keep()
    # A cloth wound three times around the head, one end knotted at the back.
    for q, (y0, tilt, thick) in enumerate(((.050, .26, .0110), (.066, .10, .0150), (.082, -.10, .0165))):
        def band(x, y, z, y0=y0, tilt=tilt):
            u, v, w = (x - H[0]) / s, (y - H[1]) / s, (z - H[2]) / s
            h = v - y0 + tilt * -w * .35 + tilt * .4 * u
            return (np.maximum(-h, h - (.024 if y0 < .08 else .09))) * s
        c.lay(now, (band, at((-.12, .0, -.14)), at((.12, .17, .13))), thick * s, "scarf", .007, .002, creases(46, .0028, (.10 * (q - 1), 1, .12), .16, q * 3.0, 3.2))
    c.add(ellipsoid(at((.004, .040, -.118)), vec((.0185, .0150, .0130)) * s), "scarf", .006, creases(70, .0022))
    for i, long in ((-1, .110), (1, .085)):
        pts = [at((i * .004, .036, -.120)), at((i * .018, .016, -.136)), at((i * .030, -.030, -.136)), at((i * .036, -long, -.122))]
        c.add(merge([hull([q + vec((e * w * s, 0, t * .0022)) for q, w in ((p0, w0), (p1, w1)) for e in (-1, 1) for t in (-1, 1)], .002) for p0, p1, w0, w1 in zip(pts, pts[1:], (.007, .013, .016), (.013, .016, .018))], .004), "scarf", .003, creases(60, .0022, (1, 0, .3)))
