"""Ruined houses and cars that fall apart. Every solid belongs to a chunk; ruin.gdshader lets each
chunk fall on its own, so one draw call covers the standing house, the collapse and the rubble.

  UV.x  surface class (see SURF) + 16 * chunk kind (0 lies flat, 1 thin in x, 2 thin in z)
  UV.y  chunk centre z   UV2 = chunk centre x, y"""
from kit import *

SURF = {"plaster": 0, "brick": 1, "dark": 2, "rust": 3, "wood": 4, "fixed": 5,
        "panel": 6, "ribbed": 7, "glow": 8, "hazard": 9, "concrete": 10}
H = .84  # storey height: a mech is about three storeys tall
B = .9   # bay width


class House(Mesh):
    def __init__(self, seed):
        super().__init__(seed)
        self.chunks = [(0, (0, 0, 0))]

    def chunk(self, kind, c):
        self.chunks.append((kind, c))
        self.part = len(self.chunks) - 1

    def solid(self, c, s, surf, col, taper=(1, 1), rot=(0, 0, 0), shift=(0, 0)):
        n = len(self.faces)
        self.box(c, s, "paint", col, 0, taper=taper, rot=rot, shift=shift)
        for i in range(n, len(self.faces)):
            f = self.faces[i]
            self.faces[i] = (f[0], f[1], SURF[surf], f[3])

    def finish(self, name):
        return self.build(name, extra=lambda part, k: (k + 16 * self.chunks[part][0], self.chunks[part][1][2], self.chunks[part][1][0], self.chunks[part][1][1]))


def house(seed, nx, nz, floors, surf, col, ruin=.35, trim=None, tank=False, roof=False):
    h = House(seed)
    r = h.rng
    T = .13
    X, Z = nx * B, nz * B
    trim = trim or shade(col, 1.18)
    inner = shade(col, .55)
    # Foundation stays behind.
    h.solid((0, .03, 0), (X + .34, .06, Z + .34), "fixed", (.46, .43, .39))
    # One corner lost its upper floors; the ragged line runs around the house.
    cx, cz = r.choice((-1, 1)) * X / 2, r.choice((-1, 1)) * Z / 2
    reach = math.hypot(X, Z)

    def height(x, z):
        d = math.hypot(x - cx, z - cz) / reach
        return floors * min(1.0, max(.25, (d + r.uniform(-.13, .13)) / max(ruin, .01) * .8)) if ruin > 0 else floors

    walls = []
    for i in range(nx):
        x = -X / 2 + (i + .5) * B
        walls += [(x, Z / 2, 0), (x, -Z / 2, 0)]
    for i in range(nz):
        z = -Z / 2 + (i + .5) * B
        walls += [(X / 2, z, 1), (-X / 2, z, 1)]
    for x, z, turn in walls:
        top = height(x, z)
        for f in range(floors):
            if f >= top:
                break
            part = min(1.0, top - f)
            y = .06 + f * H
            c = (x, y + H / 2, z)
            h.chunk(1 if turn else 2, c)

            def put(u, v, w, t, s=surf, k=col, thick=T, out=0.0, taper=(1, 1), shift=(0, 0)):
                """u, v = centre on the wall, w, t = size."""
                sign = 1 if (x if turn else z) > 0 else -1
                o = sign * out
                if turn:
                    h.solid((x + o, y + v, z + u), (thick, t, w), s, k, (taper[1], taper[0]), shift=(0, shift[0]))
                else:
                    h.solid((x + u, y + v, z + o), (w, t, thick), s, k, taper, shift=shift)
            door = f == 0 and r.random() < .22
            blind = r.random() < .16
            if part < .45:
                put(r.uniform(-.1, .1), H * part * .5, B * .92, H * part, taper=(r.uniform(.3, .8), 1), shift=(r.uniform(-.12, .12), 0))
                continue
            jl, jr = H, H
            if part < 1:
                jl, jr = (H, H * part * .7) if r.random() < .5 else (H * part * .7, H)
            if blind:
                put(0, H / 2 if part == 1 else H * part / 2, B, H if part == 1 else H * part)
            else:
                g = .24
                put(-B / 2 + g / 2, jl / 2, g, jl)
                put(B / 2 - g / 2, jr / 2, g, jr)
                if not door:
                    put(0, H * .15, B - 2 * g, H * .30)
                    put(0, H * .31, B - 2 * g + .08, .045, k=trim, thick=T + .07, out=.02)
                if part == 1:
                    put(0, H * .91, B - 2 * g, H * .18)
                    if r.random() < .55:
                        put(0, H * .55, .03, H * .5, "dark", (.16, .15, .14), .04)
                        put(0, H * .60, B - 2 * g, .03, "dark", (.16, .15, .14), .04)
                    elif r.random() < .5:
                        put(0, H * .55, B - 2 * g + .04, .15, "wood", (.42, .31, .21), .03, .07)
            if part == 1:
                put(0, H - .03, B + .02, .07, k=trim, thick=T + .09, out=.02)
            if part < 1 or f + 1 >= top:
                for _ in range(2):
                    u = r.uniform(-.36, .36)
                    n = len(h.faces)
                    a = Vector((x, y + H * .7, z + u) if turn else (x + u, y + H * .7, z))
                    h.cyl(a, a + Vector((r.uniform(-.1, .1), r.uniform(.3, .5), r.uniform(-.1, .1))), .012, None, 4, "dark", (.34, .20, .13))
                    for q in range(n, len(h.faces)):
                        h.faces[q] = (h.faces[q][0], h.faces[q][1], SURF["rust"], h.faces[q][3])
    # Corner posts tie the bays together.
    for sx in (-1, 1):
        for sz in (-1, 1):
            top = min(height(sx * X / 2, sz * Z / 2), floors)
            for f in range(math.ceil(top)):
                part = min(1.0, top - f)
                y = .06 + f * H
                h.chunk(1, (sx * X / 2, y + H / 2, sz * Z / 2))
                h.solid((sx * X / 2, y + H * part / 2, sz * Z / 2), (.2, H * part, .2), surf, trim, (1, 1) if part == 1 else (.5, .7))
    for f in range(1, floors + 1):
        for i in range(nx):
            for j in range(nz):
                x, z = -X / 2 + (i + .5) * B, -Z / 2 + (j + .5) * B
                top = height(x, z) if f < floors else height(x, z) - (0 if roof else .35)
                if f > top + .05:
                    continue
                y = .06 + f * H - .05
                h.chunk(0, (x, y, z))
                h.solid((x, y, z), (B + .01, .09, B + .01), "plaster", shade((.50, .47, .43), r.uniform(.8, 1.0)), (r.uniform(.86, 1), r.uniform(.86, 1)))
                if f == floors and r.random() < .3:
                    h.solid((x + r.uniform(-.2, .2), y + .14, z), (.34, .2, .28), "rust", (.45, .36, .30))
                if f < floors and r.random() < .35:
                    h.solid((x, y + .15, z), (r.uniform(.2, .4), .2, r.uniform(.2, .5)), "wood", shade((.40, .32, .25), r.uniform(.7, 1.1)))
    if tank:
        x, z = (-.25 * X if cx > 0 else .25 * X), (-.2 * Z if cz > 0 else .2 * Z)
        y = .06 + floors * H
        h.chunk(1, (x, y + .4, z))
        n = len(h.faces)
        for a in (-1, 1):
            for b in (-1, 1):
                h.cyl((x + a * .2, y - .05, z + b * .2), (x + a * .2, y + .2, z + b * .2), .02, None, 4)
        h.cyl((x, y + .2, z), (x, y + .68, z), .32, None, 12, "metal", (.55, .34, .22))
        h.cyl((x, y + .68, z), (x, y + .84, z), .34, .05, 12, "metal", (.47, .29, .19))
        for q in range(n, len(h.faces)):
            h.faces[q] = (h.faces[q][0], h.faces[q][1], SURF["rust"], h.faces[q][3])
    # Loose bricks around the walls.
    for _ in range(10 + 3 * (nx + nz)):
        a = r.uniform(0, math.tau)
        x, z = math.cos(a) * (X / 2 + r.uniform(.05, .5)), math.sin(a) * (Z / 2 + r.uniform(.05, .5))
        s = r.uniform(.07, .2)
        h.part = 0
        h.solid((x, s * .3, z), (s, s * .7, s * r.uniform(.6, 1.2)), "fixed", shade(col, r.uniform(.7, 1.05)), (.8, .7), (r.uniform(-20, 20), r.uniform(0, 90), r.uniform(-20, 20)))
    return h


def car(seed, col, van=False):
    h = House(seed)
    L, Wd = 1.15, .54

    def part(kind, c, *solids):
        h.chunk(kind, c)
        for s in solids:
            h.solid(*s)
    part(0, (0, .22, 0), ((0, .24, 0), (L, .2, Wd), "rust", col, (.97, .92)), ((0, .13, 0), (L * .9, .08, Wd * .8), "dark", (.13, .13, .13)))
    if van:
        part(0, (-.1, .5, 0), ((-.12, .50, 0), (L * .74, .34, Wd * .94), "rust", shade(col, 1.08), (.95, .88)), ((.27, .5, 0), (.03, .2, Wd * .74), "dark", (.12, .14, .15)))
    else:
        part(0, (-.03, .42, 0), ((-.05, .425, 0), (L * .52, .2, Wd * .86), "dark", (.13, .15, .16), (.72, .82)), ((-.05, .535, 0), (L * .37, .035, Wd * .72), "rust", shade(col, 1.1)))
    part(0, (L * .38, .34, 0), ((L * .36, .35, 0), (L * .24, .035, Wd * .84), "rust", shade(col, .9), (1, 1), (0, 0, -7)))
    part(2, (0, .25, Wd * .5), ((-.05, .27, Wd * .49), (L * .3, .16, .03), "rust", shade(col, 1.12)))
    for x in (-.36, .36):
        for z in (-1, 1):
            h.chunk(2, (x, .11, z * Wd * .46))
            n = len(h.faces)
            h.cyl((x, .115, z * Wd * .38), (x, .115, z * Wd * .53), .115, None, 10, "dark", (.10, .10, .10))
            h.cyl((x, .115, z * Wd * .5), (x, .115, z * Wd * .55), .06, None, 8, "dark", (.45, .36, .3))
            for q in range(n, len(h.faces)):
                h.faces[q] = (h.faces[q][0], h.faces[q][1], SURF["dark" if q < n + 12 else "rust"], h.faces[q][3])
    h.part = 0
    for _ in range(5):
        a = h.rng.uniform(0, math.tau)
        h.solid((math.cos(a) * .7, .02, math.sin(a) * .45), (.09, .04, .07), "fixed", (.3, .28, .26), (.7, .7), (0, h.rng.uniform(0, 90), 0))
    return h


def wheels(h, places, r, w):
    for x, z in places:
        side = 1 if z > 0 else -1
        h.chunk(2, (x, r, z))
        n = len(h.faces)
        h.cyl((x, r, z - side * w), (x, r, z + side * .02), r, None, 12, "dark", (.10, .10, .10))
        h.cyl((x, r, z), (x, r, z + side * .035), r * .55, None, 8, "dark", (.45, .36, .3))
        for q in range(n, len(h.faces)):
            h.faces[q] = (h.faces[q][0], h.faces[q][1], SURF["dark" if q < n + 14 else "rust"], h.faces[q][3])


def jeep(seed, col):
    """Armoured off-roader: high, broad wheels, bull bar, roof hatch and a roof rack."""
    h = House(seed)
    dark, glass = (.12, .12, .12), (.10, .13, .15)

    def part(kind, c, *solids):
        h.chunk(kind, c)
        for s in solids:
            h.solid(*s)
    part(0, (0, .28, 0), ((0, .30, 0), (1.34, .20, .58), "rust", col, (.98, .95)), ((0, .18, 0), (1.18, .08, .44), "dark", dark))
    # Cabin: posts and roof around dark glass.
    part(0, (-.16, .52, 0), ((-.17, .50, 0), (.80, .22, .56), "dark", glass, (.90, .88)), ((-.17, .425, 0), (.84, .07, .60), "rust", shade(col, 1.05)))
    for x in (-.55, -.17, .20):
        part(2, (x, .51, .27), ((x, .51, .275), (.055, .22, .03), "rust", shade(col, .95)), ((x, .51, -.275), (.055, .22, .03), "rust", shade(col, .95)))
    part(0, (-.18, .64, 0), ((-.18, .635, 0), (.78, .05, .54), "rust", shade(col, 1.12), (.95, .92)), ((-.10, .675, 0), (.24, .04, .24), "rust", shade(col, .7), (.85, .85)))
    part(2, (-.18, .70, .22), ((-.18, .70, .22), (.72, .02, .02), "dark", dark), ((-.18, .70, -.22), (.72, .02, .02), "dark", dark), ((-.50, .70, 0), (.02, .02, .44), "dark", dark))
    part(0, (.46, .43, 0), ((.45, .425, 0), (.40, .07, .52), "rust", shade(col, .92), (.94, .92)), ((.45, .47, 0), (.16, .02, .20), "dark", dark))
    part(1, (.69, .30, 0), ((.675, .33, 0), (.03, .13, .40), "dark", dark), ((.72, .26, 0), (.05, .07, .60), "rust", shade(col, .6)), ((.735, .40, .17), (.02, .20, .02), "dark", (.2, .2, .2)), ((.735, .40, -.17), (.02, .20, .02), "dark", (.2, .2, .2)), ((.735, .49, 0), (.02, .02, .36), "dark", (.2, .2, .2)))
    part(1, (.68, .35, .22), ((.685, .35, .23), (.02, .06, .08), "glow", (.9, .62, .25)), ((.685, .35, -.23), (.02, .06, .08), "glow", (.9, .62, .25)))
    for s in (-1, 1):
        part(2, (-.17, .30, s * .30), ((-.17, .32, s * .30), (.44, .15, .03), "rust", shade(col, 1.1)), ((-.17, .19, s * .33), (.52, .03, .07), "dark", dark))
    for x in (-.43, .42):
        for s in (-1, 1):
            part(0, (x, .36, s * .30), ((x, .37, s * .30), (.40, .05, .14), "rust", shade(col, .8), (.8, .9)))
    part(1, (-.70, .38, 0), ((-.70, .40, 0), (.07, .24, .24), "dark", dark, (.9, .7)))
    wheels(h, [(-.43, .31), (.42, .31), (-.43, -.31), (.42, -.31)], .17, .15)
    h.part = 0
    for _ in range(6):
        a = h.rng.uniform(0, math.tau)
        h.solid((math.cos(a) * .85, .02, math.sin(a) * .52), (.10, .03, .08), "fixed", (.26, .24, .22), (.7, .7), (0, h.rng.uniform(0, 90), 0))
    return h


def bus(seed, col, stripe):
    """City bus. Posts between open windows, seats inside, a roof in four plates."""
    h = House(seed)
    L, Wd, lo, hi = 3.0, .78, .46, .80
    dark = (.12, .12, .12)

    def part(kind, c, *solids):
        h.chunk(kind, c)
        for s in solids:
            h.solid(*s)
    n = 4
    step = L / n
    for i in range(n):
        x = -L / 2 + step * (i + .5)
        part(0, (x, .20, 0), ((x, .20, 0), (step * .99, .07, Wd * .95), "dark", (.16, .16, .16)))
        for s in (-1, 1):
            part(2, (x, .33, s * Wd / 2), ((x, .32, s * (Wd / 2 - .015)), (step * .985, .27, .03), "rust", shade(col, h.rng.uniform(.92, 1.08))), ((x, .43, s * (Wd / 2)), (step * .985, .05, .02), "rust", stripe))
            for q in (-.5, .0):
                px = x + step * q + .03
                part(2, (px, .62, s * Wd / 2), ((px, .62, s * (Wd / 2 - .015)), (.05, hi - lo + .02, .03), "rust", shade(col, .9)))
        if i != 1:
            part(0, (x, .84, 0), ((x, .83, 0), (step * .985, .06, Wd), "rust", shade(col, h.rng.uniform(1.0, 1.16)), (.99, .90)))
        else:
            # Here the roof is torn open.
            part(0, (x - .2, .84, .1), ((x - .22, .83, .12), (step * .42, .05, Wd * .7), "rust", shade(col, .8), (.8, .9), (0, 0, -9)))
            part(0, (x + .28, .83, 0), ((x + .29, .82, -.06), (.12, .05, Wd * .8), "rust", shade(col, .8), (.9, .8), (0, 0, 12)))
        for s in (-1, 1):
            part(1, (x, .36, s * .2), ((x, .33, s * .2), (.18, .06, .22), "dark", (.30, .12, .09)), ((x - .08, .43, s * .2), (.04, .22, .22), "dark", (.34, .14, .10)))
    part(1, (L / 2, .35, 0), ((L / 2, .32, 0), (.05, .28, Wd * .98), "rust", shade(col, 1.05)), ((L / 2 + .03, .24, 0), (.04, .07, Wd), "dark", dark))
    part(1, (L / 2, .62, 0), ((L / 2 - .01, .63, .0), (.04, .34, .04), "dark", dark), ((L / 2 - .01, .63, .36), (.05, .36, .05), "rust", col), ((L / 2 - .01, .63, -.36), (.05, .36, .05), "rust", col), ((L / 2, .79, 0), (.05, .08, Wd * .92), "dark", (.08, .08, .08)))
    part(1, (L / 2, .33, .28), ((L / 2 + .03, .34, .28), (.02, .07, .10), "glow", (.9, .62, .25)), ((L / 2 + .03, .34, -.28), (.02, .07, .10), "glow", (.9, .62, .25)))
    part(1, (-L / 2, .5, 0), ((-L / 2, .34, 0), (.05, .32, Wd * .98), "rust", shade(col, .85)), ((-L / 2, .66, 0), (.04, .30, Wd * .9), "dark", (.13, .15, .16)))
    part(0, (-.9, .89, 0), ((-.92, .88, 0), (.34, .06, .32), "rust", shade(col, .7), (.85, .85)))
    wheels(h, [(-.95, .37), (.92, .37), (-.95, -.37), (.92, -.37)], .155, .12)
    h.part = 0
    for _ in range(10):
        a = h.rng.uniform(0, math.tau)
        h.solid((math.cos(a) * 1.6, .02, math.sin(a) * .62), (.11, .03, .09), "fixed", (.28, .26, .24), (.7, .7), (0, h.rng.uniform(0, 90), 0))
    return h


CONCRETE, SAND, BRICK, DIRTY = (.56, .53, .48), (.62, .54, .43), (.53, .33, .24), (.46, .46, .44)


def all_houses():
    return {
        "house_a": house(1, 3, 3, 3, "plaster", CONCRETE, .75),
        "house_b": house(2, 4, 3, 2, "brick", BRICK, .7, (.60, .55, .48)),
        "house_c": house(4, 2, 2, 4, "plaster", SAND, .6, tank=True),
        "house_d": house(8, 4, 2, 3, "brick", (.47, .30, .24), .85, (.55, .5, .45)),
        "house_e": house(12, 2, 3, 1, "plaster", DIRTY, .55, roof=True),
        "car_a": car(5, (.50, .30, .20)),
        "car_b": car(6, (.36, .42, .42), True),
        "jeep": jeep(7, (.34, .36, .27)),
        "bus": bus(9, (.60, .57, .50), (.52, .27, .15)),
        # Skyline around the arena: taller, never collapses.
        "tower_a": house(21, 5, 3, 6, "plaster", CONCRETE, .8, tank=True),
        "tower_b": house(23, 6, 3, 5, "brick", BRICK, .9, (.58, .52, .46)),
        "tower_c": house(27, 4, 3, 7, "plaster", DIRTY, 1.0),
    }


def rubble(seed, n=26, r=1.0, col=CONCRETE):
    h = House(seed)
    g = h.rng
    for i in range(n):
        d = r * g.random() ** .7
        a = g.uniform(0, math.tau)
        k = (1 - d / r)
        s = g.uniform(.12, .42) * (.6 + k * .7)
        surf = g.choice(("plaster", "plaster", "brick", "rust"))
        c = {"plaster": col, "brick": BRICK, "rust": (.46, .29, .2)}[surf]
        long = g.random() < .3
        h.solid((math.cos(a) * d, k * r * .28 * g.uniform(.5, 1) + s * .15, math.sin(a) * d), (s * (2.4 if long else 1), s * (.22 if long else .5), s * (.3 if long else .8)), "fixed" if surf == "plaster" else surf, shade(c, g.uniform(.65, 1.1)), (g.uniform(.7, 1), g.uniform(.7, 1)), (g.uniform(-35, 35), g.uniform(0, 180), g.uniform(-35, 35)))
    return h


def wreckage(seed):
    """What a fallen pilot leans against, at -z: broken slabs of a wall with their steel, bricks around."""
    h = House(seed)
    g = h.rng
    grey, pale = (.50, .48, .45), (.58, .55, .50)

    def stone(c, s, surf="concrete", col=grey, rot=(0, 0, 0), rough=.24, count=20):
        """A lump of concrete: random points on a box, so no edge is straight."""
        pts = []
        for _ in range(count):
            p = [g.uniform(-1, 1) for _ in range(3)]
            p[g.randrange(3)] = g.choice((-1, 1))
            pts.append([p[k] * s[k] / 2 * g.uniform(1 - rough, 1) for k in range(3)])
        n = len(h.faces)
        h.hull(pts, "paint", shade(col, g.uniform(.82, 1.08)), .008, origin=c, rot=rot)
        for i in range(n, len(h.faces)):
            f = h.faces[i]
            h.faces[i] = (f[0], f[1], SURF[surf], f[3])

    def steel(a, b, c):
        for p, q in ((a, b), (b, c)):
            n = len(h.faces)
            h.cyl(p, q, .010, None, 6, "metal", (.30, .17, .11))
            for i in range(n, len(h.faces)):
                f = h.faces[i]
                h.faces[i] = (f[0], f[1], SURF["rust"], f[3])

    # The slab at the back and the one the pilot leans on.
    stone((-.14, .40, -.80), (.62, .98, .17), "concrete", pale, (-24, 6, 7), .16, 34)
    stone((.42, .27, -.86), (.50, .66, .20), "plaster", pale, (-14, -18, -16), .18, 28)
    stone((.03, .12, -.62), (.66, .30, .40), rot=(-10, 8, 3), rough=.20, count=30)
    stone((-.52, .10, -.60), (.36, .26, .34), rot=(8, 34, -9))
    stone((.52, .10, -.46), (.34, .24, .30), rot=(-6, 52, 12))
    stone((-.40, .07, -.98), (.52, .20, .42), rot=(4, 15, 6))
    for k in range(3):
        x = -.33 + .17 * k
        top = Vector((x + .03, .80 - .05 * k, -.98))
        bend = top + Vector((g.uniform(-.05, .05), .16, -.05))
        steel(top, bend, bend + Vector((g.uniform(-.14, .14), .07, g.uniform(.02, .12))))
    for _ in range(9):
        a = g.uniform(math.radians(195), math.radians(345))
        d = g.uniform(.72, 1.15)
        s = g.uniform(.07, .16)
        stone((math.cos(a) * d, s * .28, math.sin(a) * d * .9 - .05), (s * 1.3, s, s), rot=(g.uniform(-20, 20), g.uniform(0, 180), g.uniform(-20, 20)), count=14)
    for x, z in ((.40, .46), (-.50, .60), (.62, -.05), (-.70, -.12), (.30, .82)):
        s = g.uniform(.05, .10)
        stone((x, s * .3, z), (s * 1.4, s, s), rot=(0, g.uniform(0, 180), g.uniform(-14, 14)), count=14)
    for _ in range(11):
        a = g.uniform(0, math.tau)
        d = g.uniform(.62, 1.10)
        h.solid((math.cos(a) * d, .032, math.sin(a) * d * .9 - .1), (.15, .062, .072), "brick", shade(BRICK, g.uniform(.75, 1.15)), (.96, .94), (g.uniform(-9, 9), g.uniform(0, 180), g.uniform(-9, 9)))
    return h


def pipes(seed):
    """Big broken pipeline elbow for the arena edge."""
    h = House(seed)
    c = (.52, .30, .19)

    def run(pts, r):
        for a, b in zip(pts, pts[1:]):
            h.cyl(a, b, r, None, 14, "metal", c)
            h.cyl(Vector(a).lerp(Vector(b), .0), Vector(a).lerp(Vector(b), .0) + (Vector(b) - Vector(a)).normalized() * .1, r * 1.18, None, 14, "metal", shade(c, .85))
        h.cyl(Vector(pts[-1]) - (Vector(pts[-1]) - Vector(pts[-2])).normalized() * .1, pts[-1], r * 1.18, None, 14, "metal", shade(c, .85), hole=.8)
    run([(-3, .7, 0), (.6, .7, 0), (.95, .62, 0), (1.12, .4, 0), (1.12, .0, 0)], .32)
    run([(-3, .36, .85), (1.4, .36, .85), (1.75, .36, 1.0), (1.9, .36, 1.35), (1.9, .36, 2.2)], .24)
    for q in range(len(h.faces)):
        h.faces[q] = (h.faces[q][0], h.faces[q][1], SURF["rust" if h.faces[q][2] != 2 else "dark"], 0)
    for x in (-2.2, -.6):
        h.solid((x, .2, 0), (.2, .4, .5), "fixed", CONCRETE)
    return h


def pylon(seed):
    """Bent steel lattice."""
    h = House(seed)
    c = (.40, .27, .2)
    for x in (-.4, .4):
        for z in (-.4, .4):
            h.solid((x, 1.5, z), (.08, 3.0, .08), "rust", c)
    for y in (.6, 1.5, 2.4, 2.95):
        for z in (-.4, .4):
            h.solid((0, y, z), (.88, .07, .06), "rust", c)
        for x in (-.4, .4):
            h.solid((x, y, 0), (.06, .07, .88), "rust", c)
    for y in (1.05, 1.95):
        for z in (-.4, .4):
            h.solid((0, y, z), (1.2, .05, .04), "rust", shade(c, .9), rot=(0, 0, 47))
        for x in (-.4, .4):
            h.solid((x, y, 0), (.04, .05, 1.2), "rust", shade(c, .9), rot=(47, 0, 0))
    return h
