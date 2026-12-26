"""Colours of every material, and how the brush treats it."""
import numpy as np
from clay import noise

# name: colour (sRGB), kind. Kinds: cloth, leather, metal, painted, skin, hair, glow, flat
COMMON = {
    "white": ((.90, .87, .82), "flat"), "iris": ((.42, .55, .60), "flat"), "pupil": ((.03, .03, .04), "flat"),
    "hollow": ((.20, .09, .08), "flat"), "hollow2": ((.62, .38, .29), "skin"), "lash": ((.10, .07, .06), "flat"),
    "seam": ((.10, .10, .09), "flat"), "metal": ((.47, .47, .46), "metal"), "gun": ((.27, .28, .29), "metal"), "rubber": ((.15, .15, .155), "leather"),
    "copper": ((.52, .33, .20), "metal"), "brass": ((.70, .52, .24), "metal"), "lens": ((.36, .40, .38), "metal"),
    "screen": ((.35, .88, .95), "glow"), "red": ((.95, .20, .12), "glow"), "amber": ((1.0, .66, .16), "glow"),
    "armour": ((.415, .430, .325), "painted"), "tread": ((.215, .205, .195), "metal"), "drum": ((.40, .27, .19), "painted"), "canvas": ((.44, .36, .25), "cloth"), "wrap": ((.58, .49, .36), "cloth"), "visor": ((.22, .74, .86), "glow"), "cyan": ((.36, .90, .97), "glow"), "orange": ((1.0, .47, .12), "glow"), "lamp": ((1.0, .90, .62), "glow"), "polymer": ((.20, .205, .21), "leather"), "steel": ((.42, .425, .43), "metal"), "blade": ((.74, .78, .80), "metal"),
    "sign_yellow": ((.93, .67, .10), "painted"), "sign_black": ((.10, .10, .09), "painted"), "stripes": ((.92, .66, .12), "painted"),
    "fur": ((.88, .83, .73), "hair"), "knuckle": ((.36, .37, .37), "metal"),
}
FACE = {
    "m": {"skin": ((.80, .585, .455), "skin"), "lid": ((.70, .49, .38), "skin"), "lip": ((.68, .45, .355), "skin"), "brow": ((.21, .14, .10), "hair"),
          "hair": ((.30, .205, .14), "hair"), "hair_light": ((.42, .295, .20), "hair"), "hair_short": ((.33, .235, .17), "hair"), "shaved": ((.5, .36, .28), "skin")},
    "f": {"skin": ((.83, .605, .475), "skin"), "lid": ((.66, .45, .36), "skin"), "lip": ((.72, .41, .35), "skin"), "brow": ((.15, .10, .08), "hair"),
          "hair": ((.225, .135, .105), "hair"), "hair_light": ((.35, .215, .16), "hair"), "hair_short": ((.25, .17, .13), "hair"), "shaved": ((.50, .355, .285), "skin"),
          "band": ((.12, .11, .11), "leather"), "iris": ((.40, .47, .36), "flat")},
}
WEAR = {
    "standard": {"suit": ((.365, .355, .262), "cloth"), "suit2": ((.255, .262, .262), "cloth"), "plate": ((.445, .450, .335), "painted"), "plate2": ((.40, .41, .30), "painted"), "shirt": ((.23, .235, .245), "cloth"),
                 "strap": ((.345, .268, .195), "leather"), "strap2": ((.44, .33, .235), "leather"), "pouch": ((.375, .290, .200), "leather"), "pouch2": ((.415, .322, .222), "leather"),
                 "holster": ((.345, .25, .18), "leather"), "holster2": ((.40, .295, .21), "leather"), "glove": ((.225, .225, .225), "leather"), "glove2": ((.30, .30, .28), "leather"),
                 "boot": ((.335, .255, .195), "leather"), "cap": ((.33, .25, .19), "leather"), "sole": ((.20, .185, .175), "leather"), "scarf": ((.42, .40, .30), "cloth"), "mark": ((.9, .66, .12), "painted")},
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
    "blackops": {"suit": ((.130, .135, .145), "cloth"), "suit2": ((.10, .105, .115), "cloth"), "plate": ((.205, .210, .222), "painted"), "plate2": ((.165, .170, .182), "painted"), "shirt": ((.095, .10, .11), "cloth"),
                 "strap": ((.110, .112, .118), "leather"), "strap2": ((.150, .153, .162), "leather"), "pouch": ((.145, .148, .158), "leather"), "pouch2": ((.19, .195, .205), "leather"), "holster": ((.12, .122, .13), "leather"),
                 "holster2": ((.16, .163, .172), "leather"), "glove": ((.095, .097, .102), "leather"), "boot": ((.115, .117, .123), "leather"), "cap": ((.15, .152, .16), "leather"), "sole": ((.07, .07, .075), "leather"),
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
    tone += hair * (.24 * noise(x * 520, y * 110, z * 330) + .10 * mid)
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
    hollow = np.clip(-fine * 3.0 - .05, 0, 1) + .6 * np.clip(-broad * 1.6 - .08, 0, 1)
    edge = np.clip(fine * 3.2 - .28, 0, 1)
    if "skin" in names:
        _face(col, x, y, z, who, share, skin, mid)
    # Scratches and chips: bright metal under the paint, a little rust around it.
    chip = painted * np.clip((edge * 1.1 + noise(x * 70, y * 70, z * 70) * .9 - .75) * 5, 0, 1)
    scratch = painted * (np.abs(noise(x * 21 + y * 46, y * 24 - x * 30, z * 9 + 3)) < .010) * (big > .05)
    rust = painted * np.clip((noise(x * 34 + 9, y * 20, z * 34) + .5 * noise(x * 110, y * 110, z * 110) - .62) * 4, 0, 1) * .55
    col = _mix(col, (.50, .29, .15), rust)
    col = _mix(col, (.70, .69, .63), np.clip(chip * .85 + scratch * .6, 0, 1))
    col = _mix(col, col * 1.28 + .02, edge * (cloth * .35 + leather * .6 + metal * .9 + painted * .4))
    ink = np.clip(hollow, 0, 1) * (cloth * .60 + leather * .75 + hard * .85 + hair * .75 + skin * .42)
    col = _mix(col, col * .24, ink)
    m["bare"] = np.clip(rust + chip * .85 + scratch * .6 + ink * .5, 0, 1)
    gloss = metal * .9 + painted * .45 + leather * .22 + share("white") * .9 + share("lens")
    glow = is_("glow")
    return np.clip(col, 0, 1), np.stack([np.clip(ao, 0, 1), gloss, glow], 1).astype(np.float32)


IRIS = {"m": (.42, .56, .62), "f": (.42, .50, .36)}


def _mix(a, b, w):
    w = np.asarray(w)[:, None]
    return a * (1 - w) + np.asarray(b) * w


def _face(col, x, y, z, who, share, skin, mid):
    from people import JOINTS
    h = JOINTS[who]["head"]
    s = .945 if who == "f" else 1.0
    u, v, w = (x - h[0]) / s, (y - h[1]) / s, (z - h[2]) / s
    on = skin * (v > -.20)

    def spot(cx, cy, r, amount, colour, limit=.02):
        d = np.sqrt((np.abs(u) - cx) ** 2 + (v - cy) ** 2) / r
        col[:] = _mix(col, col * np.array(colour), on * (w > limit) * np.clip(1 - d, 0, 1) * amount)
    # Warm cheeks and nose, cool shadows around the eyes and under the jaw.
    spot(.042, -.022, .030, .42, (1.05, .80, .76))
    spot(.0, -.028, .020, .35, (1.06, .80, .74))
    spot(.030, -.008, .017, .50, (.80, .70, .72))
    spot(.030, .018, .020, .35, (.80, .70, .68))
    col[:] = _mix(col, col * np.array((.70, .62, .60)), on * np.clip((-.080 - v) / .05, 0, 1) * np.clip((.075 - w) / .05, 0, 1) * .6)
    col *= (1 + skin * .035 * mid)[:, None]
    # Iris, pupil and catchlight.
    white = share("white")
    for i in (1, -1):
        d = np.sqrt((u - i * .0305 + i * .0012) ** 2 + (v - .0040 + .0003) ** 2)
        there = white * (np.abs(u - i * .0305) < .02)
        col[:] = _mix(col, col * .62, there * np.clip((d - .0095) / .006, 0, 1))
        ray = .82 + .3 * noise(np.arctan2(v - .004, u - i * .0305) * 9, d * 300, 1.0 + 0 * u)
        col[:] = _mix(col, np.array(IRIS[who]) * ray[:, None], there * np.clip((.0076 - d) / .0009, 0, 1))
        col[:] = _mix(col, np.array((.05, .06, .07)), there * np.clip((d - .0062) / .0008, 0, 1) * np.clip((.0078 - d) / .0008, 0, 1) * .8)
        col[:] = _mix(col, np.array((.02, .02, .03)), there * np.clip((.0035 - d) / .0007, 0, 1))
        g = np.sqrt((u - i * .0305 - .0022) ** 2 + (v - .0066) ** 2)
        col[:] = _mix(col, np.array((1.0, 1.0, 1.0)), there * np.clip((.0018 - g) / .0006, 0, 1))
        col[:] = _mix(col, col * .45, there * np.clip((v - .0078) / .003, 0, 1) * .7)
    # Folds beside the nose, frown lines.
    deep = .50 if who == "m" else .16
    fold_x = .0195 + .0115 * np.clip((-.030 - v) / .030, 0, 1.2)
    fold = np.exp(-((np.abs(u) - fold_x) / .0022) ** 2) * np.clip((-.026 - v) / .010, 0, 1) * np.clip((v + .066) / .014, 0, 1)
    frown = np.exp(-((np.abs(u) - .0060 - .12 * (v - .017)) / .0013) ** 2) * np.clip((v - .012) / .006, 0, 1) * np.clip((.034 - v) / .010, 0, 1)
    col[:] = _mix(col, col * np.array((.55, .42, .38)), on * (w > .05) * np.clip(fold + frown * .9, 0, 1) * deep)
    # Line between the lips.
    half = .0205 if who == "f" else .0235
    line = -.0586 + .0010 * np.cos(np.clip(np.abs(u) / .010, 0, 2) * 3.14159) * -1
    col[:] = _mix(col, np.array((.24, .11, .10)), np.exp(-((v - line) / .0011) ** 2) * (np.abs(u) < half * 1.12) * (w > .07) * .85)
    if who == "m":
        beard = np.clip((-.028 - v) / .022, 0, 1) * np.clip((v + .125) / .025, 0, 1) * np.clip((w + .012) / .03, 0, 1)
        lip = np.exp(-((u / .030) ** 2 + ((v + .0585) / .0105) ** 2) * 1.4)
        beard = beard * (1 - np.clip(lip * 1.3, 0, 1)) * (1 - .55 * np.exp(-(((np.abs(u) - .050) / .018) ** 2 + ((v + .035) / .020) ** 2)))
        dots = np.clip(noise(x * 640, y * 640, z * 640) * 1.8 + .25, 0, 1)
        col[:] = _mix(col, np.array((.33, .235, .175)), on * beard * (.40 + .20 * dots))
        scar = np.exp(-((u + .026 - .06 * (v - .055)) / .0011) ** 2) * (v > .028) * (v < .072) * (w > .03)
        col[:] = _mix(col, np.array((.62, .36, .30)), on * scar * .85)
    else:
        # Smears of soot.
        for a, b, tilt, long, wide, c in ((-.045, -.020, .9, .016, .0060, .50), (-.037, -.031, 1.0, .013, .0035, .45), (.020, .050, -.8, .012, .003, .35)):
            along = (u - a) * np.cos(tilt) + (v - b) * np.sin(tilt)
            aside = -(u - a) * np.sin(tilt) + (v - b) * np.cos(tilt)
            smear = np.exp(-(along / long) ** 2 - (aside / wide) ** 2) * np.clip(.75 + .5 * noise(along * 60, aside * 420, 2.0 + 0 * u), 0, 1)
            col[:] = _mix(col, np.array((.30, .21, .17)), on * (w > .0) * smear * c)
