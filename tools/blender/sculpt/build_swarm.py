"""blender -b --factory-startup -P tools/blender/sculpt/build_swarm.py -- crawler hopper ...

The swarm of tools/blender/concept/enemies.py, poured into clay like the mechs. Every model stays one
mesh, because hundreds of them are drawn at once: UV2.x names the part that sculpt_swarm.gdshader moves,
UV2.y the piece it breaks into (0 to 5 of the body, then the parts), see swarm_wreck.gdshader.
The paint is baked in plain grey, the shader puts the coat of the former owner over it."""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np

import bake
import look
import recast
import enemies
import kit
import parts

GREY = (.62, .62, .62)
PAINT = {
    "paint": (GREY, "painted"), "paint_hi": ((.67, .67, .67), "painted"), "paint_lo": ((.55, .55, .55), "painted"), "paint2": (GREY, "painted"),
    "accent": ((.66, .66, .66), "painted"), "caution": ((.80, .58, .13), "painted"), "chrome": ((.68, .68, .66), "metal"), "hose": ((.27, .21, .175), "leather"),
    "copper": ((.36, .24, .17), "metal"),
}


class Herd(recast.Cast):
    """Keeps the moving parts of an enemy apart."""

    def __init__(self, seed=1):
        super().__init__(seed)
        self.pieces = {}

    def _job(self, kind, mat, **kw):
        for side in ((1, -1) if self.mirror else (1,)):
            part = self.part + (1 if side < 0 and self.part else 0)
            self.pieces.setdefault(part, []).append((kind, mat, side, kw))


enemies.Mesh = parts.Mesh = Herd
W, GUN, STEEL = (1, 1, 1), kit.GUN, kit.STEEL
HOSE = (.30, .24, .20)


def pipes(m, *runs):
    m.mirror = True
    for r, *pts in runs:
        m.tube(pts, r, 6, "metal", HOSE)
    m.mirror = False


# What the plain models lack: hoses, vents and rivets.
def more_crawler(m):
    pipes(m, (.020, (.15, .40, .44), (.25, .47, .30), (.27, .50, .10), (.24, .62, -.02)), (.016, (.10, .74, -.50), (.18, .70, -.62), (.12, .50, -.70)))
    m.vent((0, .66, -.62), (0, .55, -.83), (0, .83, .55), .15, .10, 4)
    for s in (-1, 1):
        m.rivets((s * .285, .50, -.02), (s * .285, .50, -.46), 6, (s, .2, 0), .011)
    m.box((0, .625, .30), (.13, .05, .16), "metal", GUN, .008)


def more_biped(m):
    pipes(m, (.018, (.10, .82, .10), (.17, .90, .17), (.20, 1.02, .19)), (.016, (.12, 1.18, -.20), (.18, 1.06, -.26), (.12, .86, -.16)))
    m.vent((0, 1.06, -.262), (0, 0, -1), (0, 1, 0), .18, .16, 5)
    m.rivets((-.20, 1.17, .185), (.20, 1.17, .185), 6, (0, .1, 1), .010)


def more_scorcher(m):
    pipes(m, (.024, (.16, .80, -.22), (.27, .92, -.33), (.30, 1.16, -.29)), (.018, (.14, .78, .22), (.24, .86, .28), (.31, .98, .27)))
    m.vent((0, 1.06, -.285), (0, 0, -1), (0, 1, 0), .30, .22, 6)
    m.rivets((-.24, 1.27, .16), (.24, 1.27, .16), 7, (0, .5, 1), .013)


def more_quad(m):
    pipes(m, (.018, (.16, .60, .30), (.27, .66, .34), (.33, .76, .16)))
    m.vent((0, .82, -.31), (0, 0, -1), (0, 1, 0), .26, .18, 5)
    m.rivets((-.21, .76, .375), (.21, .76, .375), 6, (0, .3, 1), .012)


def more_beast(m):
    pipes(m, (.024, (.20, .52, .60), (.33, .50, .48), (.34, .42, .30)))
    for s in (-1, 1):
        m.rivets((s * .33, .44, .60), (s * .33, .44, -.50), 9, (s, .1, 0), .014)
    m.vent((0, .40, -.862), (0, 0, -1), (0, 1, 0), .14, .10, 4)


def more_drone(m):
    m.rivets((-.12, .74, .16), (.12, .74, .16), 4, (0, 1, .2), .010)
    m.vent((0, .79, -.04), (0, 1, 0), (0, 0, 1), .18, .10, 4)


# model: builder, extras, triangles of the body and of one moving part, texture size
SETS = {
    "crawler": (enemies.crawler, more_crawler, 1500, 250, 1024),
    "hopper": (enemies.hopper, more_biped, 1500, 330, 1024),
    "bearer": (lambda: enemies.hopper(True), more_biped, 2100, 330, 1024),
    "drone": (enemies.drone, more_drone, 1100, 90, 1024),
    "scorcher": (enemies.scorcher, more_scorcher, 1900, 480, 1024),
    "quadcannon": (enemies.quadcannon, more_quad, 2300, 380, 1024),
    "beast": (enemies.beast, more_beast, 2300, 320, 1024),
    "hauler": (parts.hauler, None, 2600, 330, 1024),
}


def painter(m, clay):
    names = clay.mats
    col, mask = look.paint(m, names, "m", "standard", .8, PAINT)
    share = lambda *q: sum((m["mat"][:, names.index(n)] for n in q if n in names), np.zeros(len(col), np.float32))
    x, y, z = m["pts"].T
    wave = (x + y) * 8
    black = share("caution") * (np.abs(wave - np.floor(wave) - .5) < .25)
    bare = m["bare"]
    col = np.where(((black > .5) & (bare < .5))[:, None], np.array((.075, .073, .07)), col)
    cover = share("paint", "paint_hi", "paint_lo", "paint2") * (1 - bare)
    return col, mask, np.stack([cover, share("accent") * (1 - bare), np.zeros_like(cover)], 1)


def twin(ob, part):
    me = ob.data.copy()
    co = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", co)
    co[0::3] *= -1
    me.vertices.foreach_set("co", co)
    me.flip_normals()
    me.shade_smooth()
    out = bpy.data.objects.new("part_%d" % part, me)
    bpy.context.scene.collection.objects.link(out)
    return out


def pieces(ob, part):
    """Which piece every corner belongs to. Whole triangles only, so nothing is stretched when it breaks."""
    me = ob.data
    if part:
        return np.full(len(me.loops), 5 + part, np.float32)
    mid = np.empty(len(me.polygons) * 3, np.float32)
    me.polygons.foreach_get("center", mid)
    x, z = mid[0::3], -mid[1::3]
    third = np.digitize(z, np.quantile(z, (.34, .67)))
    return np.repeat(third * 2 + (x > 0), 3).astype(np.float32)


def main():
    for name in sys.argv[sys.argv.index("--") + 1:]:
        t0 = time.time()
        make, more, body, limb, size = SETS[name]
        bpy.ops.wm.read_factory_settings(use_empty=True)
        m = make()
        if more:
            m.part, m.mirror = 0, False
            more(m)
        objects, clays, numbers = [], [], []
        for part in sorted(m.pieces):
            if part and part % 2 == 0:
                continue
            cast = recast.Cast()
            cast.jobs = m.pieces[part]
            clay = cast.pour(.0050 if part == 0 else .0042)
            ob = bpy.data.objects.new("part_%d" % part, bake.light_mesh(clay, limb if part else body))
            bpy.context.scene.collection.objects.link(ob)
            objects.append(ob)
            clays.append(clay)
            numbers.append(part)
        print("CAST %s %.0fs" % (name, time.time() - t0))
        bake.unwrap(objects, [1.0] * len(objects), .0024)
        bake.textures("foe_" + name, objects, clays, painter, size)
        for ob, part in list(zip(objects, numbers)):
            if part:
                objects.append(twin(ob, part + 1))
                numbers.append(part + 1)
        for ob, part in zip(objects, numbers):
            layer = ob.data.uv_layers.new(name="part")
            layer.data.foreach_set("uv", np.stack([np.full(len(ob.data.loops), part, np.float32), 1 - pieces(ob, part)], 1).ravel())
        bpy.ops.object.select_all(action="DESELECT")
        for ob in objects:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        bpy.ops.object.join()
        objects[0].name = name
        bake.export("foe_" + name)
        print("BUILT %s %d triangles %.0fs" % (name, len(objects[0].data.polygons), time.time() - t0))


main()
