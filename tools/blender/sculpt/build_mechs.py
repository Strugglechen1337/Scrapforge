"""blender -b --factory-startup -P tools/blender/sculpt/build_mechs.py -- colossus ...

Part names and hierarchy are the ones scripts/robot_3d.gd animates. The paint is baked in plain grey:
scripts/sculpt_mech.gdshader puts the colours of the chosen livery over it."""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np

import bake
import look
import recast
import legends
import mechs
import squad

BUILD = {
    "colossus": lambda: mechs.mech(style="colossus"), "vanguard": squad.scout, "assault": squad.assault,
    "bastion_mech": squad.juggernaut, "artillery": squad.artillery,
}
BUILD.update(legends.BUILD)
# Size of the fists. The artillery carries its guns in cradles.
HANDS = {"colossus": 1.12, "salvaged": 1.06, "vanguard": .70, "assault": .96, "bastion_mech": 1.24, "prototype": .96, "titan": 1.24}
# Parts whose two sides differ.
UNLIKE = {"vanguard": ["forearm"], "bastion_mech": ["forearm"]}
FACES = {"torso": 13000, "head": 5000, "shoulder": 2600, "upper_arm": 1300, "forearm": 4200, "thigh": 2200, "shin": 2500, "foot": 2300}
VOXEL = {"torso": .0056, "head": .0030, "gun": .0046}
GREY = (.62, .62, .62)
PAINT = {
    "paint": (GREY, "painted"), "paint_hi": ((.655, .655, .655), "painted"), "paint_lo": ((.57, .57, .57), "painted"), "paint2": (GREY, "painted"),
    "accent": ((.66, .66, .66), "painted"), "caution": ((.66, .66, .66), "painted"), "chrome": ((.68, .68, .66), "metal"), "hose": ((.27, .21, .175), "leather"),
    "copper": ((.27, .185, .14), "metal"), "net": ((.43, .37, .24), "cloth"), "net2": ((.235, .265, .165), "cloth"),
}


def painter(m, clay):
    names = clay.mats
    col, mask = look.paint(m, names, "m", "standard", .5, PAINT)
    share = lambda *q: sum((m["mat"][:, names.index(n)] for n in q if n in names), np.zeros(len(col), np.float32))
    x, y, z = m["pts"].T
    wave = (x + y + z * .6) * 11
    black = share("caution") * (np.abs(wave - np.floor(wave) - .5) < .25)
    bare = m["bare"]
    cover = share("paint", "paint_hi", "paint_lo", "paint2", "accent", "caution") * (1 - bare)
    col = np.where((black > .5)[:, None] & (bare < .5)[:, None], np.array((.085, .083, .08)), col)
    cover = np.where(black > .5, 0, cover)
    return col, mask, np.stack([cover, share("paint2"), share("accent", "caution")], 1)


for name in sys.argv[sys.argv.index("--") + 1:]:
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    P = BUILD[name]()
    if name in HANDS:
        recast.rearm(P, HANDS[name], name in ("bastion_mech", "titan"))
    objects, clays, twins = {}, [], []
    for part, (cast, parent, at) in P.items():
        kind = part[:-2] if part[-2:] in ("_l", "_r") else part
        if part.endswith("_r") and kind not in UNLIKE.get(name, []) and kind + "_l" in P and kind != "gun":
            twins.append(part)
            continue
        cast.second = kind in ("foot", "upper_arm")
        clay = cast.pour(VOXEL.get(kind, .0042))
        ob = bpy.data.objects.new(part, bake.light_mesh(clay, FACES.get("gun" if kind == "gun" else kind, 3600)))
        bpy.context.scene.collection.objects.link(ob)
        objects[part] = ob
        clays.append(clay)
    print("CAST %s %.0fs" % (name, time.time() - t0))
    parts = list(objects)
    bake.unwrap([objects[p] for p in parts], [1.0] * len(parts), .0014)
    bake.textures("mech_" + name, [objects[p] for p in parts], clays, painter, 2048)
    for part in twins:
        me = objects[part[:-2] + "_l"].data.copy()
        co = np.empty(len(me.vertices) * 3, np.float32)
        me.vertices.foreach_get("co", co)
        co[0::3] *= -1
        me.vertices.foreach_set("co", co)
        me.flip_normals()
        me.shade_smooth()
        objects[part] = bpy.data.objects.new(part, me)
        bpy.context.scene.collection.objects.link(objects[part])
    for part, (cast, parent, at) in P.items():
        if parent:
            objects[part].parent = objects[parent]
        objects[part].location = (at[0], -at[2], at[1])
    bake.export("mech_" + name)
    print("BUILT %s %d triangles %.0fs" % (name, sum(len(o.data.polygons) for o in objects.values()), time.time() - t0))
