"""Paint and wear of enemy machines: dark steel that stood in the rain for years."""
import numpy as np

import look

GREY = (.62, .62, .62)
PAINT = {
    "paint": (GREY, "painted"), "paint_hi": ((.67, .67, .67), "painted"), "paint_lo": ((.55, .55, .55), "painted"), "paint2": (GREY, "painted"),
    "accent": ((.66, .66, .66), "painted"), "caution": ((.80, .58, .13), "painted"), "chrome": ((.68, .68, .66), "metal"), "hose": ((.27, .21, .175), "leather"),
    "copper": ((.36, .24, .17), "metal"),
}


def weather(m, col, mask, share, x, y, z):
    """Years in the open: worn edges, rust that ran down, oil below the joints, dust up to the knees."""
    noise = look.noise
    lit = share("red", "amber", "lamp", "visor", "cyan", "orange")
    coat = share("paint", "paint_hi", "paint_lo", "paint2", "accent", "caution")
    steel = np.clip(1 - coat - lit - share("hose", "rubber", "seam"), 0, 1)
    up = m["n"][:, 1]

    def lay(colour, amount):
        w = np.clip(amount, 0, 1)[:, None]
        col[:] = col * (1 - w) + np.array(colour, np.float32) * w
    # What the brush of the mechs left is too bright for scrap that nobody cares for.
    lay((.215, .150, .105), coat * m["bare"] * .75)
    # Edges: rubbed bare in thin lines, brown around them.
    worn = m["fine"] * 2.6 + m["broad"] * 1.6 + .55 * noise(x * 30, y * 30, z * 30) + .35 * noise(x * 85, y * 85, z * 85)
    chip = coat * np.clip((worn - .86) * 6, 0, 1)
    rim = coat * np.clip((worn - .34) * 2.6, 0, 1) * (1 - chip)
    lay((.225, .125, .078), rim * .72)
    lay((.50, .485, .46), chip * .85)
    # Rust runs down from there.
    run = noise(x * 62 + 3, y * 5.0, z * 62) + .5 * noise(x * 130, y * 9, z * 130)
    side = np.clip(1.15 - np.abs(up) * 1.3, 0, 1)
    run = np.clip((run - .34) * 3.0, 0, 1) * side
    lay((.200, .118, .078), coat * run * .50)
    spot = np.clip((noise(x * 17 + 8, y * 17, z * 17) + .5 * noise(x * 55, y * 55, z * 55) - .42) * 4, 0, 1)
    lay((.210, .118, .074), coat * spot * .62)
    lay((.205, .125, .085), steel * np.clip(spot * .6 + run * .3, 0, 1))
    col *= 1 - .30 * steel[:, None]
    # Oil and soot in the corners, dust on what is close to the ground.
    oil = np.clip((.80 - mask[:, 0]) * 1.5 + .35 * noise(x * 24, y * 14, z * 24), 0, 1)
    lay((.055, .048, .042), (coat * .55 + steel * .45) * oil)
    dust = np.clip(1 - y / .34, 0, 1) * np.clip(.6 + .7 * noise(x * 20, y * 20, z * 20), 0, 1)
    lay((.34, .275, .205), (1 - lit) * dust * .38)
    m["bare"] = np.clip(m["bare"] + chip + rim * .8 + coat * (run * .5 + spot * .6 + oil * .5 + dust * .35), 0, 1)
    # Where the steel shows, it shines; where it rusts, it does not.
    mask[:, 1] = np.clip(steel * (.95 - .75 * np.clip(spot + run * .5, 0, 1)) + coat * (.62 - .35 * np.clip(spot + run, 0, 1)) + chip * .4, 0, 1) * (1 - .8 * dust) * (1 - lit)


def coat_zones(m, col, share, stripes, x, y, z):
    """Where the shader puts the first and the second paint. Hazard stripes are painted here."""
    wave = (x + y) * stripes
    black = share("caution") * (np.abs(wave - np.floor(wave) - .5) < .25)
    bare = m["bare"]
    col[:] = np.where(((black > .5) & (bare < .5))[:, None], np.array((.075, .073, .07)), col)
    cover = share("paint", "paint_hi", "paint_lo", "paint2") * (1 - bare)
    return np.stack([cover, share("accent") * (1 - bare), np.zeros_like(cover)], 1)
