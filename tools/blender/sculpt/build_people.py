"""blender -b --factory-startup -P tools/blender/sculpt/build_people.py -- m standard"""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np

import bake
import faces
import look
import people
from clay import vec

BONES = {"pelvis": ("hips", None), "chest": ("waist", "pelvis"), "head": ("neck", "chest")}
for s in "lr":
    BONES.update({"upper_arm_" + s: ("shoulder", "chest"), "forearm_" + s: ("elbow", "upper_arm_" + s), "hand_" + s: ("wrist", "forearm_" + s),
                  "thigh_" + s: ("hip", "pelvis"), "shin_" + s: ("knee", "thigh_" + s), "foot_" + s: ("ankle", "shin_" + s)})


def ramp(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def rig(who):
    J = people.JOINTS[who]
    places = {"hips": (0, J["hip"][1], 0), "waist": (0, 1.09, 0), "neck": J["neck"]}
    out = {}
    for name, (joint, parent) in BONES.items():
        p = places.get(joint) or J[joint]
        out[name] = ((-p[0] if name.endswith("_r") else p[0], p[1], p[2]), parent)
    return out


def weights(who, p, share, is_head):
    """How much each vertex follows each bone."""
    J = {k: vec(v) for k, v in people.JOINTS[who].items()}
    names = list(BONES)
    w = np.zeros((len(p), len(names)), np.float32)
    at = names.index
    if is_head:
        up = ramp(p[:, 1], J["neck"][1] - .005, J["neck"][1] + .075)
        w[:, at("head")], w[:, at("chest")] = up, 1 - up
        return names, w
    plate = share("plate") + share("metal") + share("sign_yellow") + share("sign_black")
    chest = ramp(p[:, 1], 1.02, 1.17)
    rest = np.ones(len(p), np.float32)
    for s, i in (("l", 1), ("r", -1)):
        q = p * vec((i, 1, 1))
        sh, el, wr, hip, knee, ankle = (J[n] for n in ("shoulder", "elbow", "wrist", "hip", "knee", "ankle"))

        def along(a, b):
            d = (b - a) / np.linalg.norm(b - a)
            t = (q - a) @ d
            return t, np.linalg.norm(q - a - t[:, None] * d, axis=1)
        t, off = along(sh, el)
        # The sleeve: everything beyond a slanted plane through the armpit.
        arm = ramp(t + (q[:, 0] - sh[0]) * .35, -.045, .070) * ramp(q[:, 0], .10, .17) * (off < .19)
        t2, off2 = along(el, wr)
        arm = np.where((q[:, 0] > sh[0] + .06) & (t > .10), 1.0, arm)
        guard = (plate > .4) & (off < .17) & (t > -.10) & (q[:, 0] > .145) & (q[:, 1] > sh[1] - .16) & (q[:, 2] < .10)
        arm = np.where(guard, .85, arm)
        # Neither the backpack nor what hangs on the thigh belongs to the arm.
        arm = arm * ramp(q[:, 2], -.140, -.108)
        arm = np.where((t2 > .03) & (off2 > .115), 0.0, arm)
        arm = np.where(share("holster") + share("holster2") > .1, 0.0, arm)
        low = ramp(t2, -.045, .045)
        hand = ramp((q - wr) @ ((J["hand"] - wr) / np.linalg.norm(J["hand"] - wr)), -.018, .022)
        w[:, at("upper_arm_" + s)] = arm * (1 - low)
        w[:, at("forearm_" + s)] = arm * low * (1 - hand)
        w[:, at("hand_" + s)] = arm * low * hand
        rest = rest - arm
        # The leg: below a plane that rises to the outside.
        mine = (q[:, 0] > 0) & (p[:, 1] < 1.0) & (arm < .5)
        line = hip[1] - .045 + .35 * (q[:, 0] - hip[0])
        leg = mine * (1 - ramp(q[:, 1], line - .075, line + .050))
        leg = np.where(mine & (share("holster") + share("holster2") > .3), 1.0, leg)
        inner = np.clip(q[:, 0] / .022, 0, 1) if True else 1
        leg = leg * (.5 + .5 * inner)
        bend = 1 - ramp(q[:, 1], knee[1] - .055, knee[1] + .055)
        pad = (share("rubber") + share("plate") + share("stripes") > .4) & (np.abs(q[:, 1] - knee[1]) < .11) & (q[:, 2] > .04)
        bend = np.where(pad, .5, bend)
        foot = 1 - ramp(q[:, 1], ankle[1] + .005, ankle[1] + .060)
        w[:, at("thigh_" + s)] = leg * (1 - bend)
        w[:, at("shin_" + s)] = leg * bend * (1 - foot)
        w[:, at("foot_" + s)] = leg * bend * foot
        rest = rest - leg
    rest = np.clip(rest, 0, 1)
    w[:, at("chest")] += rest * chest
    w[:, at("pelvis")] += rest * (1 - chest)
    return names, w / w.sum(1, keepdims=True)


def build(who, style, size=2048):
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # With HEAD_ONLY for trying out faces.
    alone = bool(os.environ.get("HEAD_ONLY"))
    clays = [faces.head(who, style)] + ([] if alone else [people.body(who, style)])
    print("SCULPTED %.0fs" % (time.time() - t0))
    objects = []
    for name, clay, count in zip(("head", "body"), clays, (16000, 24000)):
        ob = bpy.data.objects.new(name, bake.light_mesh(clay, count))
        bpy.context.scene.collection.objects.link(ob)
        objects.append(ob)
    print("REDUCED %.0fs" % (time.time() - t0))
    bake.unwrap(objects, (2.1, 1.0), .0016, clays)
    print("UNWRAPPED %.0fs" % (time.time() - t0))
    name = "pilot_%s_%s" % (who, style)
    bake.textures(name, objects, clays, lambda m, clay: look.paint(m, clay.mats, who, style), size, lambda m, clay: look.relief(m, clay.mats, who, style))
    print("PAINTED %.0fs" % (time.time() - t0))
    skeleton = bake.bones(rig(who))
    for ob, clay, is_head in zip(objects, clays, (True, False)):
        p = bake.places(ob)
        blend = clay.blend(p - clay.normal(p) * clay.h * .5)
        share = lambda q: blend[:, clay.mats.index(q)] if q in clay.mats else np.zeros(len(p), np.float32)
        names, w = weights(who, p, share, is_head)
        bake.bind(ob, skeleton, names, w)
    bake.export(name)
    print("BUILT %s %d triangles %.0fs" % (name, sum(len(o.data.polygons) for o in objects), time.time() - t0))


args = sys.argv[sys.argv.index("--") + 1:]
os.makedirs(bake.OUT, exist_ok=True)
build(args[0], args[1], int(os.environ.get("SKIN", 2048)))
