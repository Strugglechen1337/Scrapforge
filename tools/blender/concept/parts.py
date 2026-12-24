"""Equipment modules of the mech, the hauler and everything that can be picked up. Run through build.py.

Modules are modelled with the front towards +z. Those that point forward are turned round at the
end (_flip, like in mechs.py). Those on the back stay as they are: their front looks backwards."""
from kit import *
from mechs import W, _flip

CYAN = (.16, .90, .98)
VIOLET = (.72, .30, 1.0)
GREEN = (.30, 1.0, .25)
COPPER = (.66, .33, .16)
RUST = (.40, .23, .14)
BLADE = (.60, .60, .60)
BORE = (.02, .02, .022)


# -- helpers ----------------------------------------------------------------------------------------
def lathe(m, c, rings, n=20, cls="paint", col=W, rot=(0, 0, 0)):
    """Closed skin through circles (radius, z) around the local z axis."""
    bm = bmesh.new()
    loops = [[bm.verts.new((math.cos(math.tau * i / n) * r, math.sin(math.tau * i / n) * r, z)) for i in range(n)] for r, z in rings]
    for a, b in zip(loops, loops[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(list(reversed(loops[0])))
    bm.faces.new(loops[-1])
    m.add(bm, cls, col, origin=c, rot=rot)


def gear(m, c, r, thick, teeth, axis="z", cls="metal", col=STEEL, depth=.16, lean=0.0, inner=0.0):
    """Toothed disc. lean > 0 makes the hooked teeth of a saw blade."""
    pts = []
    for i in range(teeth):
        a, step = math.tau * i / teeth, math.tau / teeth
        if lean:
            pts += [(a, r * (1 - depth)), (a + step * .72, r * .985), (a + step * .86, r)]
        else:
            pts += [(a, r * (1 - depth)), (a + step * .30, r * (1 - depth)), (a + step * .42, r), (a + step * .86, r)]
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((math.cos(a) * d, math.sin(a) * d, -thick / 2)) for a, d in pts])
    top = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, verts=[v for v in top["geom"] if isinstance(v, bmesh.types.BMVert)], vec=(0, 0, thick))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    m.add(bm, cls, col, origin=c, rot={"z": (0, 0, 0), "x": (0, 90, 0), "y": (90, 0, 0)}[axis])


def ring(m, c, r, thick, height, n=18, cls="paint", col=W):
    """Hoop around the y axis."""
    for i in range(n):
        a, b = math.tau * i / n, math.tau * (i + 1) / n
        pts = [(math.cos(t) * d, y, math.sin(t) * d) for t in (a, b) for d in (r - thick, r) for y in (-height / 2, height / 2)]
        m.hull(pts, cls if i % 6 else "hazard", col, 0.0, origin=c)


def hose(m, pts, r=.016, col=GUN):
    m.tube(pts, r, 6, "dark", col)
    for p in pts[1:-1]:
        m.ball(p, r * 1.05, "dark", col)


# -- modules ----------------------------------------------------------------------------------------
def scout_drone():
    """Flying helper: angular hull, big lens, two ring rotors (see scout_rotor), gun below."""
    m = Mesh(201)
    m.hull([(-.10, .0, .30), (.10, .0, .30), (-.10, .13, .27), (.10, .13, .27), (-.14, -.03, .05), (.14, -.03, .05), (-.13, .19, .04), (.13, .19, .04), (-.09, .02, -.28), (.09, .02, -.28), (-.08, .15, -.28), (.08, .15, -.28)], "paint", W, .016, .02)
    m.box((0, .195, -.03), (.13, .03, .20), "paint", shade(W, .85), .008, .012)
    m.cyl((0, .065, .27), (0, .065, .33), .075, .068, 14, "metal", GUN, .008)
    m.ball((0, .065, .315), .052, "glow", CYAN, 2)
    m.box((0, .15, .20), (.10, .02, .10), "dark", DARK, .004, rot=(16, 0, 0))
    m.mirror = True
    m.box((.142, .08, .02), (.02, .09, .16), "hazard", W, .004)
    # Rotor arms and hoops.
    m.cyl((.12, .10, .0), (.27, .13, .0), .032, .026, 8, "metal", GUN)
    ring(m, (.45, .13, .0), .235, .03, .075)
    for a in (0, 90):
        m.box((.45, .10, 0), (.42, .014, .022), "metal", STEEL, .003, rot=(0, a, 0))
    m.cyl((.45, .09, 0), (.45, .15, 0), .038, .032, 10, "metal", GUN)
    # Tail fins.
    m.hull([(.06, .11, -.20), (.075, .11, -.20), (.06, .11, -.33), (.075, .11, -.33), (.15, .30, -.30), (.16, .30, -.30), (.15, .30, -.38), (.16, .30, -.38)], "accent", W, .006)
    m.mirror = False
    # Gun on a turning ring.
    m.cyl((0, -.03, .04), (0, -.07, .04), .07, .06, 12, "metal", STEEL, .006)
    m.box((0, -.115, .04), (.09, .09, .16), "metal", GUN, .012)
    for i in range(5):
        a = math.tau * i / 5
        m.cyl((math.cos(a) * .026, -.115 + math.sin(a) * .026, .11), (math.cos(a) * .026, -.115 + math.sin(a) * .026, .36), .011, None, 6, "metal", STEEL)
    for z in (.20, .32):
        m.cyl((0, -.115, z), (0, -.115, z + .02), .043, None, 10, "metal", GUN)
    hose(m, [(.045, -.12, .0), (.10, -.12, -.08), (.09, -.02, -.12)], .014)
    return _flip(m)


def scout_rotor():
    m = Mesh(203)
    for i in range(4):
        a = math.tau * i / 4
        c, s = math.cos(a), math.sin(a)
        m.hull([(c * d - s * w, y, s * d + c * w) for d, w, y in ((.03, -.012, .0), (.03, .012, .012), (.195, -.030, .0), (.195, .022, .016), (.195, .022, .010), (.03, .012, .006))], "metal", (.42, .42, .43), .0)
    m.cyl((0, -.01, 0), (0, .035, 0), .03, .018, 10, "metal", STEEL)
    return m


def shield_gen():
    """Eight-sided case, the glowing coil in a round window, four emitter knobs."""
    m = Mesh(205)
    m.cyl((0, 0, -.10), (0, 0, .08), .235, .235, 8, "paint", W, .018)
    m.cyl((0, 0, .075), (0, 0, .105), .19, .17, 8, "paint", shade(W, 1.08), .010)
    m.cyl((0, 0, .10), (0, 0, .112), .135, None, 18, "metal", GUN, .004)
    m.cyl((0, 0, .105), (0, 0, .118), .112, None, 18, "dark", BORE)
    for i, r in enumerate((.102, .070, .038)):
        lathe(m, (0, 0, .118), [(r - .013, 0), (r, .0), (r, .016 + i * .010), (r - .013, .016 + i * .010)], 18, "glow", (.05, .42, .50))
    m.ball((0, 0, .14), .022, "glow", (.7, 1.0, 1.0))
    for i in range(4):
        a = math.tau * (i + .5) / 4
        p = (math.cos(a) * .178, math.sin(a) * .178, .085)
        m.cyl(p, (p[0], p[1], .125), .030, .026, 8, "metal", STEEL, .004)
        m.ball((p[0], p[1], .135), .021, "glow", CYAN)
    m.mirror = True
    m.box((.225, 0, -.02), (.05, .15, .12), "metal", GUN, .008)
    for i in range(4):
        m.box((.250, -.048 + i * .032, -.02), (.012, .012, .10), "dark", BORE, .002)
    m.box((.13, .222, -.08), (.08, .10, .03), "metal", STEEL, .008)
    m.box((.13, -.222, -.08), (.08, .10, .03), "metal", STEEL, .008)
    m.bolts([(.13, .25, -.062), (.13, -.25, -.062)], .016, (0, 0, 1))
    m.mirror = False
    return m


def saw_arm():
    """Two-part arm with a hydraulic ram; ends in the hub at SAW_HUB of module_visual_3d.gd."""
    m = Mesh(207)
    m.box((0, 0, -.12), (.24, .26, .035), "metal", STEEL, .014)
    m.bolts([(x, y, -.10) for x in (-.09, .09) for y in (-.10, .10)], .016, (0, 0, 1))
    m.box((0, .02, -.06), (.13, .15, .10), "metal", GUN, .012)
    shoulder, elbow, hub = Vector((0, .04, .02)), Vector((0, .22, .26)), Vector((0, .02, .50))
    m.cyl(shoulder - Vector((.085, 0, 0)), shoulder + Vector((.085, 0, 0)), .068, None, 14, "metal", STEEL, .008)
    for a, b, x, w, r in ((shoulder, elbow, .055, .030, .058), (elbow, hub, .030, .024, .050)):
        d = (b - a).normalized()
        n = Vector((0, -d.z, d.y))
        for s in (-1, 1):
            m.hull([a + n * t * r - d * .03 + Vector((s * x + e, 0, 0)) for t in (-1, 1) for e in (-w / 2, w / 2)] + [b + n * t * r * .8 + d * .03 + Vector((s * x + e, 0, 0)) for t in (-1, 1) for e in (-w / 2, w / 2)], "paint", W, .010, .014)
    m.cyl(elbow - Vector((.085, 0, 0)), elbow + Vector((.085, 0, 0)), .060, None, 14, "metal", GUN, .008)
    m.cyl((0, -.06, .0), (0, .05, .15), .026, None, 8, "metal", GUN)
    m.cyl((0, .05, .15), (0, .14, .27), .014, None, 8, "metal", (.75, .75, .75))
    hose(m, [(.09, .06, .0), (.13, .16, .12), (.10, .22, .24), (.08, .12, .38)], .013, (.25, .07, .05))
    # Guard over the back of the blade.
    for i in range(5):
        a, b = math.radians(100 + i * 18), math.radians(118 + i * 18)
        m.hull([hub + Vector((x, math.sin(t) * r, math.cos(t) * r)) for x in (-.035, .035) for t in (a, b) for r in (.275, .290)], "hazard" if i in (1, 3) else "paint", W, .0)
    m.cyl(hub - Vector((.05, 0, 0)), hub + Vector((.05, 0, 0)), .045, None, 12, "metal", STEEL, .006)
    return _flip(m)


def saw_blade():
    """Turns round the x axis."""
    m = Mesh(209)
    gear(m, (0, 0, 0), .26, .014, 18, "x", "metal", BLADE, .16, 1.0)
    for s in (-1, 1):
        m.cyl((0, 0, 0), (s * .012, 0, 0), .185, None, 20, "metal", (.50, .48, .46))
        m.cyl((s * .010, 0, 0), (s * .020, 0, 0), .080, .07, 14, "metal", GUN)
        m.bolts([(s * .020, math.cos(math.tau * i / 5) * .052, math.sin(math.tau * i / 5) * .052) for i in range(5)], .010, (s, 0, 0))
    return m


def thruster():
    """Two engines on a crossbeam, copper nozzles down and back."""
    m = Mesh(211)
    m.box((0, .06, -.03), (.42, .07, .07), "metal", STEEL, .012)
    m.box((0, .06, -.03), (.12, .13, .10), "metal", GUN, .014, .016)
    m.mirror = True
    m.cyl((.10, .13, -.06), (.10, .20, -.10), .022, None, 8, "metal", STEEL)
    m.hull([(.17, .17, -.09), (.40, .17, -.09), (.17, .17, .09), (.40, .17, .09), (.15, .02, -.11), (.43, .02, -.11), (.15, .02, .13), (.43, .02, .13), (.19, -.14, -.07), (.39, -.14, -.07), (.19, -.14, .11), (.39, -.14, .11)], "paint", W, .018, .026)
    m.box((.29, .185, .0), (.13, .04, .11), "metal", GUN, .010)
    for i in range(3):
        m.box((.29, .205, -.035 + i * .035), (.11, .014, .014), "dark", BORE, .002)
    m.box((.29, .06, .135), (.13, .06, .012), "hazard", W, .004)
    m.cyl((.29, -.13, .02), (.29, -.19, .025), .075, .085, 14, "metal", GUN, .006)
    m.cyl((.29, -.18, .024), (.29, -.33, .045), .070, .115, 14, "metal", COPPER, .0, hole=.80)
    m.cyl((.29, -.235, .031), (.29, -.25, .033), .096, .100, 14, "metal", (.34, .20, .14))
    m.cyl((.29, -.255, .035), (.29, -.27, .037), .062, None, 12, "glow", (1.0, .45, .10))
    m.cyl((.425, .02, .02), (.445, -.15, .05), .034, .030, 9, "metal", STEEL, .004)
    m.cyl((.445, -.15, .05), (.455, -.23, .065), .026, .042, 9, "metal", GUN, hole=.7)
    hose(m, [(.13, .08, .05), (.09, -.02, .10), (.17, -.08, .10)], .016)
    m.mirror = False
    return m


def radar_base():
    """Toothed ring with four feet, stays put while the dish turns."""
    m = Mesh(213)
    m.cyl((0, -.06, 0), (0, -.015, 0), .15, .14, 16, "metal", STEEL, .008)
    gear(m, (0, .005, 0), .128, .035, 20, "y", "metal", GUN, .12)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        m.box((math.cos(a) * .165, -.045, math.sin(a) * .165), (.075, .03, .06), "paint", W, .008, rot=(0, -math.degrees(a), 0))
        m.bolts([(math.cos(a) * .18, -.028, math.sin(a) * .18)], .013)
    return m


def radar_dish():
    m = Mesh(215)
    m.cyl((0, .02, 0), (0, .06, 0), .085, .075, 12, "paint", W, .008)
    m.mirror = True
    m.hull([(.045, .05, -.05), (.075, .05, -.05), (.045, .05, .05), (.075, .05, .05), (.045, .26, -.09), (.075, .26, -.09), (.045, .28, -.02), (.075, .28, -.02)], "paint", W, .008, .012)
    m.cyl((.03, .25, -.055), (.095, .25, -.055), .042, .038, 12, "metal", STEEL, .005)
    m.cyl((.03, .075, .0), (.088, .075, .0), .035, .032, 10, "metal", GUN, .004)
    m.mirror = False
    m.cyl((0, .25, -.06), (0, .30, .03), .05, .065, 10, "metal", GUN, .006)
    # Bowl, tilted up by 38 degrees.
    tilt = math.radians(-38)
    q = Euler((tilt, 0, 0)).to_matrix()
    c = Vector((0, .30, .02))
    r, d = .27, .11
    prof = [(r * k, d * k * k) for k in (.12, .4, .7, 1.0)]
    lathe(m, c, [(a, z - .014) for a, z in prof] + [(r + .008, d - .004), (r + .008, d + .010), (r - .012, d + .008)] + [(a * .97, z + .004) for a, z in reversed(prof[:-1])], 22, "paint", shade(W, 1.12), (-38, 0, 0))
    for i in range(8):
        a = math.tau * i / 8
        p = c + q @ Vector((math.cos(a) * r, math.sin(a) * r, d))
        m.box(p, (.034, .034, .034), "metal", STEEL, .005, rot=(-38, 0, 0))
        k = [c + q @ Vector((math.cos(a) * r * s, math.sin(a) * r * s, d * s * s + .007)) for s in (.18, .55, .95)]
        m.tube(k, .0035, 4, "dark", INK)
    m.cyl(c + q @ Vector((0, 0, .0)), c + q @ Vector((0, 0, .03)), .055, .045, 12, "metal", GUN, .004)
    m.cyl(c + q @ Vector((0, 0, .02)), c + q @ Vector((0, 0, .17)), .014, None, 8, "metal", STEEL)
    m.cyl(c + q @ Vector((0, 0, .15)), c + q @ Vector((0, 0, .215)), .020, .045, 12, "metal", STEEL, hole=.7)
    for i in range(3):
        a = math.tau * i / 3
        m.cyl(c + q @ Vector((math.cos(a) * .10, math.sin(a) * .10, .025)), c + q @ Vector((0, 0, .155)), .006, None, 5, "metal", GUN)
    m.box(c + q @ Vector((.275, .02, .085)), (.018, .10, .05), "glow", CYAN, .004, rot=(-38, 0, 0))
    hose(m, [(.07, .24, -.08), (.13, .16, -.10), (.08, .05, -.05)], .011)
    return _flip(m)


def sensor():
    """Camera head: angular roof, a cluster of lenses, drums on the sides."""
    m = Mesh(217)
    m.cyl((0, -.10, 0), (0, -.02, 0), .065, None, 12, "metal", GUN, .006)
    m.cyl((0, -.03, 0), (0, .005, 0), .10, .095, 14, "metal", STEEL, .006)
    m.mirror = True
    m.hull([(.028, .0, -.03), (.055, .0, -.03), (.028, .0, .03), (.055, .0, .03), (.028, .10, -.025), (.055, .10, -.025), (.028, .10, .025), (.055, .10, .025)], "metal", GUN, .005)
    m.mirror = False
    m.box((0, .15, -.02), (.21, .15, .24), "metal", GUN, .014)
    m.hull([(-.13, .19, .15), (.13, .19, .15), (-.15, .17, -.15), (.15, .17, -.15), (-.15, .23, .19), (.15, .23, .19), (-.10, .315, .05), (.10, .315, .05), (-.10, .315, -.13), (.10, .315, -.13), (-.16, .24, -.05), (.16, .24, -.05)], "paint", W, .014, .02)
    m.box((0, .325, -.01), (.10, .025, .10), "paint", shade(W, .85), .006)
    m.box((0, .334, .035), (.05, .010, .02), "glow", CYAN, .002)
    m.box((0, .055, .06), (.17, .07, .12), "paint", shade(W, .95), .012, .014)
    m.box((0, .055, .13), (.055, .075, .03), "paint", W, .008)
    for x, y, r in ((-.055, .165, .052), (.055, .185, .026), (.060, .125, .034)):
        m.cyl((x, y, .09), (x, y, .165), r * 1.25, r * 1.18, 14, "metal", GUN, .005)
        m.cyl((x, y, .16), (x, y, .172), r * .95, None, 14, "glow", CYAN)
        m.ball((x - r * .3, y + r * .3, .170), r * .26, "glow", (.85, 1.0, 1.0))
    m.mirror = True
    m.cyl((.065, .055, .10), (.065, .055, .135), .024, None, 10, "metal", GUN)
    m.ball((.065, .055, .132), .017, "glow", CYAN)
    m.cyl((.10, .155, -.04), (.165, .155, -.04), .072, .066, 14, "metal", STEEL, .008)
    m.cyl((.16, .155, -.04), (.178, .155, -.04), .045, .04, 10, "paint", W, .004)
    hose(m, [(.13, .10, -.09), (.15, .02, -.09), (.08, -.02, -.05)], .011)
    m.mirror = False
    return _flip(m)


def cooler():
    """Radiator block with two tanks at its side."""
    m = Mesh(219)
    m.box((0, 0, 0), (.30, .32, .24), "paint", W, .018, .024)
    m.box((0, .05, .13), (.24, .19, .05), "metal", GUN, .006)
    for i in range(9):
        m.box((-.104 + i * .026, .055, .155), (.012, .20, .05), "metal", (.38, .38, .39), .002)
    m.box((0, -.115, .125), (.20, .07, .012), "dark", BORE, .003)
    for i in range(3):
        m.box((0, -.137 + i * .022, .132), (.19, .009, .012), "metal", STEEL, .002)
    m.box((0, -.065, .128), (.09, .016, .014), "glow", CYAN, .002)
    m.box((.125, .05, .128), (.016, .08, .014), "glow", CYAN, .002)
    m.box((0, .17, -.02), (.20, .04, .16), "metal", GUN, .006)
    for i in range(6):
        m.box((0, .193, -.085 + i * .026), (.18, .03, .012), "metal", (.38, .38, .39), .002)
    for y in (.075, -.065):
        m.cyl((.215, y, -.08), (.215, y, .10), .060, None, 14, "paint", shade(W, 1.08), .0)
        m.ball((.215, y, -.08), .060, "paint", shade(W, 1.08), 2, (1, 1, .6))
        m.ball((.215, y, .10), .060, "paint", shade(W, 1.08), 2, (1, 1, .6))
        for z in (-.05, .05):
            m.cyl((.215, y, z), (.215, y, z + .018), .064, None, 14, "metal", GUN)
        m.cyl((.215, y, .13), (.215, y, .155), .018, None, 8, "metal", STEEL)
        hose(m, [(.215, y, .15), (.18, y - .03, .18), (.12, y - .04, .13)], .012)
    hose(m, [(-.13, .12, .05), (-.18, .19, .02), (-.12, .19, -.06)], .016)
    return m


def magnet():
    """Copper coil lying between two end plates."""
    m = Mesh(221)
    m.cyl((-.15, 0, 0), (.15, 0, 0), .088, None, 18, "metal", GUN)
    for i in range(9):
        x = -.108 + i * .027
        lathe(m, (x, 0, 0), [(.085, -.012), (.108, -.008), (.108, .008), (.085, .012)], 16, "metal", shade(COPPER, 1.0 if i % 2 else 1.18), (0, 90, 0))
    m.mirror = True
    m.box((.155, 0, 0), (.030, .235, .235), "paint", W, .020)
    m.bolts([(.172, y, z) for y in (-.09, .09) for z in (-.09, .09)], .014, (1, 0, 0))
    m.cyl((.165, 0, 0), (.185, 0, 0), .085, .08, 16, "metal", RUST, .004)
    m.cyl((.18, 0, 0), (.205, 0, 0), .05, .042, 12, "metal", STEEL, .005)
    m.mirror = False
    m.box((0, .035, .118), (.33, .035, .018), "metal", (.36, .30, .27), .005)
    for x in (-.06, .06):
        m.box((x, .035, .130), (.045, .014, .010), "glow", CYAN, .002)
    hose(m, [(.09, -.09, .06), (.13, -.15, .08), (.0, -.15, .06), (-.10, -.09, .06)], .013)
    return _flip(m)


def armor():
    """Breast plate with collar and straps over the shoulders."""
    m = Mesh(223)
    m.mirror = True
    m.hull([(.0, .02, .20), (.0, .17, .15), (.09, .20, .13), (.28, .23, .05), (.30, .10, .07), (.22, -.03, .13), (.0, .02, .10), (.09, .20, .06), (.28, .23, .0), (.30, .10, .02), (.22, -.03, .06)], "paint", W, .014, .020)
    m.hull([(.0, -.02, .19), (.19, -.05, .12), (.15, -.14, .11), (.0, -.13, .17), (.0, -.02, .10), (.19, -.05, .06), (.15, -.14, .06), (.0, -.13, .09)], "paint", shade(W, .95), .012, .016)
    m.hull([(.0, -.16, .16), (.13, -.17, .10), (.08, -.30, .08), (.0, -.31, .13), (.0, -.16, .08), (.13, -.17, .05), (.08, -.30, .03), (.0, -.31, .06)], "paint", W, .012, .016)
    m.box((.23, .22, -.02), (.10, .05, .16), "paint", shade(W, 1.05), .012, .014, rot=(-14, 0, 0))
    m.box((.23, .235, .04), (.045, .08, .035), "metal", STEEL, .006, rot=(-24, 0, 0))
    m.box((.19, .065, .130), (.10, .018, .014), "glow", CYAN, .002, rot=(0, 26, 14))
    m.box((.17, -.09, .118), (.055, .014, .014), "glow", CYAN, .002, rot=(0, 26, 10))
    m.bolts([(.06, .15, .155), (.25, .19, .075), (.27, .10, .09)], .012, (0, 0, 1))
    m.mirror = False
    m.box((0, .195, .10), (.16, .05, .05), "metal", STEEL, .010, taper=(.8, 1))
    m.box((0, -.005, .195), (.06, .018, .02), "dark", BORE, .003)
    return _flip(m)


def armor_plate():
    """Extra slab that shows the level of the armour."""
    m = Mesh(225)
    m.hull([(-.07, .09, .02), (.07, .09, .02), (-.09, .0, .045), (.09, .0, .045), (-.05, -.10, .02), (.05, -.10, .02), (-.07, .09, -.02), (.07, .09, -.02), (-.09, .0, -.01), (.09, .0, -.01), (-.05, -.10, -.02), (.05, -.10, -.02)], "accent", W, .010, .014)
    m.bolts([(-.05, .06, .032), (.05, .06, .032), (0, -.07, .032)], .012, (0, 0, 1))
    return _flip(m)


# -- hauler -----------------------------------------------------------------------------------------
def hauler():
    """Pack animal: four jointed legs, low head with red eyes, a deck for the cargo on its back.

    Parts: 1/2 front thighs, 3/4 rear thighs, 5/6 front shins, 7/8 rear shins (gait 4)."""
    m = Mesh(231)
    m.hull([(-.20, .74, .42), (.20, .74, .42), (-.22, .72, -.52), (.22, .72, -.52), (-.24, 1.0, .40), (.24, 1.0, .40), (-.22, 1.0, -.52), (.22, 1.0, -.52), (-.12, .62, .10), (.12, .62, .10)], "paint", W, .022, .03)
    m.box((0, .84, -.56), (.28, .20, .08), "metal", GUN, .014, .018)
    for y in (.80, .84, .88):
        m.box((0, y, -.605), (.16, .016, .012), "dark", BORE, .002)
    m.cyl((-.22, .74, -.02), (.22, .74, -.02), .10, None, 12, "metal", STEEL, .01)
    # Chest, neck and head.
    m.hull([(-.24, .78, .60), (.24, .78, .60), (-.28, .90, .34), (.28, .90, .34), (-.15, 1.16, .52), (.15, 1.16, .52), (-.17, 1.20, .30), (.17, 1.20, .30), (-.18, .68, .40), (.18, .68, .40)], "paint", shade(W, 1.05), .020, .028)
    m.cyl((0, .90, .52), (0, .84, .74), .13, .11, 10, "dark", GUN)
    m.hull([(-.12, .72, 1.02), (.12, .72, 1.02), (-.13, .88, 1.00), (.13, .88, 1.00), (-.17, .74, .68), (.17, .74, .68), (-.13, 1.02, .70), (.13, 1.02, .70)], "paint", W, .018, .024)
    m.box((0, .69, .92), (.15, .05, .16), "metal", GUN, .010)
    m.mirror = True
    m.cyl((.13, .90, .84), (.17, .89, .96), .05, .045, 10, "metal", GUN)
    m.ball((.172, .89, .965), .038, "glow", (1.0, .10, .06))
    m.ball((.05, .82, 1.015), .020, "glow", (1.0, .10, .06))
    m.ball((.035, .765, 1.02), .014, "glow", (1.0, .10, .06))
    m.box((.08, .66, 1.02), (.035, .10, .05), "metal", STEEL, .006, rot=(14, 0, 0))
    m.cyl((.17, 1.10, .38), (.25, 1.30, .30), .036, .040, 9, "metal", (.36, .28, .23), hole=.7)
    hose(m, [(.10, .72, .72), (.15, .62, .60), (.13, .70, .46)], .018, (.24, .08, .06))
    m.mirror = False
    m.cyl((.05, 1.16, .32), (.07, 1.50, .28), .009, .005, 4, "metal", GUN)
    m.tube([(-.13, 1.18, .42), (-.13, 1.27, .40), (.13, 1.27, .40), (.13, 1.18, .42)], .016, 6, "metal", STEEL)
    # Deck.
    m.box((0, 1.06, -.22), (.66, .05, .98), "metal", (.40, .37, .34), .012, .02)
    m.mirror = True
    m.box((.325, 1.09, -.22), (.03, .06, 1.0), "paint", W, .008)
    m.bolts([(.342, 1.09, z) for z in (-.6, -.35, -.1, .15)], .018, (1, 0, 0))
    m.mirror = False
    # Legs: knees of the front pair point back, of the rear pair forward.
    for thigh, shin, hip, knee, foot, back in ((1, 5, (.27, .84, .30), (.33, .46, .20), (.34, 0, .40), 1), (3, 7, (.27, .84, -.40), (.33, .48, -.26), (.34, 0, -.52), -1)):
        h, k, f = Vector(hip), Vector(knee), Vector(foot)
        m.mirror, m.part = True, thigh
        m.cyl(h - Vector((.06, 0, 0)), h + Vector((.07, 0, 0)), .115, .105, 12, "metal", STEEL, .012)
        m.box(h + Vector((.075, 0, 0)), (.012, .13, .022), "dark", BORE, .002, rot=(35, 0, 0))
        m.hull([h + Vector((x, y, z)) for x in (-.05, .05) for y, z in ((.05, -.09), (.05, .09))] + [k + Vector((x, y, z)) for x in (-.045, .045) for y, z in ((.02, -.055), (.02, .055))], "paint", W, .014, .02)
        m.part = shin
        m.cyl(k - Vector((.065, 0, 0)), k + Vector((.065, 0, 0)), .068, None, 10, "metal", GUN, .008)
        a = k.lerp(f, .72)
        m.hull([k + Vector((x, y, z)) for x in (-.04, .04) for y, z in ((.0, -.05), (.0, .05))] + [a + Vector((x, 0, z)) for x in (-.032, .032) for z in (-.04, .04)], "paint", shade(W, .95), .012, .016)
        m.cyl(k + Vector((0, -.02, back * .07)), a + Vector((0, .02, back * .055)), .014, None, 6, "metal", (.7, .7, .7))
        m.cyl(a, f + Vector((0, .05, 0)), .034, .040, 8, "metal", GUN)
        for t in (-28, 0, 28):
            c, s = math.cos(math.radians(t)), math.sin(math.radians(t))
            m.hull([f + Vector((s * d + c * w, y, c * d - s * w)) for d, w, y in ((.0, -.028, .0), (.0, .028, .0), (.0, -.022, .075), (.0, .022, .075), (.16, -.018, .0), (.16, .018, .0), (.13, .0, .045))], "metal", (.36, .30, .27), .004)
        m.box(f + Vector((0, .03, -.05)), (.06, .05, .09), "metal", GUN, .006)
    m.part, m.mirror = 0, False
    return m


# -- things to pick up --------------------------------------------------------------------------------
def cargo():
    """The crate the event is about: strapped, cyan corners and a cyan seam. Stands on y = 0."""
    m = Mesh(233)
    x, y, z = .27, .46, .40
    m.box((0, y * .36, 0), (2 * x, y * .72, 2 * z), "paint", W, .020, .034)
    m.box((0, y * .74, 0), (2 * x + .006, .022, 2 * z + .006), "glow", (.09, .62, .70), .002)
    m.box((0, y * .88, 0), (2 * x + .012, y * .24, 2 * z + .012), "paint", shade(W, 1.06), .022, .030, taper=(.94, .96))
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box((sx * x, y * .93, sz * z), (.075, .075, .075), "glow", (.07, .50, .56), .010)
            m.box((sx * x, .05, sz * z), (.065, .065, .065), "glow", (.07, .50, .56), .010)
    for sz in (-.17, .17):
        m.box((0, y * .5, sz), (2 * x + .035, y + .02, .045), "accent", W, .006)
        m.box((x + .018, y * .70, sz), (.03, .11, .06), "metal", STEEL, .008)
        m.box((-x - .018, y * .70, sz), (.03, .11, .06), "metal", STEEL, .008)
    for s in (-1, 1):
        m.tube([(-.07, .22, s * (z + .005)), (-.07, .22, s * (z + .035)), (.07, .22, s * (z + .035)), (.07, .22, s * (z + .005))], .012, 6, "metal", STEEL)
    return m


def loot_crate():
    """Heavy case with a violet seam. "lid" turns round its hinge at the back."""
    b = Mesh(235)
    x, z, h = .40, .27, .30
    t = .035
    b.box((0, .02, 0), (2 * x, .04, 2 * z), "metal", GUN, .006)
    for c, s in (((0, h / 2, z - t / 2), (2 * x, h, t)), ((0, h / 2, -z + t / 2), (2 * x, h, t)), ((x - t / 2, h / 2, 0), (t, h, 2 * z)), ((-x + t / 2, h / 2, 0), (t, h, 2 * z))):
        b.box(c, s, "paint", W, .010, .024)
    b.box((0, .10, 0), (2 * x - .09, .10, 2 * z - .09), "dark", DARK, .004)
    rng = random.Random(4)
    for i in range(7):
        b.box((-.27 + i * .09, .17, rng.uniform(-.13, .13)), (.10, .07, .10), "metal", STEEL if i % 2 else GUN, .012, rot=(rng.uniform(-14, 14), rng.uniform(0, 90), rng.uniform(-14, 14)))
    b.hull([(math.cos(math.tau * i / 6) * .085, .22, math.sin(math.tau * i / 6) * .06) for i in range(6)] + [(math.cos(math.tau * i / 6) * .05, .29, math.sin(math.tau * i / 6) * .035) for i in range(6)] + [(0, .12, 0)], "glow", (.84, .50, 1.0), .004)
    for s in (-1, 1):
        b.box((0, h + .001, s * (z - .017)), (2 * x - .02, .012, .020), "glow", VIOLET, .002)
        b.box((s * (x - .017), h + .001, 0), (.020, .012, 2 * z - .02), "glow", VIOLET, .002)
    lid = Mesh(237)
    zc = z  # hinge at z = 0, lid reaches forward
    lid.hull([(sx * x, 0, zz) for sx in (-1, 1) for zz in (0, 2 * z)] + [(sx * x, .09, zz) for sx in (-1, 1) for zz in (0, 2 * z)] + [(sx * (x - .05), .155, zz) for sx in (-1, 1) for zz in (.05, 2 * z - .05)], "paint", shade(W, 1.05), .014, .030)
    lid.box((0, -.003, zc), (2 * x - .05, .006, 2 * z - .05), "glow", (.40, .14, .60), .001)
    lid.box((0, -.007, zc), (2 * x - .10, .010, 2 * z - .10), "dark", (.17, .15, .19), .003)
    lid.box((0, -.014, zc), (.24, .012, .16), "metal", GUN, .004)
    lid.box((0, -.021, zc), (.08, .010, .06), "glow", VIOLET, .003)
    for m, y0, y1, dz in ((b, 0, h, 0), (lid, 0, .16, z)):
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.box((sx * (x - .035), (y0 + y1) / 2 if m is lid else .055, sz * (z - .035) + dz), (.105, (y1 - y0) * .95 if m is lid else .12, .105), "metal", (.30, .23, .19), .020)
            m.box((sx * .19, (y0 + y1) / 2, dz), (.06, (y1 - y0) + .015, 2 * z + .02), "metal", (.27, .20, .17), .008)
        m.box((0, y0 + (y1 - y0) * .45, z + .008 + dz), (.22, .035, .014), "glow", VIOLET, .003)
        for sx in (-1, 1):
            m.box((sx * (x + .005), y0 + (y1 - y0) * .5, dz), (.014, .04, .20), "glow", VIOLET, .003)
    for sx in (-1, 1):
        b.box((sx * .19, h * .86, z + .022), (.05, .12, .03), "metal", STEEL, .008)
    return {"base": (b, None, (0, 0, 0)), "lid": (lid, "base", (0, h + .012, -z))}


def crystal_big():
    """Crystals that grew through a heap of scrap."""
    m = Mesh(239)
    rng = random.Random(6)
    for x, z, h, r, tx, tz in ((0, 0, 1.0, .17, .10, .0), (-.28, .08, .62, .11, -.16, .06), (.28, .06, .60, .10, .20, .06), (.05, -.22, .55, .10, .04, -.16), (-.16, .27, .28, .07, -.08, .10), (.14, .30, .30, .07, .06, .10), (.38, .26, .20, .06, .10, .06), (-.40, .24, .18, .055, -.08, .06)):
        k = [(math.cos(math.tau * i / 6), math.sin(math.tau * i / 6)) for i in range(6)]
        m.hull([(x + a * r * .8, 0, z + b * r * .7) for a, b in k] + [(x + tx * .7 + a * r, h * .70, z + tz * .7 + b * r * .85) for a, b in k] + [(x + tx, h, z + tz)], "glow", shade((.20, .78, .95), rng.uniform(.85, 1.1)), .010, edge=1.5)
    for i in range(15):
        a, d = math.tau * i / 15 + rng.uniform(-.15, .15), rng.uniform(.28, .52)
        m.box((math.cos(a) * d, rng.uniform(.03, .10), math.sin(a) * d), (rng.uniform(.10, .24), rng.uniform(.03, .08), rng.uniform(.08, .18)), "metal", rng.choice([RUST, GUN, (.34, .22, .16), STEEL]), .008, rot=(rng.uniform(-50, 50), rng.uniform(0, 180), rng.uniform(-50, 50)))
    for x, z, w in ((-.14, .20, 14), (.17, .19, -18)):
        m.hull([(x + a * .10, y, z + d) for a in (-1, 1) for y in (.0, .22) for d in (0, .025)] + [(x + w * .003, .36, z), (x + w * .003, .36, z + .025)], "metal", RUST, .008)
    gear(m, (-.20, .42, .10), .085, .025, 9, "z", "metal", (.45, .32, .24), .22)
    gear(m, (.40, .20, .18), .10, .03, 9, "z", "metal", GUN, .22)
    m.tube([(-.32, .10, .30), (-.48, .20, .34), (-.55, .16, .30)], .018, 6, "metal", (.42, .14, .10))
    m.tube([(.22, .34, .10), (.33, .50, .10), (.42, .52, .06)], .018, 6, "dark", GUN)
    return m


def repair_kit():
    """Tool case with two glowing green tanks."""
    m = Mesh(241)
    m.box((0, .15, 0), (.56, .30, .34), "paint", W, .020, .028)
    m.hull([(s * .28, y, z) for s in (-1, 1) for y, z in ((.31, .17), (.31, -.17), (.39, .15), (.39, -.15), (.45, .08), (.45, -.08))], "paint", shade(W, 1.05), .012, .02)
    m.box((0, .305, 0), (.565, .014, .345), "dark", BORE, .002)
    m.tube([(-.11, .44, 0), (-.11, .54, 0), (.11, .54, 0), (.11, .44, 0)], .020, 8, "metal", STEEL)
    m.cyl((-.075, .54, 0), (.075, .54, 0), .028, None, 10, "dark", (.22, .15, .11))
    for x in (-.17, .17):
        m.box((x, .31, .178), (.045, .09, .02), "metal", STEEL, .006)
    # Cross, gauge and signal lamps.
    m.box((-.17, .13, .175), (.10, .032, .012), "glow", GREEN, .003)
    m.box((-.17, .13, .175), (.032, .10, .012), "glow", GREEN, .003)
    m.cyl((.05, .385, .135), (.05, .395, .155), .034, None, 14, "glow", (.75, 1.0, .65))
    for x in (-.04, -.22, .22):
        m.ball((x, .385, .14), .016, "glow", GREEN)
    m.box((.21, .14, .178), (.030, .11, .012), "glow", GREEN, .004)
    for i, x in enumerate((-.03, .04, .11)):
        m.cyl((x, .07, .185), (x, .20, .185), .010, None, 6, "metal", BLADE if i != 1 else GUN)
        m.box((x, .205, .185), (.030, .03, .016), "metal", BLADE, .004)
    m.box((.04, .13, .192), (.20, .022, .010), "dark", GUN, .002)
    for z in (.08, -.08):
        m.cyl((-.335, .05, z), (-.335, .09, z), .062, None, 12, "metal", STEEL, .006)
        m.cyl((-.335, .09, z), (-.335, .21, z), .052, None, 12, "glow", GREEN)
        m.cyl((-.335, .21, z), (-.335, .28, z), .062, .045, 12, "metal", STEEL, .006)
        m.tube([(-.335, .27, z), (-.335, .34, z), (-.27, .36, z)], .013, 6, "metal", GUN)
    m.box((-.29, .15, 0), (.03, .05, .26), "metal", GUN, .006)
    return m
