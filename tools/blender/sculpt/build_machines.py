"""blender -b --factory-startup -P tools/blender/sculpt/build_machines.py -- tank_recon ..."""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy

import bake
import look
import posts
import tanks

SETS = dict(tanks.SETS, **posts.SETS)
for name in sys.argv[sys.argv.index("--") + 1:]:
    t0 = time.time()
    size, pieces = SETS[name]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objects, clays = [], []
    for part, make, faces in pieces:
        clay = make()
        ob = bpy.data.objects.new(part, bake.light_mesh(clay, faces))
        bpy.context.scene.collection.objects.link(ob)
        objects.append(ob)
        clays.append(clay)
        print("PART %s %s %.0fs" % (part, clay.d.size, time.time() - t0))
    bake.unwrap(objects, [1.0] * len(objects), .0016)
    bake.textures(name, objects, clays, lambda m, c: look.paint(m, c.mats, "m", "standard", .55), size)
    bake.export(name)
    if name in posts.COATS:
        # The same machine in another coat: only the colours differ.
        coat, colours = posts.COATS[name]
        bake.textures(coat, objects, clays, lambda m, c: look.paint(m, c.mats, "m", "standard", .55, colours), size)
        for extra in ("_n.webp", "_m.webp", "_n.webp.import", "_m.webp.import"):
            os.remove(os.path.join(bake.OUT, coat + extra))
    print("BUILT %s %.0fs" % (name, time.time() - t0))
