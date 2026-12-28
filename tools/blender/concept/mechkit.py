"""Parts that are bolted onto a mech in the hangar: legs, reactors, shoulder racks, plates and specials.
Sized for the Colossus. All for comic.gdshader, front towards +z. Run through build.py, group "mechkit"."""
from kit import *

W = (1, 1, 1)
CYAN = (.16, .78, .92)
AMBER = (1.0, .58, .16)
RED = (1.0, .20, .08)
GREEN = (.30, .95, .40)
VIOLET = (.66, .40, 1.0)
GOLD = (.86, .62, .22)
RUBBER = (.10, .10, .105)


# -- legs: hip joint at the origin, ground at y = -.93 ----------------------------------------------
def kit_track():
    m = Mesh(601)
    pts = [(.66, -.62), (.50, -.90), (-.50, -.90), (-.70, -.60), (-.44, -.42), (.40, -.42)]
    m.hull([(x, y, z) for x in (-.15, .15) for z, y in pts], "dark", RUBBER, .02)
    loop = pts + [pts[0]]
    for (z0, y0), (z1, y1) in zip(loop, loop[1:]):
        n = max(2, round(math.hypot(z1 - z0, y1 - y0) / .115))
        ang = math.degrees(math.atan2(y1 - y0, z1 - z0))
        for i in range(n):
            t = (i + .5) / n
            m.box((0, y0 + (y1 - y0) * t, z0 + (z1 - z0) * t), (.38, .055, .075), "metal", shade(GUN, .85), .008, rot=(-ang, 0, 0))
    for s in (-1, 1):
        for z in (-.42, -.14, .14, .42):
            m.cyl((s * .13, -.76, z), (s * .175, -.76, z), .115, None, 12, "metal", STEEL, .01)
            m.cyl((s * .17, -.76, z), (s * .195, -.76, z), .04, None, 8, "metal", GUN)
        for z in (.55, -.58):
            m.cyl((s * .13, -.63, z), (s * .18, -.63, z), .10, None, 10, "metal", GUN, .01)
        m.hull([(s * x, y, z) for x in (.10, .185) for y, z in ((-.50, .46), (-.50, -.50), (-.66, .50), (-.66, -.54))], "paint", W, .014, .02)
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.10, -.42, .24), (.10, -.42, -.24), (.11, .06, .13), (.11, .06, -.13))], "paint", W, .02, .025)
    m.cyl((-.16, 0, 0), (.16, 0, 0), .13, None, 14, "metal", GUN, .015)
    m.cyl((.03, -.40, .28), (.03, -.02, .10), .035, None, 8, "metal", STEEL)
    m.box((0, -.385, .40), (.30, .03, .22), "hazard", W, 0)
    return m


def kit_spider():
    """One leg, towards +x."""
    m = Mesh(602)
    m.ball((0, 0, 0), .13, "metal", GUN, 2)
    m.hull([(x, y, z) for x, y, h in ((.05, .10, .09), (.05, -.08, .09), (.52, .34, .065), (.55, .20, .065)) for z in (-h, h)], "paint", W, .016, .025)
    m.cyl((.10, -.06, 0), (.50, .16, 0), .035, None, 8, "metal", STEEL)
    m.cyl((.56, .27, -.10), (.56, .27, .10), .10, None, 12, "metal", GUN, .012)
    m.hull([(x, y, z) for x, y, h in ((.50, .30, .06), (.66, .30, .06), (.78, -.36, .045), (.70, -.38, .045)) for z in (-h, h)], "paint", W, .014, .02)
    m.cyl((.74, -.34, 0), (.80, -.70, 0), .045, .035, 10, "metal", STEEL)
    m.cyl((.74, -.36, -.07), (.74, -.36, .07), .06, None, 10, "metal", GUN, .008)
    m.hull([(x, y, z) for x, y, h in ((.74, -.66, .05), (.88, -.66, .05), (.84, -.93, .012)) for z in (-h, h)], "metal", shade(GUN, .9), .01)
    m.box((.60, .02, .066), (.05, .30, .012), "glow", AMBER, 0, rot=(0, 0, 11))
    return m


def kit_jets():
    """Behind the calf."""
    m = Mesh(603)
    m.box((0, 0, 0), (.22, .32, .10), "paint", W, .018, .02)
    for s in (-1, 1):
        m.cyl((s * .075, .16, -.10), (s * .075, -.12, -.10), .065, .07, 12, "metal", GUN, .01)
        m.cyl((s * .075, -.12, -.10), (s * .075, -.25, -.12), .05, .085, 12, "metal", STEEL, .008, hole=.75)
        m.cyl((s * .075, -.19, -.11), (s * .075, -.20, -.11), .055, None, 12, "glow", CYAN)
    m.box((0, .17, -.06), (.20, .04, .12), "hazard", W, 0)
    return m


# -- reactors: on the back, the plate touches z = 0 -------------------------------------------------
def _pack(m, wide=.46, high=.40):
    m.box((0, 0, -.05), (wide, high, .10), "metal", GUN, .02, .03)
    for s in (-1, 1):
        m.bolts([(s * wide * .42, y, -.10) for y in (-high * .4, high * .4)], .014, (0, 0, -1))


def kit_overload():
    m = Mesh(611)
    _pack(m)
    m.cyl((0, -.19, -.20), (0, .21, -.20), .13, None, 16, "glow", AMBER)
    for i in range(4):
        m.cyl((0, -.17 + i * .10, -.20), (0, -.13 + i * .10, -.20), .165, None, 16, "metal", STEEL, .008)
    for s in (-1, 1):
        m.cyl((s * .19, -.10, -.14), (s * .22, .46, -.20), .05, .045, 10, "metal", GUN, .008, hole=.7)
        m.box((s * .19, .02, -.16), (.05, .20, .05), "hazard", W, 0)
    return m


def kit_cooling():
    m = Mesh(612)
    _pack(m)
    for i in range(7):
        m.box((0, -.17 + i * .057, -.17), (.42, .022, .16), "metal", (.62, .68, .72), .004)
    m.box((0, 0, -.20), (.30, .36, .08), "dark", DARK, .01)
    for s in (-1, 1):
        m.cyl((s * .24, -.20, -.15), (s * .24, .22, -.15), .055, None, 12, "glow", CYAN)
        for y in (-.21, 0, .21):
            m.cyl((s * .24, y - .02, -.15), (s * .24, y + .03, -.15), .072, None, 12, "metal", GUN, .006)
    m.tube([(-.24, .24, -.15), (-.10, .32, -.12), (.10, .32, -.12), (.24, .24, -.15)], .025, 8, "metal", STEEL)
    return m


def kit_recovery():
    m = Mesh(613)
    _pack(m)
    m.ball((0, .02, -.19), .16, "glow", GREEN, 2)
    for a in (0, 60, 120):
        m.box((0, .02, -.19), (.06, .42, .30), "metal", STEEL, .012, rot=(0, 0, a))
    m.ball((0, .02, -.31), .07, "glow", GREEN, 2)
    for s in (-1, 1):
        m.tube([(s * .16, -.14, -.14), (s * .26, -.22, -.12), (s * .28, -.10, .02)], .028, 8)
        m.box((s * .20, .20, -.12), (.10, .10, .08), "paint", W, .012)
    return m


def kit_phoenix():
    m = Mesh(614)
    _pack(m, .50, .44)
    m.cyl((0, 0, -.10), (0, 0, -.22), .19, .16, 16, "metal", GOLD, .02)
    m.cyl((0, 0, -.22), (0, 0, -.235), .125, None, 16, "glow", RED)
    m.ball((0, 0, -.22), .09, "glow", AMBER, 2)
    # Wings of glowing blades.
    for s in (-1, 1):
        for i in range(4):
            a = 24 + i * 24
            x, y = math.sin(math.radians(a)), math.cos(math.radians(a))
            n = .50 - i * .06
            m.hull([(s * (x * .16 + dx), y * .16 + dy, z) for dx, dy, z in ((0, -.03, -.10), (0, .03, -.10), (0, 0, -.16))] + [(s * x * n * 1.25, y * n * 1.25, -.24 - i * .02)], "metal", GOLD, .008)
            m.hull([(s * (x * .22), y * .22, z) for z in (-.165, -.185)] + [(s * x * n * 1.1, y * n * 1.1, -.25 - i * .02), (s * x * n * .9 + s * .02, y * n * .9 - .02, -.24 - i * .02)], "glow", AMBER, .002)
    return m


# -- shoulder racks: stand on a foot at the origin ---------------------------------------------------
def _foot(m):
    m.cyl((0, -.12, 0), (0, .10, 0), .055, .045, 10, "metal", GUN, .01)
    m.cyl((0, .08, 0), (0, .13, 0), .085, None, 12, "metal", STEEL, .01)


def kit_rockets():
    m = Mesh(621)
    _foot(m)
    m.box((0, .24, .02), (.30, .22, .40), "paint", W, .02, .025, rot=(-10, 0, 0))
    for x in (-.075, .075):
        for y in (.19, .30):
            m.cyl((x, y + .01, .19), (x, y + .04, .25), .052, None, 12, "metal", GUN, .008, hole=.82)
            m.cyl((x, y + .02, .17), (x, y + .045, .245), .028, .004, 8, "metal", (.80, .22, .12))
    m.box((0, .36, -.05), (.24, .02, .10), "hazard", W, 0, rot=(-10, 0, 0))
    return m


def kit_drones():
    m = Mesh(622)
    _foot(m)
    m.cyl((0, .13, 0), (0, .20, 0), .20, .17, 12, "metal", GUN, .015)
    m.cyl((0, .20, 0), (0, .215, 0), .12, None, 12, "glow", CYAN)
    for i in range(3):
        a = math.tau * i / 3
        m.box((math.cos(a) * .17, .27, math.sin(a) * .17), (.05, .20, .07), "paint", W, .012, rot=(0, -math.degrees(a), 12))
    return m


def kit_wasp():
    """The small drone itself."""
    m = Mesh(623)
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.05, .04, .20), (.11, .05, -.02), (.05, .03, -.20), (.04, -.05, .14), (.08, -.05, -.10))], "paint", W, .012, .015)
    m.box((0, .015, .19), (.07, .025, .03), "glow", CYAN, 0)
    for s in (-1, 1):
        m.cyl((s * .20, -.01, 0), (s * .20, .04, 0), .09, None, 14, "metal", GUN, .008, hole=.8)
        m.box((s * .13, .015, 0), (.12, .02, .05), "metal", STEEL, .004)
        m.cyl((s * .05, -.05, .10), (s * .05, -.05, .26), .015, None, 8, "metal", GUN)
    return m


def kit_shield():
    m = Mesh(624)
    _foot(m)
    m.cyl((0, .13, 0), (0, .20, 0), .13, .10, 12, "metal", GUN, .015)
    m.ball((0, .32, 0), .10, "glow", CYAN, 2)
    for i in range(3):
        a = math.tau * i / 3
        c, s = math.cos(a), math.sin(a)
        m.tube([(c * .10, .18, s * .10), (c * .20, .28, s * .20), (c * .17, .44, s * .17), (c * .06, .50, s * .06)], .026, 8, "metal", STEEL)
    return m


def kit_zeus():
    m = Mesh(625)
    _foot(m)
    m.cyl((0, .13, 0), (0, .52, 0), .05, .035, 12, "metal", GUN)
    for i in range(5):
        m.cyl((0, .16 + i * .07, 0), (0, .20 + i * .07, 0), .125 - i * .012, None, 16, "metal", GOLD, .01)
        m.cyl((0, .20 + i * .07, 0), (0, .23 + i * .07, 0), .085 - i * .008, None, 14, "glow", VIOLET)
    m.ball((0, .58, 0), .09, "metal", GOLD, 2)
    m.ball((0, .58, 0), .096, "glow", VIOLET, 1, (1, .35, 1))
    return m


# -- plates: a curved shield, outside towards +z, centre at the origin -------------------------------
def _plate(m, cls, col, w=.17, h=.20, d=.05, bevel=.014, panel=.02):
    m.hull([(s * x, y, z) for s in (-1, 1) for x, y, z in ((w * .75, h, 0), (w, h * .6, 0), (w, -h * .5, 0), (w * .55, -h, 0), (w * .5, h * .9, d), (w * .72, h * .5, d), (w * .72, -h * .4, d), (w * .4, -h * .86, d))], cls, col, bevel, panel)


def kit_reactive():
    m = Mesh(631)
    _plate(m, "metal", GUN, .17, .20, .03)
    for x in (-.08, .08):
        for y in (-.09, .02, .13):
            m.box((x, y, .055), (.135, .09, .06), "paint", W, .012)
            m.box((x, y, .088), (.05, .03, .006), "accent", AMBER, 0)
    return m


def kit_titan():
    m = Mesh(632)
    _plate(m, "metal", (.60, .63, .67), .20, .24, .08, .02, .03)
    m.box((0, 0, .088), (.05, .34, .02), "metal", shade(GUN, 1.1), .006)
    m.bolts([(x, y, .062) for x in (-.13, .13) for y in (-.08, .10)], .018, (0, 0, 1))
    return m


def kit_nano():
    m = Mesh(633)
    _plate(m, "paint", W, .16, .19, .05)
    for a in range(3):
        m.box((0, 0, .058), (.028, .22, .012), "glow", GREEN, 0, rot=(0, 0, a * 60))
    m.cyl((0, 0, .05), (0, 0, .075), .055, None, 6, "metal", GUN, .006)
    m.cyl((0, 0, .072), (0, 0, .08), .035, None, 6, "glow", GREEN)
    return m


def kit_omega():
    m = Mesh(634)
    _plate(m, "metal", GOLD, .21, .26, .09, .02, .03)
    _plate(m, "metal", (.12, .12, .14), .15, .19, .115, .012)
    for s in (-1, 1):
        m.box((s * .07, .02, .118), (.02, .24, .012), "glow", RED, 0, rot=(0, 0, s * 14))
        m.spike((s * .15, .22, .03), (s * .04, .16, .02), .035, GOLD)
    return m


# -- specials: a device at the hip, plate towards x = 0, reaching out to +x --------------------------
def kit_emp():
    m = Mesh(641)
    m.box((.04, 0, 0), (.08, .22, .26), "metal", GUN, .015)
    m.cyl((.08, 0, 0), (.20, 0, 0), .11, .13, 16, "paint", W, .015)
    m.cyl((.20, 0, 0), (.215, 0, 0), .10, None, 16, "glow", CYAN)
    m.ball((.21, 0, 0), .05, "metal", STEEL, 2)
    return m


def kit_slowmo():
    m = Mesh(642)
    m.box((.04, 0, 0), (.08, .22, .26), "metal", GUN, .015)
    for i, r in enumerate((.14, .10)):
        for k in range(14):
            a = math.tau * k / 14
            m.box((.12 + i * .05, math.cos(a) * r, math.sin(a) * r), (.035, .04, .07 * r / .12), "metal", GOLD if i == 0 else STEEL, .005, rot=(math.degrees(a), 0, 0))
    m.cyl((.07, 0, 0), (.20, 0, 0), .05, None, 12, "glow", VIOLET)
    m.box((.21, .035, 0), (.012, .11, .016), "glow", W, 0)
    m.box((.21, 0, .03), (.012, .016, .08), "glow", W, 0)
    return m


def kit_artillery():
    m = Mesh(643)
    m.box((.06, 0, 0), (.12, .22, .28), "paint", W, .018, .02)
    m.cyl((.10, .10, -.07), (.13, .52, -.12), .012, .006, 6, "metal", STEEL)
    m.cyl((.10, .10, .06), (.10, .17, .06), .05, .04, 10, "metal", GUN, .006)
    m.ball((.10, .19, .06), .03, "glow", RED, 1)
    m.box((.125, .02, 0), (.012, .10, .17), "glow", (.20, .75, .40), 0)
    m.box((.125, -.07, 0), (.02, .035, .20), "hazard", W, 0)
    return m


ALL = {k: v for k, v in list(globals().items()) if k.startswith("kit_")}
