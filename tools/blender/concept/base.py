"""The base in its three stages: field camp, industrial hangar (hangar.py), fortress. Run through build.py.

camp_*  ruin.gdshader        everything of stage 1
fort_*  comic.gdshader       walls, floor and machines of stage 3
st_*    comic.gdshader       one station per permanent upgrade; st_*_unit stands there once per level"""
from grounds import LAMP, OCHRE, PLANK, RED, RUSTY, SHEET, YELLOW, lattice, site
from kit import *

W = (1, 1, 1)
SAND = (.50, .41, .30)
CANVAS = (.44, .45, .33)
STONE = (.40, .41, .43)
CYAN = (.16, .72, .84)
WHITE = (.62, .62, .60)


# -- stage 1: field camp ------------------------------------------------------------------------
def _sheet(m, corners, sag, n, cls, col):
    """Cloth between four corners (in order), hanging through in the middle."""
    a, b, c, d = (Vector(p) for p in corners)
    base = len(m.verts)
    for side in (0, -.02):
        for i in range(n + 1):
            for k in range(n + 1):
                u, v = i / n, k / n
                p = a.lerp(b, u).lerp(d.lerp(c, u), v)
                p.y += side - sag * math.sin(u * math.pi) * math.sin(v * math.pi) + .02 * math.sin(u * 17 + v * 9)
                m.verts.append(p)
    w = n + 1
    for layer in (0, 1):
        o = base + layer * w * w
        for i in range(n):
            for k in range(n):
                q = [o + i * w + k, o + i * w + k + 1, o + (i + 1) * w + k + 1, o + (i + 1) * w + k]
                m.faces.append((q[::-1] if layer else q, shade(col, m.rng.uniform(.88, 1.10)), CLS[cls], 0))


def camp_ground():
    """Trodden earth, flat around the mech, rising a little at the edges."""
    m = Mesh(401)
    nx, nz, step = 64, 44, .45
    for i in range(nx + 1):
        for k in range(nz + 1):
            x, z = (i - nx / 2) * step, (k - nz * .5) * step
            far = max(0.0, math.hypot(x * .8, z) - 2.2)
            y = (math.sin(x * 1.7 + z * .6) + math.sin(z * 2.3 - x * .9) + m.rng.uniform(-.8, .8)) * min(.045, far * .02) - .01
            m.verts.append(Vector((x, y, z)))
    w = nz + 1
    for i in range(nx):
        for k in range(nz):
            q = [i * w + k, i * w + k + 1, (i + 1) * w + k + 1, (i + 1) * w + k]
            x, z = (i - nx / 2) * step, (k - nz * .5) * step
            tone = 1 + .10 * math.sin(x * .9 + 1) * math.cos(z * .8) + m.rng.uniform(-.05, .05)
            m.faces.append((q, shade(SAND, tone), CLS["concrete"], 0))
    for _ in range(90):
        a, r = m.rng.uniform(0, math.tau), m.rng.uniform(2.0, 9.0)
        s = m.rng.uniform(.03, .13)
        m.ball((math.cos(a) * r, 0, math.sin(a) * r * .75), s, "concrete", shade(SAND, m.rng.uniform(.6, .9)), 1, (1, .6, 1))
    return site(m)


def camp_shack():
    """Workshop of scrap wood and corrugated iron, open to the front."""
    m = Mesh(402)
    X, Z = 3.6, 2.0
    for x in (-X / 2, 0, X / 2):
        for z, h in ((-Z / 2, 2.0), (Z / 2, 2.45)):
            m.box((x, h / 2, z), (.12, h, .12), "wood", shade(PLANK, .8), .008)
    m.box((0, 2.42, Z / 2), (X + .2, .12, .10), "wood", PLANK, .008)
    for i in range(6):
        x = -X / 2 + (i + .5) * X / 6
        m.box((x, .98, -Z / 2 - .02), (X / 6 + .02, 1.96, .05), "ribbed", shade(m.rng.choice((SHEET, RUSTY, SHEET)), m.rng.uniform(.8, 1.05)), 0)
        for k in range(3):
            z0, z1 = -Z / 2 - .30 + k * (Z + .75) / 3, -Z / 2 - .24 + (k + 1) * (Z + .75) / 3
            y0, y1 = 2.02 + (z0 + Z / 2) * .225, 2.02 + (z1 + Z / 2) * .225
            lift = m.rng.uniform(.0, .05)
            col = shade(m.rng.choice((SHEET, RUSTY, (.52, .34, .24), SHEET, (.48, .50, .50))), m.rng.uniform(.85, 1.15))
            m.hull([(x + a * (X / 12 + .03), y + lift + t, z) for a in (-1, 1) for y, z in ((y0, z0), (y1, z1)) for t in (.03, .07)], "ribbed", col, 0)
    for s in (-1, 1):
        for k in range(4):
            m.box((s * X / 2, .28 + k * .46, 0), (.05, .42, Z), "wood", shade(PLANK, m.rng.uniform(.65, 1.0)), .004)
    # Shelves, bench and what lies on them.
    for y in (.75, 1.35):
        m.box((-.75, y, -Z / 2 + .28), (1.7, .05, .42), "wood", PLANK, .004)
        for i in range(6):
            s = m.rng.uniform(.10, .22)
            m.box((-1.45 + i * .27, y + .03 + s / 2, -Z / 2 + .28), (.20, s, .26), "metal", shade(m.rng.choice((RED, OCHRE, SHEET, (.30, .38, .42))), m.rng.uniform(.7, 1)), .008)
    m.box((.85, .80, -.35), (1.4, .08, .60), "wood", PLANK, .006)
    for x in (.25, 1.45):
        m.box((x, .40, -.35), (.08, .80, .5), "wood", shade(PLANK, .8), .004)
    m.box((.60, .94, -.35), (.32, .20, .24), "metal", RED, .012)
    m.cyl((1.15, .84, -.35), (1.15, 1.08, -.35), .10, None, 12, "metal", GUN, .006)
    m.box((.3, 1.98, .55), (.9, .06, .10), "metal", GUN, .004)
    m.box((.3, 1.94, .55), (.8, .03, .06), "glow", FIRE_LAMP, 0)
    return site(m)


FIRE_LAMP = (1.0, .74, .36)


def camp_tarp():
    m = Mesh(403)
    posts = [(-1.2, 1.75, -.9), (1.2, 2.05, -.9), (1.35, 1.70, .9), (-1.35, 1.45, .9)]
    for x, y, z in posts:
        m.cyl((x, 0, z), (x, y + .08, z), .035, .030, 7, "wood", PLANK)
        m.cyl((x, y, z), (x * 1.5, 0, z * 1.4), .008, None, 4, "dark", DARK)
    _sheet(m, posts, .28, 10, "wood", CANVAS)
    for x, z, s in ((-.6, -.3, .62), (.15, -.4, .50), (-.3, .35, .42)):
        m.box((x, s / 2, z), (s * 1.2, s, s), "wood", shade(PLANK, m.rng.uniform(.75, 1.05)), .01, .02, rot=(0, m.rng.uniform(-20, 20), 0))
        m.box((x, s * .5, z + s / 2 + .005), (s * 1.0, .05, .02), "wood", shade(PLANK, .7), 0)
    return site(m)


def camp_fence():
    """Three metres of wire fence on wooden posts."""
    m = Mesh(404)
    for x in (-1.5, 0, 1.5):
        m.cyl((x, 0, 0), (x + m.rng.uniform(-.05, .05), 1.55, m.rng.uniform(-.05, .05)), .045, .038, 7, "wood", shade(PLANK, .8))
    for y in (.12, .75, 1.38):
        m.cyl((-1.5, y, 0), (1.5, y, 0), .008, None, 4, "metal", STEEL)
    for s in (-1, 1):
        for i in range(-8, 21):
            x0 = -1.5 + i * .15
            a, b = (x0, .12), (x0 + 1.26, 1.38)
            lo, hi = max(0, (-1.5 - a[0]) / 1.26), min(1, (1.5 - a[0]) / 1.26)
            if hi > lo:
                p = [(s * (a[0] + 1.26 * t), a[1] + 1.26 * t, 0) for t in (lo, hi)]
                m.cyl(p[0], p[1], .0055, None, 3, "metal", STEEL)
    return site(m)


def camp_bags():
    """Wall of sandbags, two metres along x."""
    m = Mesh(405)
    for row, n in enumerate((6, 5, 6, 4)):
        for i in range(n):
            x = (i - (n - 1) / 2) * .36
            m.ball((x + m.rng.uniform(-.02, .02), .085 + row * .145, m.rng.uniform(-.03, .03)), .20, "concrete", shade((.56, .48, .34), m.rng.uniform(.85, 1.12)), 2, (1.0, .46, .72))
    return site(m)


def camp_crane():
    """Old mobile crane; the boom reaches towards +z, the hook hangs at (0, 3.0, 3.0)."""
    m = Mesh(406)
    m.cyl((0, 0, 0), (0, .16, 0), .70, .66, 18, "metal", GUN, .02)
    m.box((0, .52, -.20), (1.0, .70, 1.3), "metal", YELLOW, .04, .05)
    m.box((.22, 1.05, .10), (.50, .46, .60), "metal", YELLOW, .03, .03)
    m.box((.22, 1.08, .41), (.38, .32, .02), "dark", (.05, .07, .08), .004)
    m.box((0, .62, -.95), (.96, .60, .34), "metal", GUN, .03, .04)
    m.cyl((-.30, .86, -.3), (-.30, 1.25, -.3), .06, None, 9, "metal", RUSTY)
    a, b = Vector((-.12, .80, .30)), Vector((-.02, 4.25, 3.0))
    d = b - a
    side, up = Vector((1, 0, 0)), d.cross(Vector((1, 0, 0))).normalized()
    corner = lambda t, s, u: a + d * t + (side * s + up * u) * (.17 - .08 * t)
    for s in (-1, 1):
        for u in (-1, 1):
            m.cyl(corner(0, s, u), corner(1, s, u), .026, None, 6, "metal", YELLOW)
    for i in range(12):
        t0, t1 = i / 12, (i + 1) / 12
        k = 1 if i % 2 else -1
        for u in (-1, 1):
            m.cyl(corner(t0, -k, u), corner(t1, k, u), .014, None, 5, "metal", YELLOW)
            m.cyl(corner(t0, u, -k), corner(t1, u, k), .014, None, 5, "metal", YELLOW)
    m.cyl(b - side * .14, b + side * .14, .13, None, 14, "metal", GUN, .01)
    m.cyl((0, 1.5, -.7), b, .010, None, 4, "dark", DARK)
    m.cyl((0, .9, -.7), (0, 1.55, -.7), .04, None, 7, "metal", YELLOW)
    for x in (-.03, .03):
        m.cyl((x, 4.25, 3.10), (x, 3.12, 3.10), .009, None, 4, "dark", DARK)
    m.box((0, 3.05, 3.10), (.18, .22, .12), "metal", YELLOW, .02)
    m.tube([(0, 2.94, 3.10), (0, 2.82, 3.10), (.07, 2.74, 3.10), (.11, 2.80, 3.10)], .024, 7, "metal", STEEL)
    return site(m)


def camp_light():
    """Mast with two floodlights facing +z."""
    m = Mesh(407)
    m.cyl((0, 0, 0), (0, 3.1, 0), .05, .035, 8, "metal", GUN)
    m.box((0, .05, 0), (.42, .10, .42), "concrete", STONE, .02)
    m.box((0, 3.08, .04), (.90, .06, .06), "metal", GUN, .006)
    for x in (-.28, .28):
        m.box((x, 3.10, .12), (.40, .28, .14), "metal", STEEL, .02, rot=(18, 0, 0))
        m.box((x, 3.078, .192), (.34, .22, .02), "glow", (1.0, .92, .70), .003, rot=(18, 0, 0))
    m.tube([(.05, .1, 0), (.08, 1.2, .02), (.05, 2.4, 0)], .014)
    return site(m)


def base_dish():
    """Satellite dish on a tripod, looking up to +z."""
    m = Mesh(408)
    for i in range(3):
        a = math.tau * i / 3 + .5
        m.cyl((math.cos(a) * .42, 0, math.sin(a) * .42), (0, .80, 0), .024, None, 6, "metal", STEEL)
    m.cyl((0, .76, 0), (0, 1.0, 0), .06, .05, 10, "metal", GUN, .006)
    axis = Vector((0, .62, .78)).normalized()
    u, v = Vector((1, 0, 0)), axis.cross(Vector((1, 0, 0)))
    c = Vector((0, 1.05, .02))
    rings = []
    for r, h in ((.0, 0), (.22, .03), (.42, .11), (.58, .22)):
        rings.append([c + axis * h + (u * math.cos(math.tau * i / 18) + v * math.sin(math.tau * i / 18)) * r for i in range(18)])
    for r0, r1 in zip(rings, rings[1:]):
        for i in range(18):
            j = (i + 1) % 18
            quad = [r0[i], r0[j], r1[j], r1[i]]
            m.hull(quad + [p - axis * .018 for p in quad], "metal", WHITE, 0)
    tip = c + axis * .52
    for i in (1, 7, 13):
        m.cyl(rings[3][i], tip, .008, None, 5, "metal", GUN)
    m.cyl(tip - axis * .05, tip + axis * .05, .05, .035, 10, "metal", RED, .004)
    return site(m)


def camp_drums():
    m = Mesh(409)
    for x, z, col in ((0, 0, RED), (.52, .12, (.24, .38, .48)), (.24, -.44, RUSTY), (-.42, -.34, (.24, .38, .48))):
        m.cyl((x, 0, z), (x, .78, z), .235, None, 16, "metal", shade(col, m.rng.uniform(.9, 1.1)), .012)
        for y in (.24, .50):
            m.cyl((x, y, z), (x, y + .035, z), .248, None, 16, "metal", col)
        m.cyl((x + .10, .78, z), (x + .10, .80, z), .035, None, 8, "metal", STEEL)
    m.box((-.95, .17, .25), (.62, .34, .38), "metal", RED, .02, .02, rot=(0, 24, 0))
    m.box((-.95, .36, .25), (.44, .04, .05), "metal", STEEL, .008, rot=(0, 24, 0))
    return site(m)


# -- stage 3: fortress -----------------------------------------------------------------------------
def fort_wall():
    """Three metres of armoured concrete with light strips, screens and a gallery on top."""
    m = Mesh(421)
    m.box((0, 2.5, -.14), (3.0, 5.0, .16), "metal", shade(STONE, .80), .01)
    for x in (-.74, .74):
        m.hull([(x + a * w, y, z) for a in (-1, 1) for w, y, z in ((.68, .10, .10), (.68, .10, -.08), (.68, 1.15, .02), (.60, 1.25, -.08), (.68, .75, .10))], "metal", shade(STONE, 1.06), .016, .028)
        m.box((x, 2.02, -.02), (1.30, 1.34, .08), "metal", shade(STONE, .92), .02, .032)
        m.bolts([(x + a * .56, 2.02 + b * .56, .02) for a in (-1, 1) for b in (-1, 1)], .020, (0, 0, 1))
        m.box((x, 3.42, -.02), (1.30, 1.16, .08), "metal", shade(STONE, 1.0), .02, .032)
        # Slanted windows below the gallery.
        s = 1 if x > 0 else -1
        m.hull([(x + s * a, y, z) for a, y in ((-.46, 3.02), (.40, 3.02), (.40, 3.72)) for z in (.02, .045)], "glow", shade(CYAN, .62), .004)
        for t in (.33, .66):
            m.box((x + s * (-.46 + .86 * (t + .17)), 3.36, .05), (.030, .70, .02), "metal", GUN, .003)
    # Pillar between the panels, a strip of light down its middle.
    m.hull([(-1.5 + a * w, y, z) for a in (-1, 1) for w, y, z in ((.30, 0, .44), (.34, 0, -.1), (.20, 1.0, .30), (.20, 4.3, .30), (.24, 4.6, .48), (.30, 4.6, -.1))], "metal", shade(STONE, 1.12), .022, .030)
    m.box((-1.5, 2.35, .305), (.10, 2.2, .02), "glow", CYAN, .004)
    m.box((-1.5, 2.35, .30), (.17, 2.34, .02), "dark", DARK, .004)
    m.box((-1.5, .55, .385), (.34, .16, .03), "hazard", W, .003, rot=(-8, 0, 0))
    m.box((0, 4.72, .16), (3.0, .20, .56), "metal", GUN, .018, .02)
    m.box((0, 4.70, .445), (2.7, .045, .012), "glow", CYAN, 0)
    # Screen over a console shelf.
    m.box((.72, 1.98, .045), (.92, .62, .05), "metal", GUN, .014)
    m.box((.72, 1.98, .074), (.82, .52, .012), "glow", shade(CYAN, .42), .002)
    for i in range(5):
        w = m.rng.uniform(.18, .60)
        m.box((.72 - .36 + w / 2, 2.16 - i * .085, .083), (w, .022, .006), "glow", (.45, .95, 1.0), 0)
    m.tube([(-.2, 1.3, .05), (-.2, 2.7, .05), (-.45, 2.9, .05)], .035, 8, "metal", GUN)
    m.tube([(-.32, 1.3, .05), (-.32, 2.6, .05), (-.55, 2.8, .05)], .022, 8, "metal", (.62, .44, .16))
    return m


def fort_tile():
    m = Mesh(422)
    m.box((0, -.05, 0), (2.98, .10, 2.98), "metal", shade(STONE, .72), .014, .022)
    for x in (-.74, .74):
        for z in (-.74, .74):
            m.box((x, .005, z), (1.38, .02, 1.38), "metal", shade(STONE, m.rng.uniform(.70, .82)), .012, .018)
            m.bolts([(x + a * .6, .012, z + b * .6) for a in (-1, 1) for b in (-1, 1)], .018)
    m.box((0, .012, 0), (.05, .012, 2.9), "metal", (.70, .50, .16), .002)
    return m


def fort_console():
    """Control desk with a slanted holo screen, facing +z."""
    m = Mesh(423)
    m.hull([(s * w, y, z) for s in (-1, 1) for w, y, z in ((.55, 0, .16), (.55, 0, -.26), (.62, .78, .30), (.62, .92, -.24), (.62, .70, .32))], "metal", shade(STONE, .95), .02, .03)
    m.box((0, .872, .03), (1.10, .02, .42), "dark", DARK, .003, rot=(14, 0, 0))
    for i in range(4):
        m.box((-.38 + i * .25, .888, .05), (.17, .012, .24), "glow", CYAN if i != 2 else (1.0, .60, .16), .002, rot=(14, 0, 0))
    m.box((0, .46, .262), (.8, .05, .02), "glow", CYAN, .003, rot=(-13, 0, 0))
    m.box((0, 1.32, -.20), (1.16, .60, .04), "metal", GUN, .014, rot=(-10, 0, 0))
    m.box((0, 1.325, -.172), (1.06, .50, .012), "glow", shade(CYAN, .42), .002, rot=(-10, 0, 0))
    for i in range(5):
        w = m.rng.uniform(.2, .8)
        m.box((-.46 + w / 2, 1.50 - i * .08, -.133 - i * .0145), (w, .022, .006), "glow", (.45, .95, 1.0), 0, rot=(-10, 0, 0))
    m.box((0, 1.0, -.24), (.16, .30, .06), "metal", GUN, .01)
    return m


def fort_core():
    """Reactor: a glowing coil between two drums, along x."""
    m = Mesh(424)
    m.box((0, .16, 0), (2.1, .32, .90), "metal", GUN, .03, .04)
    for x in (-.86, .86):
        m.cyl((x - .16, .86, 0), (x + .16, .86, 0), .56, None, 20, "metal", STONE, .03)
        m.cyl((x - .20, .86, 0), (x + .20, .86, 0), .34, None, 16, "metal", GUN, .02)
        m.hull([(x + a, y, z) for a in (-.20, .20) for y, z in ((.30, .46), (.30, -.46), (.70, .30), (.70, -.30))], "metal", shade(STONE, .85), .02)
    m.cyl((-.70, .86, 0), (.70, .86, 0), .33, None, 18, "glow", CYAN)
    for i in range(7):
        x = -.60 + i * .20
        m.cyl((x - .035, .86, 0), (x + .035, .86, 0), .44, None, 20, "metal", shade(STONE, .7), .01)
    m.box((0, 1.38, 0), (1.5, .10, .22), "metal", GUN, .02)
    for x in (-.35, .35):
        m.tube([(x, 1.40, 0), (x, 1.62, 0), (x * 2.1, 1.70, -.1), (x * 2.9, 1.40, -.2), (x * 2.9, .3, -.3)], .055, 9, "metal", (.62, .44, .16))
    m.box((0, .22, .456), (1.0, .12, .02), "hazard", W, .003)
    return m


def fort_turret():
    """Missile turret on a buttressed column."""
    m = Mesh(425)
    for i in range(6):
        a = math.tau * i / 6
        m.hull([(math.cos(a + d) * r, y, math.sin(a + d) * r) for d in (-.22, .22) for r, y in ((.62, 0), (.40, 0), (.44, 1.0), (.34, 1.0))], "metal", shade(STONE, 1.05), .012)
    m.cyl((0, 0, 0), (0, 1.25, 0), .44, .40, 8, "metal", STONE, .02)
    m.cyl((0, 1.22, 0), (0, 1.42, 0), .56, .56, 8, "metal", shade(STONE, 1.12), .02, 0)
    m.cyl((0, .72, 0), (0, .80, 0), .432, None, 8, "glow", CYAN)
    m.cyl((0, 1.40, 0), (0, 1.62, 0), .24, .20, 14, "metal", GUN, .01)
    m.box((0, 1.82, .02), (.30, .40, .46), "metal", STONE, .03, .03)
    for s in (-1, 1):
        m.box((s * .32, 1.88, .08), (.26, .28, .52), "metal", GUN, .02, .02, rot=(-14, 0, 0))
        for y in (-.07, .07):
            c, d = Vector((s * .32, 1.95 + y, .30)), Vector((0, .24, .97))
            m.cyl(c, c + d * .34, .050, None, 10, "metal", WHITE)
            m.cyl(c + d * .34, c + d * .50, .050, .008, 10, "metal", RED)
    m.box((0, 1.90, .26), (.12, .08, .02), "glow", CYAN, .003)
    return m


# -- stations: one for every permanent upgrade ---------------------------------------------------
def st_hull():
    """Rack for armour plates; units stand every .20 m along x from -.40."""
    m = Mesh(441)
    m.box((0, .10, 0), (1.30, .14, .74), "metal", GUN, .016, .02)
    for x in (-.60, .60):
        for z in (-.30, .30):
            m.box((x, .66, z), (.06, 1.10, .06), "metal", OCHRE, .008)
        m.box((x, 1.18, 0), (.07, .07, .70), "metal", OCHRE, .008)
    for z in (-.30, .30):
        m.box((0, .34, z), (1.22, .05, .05), "metal", OCHRE, .006)
    m.box((0, .10, .375), (1.1, .08, .012), "hazard", W, .002)
    return m


def st_hull_unit():
    m = Mesh(442)
    m.hull([(x, y, z) for x in (-.035, .035) for y, z in ((.18, -.26), (.18, .26), (.86, .32), (1.02, .18), (1.02, -.18), (.86, -.32))], "paint", W, .012, .026)
    m.box((.040, .60, 0), (.012, .10, .40), "accent", W, .003)
    m.box((-.040, .60, 0), (.012, .10, .40), "accent", W, .003)
    m.bolts([(s * .036, y, z) for s in (-1, 1) for y in (.30, .84) for z in (-.20, .20)], .018, (1, 0, 0))
    return m


def st_damage():
    """Ammunition trolley; units stand every .22 m along x from -.44."""
    m = Mesh(443)
    m.box((0, .30, 0), (1.34, .10, .62), "metal", GUN, .014, .02)
    m.box((0, .62, -.27), (1.34, .56, .06), "metal", (.44, .20, .15), .012, .02)
    for x in (-.52, .52):
        for z in (-.22, .22):
            m.cyl((x - .035, .13, z), (x + .035, .13, z), .13, None, 14, "dark", DARK, .012)
            m.cyl((x - .040, .13, z), (x + .040, .13, z), .055, None, 10, "metal", STEEL)
    m.tube([(.66, .32, -.2), (.86, .85, -.2), (.86, .85, .2), (.66, .32, .2)], .022, 8, "metal", OCHRE)
    m.box((0, .30, .315), (1.2, .06, .012), "hazard", W, .002)
    return m


def st_damage_unit():
    """Missile standing on its tail."""
    m = Mesh(444)
    m.cyl((0, .34, 0), (0, .44, 0), .055, .075, 12, "metal", RUSTY, .004)
    m.cyl((0, .44, 0), (0, 1.06, 0), .080, None, 14, "paint", W, .006)
    for y in (.56, .92):
        m.cyl((0, y, 0), (0, y + .05, 0), .083, None, 14, "accent", W)
    m.cyl((0, 1.06, 0), (0, 1.32, 0), .080, .012, 14, "metal", RED, .003)
    for i in range(4):
        a = math.tau * i / 4 + .78
        c, s = math.cos(a), math.sin(a)
        m.hull([(c * r + s * t, y, s * r - c * t) for r, y in ((.07, .36), (.17, .34), (.17, .46), (.07, .66)) for t in (-.006, .006)], "metal", STEEL, .002)
    return m


def st_speed():
    """Rail under the roof; servo legs hang from it every .62 m along x from -1.24."""
    m = Mesh(445)
    m.box((0, .10, 0), (3.5, .16, .14), "metal", OCHRE, .012, .02)
    m.box((0, .0, 0), (3.5, .04, .24), "metal", GUN, .006)
    for x in (-1.6, 1.6):
        m.box((x, .62, 0), (.08, 1.0, .08), "metal", GUN, .008)
    for i in range(5):
        x = -1.24 + i * .62
        m.box((x, -.06, 0), (.18, .10, .20), "metal", GUN, .014)
        m.cyl((x, -.10, 0), (x, -.24, 0), .012, None, 6, "dark", DARK)
    return m


def st_speed_unit():
    """Servo leg on a chain."""
    m = Mesh(446)
    m.cyl((0, -.14, 0), (0, -.34, 0), .012, None, 6, "metal", STEEL)
    m.cyl((-.11, -.40, 0), (.11, -.40, 0), .085, None, 16, "metal", GUN, .008)
    m.cyl((-.125, -.40, 0), (.125, -.40, 0), .045, None, 12, "glow", CYAN)
    m.hull([(x * .075, y, z) for x in (-1, 1) for y, z in ((-.42, .09), (-.42, -.07), (-.74, .13), (-.74, .0))], "paint", W, .012, .018)
    m.cyl((-.10, -.80, .07), (.10, -.80, .07), .070, None, 14, "metal", GUN, .008)
    m.hull([(x * .070, y, z) for x in (-1, 1) for y, z in ((-.80, .12), (-.82, -.02), (-1.08, .07), (-1.08, -.06))], "paint", shade(W, .93), .012, .018)
    m.cyl((.0, -.52, -.09), (.0, -.94, -.07), .020, None, 8, "metal", (.74, .74, .72))
    m.box((0, -1.13, .05), (.15, .07, .28), "metal", STEEL, .012)
    return m


def st_scrap():
    """Scrap press; the cubes pile up in front of it."""
    m = Mesh(447)
    m.box((0, .14, -.30), (1.26, .28, .74), "metal", GUN, .02, .03)
    for x in (-.52, .52):
        m.box((x, .86, -.30), (.18, 1.20, .50), "metal", OCHRE, .02, .03)
    m.box((0, 1.52, -.30), (1.28, .26, .60), "metal", OCHRE, .024, .03)
    m.box((0, 1.52, .004), (.9, .12, .012), "hazard", W, .002)
    for x in (-.20, .20):
        m.cyl((x, 1.40, -.30), (x, .96, -.30), .055, None, 12, "metal", (.76, .76, .74))
    m.box((0, .88, -.30), (.82, .16, .46), "metal", STEEL, .014, .02)
    m.box((0, .52, -.30), (.60, .46, .40), "metal", RUSTY, .03, .05)
    m.box((.64, .92, -.10), (.10, .30, .20), "metal", GUN, .01)
    m.box((.64, .98, .004), (.06, .06, .01), "glow", (.35, .95, .30), 0)
    return m


def st_scrap_unit():
    """Pressed cube of scrap."""
    m = Mesh(448)
    m.box((0, .17, 0), (.32, .32, .32), "metal", RUSTY, .02, 0)
    for _ in range(16):
        a, s = m.rng.choice((0, 1, 2)), m.rng.choice((-1, 1))
        p = [m.rng.uniform(-.11, .11) for _ in range(3)]
        p[a] = s * .155
        size = [m.rng.uniform(.06, .18) for _ in range(3)]
        size[a] = .04
        m.box((p[0], p[1] + .17, p[2]), size, "metal", m.rng.choice((STEEL, RED, GUN, OCHRE, (.30, .38, .42))), .006, 0, rot=(m.rng.uniform(-12, 12), m.rng.uniform(-12, 12), m.rng.uniform(-12, 12)))
    return m


def st_magnet():
    """Field coil: a mast on a plinth; a ring lights up for every level, .20 m apart from .52."""
    m = Mesh(449)
    m.cyl((0, 0, 0), (0, .20, 0), .52, .46, 8, "metal", GUN, .02)
    m.cyl((0, .20, 0), (0, .36, 0), .34, .28, 14, "metal", STONE, .014)
    m.cyl((0, .36, 0), (0, 1.58, 0), .085, .070, 12, "metal", (.62, .36, .22), .004)
    for i in range(6):
        m.cyl((0, .40 + i * .20, 0), (0, .45 + i * .20, 0), .16, None, 14, "metal", GUN, .006)
    m.ball((0, 1.68, 0), .14, "metal", STEEL, 2)
    for s in (-1, 1):
        m.tube([(s * .30, .20, 0), (s * .42, .60, 0), (s * .42, 1.30, 0), (s * .14, 1.62, 0)], .026, 8, "metal", OCHRE)
    m.box((0, .11, .46), (.42, .07, .04), "hazard", W, .002)
    return m


def st_magnet_unit():
    m = Mesh(450)
    n = 20
    for i in range(n):
        a, b = math.tau * i / n, math.tau * (i + 1) / n
        m.cyl((math.cos(a) * .27, 0, math.sin(a) * .27), (math.cos(b) * .27, 0, math.sin(b) * .27), .034, None, 7, "glow", CYAN)
    for i in range(3):
        a = math.tau * i / 3 + .4
        m.box((math.cos(a) * .27, 0, math.sin(a) * .27), (.10, .09, .09), "metal", GUN, .008, rot=(0, -math.degrees(a), 0))
    return m


CAMP = ("camp_ground", "camp_shack", "camp_tarp", "camp_fence", "camp_bags", "camp_crane", "camp_light", "base_dish", "camp_drums")
FORT = ("fort_wall", "fort_tile", "fort_console", "fort_core", "fort_turret")
STATIONS = tuple("st_" + n + u for n in ("hull", "damage", "speed", "scrap", "magnet") for u in ("", "_unit"))
