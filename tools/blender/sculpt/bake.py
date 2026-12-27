"""Turns sculptures into game models: a light mesh whose textures are read straight from the clay.

Every texel looks up its place on the light mesh, moves onto the surface of the sculpture and takes
colour, relief and shading from there. No rays, no cage, nothing to miss."""
import os

import bpy
import numpy as np

OUT = os.environ.get("SCULPT_OUT") or os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "sculpt")


def light_mesh(clay, faces, smooth=0, swell=0.0):
    """The skin of the clay, reduced to about `faces` triangles. `swell`: joints narrower than twice this
    are closed first. A mesh full of tiny tunnels cannot be reduced; the relief shows them anyway."""
    if swell:
        clay.d -= swell
    pts, tris, quads = clay.surface()
    if swell:
        clay.d += swell
    me = bpy.data.meshes.new("raw")
    count = len(tris) + len(quads)
    loops = np.concatenate([tris.ravel(), quads.ravel()]).astype(np.int32)
    starts = np.concatenate([np.arange(len(tris)) * 3, len(tris) * 3 + np.arange(len(quads)) * 4]).astype(np.int32)
    me.vertices.add(len(pts))
    me.vertices.foreach_set("co", np.stack([pts[:, 0], -pts[:, 2], pts[:, 1]], 1).ravel())
    me.loops.add(len(loops))
    me.loops.foreach_set("vertex_index", loops)
    me.polygons.add(count)
    me.polygons.foreach_set("loop_start", starts)
    me.update(calc_edges=True)
    ob = bpy.data.objects.new("raw", me)
    bpy.context.scene.collection.objects.link(ob)
    mod = ob.modifiers.new("d", "DECIMATE")
    mod.ratio = min(1.0, faces / (len(tris) + 2 * len(quads)))
    mod.use_collapse_triangulate = True
    low = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    if swell:
        low = _whole(low)
        co = np.empty(len(low.vertices) * 3, np.float32)
        low.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3)
        q = clay.settle(np.stack([co[:, 0], co[:, 2], -co[:, 1]], 1), swell * 1.6)
        low.vertices.foreach_set("co", np.stack([q[:, 0], -q[:, 2], q[:, 1]], 1).ravel())
        low.update()
    # The skin has to face outwards.
    low.calc_loop_triangles()
    mid = np.array([sum((low.vertices[i].co for i in p.vertices), low.vertices[0].co * 0) / len(p.vertices) for p in list(low.polygons)[:200]])
    nor = np.array([p.normal for p in list(low.polygons)[:200]])
    q = np.stack([mid[:, 0], mid[:, 2], -mid[:, 1]], 1).astype(np.float32)
    g = clay.normal(clay.settle(q))
    if (np.stack([nor[:, 0], nor[:, 2], -nor[:, 1]], 1) * g).sum() < 0:
        low.flip_normals()
    return low


def _whole(me, least=12):
    """Without crumbs: loose pieces of fewer than `least` triangles."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    seen, crumbs = set(), []
    for face in bm.faces:
        if face in seen:
            continue
        heap, piece = [face], []
        seen.add(face)
        while heap:
            f = heap.pop()
            piece.append(f)
            for e in f.edges:
                for g in e.link_faces:
                    if g not in seen:
                        seen.add(g)
                        heap.append(g)
        if len(piece) < least:
            crumbs += piece
    bmesh.ops.delete(bm, geom=crumbs, context="FACES")
    bm.to_mesh(me)
    bm.free()
    me.update()
    return me


def folded_over(ob, clay, size=700):
    """Triangles that lie under others on the same piece of the texture, the more hidden one of each two."""
    me = ob.data
    n = len(me.polygons)
    uv = np.empty(len(me.loops) * 2, np.float32)
    me.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    start = np.empty(n, np.int32)
    me.polygons.foreach_get("loop_start", start)
    corner = uv[start[:, None] + np.arange(3)]
    lo = corner.reshape(-1, 2).min(0)
    corner = (corner - lo) / (corner.reshape(-1, 2).max(0) - lo).max() * size
    mid, nor = np.empty(n * 3, np.float32), np.empty(n * 3, np.float32)
    me.polygons.foreach_get("center", mid)
    me.polygons.foreach_get("normal", nor)
    mid, nor = (np.stack([q[0::3], q[2::3], -q[1::3]], 1) for q in (mid, nor))
    open_ = sum(np.clip(clay.sample(clay.d, mid + nor * t) / t, 0, 1) for t in (.008, .02, .04))
    pix, who = [], []
    for i, (a, b, c) in enumerate(corner):
        det = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(det) < 1e-6:
            continue
        x, y = np.meshgrid(np.arange(int(min(a[0], b[0], c[0])), int(max(a[0], b[0], c[0])) + 1), np.arange(int(min(a[1], b[1], c[1])), int(max(a[1], b[1], c[1])) + 1))
        x, y = x.ravel(), y.ravel()
        px, py = x + .5 - c[0], y + .5 - c[1]
        u, v = ((b[1] - c[1]) * px + (c[0] - b[0]) * py) / det, ((c[1] - a[1]) * px + (a[0] - c[0]) * py) / det
        ok = np.minimum(np.minimum(u, v), 1 - u - v) > .06
        pix.append(y[ok] * (size * 2) + x[ok])
        who.append(np.full(ok.sum(), i))
    pix, who = np.concatenate(pix), np.concatenate(who)
    order = np.lexsort((-open_[who], pix))
    pix, who = pix[order], who[order]
    under = np.concatenate([[False], pix[1:] == pix[:-1]])
    lost = np.bincount(who[under], minlength=n) > .15 * np.maximum(np.bincount(who, minlength=n), 1)
    return lost


def unwrap(objects, scales, margin, clays=None):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:
        ob.data.uv_layers.new(name="UV")
        ob.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.25, island_margin=0.0, scale_to_bounds=False)
    if clays:
        # The inside of a collar, the back of a strap: their own pieces, or they stain what lies above.
        bpy.ops.object.mode_set(mode="OBJECT")
        count = 0
        for ob, clay in zip(objects, clays):
            lost = folded_over(ob, clay)
            count += lost.sum()
            ob.data.polygons.foreach_set("select", lost)
            ob.data.update()
        bpy.context.tool_settings.mesh_select_mode = (False, False, True)
        bpy.ops.object.mode_set(mode="EDIT")
        print("FOLDED OVER", count)
        if count:
            bpy.ops.uv.smart_project(angle_limit=1.0, island_margin=0.0, scale_to_bounds=False)
        bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    for ob, k in zip(objects, scales):
        if k != 1.0:
            uv = ob.data.uv_layers[0].data
            a = np.empty(len(uv) * 2, np.float32)
            uv.foreach_get("uv", a)
            uv.foreach_set("uv", a * k)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=margin, shape_method="AABB")
    bpy.ops.object.mode_set(mode="OBJECT")


def rasterize(ob, size):
    """Every texel of the mesh: pixel, place, normal, tangent and bitangent in game space."""
    me = ob.data
    me.shade_smooth()
    me.calc_tangents(uvmap=me.uv_layers[0].name)
    n = len(me.loops)

    def get(name, width):
        a = np.empty(n * width, np.float32)
        me.loops.foreach_get(name, a)
        return a.reshape(n, width)
    normal, tangent, sign = get("normal", 3), get("tangent", 3), get("bitangent_sign", 1)
    vert = np.empty(n, np.int32)
    me.loops.foreach_get("vertex_index", vert)
    co = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)[vert]
    uv = np.empty(n * 2, np.float32)
    me.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(n, 2) * size
    me.calc_loop_triangles()
    tri = np.empty(len(me.loop_triangles) * 3, np.int32)
    me.loop_triangles.foreach_get("loops", tri)
    tri = tri.reshape(-1, 3)
    pix, corner, bary = [], [], []
    for t in tri:
        a, b, c = uv[t]
        lo = np.floor(np.minimum(np.minimum(a, b), c) - 1.0).astype(int)
        hi = np.ceil(np.maximum(np.maximum(a, b), c) + 1.0).astype(int)
        det = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(det) < 1e-9:
            continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
        x, y = x.ravel(), y.ravel()
        px, py = x + .5 - c[0], y + .5 - c[1]
        u = ((b[1] - c[1]) * px + (c[0] - b[0]) * py) / det
        v = ((c[1] - a[1]) * px + (a[0] - c[0]) * py) / det
        w = 1 - u - v
        # A little over the edge, so that seams have no gaps.
        long = max(np.linalg.norm(a - b), np.linalg.norm(b - c), np.linalg.norm(c - a))
        slack = min(0.75 * long / abs(det), 0.6)
        ok = (np.minimum(np.minimum(u, v), w) > -slack) & (x >= 0) & (y >= 0) & (x < size) & (y < size)
        if ok.any():
            pix.append(y[ok] * size + x[ok])
            corner.append(np.repeat(t[None], ok.sum(), 0))
            bary.append(np.stack([u[ok], v[ok], w[ok]], 1))
    pix, corner, bary = np.concatenate(pix), np.concatenate(corner), np.concatenate(bary).astype(np.float32)
    # Texels claimed twice belong to the triangle they lie deepest in.
    order = np.argsort(bary.min(1), kind="stable")[::-1]
    _, first = np.unique(pix[order], return_index=True)
    keep = order[first]
    pix, corner, bary = pix[keep], corner[keep], bary[keep]

    def mix(a):
        return (a[corner] * bary[:, :, None]).sum(1)

    def game(a):
        return np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)

    def unit(a):
        return a / np.maximum(np.linalg.norm(a, axis=1, keepdims=True), 1e-6)
    nn, tt = mix(normal), mix(tangent)
    bb = np.cross(nn, tt) * mix(sign)
    return pix, game(mix(co)), unit(game(nn)), game(tt), game(bb)


def spread(img, filled, steps=6):
    """Bleeds the colours over the borders of the islands."""
    for _ in range(steps):
        total, count = np.zeros_like(img), np.zeros(filled.shape, np.float32)
        for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)):
            f = np.roll(filled, s, ax)
            total += np.roll(img, s, ax) * f[..., None]
            count += f
        new = (~filled) & (count > 0)
        img[new] = total[new] / count[new][:, None]
        filled = filled | new
    img[~filled] = img[filled].mean(0)
    return img


def save(img, path, quality):
    h, w = img.shape[:2]
    im = bpy.data.images.new("t", w, h, alpha=False)
    im.colorspace_settings.name = "sRGB"
    im.pixels.foreach_set(np.concatenate([np.clip(img, 0, 1), np.ones((h, w, 1), np.float32)], 2).astype(np.float32).ravel())
    im.file_format = "WEBP"
    im.filepath_raw = path
    im.save(quality=quality)
    bpy.data.images.remove(im)


IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/sculpt/%s"

[params]

compress/mode=2
compress/high_quality=%s
compress/normal_map=%d
mipmaps/generate=true
detect_3d/compress_to=0
"""


def textures(name, objects, clays, painter, size, relief_of=None):
    """`relief_of(look, clay)`: slope of details finer than the clay, as a vector per point."""
    colour = np.zeros((size * size, 3), np.float32)
    relief = np.zeros((size * size, 3), np.float32)
    mask = np.zeros((size * size, 3), np.float32)
    zones = np.zeros((size * size, 3), np.float32)
    zoned = False
    filled = np.zeros(size * size, bool)
    for ob, clay in zip(objects, clays):
        pix, p, n, t, b = rasterize(ob, size)
        for i in range(0, len(pix), 400000):
            s = slice(i, i + 400000)
            q = clay.settle(p[s], .012, n[s])
            look = clay.read(q)
            col, msk, *zone = painter(look, clay)
            if zone:
                zones[pix[s]] = zone[0]
                zoned = True
            hn = look["n"]
            flip = (hn * n[s]).sum(1) < 0.05
            hn = np.where(flip[:, None], n[s], hn)
            if relief_of:
                slope = relief_of(look, clay)
                hn = hn - (slope - (slope * hn).sum(1)[:, None] * hn)
                hn = hn / np.linalg.norm(hn, axis=1, keepdims=True)
            r = np.stack([(hn * t[s]).sum(1), (hn * b[s]).sum(1), (hn * n[s]).sum(1)], 1)
            r /= np.maximum(np.linalg.norm(r, axis=1, keepdims=True), 1e-6)
            colour[pix[s]], relief[pix[s]], mask[pix[s]] = col, r * .5 + .5, msk
        filled[pix] = True
    print("TEXELS %s %.0f%%" % (name, filled.mean() * 100))
    filled = filled.reshape(size, size)
    for img, end, quality in ((colour, "a", 92), (relief, "n", 95), (mask, "m", 70), (zones, "z", 80))[:4 if zoned else 3]:
        file = "%s_%s.webp" % (name, end)
        save(spread(img.reshape(size, size, 3), filled.copy()), os.path.join(OUT, file), quality)
        path = os.path.join(OUT, file + ".import")
        if not os.path.exists(path):
            with open(path, "w", newline="\n") as f:
                f.write(IMPORT % (file, "false", 1 if end == "n" else 2))


def bones(joints):
    """An armature from name -> (place, parent). Bones point up, so they carry no turn of their own."""
    arm = bpy.data.armatures.new("rig")
    ob = bpy.data.objects.new("rig", arm)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (at, parent) in joints.items():
        b = arm.edit_bones.new(name)
        b.head = (at[0], -at[2], at[1])
        b.tail = (at[0], -at[2], at[1] + .08)
        if parent:
            b.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def bind(ob, rig, names, weights):
    ob.parent = rig
    mod = ob.modifiers.new("rig", "ARMATURE")
    mod.object = rig
    for j, name in enumerate(names):
        g = ob.vertex_groups.new(name=name)
        for i in np.nonzero(weights[:, j] > .004)[0]:
            g.add([int(i)], float(weights[i, j]), "REPLACE")


def places(ob):
    co = np.empty(len(ob.data.vertices) * 3, np.float32)
    ob.data.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    return np.stack([co[:, 0], co[:, 2], -co[:, 1]], 1)


def export(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True, export_yup=True, export_apply=False,
                              export_materials="NONE", export_tangents=True, export_animations=False, export_skins=True, export_def_bones=False, export_vertex_color="NONE")
