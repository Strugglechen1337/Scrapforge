"""blender -b --factory-startup -P tools/blender/sculpt/build_swarm.py -- crawler hopper ...

The swarm (foes.py), poured into clay like the mechs. Every model stays one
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
import foes
import parts
from wear import PAINT, coat_zones, weather

class Herd(recast.Cast):
    """Keeps the moving parts of an enemy apart."""

    def __init__(self, seed=1):
        super().__init__(seed)
        self.pieces = {}

    def _job(self, kind, mat, **kw):
        for side in ((1, -1) if self.mirror else (1,)):
            part = self.part + (1 if side < 0 and self.part else 0)
            self.pieces.setdefault(part, []).append((kind, mat, side, kw))


parts.Mesh = foes.Mesh = Herd

# model: builder, triangles of the body and of one moving part, texture size
SETS = {
    "crawler": (foes.crawler, 1700, 230, 1024),
    "hopper": (foes.hopper, 1700, 330, 1024),
    "bearer": (lambda: foes.brute(True), 2900, 400, 1024),
    "drone": (foes.drone, 1900, 110, 1024),
    "scorcher": (foes.scorcher, 2500, 430, 1024),
    "quadcannon": (foes.quadcannon, 2700, 330, 1024),
    "beast": (foes.beast, 2100, 240, 1024),
    "hauler": (parts.hauler, 2600, 330, 1024),
}


def painter(m, clay):
    names = clay.mats
    col, mask = look.paint(m, names, "m", "standard", .8, PAINT)
    share = lambda *q: sum((m["mat"][:, names.index(n)] for n in q if n in names), np.zeros(len(col), np.float32))
    x, y, z = m["pts"].T
    weather(m, col, mask, share, x, y, z)
    return col, mask, coat_zones(m, col, share, 8, x, y, z)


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
        make, body, limb, size = SETS[name]
        bpy.ops.wm.read_factory_settings(use_empty=True)
        m = make()
        objects, clays, numbers = [], [], []
        for part in sorted(m.pieces):
            if part and part % 2 == 0:
                continue
            cast = recast.Cast()
            cast.jobs = m.pieces[part]
            clay = cast.pour(.0050 if part == 0 else .0042)
            ob = bpy.data.objects.new("part_%d" % part, bake.light_mesh(clay, limb if part else body, swell=.0075 if name != "drone" else .004))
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
