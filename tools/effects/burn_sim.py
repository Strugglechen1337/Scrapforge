"""Real flames and smoke: Blender's gas solver runs a fire, this script keeps its density, flame and heat.

    blender --background --python tools/effects/burn_sim.py -- <fire|smoke|jet> <folder> [resolution] [frames]

Writes one .npz per frame, projected later by burn_book.py.
"""
import math
import os
import random
import sys

import bpy
import numpy as np

WHAT, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
REST = sys.argv[sys.argv.index("--") + 3:]
RES = int(REST[0]) if REST else 112
FRAMES = int(REST[1]) if len(REST) > 1 else 110
WARM = {"fire": 34, "smoke": 60, "jet": 26}[WHAT]

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 30
scene.frame_start = 1
scene.frame_end = WARM + FRAMES
random.seed({"fire": 7, "smoke": 3, "jet": 5}[WHAT])

size = {"fire": (1.9, 1.9, 2.5), "smoke": (2.4, 2.4, 4.0), "jet": (3.4, 1.6, 1.8)}[WHAT]
# The jet shoots along x out of the left wall, a little above the middle of nowhere.
bpy.ops.mesh.primitive_cube_add(size=1.0, location=(size[0] / 2 if WHAT == "jet" else 0, 0, size[2] / 2))
domain = bpy.context.object
domain.scale = size
bpy.ops.object.transform_apply(scale=True)
domain.modifiers.new("Fluid", "FLUID").fluid_type = "DOMAIN"
d = domain.modifiers["Fluid"].domain_settings
d.domain_type = "GAS"
d.resolution_max = RES
d.use_adaptive_domain = False
d.cache_type = "REPLAY"
d.cache_directory = os.path.join(OUT, "cache_" + WHAT)
d.cache_frame_start = 1
d.cache_frame_end = scene.frame_end
for side in ("front", "back", "left", "right", "top"):
    setattr(d, "use_collision_border_" + side, False)
d.use_collision_border_bottom = WHAT != "jet"
if WHAT == "fire":
    d.alpha, d.beta = 0.4, 1.5
    d.vorticity = 0.10
    d.burning_rate = float(os.environ.get("BURN", "0.36"))
    d.flame_smoke = 0.7
    d.flame_vorticity = float(os.environ.get("CURL", "0.45"))
    d.flame_ignition, d.flame_max_temp = 1.4, 3.0
    d.use_dissolve_smoke, d.dissolve_speed = True, 26
    d.time_scale = 0.85
elif WHAT == "jet":
    d.alpha, d.beta = 0.2, 0.7
    d.vorticity = 0.15
    d.burning_rate = 0.40
    d.flame_smoke = 0.8
    d.flame_vorticity = 0.6
    d.flame_ignition, d.flame_max_temp = 1.4, 2.6
    d.use_dissolve_smoke, d.dissolve_speed = True, 12
    d.timesteps_max = 6
    d.time_scale = 1.0
else:
    d.alpha, d.beta = float(os.environ.get("LIFT", "2.2")), 3.0
    d.vorticity = float(os.environ.get("CURL", "0.11"))
    d.use_dissolve_smoke, d.dissolve_speed = True, 170
    d.time_scale = 1.0

# Several small sources that breathe and wander: tongues instead of one candle.
spots = [(0.0, 0.05, 0.20), (-0.34, 0.12, 0.13), (0.33, -0.10, 0.14), (0.14, 0.30, 0.11), (-0.16, -0.26, 0.12), (0.52, 0.16, 0.08), (-0.55, -0.08, 0.08)] if WHAT == "fire" else [(0.0, 0.0, 0.26), (0.20, 0.12, 0.16), (-0.18, -0.10, 0.17)]
HEIGHT = 0.10
if WHAT == "jet":
    spots, HEIGHT = [(0.16, 0.0, 0.10)], 0.80
for k, (x, y, r) in enumerate(spots):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=(x, y, HEIGHT), segments=20, ring_count=10)
    ball = bpy.context.object
    if WHAT != "jet":
        ball.scale.z = 0.35
    ball.modifiers.new("Fluid", "FLUID").fluid_type = "FLOW"
    f = ball.modifiers["Fluid"].flow_settings
    f.flow_behavior = "INFLOW"
    f.flow_type = "SMOKE" if WHAT == "smoke" else "FIRE"
    f.surface_distance = 0.4
    f.use_initial_velocity = True
    f.velocity_coord = (float(os.environ.get("PUSH", "19")), 0, 0) if WHAT == "jet" else (0, 0, 0.35)
    if WHAT != "smoke":
        f.temperature = 2.0
    else:
        f.temperature, f.density = 1.6, 1.0
    for frame in range(1, scene.frame_end + 1, 5):
        if WHAT == "jet":
            f.fuel_amount = random.uniform(0.9, 1.6)
            f.keyframe_insert("fuel_amount", frame=frame)
            f.velocity_coord = (f.velocity_coord[0], random.uniform(-0.9, 0.9), random.uniform(-0.8, 0.8))
            f.keyframe_insert("velocity_coord", frame=frame)
            continue
        if WHAT == "fire":
            f.fuel_amount = random.uniform(0.15, 1.5)
            f.keyframe_insert("fuel_amount", frame=frame)
        else:
            f.density = random.uniform(0.55, 1.35)
            f.keyframe_insert("density", frame=frame)
        ball.location = (x + random.uniform(-0.09, 0.09), y + random.uniform(-0.09, 0.09), HEIGHT)
        ball.keyframe_insert("location", frame=frame)

for frame in range(1, scene.frame_end + 1):
    scene.frame_set(frame)
    if frame <= WARM:
        continue
    now = domain.evaluated_get(bpy.context.evaluated_depsgraph_get()).modifiers["Fluid"].domain_settings
    nx, ny, nz = now.domain_resolution
    take = lambda name: np.array(getattr(now, name)[:], dtype=np.float32).reshape(nz, ny, nx)
    np.savez(os.path.join(OUT, "%s_%03d.npz" % (WHAT, frame - WARM - 1)), density=take("density_grid").astype(np.float16), flame=take("flame_grid").astype(np.float16), heat=take("temperature_grid").astype(np.float16))
    if frame % 20 == 0:
        print("FRAME", frame, nx, ny, nz, float(take("density_grid").max()), float(take("flame_grid").max()), float(take("temperature_grid").max()), flush=True)
