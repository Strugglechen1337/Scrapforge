"""Builds every model of the comic look:
  blender -b --factory-startup -P tools/blender/concept/build.py -- <group> [<group> ...]
Groups: swarm bosses titans parts loot mechs squad weapons arsenal gadgets rounds city grounds hangar camp fort stations modes mechkit sites noise"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import arsenal
import base
import enemies
import gadgets
import grounds
import hangar
import houses
import mechkit
import mechs
import modes
import parts
import rounds
import sites
import squad
import titans
import numpy as np
from kit import *

OUT = os.path.normpath(os.path.join(HERE, "../../../assets/comic"))


def single(name, mesh, **ao):
    reset()
    ob = mesh.finish(name) if isinstance(mesh, houses.House) else mesh.build(name)
    bake_ao([ob], **ao)
    export(os.path.join(OUT, name + ".glb"))


def rig(name, parts, **ao):
    reset()
    obs, world = {}, {}
    for key, (mesh, parent, at) in parts.items():
        obs[key] = mesh.build(key)
        world[key] = Vector(at) + (world[parent] if parent else Vector())
    for key, ob in obs.items():
        w = world[key]
        ob.location = (w.x, -w.z, w.y)
    bpy.context.view_layer.update()
    bake_ao(list(obs.values()), **ao)
    for key, (_, parent, at) in parts.items():
        if parent:
            obs[key].parent = obs[parent]
            obs[key].location = (at[0], -at[2], at[1])
    export(os.path.join(OUT, name + ".glb"))


def noise():
    """grunge.png, tileable: R cloudy value, G brush strokes, B scratches and chips, A fine grain."""
    n = 512
    rng = np.random.default_rng(7)
    f = np.fft.fftfreq(n) * n
    fx, fy = np.meshgrid(f, f)

    def layer(ax, ay, power):
        k = np.sqrt((fx * ax) ** 2 + (fy * ay) ** 2)
        k[0, 0] = 1
        spec = np.fft.fft2(rng.normal(size=(n, n))) * np.where(k < 3, 0, k ** -power)
        v = np.real(np.fft.ifft2(spec))
        rank = np.argsort(np.argsort(v.ravel())).reshape(n, n) / (n * n - 1)
        return rank
    clouds = layer(1, 1, 1.7)
    strokes = layer(.35, 2.4, 1.5)
    scratch = np.clip((layer(.12, 3.0, 1.2) - .93) * 14, 0, 1) * (layer(1, 1, 1.4) > .5)
    chips = np.clip((layer(1, 1, 1.05) - .9) * 12, 0, 1)
    grain = layer(1, 1, .6)
    px = np.stack([clouds, strokes, np.maximum(scratch, chips), grain], -1).astype(np.float32)
    im = bpy.data.images.new("grunge", n, n, alpha=True)
    im.colorspace_settings.name = "Non-Color"
    im.alpha_mode = "CHANNEL_PACKED"
    im.pixels.foreach_set(px.ravel())
    im.filepath_raw = os.path.join(OUT, "grunge.png")
    im.file_format = "PNG"
    im.save()


def main():
    os.makedirs(OUT, exist_ok=True)
    groups = sys.argv[sys.argv.index("--") + 1:]
    if "noise" in groups:
        noise()
    if "swarm" in groups:
        for name, mesh in (("crawler", enemies.crawler()), ("hopper", enemies.hopper()), ("bearer", enemies.hopper(True)), ("drone", enemies.drone()), ("scorcher", enemies.scorcher()), ("quadcannon", enemies.quadcannon()), ("mortar", enemies.mortar()), ("beast", enemies.beast()), ("bomb", enemies.bomb())):
            single(name, mesh, distance=.45, ground=name not in ("bomb", "drone"), strength=.9)
    if "bosses" in groups:
        rig("goliath", enemies.goliath(), distance=.8)
        rig("apocalypse", enemies.apocalypse(), distance=.8)
    if "titans" in groups:
        for name in ("void_reaper", "hellbringer", "iron_swarm"):
            rig(name, getattr(titans, name)(), distance=.7)
    if "arsenal" in groups:
        for name, model in (("autocannon", "autocannon"), ("railgun", "railgun"), ("siege_mortar", "mortar")):
            single(name, getattr(arsenal, model)(), distance=.2, ground=False, strength=.8)
    if "gadgets" in groups:
        for name, make in gadgets.ALL.items():
            single(name, make(), distance=.2, ground=False, strength=.8)
    if "rounds" in groups:
        for name, make in rounds.ALL.items():
            single(name, make(), distance=.15, ground=False, strength=.7)
    if "parts" in groups:
        for name in ("scout_drone", "scout_rotor", "shield_gen", "saw_arm", "saw_blade", "thruster", "radar_base", "radar_dish", "sensor", "cooler", "magnet", "armor", "armor_plate", "torn_cables"):
            single(name, getattr(parts, name)(), distance=.2, ground=False, strength=.8)
    if "cables" in groups:
        single("torn_cables", parts.torn_cables(), distance=.1, ground=False, strength=.8)
    if "loot" in groups:
        single("hauler", parts.hauler(), distance=.45, strength=.9)
        rig("loot_crate", parts.loot_crate(), distance=.3)
        for name in ("cargo", "crystal_big", "repair_kit", "nuke", "silo", "xp_shard", "xp_orb", "xp_core", "xp_ring"):
            single(name, getattr(parts, name)(), distance=.3)
    if "mechs" in groups:
        rig("mech_colossus", mechs.mech(), distance=.35)
    if "mechs" in groups or "squad" in groups:
        # The two older ids stay, they are stored in save files.
        for name, make in (("vanguard", squad.scout), ("assault", squad.assault), ("bastion_mech", squad.juggernaut), ("artillery", squad.artillery)):
            rig("mech_" + name, make(), distance=.35)
    if "weapons" in groups:
        for name in ("gatling_body", "gatling_barrels", "missile_pod", "laser", "flamer", "tesla", "flak", "crystal"):
            single(name, getattr(mechs, name)(), distance=.2, ground=False, strength=.8 if name != "crystal" else .3)
    if "city" in groups:
        for name, mesh in houses.all_houses().items():
            single(name, mesh, distance=.9)
    if "cars" in groups:
        single("jeep", houses.jeep(7, (.34, .36, .27)), distance=.5)
        single("bus", houses.bus(9, (.60, .57, .50), (.52, .27, .15)), distance=.5)
    if "wreckage" in groups:
        single("wreckage", houses.wreckage(12), distance=.3)
    if "city" in groups:
        single("rubble_a", houses.rubble(31), distance=.4)
        single("rubble_b", houses.rubble(35, 34, 1.6, houses.SAND), distance=.4)
        single("pipes", houses.pipes(41), distance=.8)
        single("pylon", houses.pylon(43), distance=.5)

    if "grounds" in groups:
        wanted = [g for g in groups if g in grounds.FIELD or g in grounds.EDGE]
        for name, make in {**grounds.FIELD, **grounds.EDGE}.items():
            if not wanted or name in wanted:
                single(name, make(), distance=.7, strength=.8 if name in grounds.FIELD else .5)
    if "hangar" in groups:
        for name in ("arm", "rail", "wall", "cabinet", "gantry", "deck", "tile", "truss", "catwalk", "bench", "chain", "grate"):
            single("hangar_" + name, getattr(hangar, name)(), distance=.6, ground=name not in ("gantry", "tile", "grate", "truss", "chain"))

    if "modes" in groups:
        wanted = [g for g in groups if g in modes.ALL]
        for name, make in modes.ALL.items():
            if not wanted or name in wanted:
                single(name, make(), distance=.5, strength=.9)

    if "sites" in groups:
        wanted = [g for g in groups if g in sites.FIELD or g in sites.EDGE]
        for name, make in {**sites.FIELD, **sites.EDGE}.items():
            if not wanted or name in wanted:
                single(name, make(), distance=.7, strength=.8 if name in sites.FIELD else .5)

    if "mechkit" in groups:
        wanted = [g for g in groups if g in mechkit.ALL]
        for name, make in mechkit.ALL.items():
            if not wanted or name in wanted:
                single(name, make(), distance=.2, ground=False, strength=.8)

    for group, names in (("camp", base.CAMP), ("fort", base.FORT), ("stations", base.STATIONS)):
        if group in groups:
            for name in names:
                single(name, getattr(base, name)(), distance=.6, ground=name.startswith(("camp_", "st_")) and "speed" not in name and name != "camp_ground")


main()
