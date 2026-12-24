"""blender -b --factory-startup -P tools/blender/sculpt/build_arms.py -- carbine smg ..."""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy

import arms
import bake
import look

import helmet

for name in sys.argv[sys.argv.index("--") + 1:]:
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # "carbine", or "helmet_f_desert".
    who, style, title = "m", "standard", "gun_" + name
    if name.startswith("helmet_"):
        _, who, style = name.split("_")
        clay, title, faces = helmet.helmet(who, style), name, 7000
    else:
        clay, faces = arms.GUNS[name](), 3000 if name in ("knife", "grenade") else 6500
    ob = bpy.data.objects.new(title, bake.light_mesh(clay, faces))
    bpy.context.scene.collection.objects.link(ob)
    bake.unwrap([ob], (1.0,), .003)
    bake.textures(title, [ob], [clay], lambda m, c: look.paint(m, c.mats, who, style), 1024)
    bake.export(title)
    print("BUILT %s %s cells %.0fs" % (title, clay.d.size, time.time() - t0))
