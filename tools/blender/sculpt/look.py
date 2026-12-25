"""Colours of every material, and how the brush treats it."""
import numpy as np
from clay import noise

# name: colour (sRGB), kind. Kinds: cloth, leather, metal, painted, skin, hair, glow, flat
COMMON = {
    "white": ((.80, .765, .73), "flat"), "tear": ((.70, .38, .33), "flat"),
    "hollow": ((.16, .075, .065), "flat"), "hollow2": ((.56, .35, .27), "skin"), "lash": ((.10, .07, .06), "flat"),
    "seam": ((.10, .10, .09), "flat"), "metal": ((.47, .47, .46), "metal"), "gun": ((.27, .28, .29), "metal"), "rubber": ((.15, .15, .155), "leather"),
    "copper": ((.52, .33, .20), "metal"), "brass": ((.70, .52, .24), "metal"), "lens": ((.36, .40, .38), "metal"),
    "screen": ((.35, .88, .95), "glow"), "red": ((.95, .20, .12), "glow"), "amber": ((1.0, .66, .16), "glow"),
    "armour": ((.415, .430, .325), "painted"), "concrete": ((.50, .475, .43), "cloth"), "tread": ((.215, .205, .195), "metal"), "drum": ((.40, .27, .19), "painted"), "canvas": ((.44, .36, .25), "cloth"), "wrap": ((.58, .49, .36), "cloth"), "visor": ((.22, .74, .86), "glow"), "cyan": ((.36, .90, .97), "glow"), "orange": ((1.0, .47, .12), "glow"), "lamp": ((1.0, .90, .62), "glow"), "polymer": ((.20, .205, .21), "leather"), "steel": ((.42, .425, .43), "metal"), "blade": ((.74, .78, .80), "metal"),
    "sign_yellow": ((.93, .67, .10), "painted"), "sign_black": ((.10, .10, .09), "painted"), "stripes": ((.92, .66, .12), "painted"),
    "fur": ((.88, .83, .73), "hair"), "knuckle": ((.36, .37, .37), "metal"),
}
FACE = {
    "m": {"skin": ((.695, .512, .408), "skin"), "lid": ((.665, .465, .365), "skin"), "lip": ((.620, .395, .325), "skin"),
          "hair": ((.190, .138, .104), "hair"), "hair_light": ((.245, .180, .134), "hair"), "shaved": ((.62, .44, .345), "skin")},
    "f": {"skin": ((.725, .535, .432), "skin"), "lid": ((.655, .455, .365), "skin"), "lip": ((.640, .365, .320), "skin"),
          "hair": ((.150, .102, .082), "hair"), "hair_light": ((.212, .146, .113), "hair"), "shaved": ((.62, .445, .350), "skin"),
          "band": ((.12, .11, .11), "leather")},
}
WEAR = {
    "standard": {"suit": ((.365, .355, .262), "cloth"), "suit2": ((.255, .262, .262), "cloth"), "plate": ((.445, .450, .335), "painted"), "plate2": ((.40, .41, .30), "painted"), "shirt": ((.23, .235, .245), "cloth"),
                 "strap": ((.288, .232, .178), "leather"), "strap2": ((.350, .280, .212), "leather"), "pouch": ((.325, .265, .195), "leather"), "pouch2": ((.365, .298, .220), "leather"),
                 "holster": ((.285, .222, .168), "leather"), "holster2": ((.335, .262, .198), "leather"), "glove": ((.225, .225, .225), "leather"), "glove2": ((.30, .30, .28), "leather"),
                 "boot": ((.272, .218, .178), "leather"), "cap": ((.27, .215, .175), "leather"), "sole": ((.20, .185, .175), "leather"), "scarf": ((.42, .40, .30), "cloth"), "mark": ((.9, .66, .12), "painted")},
    # Sun-bleached cloth, sand-coloured plates with brown leather.
    "desert": {"suit": ((.545, .455, .320), "cloth"), "suit2": ((.42, .345, .245), "cloth"), "plate": ((.560, .470, .315), "painted"), "plate2": ((.50, .42, .29), "painted"), "shirt": ((.36, .30, .235), "cloth"),
               "strap": ((.330, .235, .160), "leather"), "strap2": ((.38, .275, .185), "leather"), "pouch": ((.43, .325, .210), "leather"), "pouch2": ((.48, .37, .245), "leather"), "glove": ((.285, .225, .170), "leather"),
               "boot": ((.390, .285, .195), "leather"), "cap": ((.36, .26, .18), "leather"), "scarf": ((.640, .535, .385), "cloth")},
    # Yellow overall, navy on shoulders and boots.
    "hazard": {"suit": ((.790, .560, .110), "cloth"), "suit2": ((.150, .175, .225), "cloth"), "plate": ((.70, .51, .12), "painted"), "plate2": ((.20, .22, .27), "painted"), "shirt": ((.145, .16, .19), "cloth"),
               "strap": ((.175, .180, .195), "leather"), "strap2": ((.215, .225, .250), "leather"), "pouch": ((.200, .215, .250), "leather"), "pouch2": ((.245, .260, .300), "leather"), "holster": ((.17, .18, .21), "leather"),
               "holster2": ((.22, .235, .27), "leather"), "glove": ((.150, .165, .200), "leather"), "boot": ((.165, .185, .230), "leather"), "cap": ((.70, .50, .11), "leather"), "sole": ((.10, .10, .11), "leather")},
    # Snow and stone, fur at every opening.
    "arctic": {"suit": ((.715, .745, .765), "camo"), "suit2": ((.335, .390, .445), "cloth"), "plate": ((.60, .645, .68), "painted"), "plate2": ((.50, .55, .59), "painted"), "shirt": ((.33, .38, .43), "cloth"),
               "strap": ((.285, .310, .340), "leather"), "strap2": ((.36, .39, .425), "leather"), "pouch": ((.44, .48, .52), "leather"), "pouch2": ((.50, .54, .58), "leather"), "holster": ((.27, .30, .33), "leather"),
               "holster2": ((.34, .37, .40), "leather"), "glove": ((.215, .240, .270), "leather"), "glove2": ((.34, .375, .41), "leather"), "boot": ((.40, .435, .47), "leather"), "cap": ((.25, .275, .305), "leather"),
               "sole": ((.16, .17, .185), "leather"), "mark": ((.20, .55, .78), "painted")},
    # Black on black with a few red signs.
    "blackops": {"suit": ((.205, .212, .228), "cloth"), "suit2": ((.150, .157, .174), "cloth"), "plate": ((.262, .270, .288), "painted"), "plate2": ((.205, .212, .228), "painted"), "shirt": ((.130, .136, .150), "cloth"),
                 "strap": ((.150, .145, .142), "leather"), "strap2": ((.196, .190, .186), "leather"), "pouch": ((.188, .184, .184), "leather"), "pouch2": ((.232, .228, .228), "leather"), "holster": ((.160, .155, .152), "leather"),
                 "holster2": ((.204, .198, .194), "leather"), "glove": ((.130, .131, .137), "leather"), "boot": ((.160, .156, .154), "leather"), "cap": ((.188, .184, .182), "leather"), "sole": ((.07, .07, .075), "leather"),
                 "mark": ((.78, .10, .07), "painted"), "screen": ((.95, .25, .16), "glow")},
}


def table(who, style):
    out = dict(COMMON)
    out.update(FACE[who])
    out.update(WEAR["standard"])
    out.update(WEAR.get(style, {}))
    return out


def paint(m, names, who, style, scale=1.0, tables=None):
    """Colour and mask (occlusion, gloss, glow) of every point."""
    tab = dict(table(who, style), **(tables or {}))
    p, n = m["pts"], m["n"]
    w = m["mat"]
    group = np.array([tab[q][1] for q in names])
    is_ = lambda *k: w[:, np.isin(group, k)].sum(1)
    share = lambda q: w[:, names.index(q)] if q in names else np.zeros(len(p), np.float32)
    col = w @ np.array([tab[q][0] for q in names], dtype=np.float32)
    # Big machines carry the same brush strokes, not blown up ones.
    x, y, z = p.T * scale
    wave = (x + y + z * .35) * 26 * min(1.0, scale * 1.1)
    wave = np.abs(wave - np.floor(wave) - .5) * 2
    col = _mix(col, (.11, .11, .10), share("stripes") * np.clip((wave - .5) * 9 + .5, 0, 1))
    big, mid, grain = noise(x * 9, y * 9, z * 9), noise(x * 34 + 5, y * 34, z * 34), noise(x * 260, y * 260, z * 260)
    cloth, leather, hair, skin, painted, metal = (is_(k) for k in ("cloth", "leather", "hair", "skin", "painted", "metal"))
    # Winter pattern: hard-edged patches of grey and slate.
    camo = is_("camo")
    if camo.any():
        a, b = noise(x * 13, y * 10, z * 13) + .3 * noise(x * 40, y * 40, z * 40), noise(x * 15 + 7, y * 12 + 3, z * 15) + .3 * noise(x * 46, y * 46 + 9, z * 46)
        col = _mix(col, (.505, .545, .580), camo * np.clip((a - .16) * 22, 0, 1))
        col = _mix(col, (.335, .385, .430), camo * np.clip((b - .36) * 22, 0, 1))
        cloth = cloth + camo
    hard = painted + metal
    # Broad dark patches in the paint of vehicles.
    coat = share("armour")
    if coat.any():
        patch = noise(x * 4.2 + 3, y * 3.4, z * 4.2) + .35 * noise(x * 13, y * 13, z * 13)
        col = _mix(col, col * np.array((.66, .68, .66)), coat * np.clip((patch - .18) * 16, 0, 1))
        col = _mix(col, col * np.array((1.16, 1.14, 1.08)), coat * np.clip((-.42 - patch) * 16, 0, 1))
    tone = 1 + cloth * (.10 * big + .05 * mid + .05 * grain) + leather * (.09 * mid + .07 * grain) + hard * (.07 * big + .05 * mid)
    tone += hair * .10 * mid
    # Light from above, as a painter would lay it in.
    tone += (1 - is_("flat", "glow")) * .10 * n[:, 1]
    col = col * tone[:, None]
    glass = share("visor")
    if glass.any():
        # Deep at the rim, two slanted reflections across.
        slant = x * 1.0 - y * .55
        shine = np.exp(-((slant + .030) / .011) ** 2) + .7 * np.exp(-((slant + .004) / .0045) ** 2)
        col = _mix(col, (.05, .30, .40), glass * np.clip((.034 - y) / .055, 0, 1) * .75)
        col = _mix(col, (.72, .97, 1.0), glass * np.clip(shine, 0, 1) * .8)
    fine, broad, ao = m["fine"], m["broad"], m["ao"]
    if "suit" in names and "white" not in names:
        dust = np.clip(1.05 - y / .62, 0, 1) ** 1.6 * np.clip(.55 + .8 * noise(x * 19, y * 15, z * 19) + .4 * noise(x * 70, y * 70, z * 70), 0, 1)
        dust = np.maximum(dust, .5 * np.clip(noise(x * 11 + 4, y * 11, z * 11) - .25, 0, 1))
        # Nothing shows dirt like a yellow suit.
        worn = 1.45 if style == "hazard" else 1.0
        col = _mix(col, (.42, .37, .30), np.clip(dust * (cloth * .42 * worn + leather * .55 + hard * .25), 0, 1))
        dark = np.clip(noise(x * 15 + 8, y * 13, z * 15) + .5 * noise(x * 52, y * 52, z * 52) - .35, 0, 1)
        col = _mix(col, col * np.array((.62, .58, .54)), np.clip(dark * (cloth * worn + leather * .7) * .8, 0, 1))
    hollow = np.clip(-fine * 3.0 - .05, 0, 1) + .6 * np.clip(-broad * 1.6 - .08, 0, 1)
    edge = np.clip(fine * 3.2 - .28, 0, 1)
    # Scratches and chips: bright metal under the paint, a little rust around it.
    chip = painted * np.clip((edge * 1.1 + noise(x * 70, y * 70, z * 70) * .9 - .75) * 5, 0, 1)
    scratch = painted * (np.abs(noise(x * 21 + y * 46, y * 24 - x * 30, z * 9 + 3)) < .010) * (big > .05)
    rust = painted * np.clip((noise(x * 34 + 9, y * 20, z * 34) + .5 * noise(x * 110, y * 110, z * 110) - .62) * 4, 0, 1) * .55
    col = _mix(col, (.50, .29, .15), rust)
    col = _mix(col, (.70, .69, .63), np.clip(chip * .85 + scratch * .6, 0, 1))
    col = _mix(col, col * 1.28 + .02, edge * (cloth * .35 + leather * .6 + metal * .9 + painted * .4))
    ink = np.clip(hollow, 0, 1) * (cloth * .60 + leather * .75 + hard * .85 + hair * .45 + skin * .22)
    col = _mix(col, col * .24, ink)
    m["bare"] = np.clip(rust + chip * .85 + scratch * .6 + ink * .5, 0, 1)
    gloss = metal * .9 + painted * .45 + leather * .34 + share("white") * .9 + share("lens")
    if "white" not in names:
        # Hands: weathered, dirt around the nails.
        col = _mix(col, col * np.array((.84, .76, .72)) * (1 + .12 * noise(x * 150, y * 150, z * 150))[:, None], skin)
    if "white" in names:
        _face(col, gloss, x, y, z, n, who, share, mid)
    glow = is_("glow")
    return np.clip(col, 0, 1), np.stack([np.clip(ao, 0, 1), gloss, glow], 1).astype(np.float32)


IRIS = {"m": (.30, .42, .50), "f": (.32, .38, .22)}


def _mix(a, b, w):
    w = np.asarray(w)[:, None]
    return a * (1 - w) + np.asarray(b) * w


def _face(col, gloss, x, y, z, n, who, share, mid):
    """Skin, brows, eyes and hair of a head."""
    from faces import SIZE, flow, hairline
    from people import JOINTS
    h, s = JOINTS[who]["head"], SIZE[who]
    man = who == "m"
    u, v, w = (x - h[0]) / s, (y - h[1]) / s, (z - h[2]) / s
    a = np.abs(u)
    skin = share("skin") + share("lid") + share("hollow2")
    lip, ahead = share("lip"), np.clip((w - .02) / .02, 0, 1)

    def spot(cx, cy, rx, ry, amount, colour, where=ahead):
        d = ((a - cx) / rx) ** 2 + ((v - cy) / ry) ** 2
        col[:] = _mix(col, col * np.array(colour), (skin + lip) * where * np.exp(-d) * amount)
    # Blood under the skin: cheeks, nose, ears, chin; sallow forehead, dark around the eyes.
    spot(.043, -.024, .020, .017, .50, (1.04, .82, .78))
    spot(0, -.028, .014, .013, .38, (1.04, .80, .76))
    spot(0, -.098, .018, .012, .40, (1.04, .84, .80))
    spot(0, .050, .050, .018, .45, (1.02, 1.01, .93))
    spot(.080, -.004, .010, .034, .45, (1.05, .76, .70), np.clip((.012 - w) / .01, 0, 1))
    spot(.0300, -.0090, .0165, .0080, .32 if man else .22, (.82, .72, .74))
    spot(.0195, .0065, .0070, .0110, .60, (.72, .60, .62))
    spot(.0330, .0140, .0170, .0060, .55 if man else .70, (.76, .64, .62))
    spot(0, -.0465, .0080, .0060, .35, (.90, .76, .74))
    under = np.clip((-.078 - v) / .05, 0, 1) * np.clip((.082 - w) / .05, 0, 1)
    col[:] = _mix(col, col * np.array((.76, .66, .64)), skin * under * .7)
    # Blotches, freckles, small scars.
    blotch = noise(x * 62, y * 62, z * 62) * .6 + noise(x * 170, y * 170, z * 170) * .4
    col *= (1 + skin[:, None] * blotch[:, None] * np.array((.050, .085, .095)))
    dots = np.clip((noise(x * 410, y * 410, z * 410) - (.52 if man else .44)) * 6, 0, 1) * np.exp(-((a - .034) / .024) ** 2 - ((v + .016) / .016) ** 2)
    col[:] = _mix(col, col * np.array((.70, .54, .46)), skin * ahead * dots * .55)
    col[:] = _mix(col, np.array((.46, .24, .20)), lip * np.clip(noise(u * 700, v * 60, 0 * u) * .9 - .1, 0, 1) * .30)

    # Brows: single hairs, fanned out.
    rise = np.interp(a, (.0100, .0200, .0340, .0430, .0525), (.0162, .0190, .0238, .0242, .0196) if man else (.0205, .0225, .0268, .0262, .0205))
    half = np.interp(a, (.0080, .0120, .0240, .0400, .0530), (.0012, .0040, .0042, .0028, .0004) if man else (.0008, .0026, .0028, .0018, .0003))
    lean = np.interp(a, (.010, .024, .050), (1.5, .55, -.25))
    hairs = noise((a - (v - rise) * lean * .8) * 900 * np.sign(u + 1e-9), (v - rise) * 170, u * 0 + 4.0) * .5 + .5
    brow = np.clip(1.35 - ((v - rise) / np.maximum(half, 1e-4)) ** 2, 0, 1) * (a > .0085) * (a < .0530) * ahead
    col[:] = _mix(col, np.array((.155, .095, .065) if man else (.110, .070, .055)), skin * np.clip(brow * (.42 + .85 * hairs), 0, .96))

    if man:
        # A beard of three days.
        beard = np.clip((-.026 - v) / .024, 0, 1) * np.clip((v + .128) / .022, 0, 1) * np.clip((w + .006) / .030, 0, 1)
        beard = beard * (1 - .85 * np.exp(-((a - .042) / .015) ** 2 - ((v + .034) / .018) ** 2)) * (1 - .55 * np.exp(-(u / .0060) ** 2 - ((v + .0745) / .005) ** 2 * .3))
        side = np.exp(-((a - .066) / .010) ** 2) * np.clip((v + .070) / .03, 0, 1) * np.clip((.022 - v) / .01, 0, 1) * np.clip((w + .004) / .01, 0, 1)
        beard = np.maximum(beard, side)
        stub = np.clip(noise(x * 1150, y * 1150, z * 1150) * 1.7 + .30, 0, 1)
        col[:] = _mix(col, np.array((.200, .145, .115)), skin * beard * (.34 + .34 * stub))
        cut = np.exp(-((u + .0300 - .10 * (v - .030)) / .0011) ** 2) * np.clip((v - .008) / .004, 0, 1) * np.clip((.052 - v) / .012, 0, 1) * ahead
        nick = np.exp(-((v + .034 + .55 * (u - .046)) / .0010) ** 2) * (np.abs(u - .046) < .011)
        col[:] = _mix(col, np.array((.70, .42, .35)), skin * np.clip(cut * .8 + nick * .7, 0, 1))
    # Dirt and soot of a long day.
    for cx, cy, tilt, long, wide, c in (((-.046, -.022, .9, .017, .0062, .55), (-.038, -.034, 1.0, .013, .0036, .45), (.022, .052, -.8, .013, .0032, .35)) if not man else ((.050, -.020, -1.0, .014, .0050, .32), (-.020, .050, .5, .015, .0040, .28))):
        along = (u - cx) * np.cos(tilt) + (v - cy) * np.sin(tilt)
        aside = -(u - cx) * np.sin(tilt) + (v - cy) * np.cos(tilt)
        smear = np.exp(-(along / long) ** 2 - (aside / wide) ** 2) * np.clip(.7 + .7 * noise(along * 60, aside * 150, 2.0 + 0 * u), 0, 1)
        col[:] = _mix(col, np.array((.20, .145, .12)), skin * ahead * smear * c)
    grime = np.clip(noise(x * 24 + 3, y * 24, z * 24) + .4 * noise(x * 90, y * 90, z * 90) - .15, 0, 1) * np.clip(1.2 - n[:, 2], .2, 1)
    col[:] = _mix(col, col * np.array((.66, .58, .54)), skin * grime * .35)

    # Hair: strands along the flow; where it starts it thins out over the skin.
    hair = share("hair") + share("hair_light") + share("hair_short")
    across, along = flow(who, u, v, w)
    inside = hairline(who, u, v, w)
    strand = noise(across * 900, along * 34, across * 0 + 1.0) * .6 + noise(across * 2100, along * 60, across * 0 + 7.0) * .4
    # Strands that hang in the face have no such pattern.
    strand = strand * np.where((inside < 0) & (w > .03), .2, 1.0)
    col *= (1 + hair * (.62 * strand + .16 * noise(across * 260, along * 12, across * 0)))[:, None]
    # The band of light that lies across combed hair.
    sheen = np.exp(-((n[:, 1] * .75 + n[:, 2] * .45 - .78) / .16) ** 2)
    col *= (1 + hair * sheen * (.22 + .35 * strand))[:, None]
    tint = np.array((.72, .52, .40)) if man else np.array((.72, .52, .41))
    root = noise(x * 620, y * 620, z * 620) * .5 + .5
    bare = np.clip(1 - (inside + .001) / (.020 if man else .012), 0, 1) * np.clip(1.25 - root * .9, 0, 1)
    if man:
        # Shorn at the sides: the scalp shines through.
        low = np.clip((.046 - v) / .040, 0, 1) * np.clip((a - .046) / .012 + np.clip((-.05 - w) / .03, 0, 1), 0, 1)
        bare = np.maximum(bare, low * np.clip(1.05 - root * .75, 0, 1) * .62)
    # Not on strands that hang free of it.
    bare = bare * ((inside > -.004) | (w < .02))
    col[:] = _mix(col, tint * (.88 + .1 * mid)[:, None], share("hair") * np.clip(bare, 0, 1) * np.where(inside < .030, 1.0, .75))
    shaved = share("shaved")
    col[:] = _mix(col, np.array((.125, .085, .070)), shaved * np.clip(.40 + .75 * (root - .35), .15, .9) * np.clip((inside + .001) / .008, 0, 1))

    # Eyes.
    white = share("white")
    for i in (1, -1):
        eu, ev = u - i * (.0305 - .0006), v - .0040
        d = np.sqrt(eu ** 2 + ev ** 2)
        there = white * (np.abs(u - i * .0305) < .02)
        col[:] = _mix(col, col * np.array((.80, .66, .62)), there * np.clip((d - .0090) / .006, 0, 1) * .8)
        ray = .70 + .5 * noise(np.arctan2(ev, eu) * 11, d * 260, 1.0 + 0 * u) + .5 * np.clip((.0040 - d) / .002, 0, 1)
        col[:] = _mix(col, np.array(IRIS[who]) * ray[:, None], there * np.clip((.0069 - d) / .0006, 0, 1))
        col[:] = _mix(col, np.array((.04, .045, .055)), there * np.clip((d - .0056) / .0008, 0, 1) * np.clip((.0072 - d) / .0006, 0, 1) * .85)
        col[:] = _mix(col, np.array((.012, .012, .016)), there * np.clip((.0030 - d) / .0005, 0, 1))
        col[:] = _mix(col, col * .40, there * np.clip((ev - .0026) / .0035, 0, 1) * .65)
        spark = np.sqrt((eu - .0020) ** 2 + (ev - .0022) ** 2)
        col[:] = _mix(col, np.array((1.0, 1.0, 1.0)), there * np.clip((.0013 - spark) / .0004, 0, 1) * .95)
    # Oily where skin is: forehead, nose, chin, lips.
    shine = .20 + .25 * np.exp(-(u / .020) ** 2) * ahead + .12 * noise(x * 90, y * 90, z * 90)
    gloss += skin * np.clip(shine, .05, .6) + lip * .55 + hair * .35 + white * .3 + share("tear") * .9


def relief(m, names, who, style):
    """Slope of what is finer than the clay: pores, wrinkles, strands of hair, threads."""
    tab = table(who, style)
    w = m["mat"]
    kind = lambda *k: w[:, [i for i, q in enumerate(names) if tab[q][1] in k]].sum(1)
    share = lambda q: w[:, names.index(q)] if q in names else np.zeros(len(w), np.float32)
    skin = share("skin") + share("lid") + share("hollow2")
    cloth, leather, painted = kind("cloth", "camo"), kind("leather"), kind("painted")
    face = "white" in names
    if face:
        from faces import SIZE, flow
        from people import JOINTS
        h, s = np.array(JOINTS[who]["head"], np.float32), SIZE[who]
        hair, lip = share("hair") + share("hair_light") + share("shaved") * .3, share("lip")
        old = 1.0 if who == "m" else .30

    def height(p):
        x, y, z = p.T
        out = cloth * (.00055 * noise(x * 95, y * 95, z * 95) + .00022 * noise(x * 260, y * 260, z * 260) + .00006 * noise(x * 900, y * 900, z * 900))
        out += leather * (.00022 * noise(x * 150, y * 150, z * 150) + .00009 * noise(x * 560, y * 560, z * 560))
        out += painted * (.00012 * noise(x * 120, y * 120, z * 120) + .00005 * noise(x * 700, y * 700, z * 700))
        if not face:
            return out + skin * .00006 * noise(x * 800, y * 800, z * 800)
        u, v, d = ((p - h) / s).T
        a = np.abs(u)
        pores = -.000075 * np.clip(noise(x * 900, y * 900, z * 900) * 1.6 + .1, 0, 1) - .00004 * np.clip(noise(x * 1700, y * 1700, z * 1700), 0, 1)
        out += skin * pores + skin * .00012 * noise(x * 240, y * 240, z * 240)
        front = np.clip((d - .03) / .02, 0, 1)
        # Lines: across the forehead, between the brows, fanning out from the eyes.
        lines = 0
        for at, deep in ((.0385, .8), (.0475, 1.0), (.0560, .7)):
            bow = at + .0022 * np.cos(a * 75) + .0010 * noise(u * 90, at * 900, 0 * u)
            lines = lines + deep * np.exp(-((v - bow) / .0010) ** 2) * np.clip((.044 - a) / .012, 0, 1) * np.clip(.65 + .6 * noise(u * 60, at * 500, 0 * u), 0, 1)
        lines = lines + 1.2 * np.exp(-((a - .0062 - .10 * (v - .017)) / .0009) ** 2) * np.clip((v - .0125) / .004, 0, 1) * np.clip((.032 - v) / .008, 0, 1)
        eu, ev = a - .0450, v - .0035
        far = np.sqrt(eu * eu + ev * ev)
        ray = np.abs(np.sin(np.arctan2(ev, eu) * 5.5 + .6)) ** 12
        lines = lines + .9 * ray * np.clip((far - .003) / .003, 0, 1) * np.clip((.017 - far) / .008, 0, 1) * (eu > 0)
        out -= skin * front * old * .00034 * np.clip(lines, 0, 1.4)
        out += lip * .00016 * noise(u * 800, v * 70, 0 * u)
        across, along = flow(who, u, v, d)
        out += hair * (.00034 * noise(across * 900, along * 34, across * 0 + 1.0) + .00012 * noise(across * 2100, along * 60, across * 0 + 7.0))
        return out
    p, e = m["pts"], .00035
    here = height(p)
    return np.stack([(height(p + np.eye(3, dtype=np.float32)[i] * e) - here) / e for i in range(3)], 1).clip(-1.2, 1.2).astype(np.float32)
