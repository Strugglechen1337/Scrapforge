"""blender -b --factory-startup -P tools/blender/sculpt/build_bosses.py -- goliath apocalypse ...

The bosses of tools/blender/concept, poured into clay in the steel of the swarm. Part names and hierarchy
stay, scripts/enemy_swarm_3d.gd animates them."""
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(os.path.dirname(HERE), "concept")]
import bpy
import numpy as np

import bake
import kit
import look
import recast
import enemies
import titans
from wear import PAINT, coat_zones, weather

enemies.Mesh = titans.Mesh = recast.Cast
FACES = {"torso": 11000, "body": 700, "arm": 3200, "gun": 2200, "rail": 3600, "claw": 2600, "barrels": 1500, "saw": 1300, "hatch": 900, "turret": 1100, "pad": 2200, "thigh": 1600, "shin": 2800, "leg": 3000}
VOXEL = {"torso": .0078, "rail": .0068}
HOSE = (.30, .24, .20)
STEEL, GUN = kit.STEEL, kit.GUN


def hoses(m, *runs):
    m.mirror = True
    for r, *pts in runs:
        m.tube(pts, r, 8, "metal", HOSE)
    m.mirror = False


def dress(name, P):
    """Rivets, hoses and vents the plain models lack."""
    t = P["torso"][0]
    t.mirror = False
    wide = {"goliath": .62, "apocalypse": .66, "void_reaper": .50, "hellbringer": .56, "iron_swarm": .66}[name]
    for s in (-1, 1):
        t.rivets((s * .18, .95, .2), (s * wide, .95, .2), 6, (0, .25, 1), .020)
        t.rivets((s * wide * .5, .9, .30), (s * wide * .5, .9, -.30), 6, (0, 1, 0), .020)
        t.rivets((s * .2, .55, .1), (s * wide * .8, .55, .1), 5, (0, -.1, 1), .018)
    t.vent((0, .85, -.10), (0, 0, -1), (0, 1, 0), .50, .30, 6, "amber")
    hoses(t, (.040, (.18, .16, .26), (.32, .10, .34), (.40, .30, .36), (.34, .46, .30)), (.034, (.14, .10, -.22), (.30, .06, -.34), (.38, .32, -.42), (.30, .55, -.40)))
    for part, (m, _, _) in P.items():
        m.mirror = False
        if part.startswith(("thigh", "arm")):
            low = -.52
            for x in (-.055, .055):
                m.cyl((x, -.04, -.20), (x, -.30, -.21), .036, None, 12, "metal", GUN)
                m.cyl((x, -.28, -.21), (x, low, -.16), .020, None, 10, "metal", (.74, .74, .72))
        elif part.startswith("shin"):
            for s in (-1, 1):
                m.rivets((s * .10, -.30, 0), (s * .10, -.72, 0), 4, (s * .2, 0, 1), .018)
        elif part.startswith("pad"):
            s = 1 if part.endswith("l") else -1
            m.rivets((s * .10, .05, -.2), (s * .10, .05, .2), 5, (s, .8, 0), .020)
    return P


BUILD = {"goliath": enemies.goliath, "apocalypse": enemies.apocalypse, "void_reaper": titans.void_reaper, "hellbringer": titans.hellbringer, "iron_swarm": titans.iron_swarm}


def painter(high):
    def paint(m, clay):
        names = clay.mats
        col, mask = look.paint(m, names, "m", "standard", .5, PAINT)
        share = lambda *q: sum((m["mat"][:, names.index(n)] for n in q if n in names), np.zeros(len(col), np.float32))
        x, y, z = m["pts"].T
        weather(m, col, mask, share, x * .55, (y + high) * .55, z * .55)
        return (col, mask, coat_zones(m, col, share, 6, x, y, z))
    return paint


def main():
    for name in sys.argv[sys.argv.index("--") + 1:]:
        t0 = time.time()
        bpy.ops.wm.read_factory_settings(use_empty=True)
        P = dress(name, BUILD[name]())
        objects, clays, painters = {}, [], []
        for part, (cast, parent, at) in P.items():
            kind = part.split("_")[0]
            clay = cast.pour(VOXEL.get(kind, .0062))
            ob = bpy.data.objects.new(part, bake.light_mesh(clay, FACES[kind], swell=.010))
            bpy.context.scene.collection.objects.link(ob)
            objects[part] = ob
            clays.append(clay)
            high, up = at[1], parent
            while up:
                high += P[up][2][1]
                up = P[up][1]
            painters.append(painter(high))
        print("CAST %s %.0fs" % (name, time.time() - t0))
        parts = list(objects)
        bake.unwrap([objects[p] for p in parts], [1.0] * len(parts), .0014)
        by_clay = {id(c): p for c, p in zip(clays, painters)}
        bake.textures("boss_" + name, [objects[p] for p in parts], clays, lambda m, c: by_clay[id(c)](m, c), 2048)
        for part, (cast, parent, at) in P.items():
            if parent:
                objects[part].parent = objects[parent]
            objects[part].location = (at[0], -at[2], at[1])
        bake.export("boss_" + name)
        print("BUILT %s %d triangles %.0fs" % (name, sum(len(o.data.polygons) for o in objects.values()), time.time() - t0))


main()
