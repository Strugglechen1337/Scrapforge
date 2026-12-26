"""Everything that flies: rounds, shells and missiles. Nose towards -z. Run through build.py."""
from kit import *

BRASS = (.86, .60, .22)
COPPER = (.80, .40, .17)
HOT = (1.0, .50, .12)
OLIVE = (1.0, 1.0, 1.0)


def _nose(m, z, r, length, cls, col, n=12, steps=4):
    """Pointed arch from radius r at z to the tip."""
    last = (z, r)
    for i in range(1, steps + 1):
        t = i / steps
        now = (z - length * t, max(r * math.sqrt(max(1 - t * t, 0)) * (1 - .25 * t), .002))
        m.cyl((0, 0, last[0]), (0, 0, now[0]), last[1], now[1], n, cls, col)
        last = now


def _fins(m, z0, z1, r, span, count=4, turn=0.0, cls="paint", col=OLIVE, sweep=.6):
    """Swept fins from the hull out to `span`; z0 is the front edge."""
    for i in range(count):
        q = Matrix.Rotation(turn + i * math.tau / count, 3, "Z")
        d = (z1 - z0) * sweep
        m.hull([q @ Vector(p) for p in [(r * .8, y, z0) for y in (-.008, .008)] + [(r * .8, y, z1) for y in (-.008, .008)] + [(span, y, z0 + d) for y in (-.004, .004)] + [(span, y, z1 + d * .12) for y in (-.004, .004)]], cls, col, .003)


def round_gun():
    m = Mesh(201)
    m.cyl((0, 0, .13), (0, 0, .115), .052, None, 10, "metal", COPPER)
    m.cyl((0, 0, .115), (0, 0, -.02), .046, None, 10, "metal", COPPER)
    m.cyl((0, 0, -.02), (0, 0, -.035), .048, None, 10, "dark", DARK)
    _nose(m, -.035, .044, .13, "glow", HOT, 10, 3)
    return m


def round_cannon():
    m = Mesh(203)
    m.cyl((0, 0, .27), (0, 0, .235), .108, None, 14, "metal", BRASS, .006)
    m.cyl((0, 0, .235), (0, 0, .205), .085, None, 14, "metal", shade(BRASS, .55))
    m.cyl((0, 0, .205), (0, 0, -.02), .104, .100, 14, "metal", BRASS, .006)
    m.cyl((0, 0, -.02), (0, 0, -.05), .100, .088, 14, "metal", shade(BRASS, .8))
    m.cyl((0, 0, -.05), (0, 0, -.13), .088, None, 14, "metal", GUN)
    m.cyl((0, 0, -.13), (0, 0, -.145), .091, None, 14, "metal", BRASS)
    _nose(m, -.145, .086, .22, "glow", HOT, 14)
    return m


def slug():
    m = Mesh(205)
    m.cyl((0, 0, .24), (0, 0, .21), .085, None, 14, "metal", STEEL, .005)
    m.cyl((0, 0, .21), (0, 0, -.06), .075, None, 14, "metal", (.30, .33, .37), .004)
    for z in (.14, .06, -.02):
        m.cyl((0, 0, z), (0, 0, z - .012), .079, None, 14, "glow", (.35, .80, 1.0))
    m.cyl((0, 0, -.06), (0, 0, -.075), .079, None, 14, "metal", BRASS)
    _nose(m, -.075, .074, .28, "metal", (.62, .66, .70), 14)
    return m


def missile():
    """Olive body, warning band, grey warhead with a yellow ring, two sets of fins."""
    m = Mesh(207)
    m.cyl((0, 0, .30), (0, 0, .255), .055, .066, 12, "metal", COPPER)
    m.cyl((0, 0, .306), (0, 0, .29), .046, None, 10, "glow", HOT)
    m.cyl((0, 0, .255), (0, 0, .10), .072, None, 12, "paint", OLIVE, .004)
    m.cyl((0, 0, .10), (0, 0, .035), .074, None, 12, "hazard", (1, 1, 1))
    m.cyl((0, 0, .035), (0, 0, -.13), .072, None, 12, "paint", OLIVE, .004)
    m.cyl((0, 0, -.13), (0, 0, -.155), .074, None, 12, "metal", (.95, .72, .10))
    _nose(m, -.155, .070, .19, "metal", (.46, .48, .52), 12)
    _fins(m, .07, .28, .072, .205, 4, math.pi / 4, "paint", shade(OLIVE, .86))
    _fins(m, -.12, -.03, .072, .140, 4, math.pi / 4, "paint", shade(OLIVE, .72))
    return m


def shell():
    """Mortar bomb: fat bronze belly with grooves, thin tail with fins, steel fuse."""
    m = Mesh(209)
    skin = (.50, .36, .20)
    ring = [(.16, .030), (.10, .062), (.02, .100), (-.06, .118), (-.13, .112), (-.19, .088), (-.23, .056)]
    for (z0, r0), (z1, r1) in zip(ring, ring[1:]):
        m.cyl((0, 0, z0), (0, 0, z1), r0, r1, 14, "metal", skin)
    for z in (-.045, -.070, -.095):
        m.cyl((0, 0, z), (0, 0, z - .010), .122, None, 14, "metal", shade(STEEL, 1.1))
    m.cyl((0, 0, -.23), (0, 0, -.265), .050, .042, 12, "metal", STEEL, .004)
    m.cyl((0, 0, -.265), (0, 0, -.31), .030, .022, 10, "metal", (.75, .74, .70))
    m.cyl((0, 0, .16), (0, 0, .30), .030, None, 10, "metal", GUN)
    _fins(m, .17, .31, .030, .115, 4, math.pi / 4, "metal", (.34, .36, .24), .35)
    m.cyl((0, 0, .225), (0, 0, .25), .104, None, 12, "metal", GUN, hole=.88)
    return m


ALL = {"round_gun": round_gun, "round_cannon": round_cannon, "slug": slug, "missile": missile, "shell": shell}
