"""Hard-surface kit for the comic models. Game space: x = the mech's left, y = up, z = front.

Every vertex carries what the shaders need, so no model needs a texture:
  COLOR.rgb  albedo (gamma encoded)   COLOR.a  baked ambient occlusion
  UV.x       part index (enemies) or chunk kind (houses)
  UV.y       surface class: see CLS   (houses: + centre z in UV2/UV, see houses.py)
"""
import math
import random

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

CLS = {"paint": 0, "metal": 1, "dark": 2, "glow": 3, "accent": 4, "hazard": 5,
       # Only for grounds.py, which turns them into the surfaces of ruin.gdshader.
       "concrete": 6, "wood": 7, "ribbed": 8, "rust": 9, "fixed": 10}
INK = (0.055, 0.05, 0.05)
STEEL = (0.47, 0.46, 0.45)
GUN = (0.27, 0.27, 0.285)
DARK = (0.13, 0.13, 0.14)


def shade(c, f):
    return tuple(min(1.0, max(0.0, v * f)) for v in c)


class Mesh:
    """Collects faces of many small bevelled solids."""

    def __init__(self, seed=1):
        self.verts, self.faces = [], []  # faces: (indices, colour, class, part)
        self.rng = random.Random(seed)
        self.part = 0
        self.mirror = False

    # -- solids -----------------------------------------------------------------------------
    def add(self, bm, cls, col, bevel=0.0, panel=0.0, edge=1.42, origin=(0, 0, 0), rot=(0, 0, 0)):
        bm.normal_update()
        lay = bm.faces.layers.int.new("tag")
        if bevel > 0:
            hard = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.5]
            out = bmesh.ops.bevel(bm, geom=hard, offset=bevel, segments=1, profile=0.5, affect="EDGES", clamp_overlap=True)
            for f in out["faces"]:
                f[lay] = 1
        if panel > 0:
            big = [f for f in bm.faces if f[lay] == 0 and len(f.verts) <= 8 and f.calc_area() > panel * panel * 16]
            for f in big:
                bmesh.ops.inset_individual(bm, faces=[f], thickness=panel, depth=0.0, use_even_offset=True)
                ring = bmesh.ops.inset_individual(bm, faces=[f], thickness=panel * 0.32, depth=-panel * 0.2, use_even_offset=True)
                for r in ring["faces"]:
                    r[lay] = 2
        m = Matrix.Translation(origin) @ Euler([math.radians(a) for a in rot], "XYZ").to_matrix().to_4x4()
        tone = self.rng.uniform(0.92, 1.07)
        sides = (1, -1) if self.mirror else (1,)
        for side in sides:
            base = len(self.verts)
            bm.verts.index_update()
            for v in bm.verts:
                p = m @ v.co
                self.verts.append(Vector((p.x * side, p.y, p.z)))
            for f in bm.faces:
                idx = [base + v.index for v in f.verts]
                if side < 0:
                    idx.reverse()
                c = shade(col, tone)
                k = CLS[cls]
                if f[lay] == 1 and cls != "glow":
                    c = shade(col, edge)
                elif f[lay] == 2:
                    c, k = INK, 2
                part = self.part + (1 if side < 0 and self.part else 0)
                self.faces.append((idx, c, k, part))
        bm.free()

    def hull(self, pts, cls="paint", col=(1, 1, 1), bevel=0.014, panel=0.0, **kw):
        bm = bmesh.new()
        for p in pts:
            bm.verts.new(p)
        bmesh.ops.convex_hull(bm, input=bm.verts)
        bmesh.ops.dissolve_limit(bm, angle_limit=0.03, verts=bm.verts, edges=bm.edges)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self.add(bm, cls, col, bevel, panel, **kw)

    def box(self, c, s, cls="paint", col=(1, 1, 1), bevel=0.012, panel=0.0, taper=(1, 1), shift=(0, 0), **kw):
        """taper/shift act on the top face (x, z)."""
        x, y, z = s[0] / 2, s[1] / 2, s[2] / 2
        pts = [(a * x, -y, b * z) for a in (-1, 1) for b in (-1, 1)]
        pts += [(a * x * taper[0] + shift[0], y, b * z * taper[1] + shift[1]) for a in (-1, 1) for b in (-1, 1)]
        self.hull(pts, cls, col, bevel, panel, origin=c, **kw)

    def cyl(self, a, b, r0, r1=None, n=10, cls="metal", col=STEEL, bevel=0.0, hole=0.0):
        a, b = Vector(a), Vector(b)
        r1 = r0 if r1 is None else r1
        d = b - a
        q = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
        bm = bmesh.new()
        rings = []
        for z, r in ((0, r0), (d.length, r1)):
            rings.append([bm.verts.new((math.cos(math.tau * (i + 0.5) / n) * r, math.sin(math.tau * (i + 0.5) / n) * r, z)) for i in range(n)])
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i]))
        bm.faces.new(list(reversed(rings[0])))
        cap = bm.faces.new(rings[1])
        lay_hole = None
        if hole > 0:
            bmesh.ops.inset_individual(bm, faces=[cap], thickness=r1 * (1 - hole), depth=0.0)
            res = bmesh.ops.extrude_discrete_faces(bm, faces=[cap])
            lay_hole = res["faces"][0]
            bmesh.ops.translate(bm, verts=lay_hole.verts, vec=(0, 0, -min(d.length * 0.4, r1 * 1.6)))
        bmesh.ops.transform(bm, matrix=Matrix.Translation(a) @ q, verts=bm.verts)
        self.add(bm, cls, col, bevel)
        if hole > 0:
            # The bore is ink black.
            tip = a + d.normalized() * (d.length - 0.0015)
            count = len(self.faces)
            for i in range(count - (n * 3 + 2) * (2 if self.mirror else 1), count):
                idx, c, k, p = self.faces[i]
                mid = sum((self.verts[j] for j in idx), Vector()) / len(idx)
                m2 = Vector((abs(mid.x) if self.mirror and tip.x > 0 else mid.x, mid.y, mid.z))
                axis = d.normalized()
                off = (m2 - a) - axis * (m2 - a).dot(axis)
                if off.length < r1 * hole * 1.001 and (m2 - a).dot(axis) > d.length * 0.3 and (m2 - a).dot(axis) < d.length - 0.0001:
                    self.faces[i] = (idx, INK, 2, p)

    def ball(self, c, r, cls="metal", col=STEEL, sub=1, squash=(1, 1, 1)):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
        for v in bm.verts:
            v.co = Vector((v.co.x * squash[0], v.co.y * squash[1], v.co.z * squash[2]))
        self.add(bm, cls, col, origin=c)

    def tube(self, pts, r, n=6, cls="dark", col=DARK):
        for a, b in zip(pts, pts[1:]):
            self.cyl(a, b, r, r, n, cls, col)

    def bolts(self, pts, r=0.012, axis=(0, 1, 0), col=(0.62, 0.6, 0.57)):
        for p in pts:
            q = Vector(p) + Vector(axis) * r * 0.9
            self.cyl(Vector(p) - Vector(axis) * r, q, r, r * 0.8, 6, "metal", col)

    def spike(self, c, d, r=0.035, col=(0.56, 0.52, 0.48)):
        self.cyl(c, Vector(c) + Vector(d), r, 0.002, 6, "metal", col)

    # -- output -----------------------------------------------------------------------------
    def build(self, name, collection=None, extra=None):
        me = bpy.data.meshes.new(name)
        me.from_pydata([(v.x, -v.z, v.y) for v in self.verts], [], [f[0] for f in self.faces])
        me.validate(verbose=False)
        col = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        uv = me.uv_layers.new(name="UVMap")
        uv2 = me.uv_layers.new(name="UV2") if extra else None
        for poly, (idx, c, k, part) in zip(me.polygons, self.faces):
            for li in poly.loop_indices:
                col.data[li].color = (*c, 1.0)
                if extra:
                    a = extra(part, k)
                    uv.data[li].uv = (a[0], 1.0 - a[1])
                    uv2.data[li].uv = (a[2], 1.0 - a[3])
                else:
                    uv.data[li].uv = (part, 1.0 - k)
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(34))
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def ankle(parts, n, foot, at):
    """Registers a foot modelled in the space of the shin as its own part that turns at the ankle."""
    foot.verts = [v - Vector(at) for v in foot.verts]
    parts["foot_" + n] = (foot, "shin_" + n, at)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.cycles.device = "CPU"
    sc.world = bpy.data.worlds.new("w")


def bake_ao(objects, distance=0.5, ground=True, strength=1.0):
    """Ambient occlusion per corner, stored in the alpha of "Col"."""
    sc = bpy.context.scene
    sc.world.light_settings.distance = distance
    plane = None
    if ground:
        me = bpy.data.meshes.new("ground")
        me.from_pydata([(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)], [], [(0, 1, 2, 3)])
        plane = bpy.data.objects.new("ground", me)
        sc.collection.objects.link(plane)
    mat = bpy.data.materials.new("bake")
    for ob in objects:
        ob.data.materials.clear()
        ob.data.materials.append(mat)
        ob.data.color_attributes.new("AO", "FLOAT_COLOR", "CORNER")
        ob.data.color_attributes.active_color = ob.data.color_attributes["AO"]
    for ob in objects:
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
        ao, col = ob.data.color_attributes["AO"], ob.data.color_attributes["Col"]
        for i in range(len(col.data)):
            c = col.data[i].color
            v = min(1.0, ao.data[i].color[0]) ** 0.7
            col.data[i].color = (c[0], c[1], c[2], 1.0 - (1.0 - v) * strength)
        ob.data.color_attributes.remove(ob.data.color_attributes["AO"])
        ob.data.color_attributes.active_color = ob.data.color_attributes["Col"]
        ob.data.color_attributes.render_color_index = 0
        ob.data.materials.clear()
    if plane:
        bpy.data.objects.remove(plane)


def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_materials="NONE",
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_normals=True, export_tangents=False, export_animations=False)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH")
    print("EXPORT", path.replace("\\", "/").split("/")[-1], "tris", tris)
