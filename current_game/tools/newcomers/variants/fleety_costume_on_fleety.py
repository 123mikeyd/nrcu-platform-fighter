"""Fleety's costume 05: Mike's second Fleety mesh put onto Fleety's own armature (fleet/fleety.glb), so fleet/runner.gd
plays it with the same poses, reach and timing.

    blender -b --factory-startup --python-exit-code 1 -P variants/fleety_costume_on_fleety.py -- \
        <fleet/fleety.glb> <source/fleety_anime> <out fleet/fleety_05.glb> [spec.json] [report.json]
Then run Godot's import.

How it works
1. REFERENCE. fleet/fleety.glb is imported with its armature (24 bones) and its skinned body. The armature is never edited,
   and at the end the bone nodes, the skin's joint list and the inverse bind matrices are copied from that file into the
   new one byte for byte, so both bodies have the same skeleton by construction.
2. FIT. The new mesh (one mesh, not rigged, T-pose like Fleety's rest) is scaled by one number to the old body's height,
   stood on the floor and centred. Measured on plane sections every 2 cm, that alone puts it within a few millimetres of
   the old body at every height and along both arms (it is a remesh of the same sculpt), so no per-bone shaping and no
   rest-pose solve are needed. If a later mesh is not that close, use variants/realtimeuk_on_fleety.py's shape maps.
3. WEIGHTS. Every new vertex takes the old body's weights at the nearest point of the old surface (interpolated inside the
   triangle). Guards: a vertex whose nearest old point lies across the centre line loses the other side's arm and leg
   weights (none does on this mesh); at most four bones per vertex.
4. CHECK. Both bodies are put through strong poses in Blender (arms down, elbows folded, a high knee, a bent spine, a turned
   head) and the distance from every new vertex to the old body's posed surface is printed.
5. EXPORT. Smooth normals, one material on the one texture (roughness and metal as the old body), texture scaled down and
   stored as JPEG, then the skeleton splice from step 1.
"""
import bpy, sys, os, json, struct, math
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

argv = sys.argv[sys.argv.index("--") + 1:]
REF, SRC, OUT = argv[0], argv[1], argv[2]
spec = json.load(open(argv[3])) if len(argv) > 3 and os.path.exists(argv[3]) else {}
REPORT = argv[4] if len(argv) > 4 else ""
def cfg(k, d): return spec.get(k, d)
def log(*a): print("[fleety05]", *a, flush=True)
rep = {}

# ------------------------------------------------------------------ 1. reference armature and body
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=REF)
rig = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
old = [o for o in bpy.data.objects if o.type == "MESH" and o.parent == rig and len(o.vertex_groups) > 0][0]
for o in list(bpy.data.objects):
    if o.type == "MESH" and o is not old: bpy.data.objects.remove(o)
BONES = [b.name for b in rig.data.bones]
bi = {n: i for i, n in enumerate(BONES)}
oc = np.array([(old.matrix_world @ v.co)[:] for v in old.data.vertices])
Wo = np.zeros((len(oc), len(BONES)))
gname = [g.name for g in old.vertex_groups]
for v in old.data.vertices:
    for g in v.groups: Wo[v.index, bi[gname[g.group]]] = g.weight
Wo /= np.maximum(Wo.sum(1, keepdims=True), 1e-9)
log("reference: %d bones, body %d vertices, height %.4f m, span %.4f m" % (len(BONES), len(oc), oc[:, 2].max() - oc[:, 2].min(), oc[:, 0].max() - oc[:, 0].min()))

# ------------------------------------------------------------------ 2. the new mesh, fitted by one scale
before = set(bpy.data.objects)
bpy.ops.import_scene.fbx(filepath=os.path.join(SRC, "model.fbx"))
new = [o for o in bpy.data.objects if o not in before and o.type == "MESH"][0]
for o in [o for o in bpy.data.objects if o not in before and o is not new]: bpy.data.objects.remove(o)
bpy.ops.object.select_all(action="DESELECT"); new.select_set(True); bpy.context.view_layer.objects.active = new
new.data.transform(new.matrix_world); new.matrix_world = Matrix.Identity(4)
nc = np.array([v.co[:] for v in new.data.vertices], dtype=np.float64)
src_size = nc.max(0) - nc.min(0)
scale = cfg("scale", (oc[:, 2].max() - oc[:, 2].min()) / src_size[2])
nc *= scale
nc[:, 2] += oc[:, 2].min() - nc[:, 2].min()
nc[:, 0] += (oc[:, 0].max() + oc[:, 0].min()) / 2 - (nc[:, 0].max() + nc[:, 0].min()) / 2
def legs_y(c): m = (c[:, 2] > 0.2) & (c[:, 2] < 0.9); return (c[m, 1].max() + c[m, 1].min()) / 2
nc[:, 1] += legs_y(oc) - legs_y(nc)
toes_old = oc[oc[:, 2] < 0.06][:, 1].min(); toes_new = nc[nc[:, 2] < 0.06][:, 1].min()
assert toes_old < -0.1 and toes_new < -0.1, "the new mesh does not face the same way as Fleety"
log("new mesh: %d vertices, %d triangles, source box %.3f x %.3f x %.3f m, scaled x%.4f to %.4f m tall, span %.4f m" % (
    len(nc), sum(len(p.vertices) - 2 for p in new.data.polygons), src_size[0], src_size[1], src_size[2], scale, nc[:, 2].max() - nc[:, 2].min(), nc[:, 0].max() - nc[:, 0].min()))
rep.update(scale=scale, verts=len(nc), tris=sum(len(p.vertices) - 2 for p in new.data.polygons), height=float(nc[:, 2].max() - nc[:, 2].min()))

# how close the fitted mesh is to the old body: distance of every new vertex to the old surface
otris = []
for p in old.data.polygons:
    vs = list(p.vertices)
    for k in range(1, len(vs) - 1): otris.append((vs[0], vs[k], vs[k + 1]))
bvh = BVHTree.FromPolygons([Vector(c) for c in oc], otris)
near = [bvh.find_nearest(Vector(c)) for c in nc]
dist = np.array([n[3] for n in near])
log("fit: new vertices sit %.1f mm from the old body's surface on average, 95%% within %.1f mm, farthest %.1f mm (z %.2f)" % (
    dist.mean() * 1000, np.percentile(dist, 95) * 1000, dist.max() * 1000, nc[dist.argmax(), 2]))
rep.update(fit_mean_mm=float(dist.mean() * 1000), fit_p95_mm=float(np.percentile(dist, 95) * 1000), fit_max_mm=float(dist.max() * 1000))

# ------------------------------------------------------------------ 3. weights from the old body
W = np.zeros((len(nc), len(BONES)))
for i, (loc, nor, idx, d) in enumerate(near):
    tri = otris[idx]
    bw = poly_3d_calc([Vector(oc[t]) for t in tri], loc)
    for t, b in zip(tri, bw): W[i] += b * Wo[t]
W /= np.maximum(W.sum(1, keepdims=True), 1e-9)
side_fix = 0
for i in range(len(nc)):
    x = nc[i, 0]
    # only where the nearest old point was found across the centre line (the other leg or arm); the old body itself
    # blends both thighs around the crotch, and that blend is kept
    if abs(x) < cfg("side_band", 0.01) or near[i][0].x * x > 0: continue
    wrong = "Right" if x > 0 else "Left"
    for n in BONES:
        if n.startswith(wrong) and W[i, bi[n]] > 0 and not n.endswith("Shoulder"):
            W[i, bi[n]] = 0.0; side_fix += 1
head_bones = [bi[n] for n in ("Head", "head_end", "headfront")]
for i in range(len(nc)):
    row = W[i]; order = np.argsort(row)[::-1]; row[order[4:]] = 0.0; row[row < 0.004] = 0.0; W[i] = row / row.sum()
hm = nc[:, 2] > cfg("face_z", 1.78)
log("weights: %d wrong-side limb weights removed; above z %.2f the least head weight is %.3f (old body: %.3f)" % (
    side_fix, cfg("face_z", 1.78), W[hm][:, head_bones].sum(1).min(), Wo[oc[:, 2] > cfg("face_z", 1.78)][:, head_bones].sum(1).min()))
used = {n: int((W[:, bi[n]] > 0).sum()) for n in BONES}
log("vertices per bone", json.dumps(used))
rep["verts_per_bone"] = used

# ------------------------------------------------------------------ bind
for i, v in enumerate(new.data.vertices): v.co = nc[i]
if new.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
for e in new.data.edges: e.use_edge_sharp = False
for p in new.data.polygons: p.use_smooth = True
new.data.update()
new.vertex_groups.clear()
for n in BONES:
    g = new.vertex_groups.new(name=n); j = bi[n]
    for i in np.nonzero(W[:, j] > 0)[0]: g.add([int(i)], float(W[i, j]), "REPLACE")
new.parent = rig
md = new.modifiers.new("Armature", "ARMATURE"); md.object = rig

# ------------------------------------------------------------------ 4. pose check against the old body
def posed(o):
    dg = bpy.context.evaluated_depsgraph_get(); e = o.evaluated_get(dg); me = e.to_mesh()
    c = np.array([(e.matrix_world @ v.co)[:] for v in me.vertices]); e.to_mesh_clear(); return c
def turn(bone, axis, deg):
    pb = rig.pose.bones[bone]; bpy.context.view_layer.update()
    head = (rig.matrix_world @ pb.matrix).to_translation()
    R = Matrix.Translation(head) @ Matrix.Rotation(math.radians(deg), 4, Vector(axis)) @ Matrix.Translation(-head)
    pb.matrix = rig.matrix_world.inverted() @ R @ rig.matrix_world @ pb.matrix; bpy.context.view_layer.update()
POSES = {
    "arms down": [("LeftArm", (0, 1, 0), 75), ("RightArm", (0, 1, 0), -75)],
    "arms forward, elbows folded": [("LeftArm", (0, 0, 1), -80), ("RightArm", (0, 0, 1), 80), ("LeftForeArm", (0, 0, 1), -110), ("RightForeArm", (0, 0, 1), 110)],
    "arms up": [("LeftArm", (0, 1, 0), -70), ("RightArm", (0, 1, 0), 70)],
    "high knee left, kick right": [("LeftUpLeg", (1, 0, 0), 95), ("LeftLeg", (1, 0, 0), -100), ("RightUpLeg", (1, 0, 0), 80)],
    "legs apart": [("LeftUpLeg", (0, 1, 0), -40), ("RightUpLeg", (0, 1, 0), 40)],
    "spine bent forward, head turned": [("Spine02", (1, 0, 0), 25), ("Spine01", (1, 0, 0), 20), ("neck", (0, 0, 1), 40), ("Head", (1, 0, 0), -20)],
    "spine twisted, head back": [("Spine02", (0, 0, 1), 30), ("Spine", (0, 0, 1), 20), ("Head", (1, 0, 0), 30)],
}
rep["poses"] = {}
for name, turns in POSES.items():
    for pb in rig.pose.bones: pb.matrix_basis = Matrix.Identity(4)
    for bone, axis, deg in turns: turn(bone, axis, deg)
    po = posed(old); pn = posed(new)
    tree = BVHTree.FromPolygons([Vector(c) for c in po], otris)
    d = np.array([tree.find_nearest(Vector(c))[3] for c in pn])
    w = int(d.argmax()); top = BONES[int(W[w].argmax())]
    log("pose '%s': new vertices %.1f mm from the old posed surface on average, 95%% within %.1f mm, farthest %.1f mm (a %s vertex)" % (
        name, d.mean() * 1000, np.percentile(d, 95) * 1000, d.max() * 1000, top))
    rep["poses"][name] = [float(d.mean() * 1000), float(np.percentile(d, 95) * 1000), float(d.max() * 1000), top]
for pb in rig.pose.bones: pb.matrix_basis = Matrix.Identity(4)
bpy.context.view_layer.update()

# ------------------------------------------------------------------ 5. material, export
bpy.data.objects.remove(old)
for m in list(bpy.data.materials): bpy.data.materials.remove(m)
for m in [m for m in bpy.data.meshes if m is not new.data]: bpy.data.meshes.remove(m)
for im in list(bpy.data.images): bpy.data.images.remove(im)
im = bpy.data.images.load(os.path.join(SRC, "albedo.png")); im.name = "albedo"
size = cfg("texture", 2048)
if im.size[0] > size: im.scale(size, size)
mat = bpy.data.materials.new(cfg("material", "Fleety05")); mat.use_nodes = True
bs = mat.node_tree.nodes["Principled BSDF"]
bs.inputs["Roughness"].default_value = cfg("roughness", 0.5); bs.inputs["Metallic"].default_value = 0.0
tex = mat.node_tree.nodes.new("ShaderNodeTexImage"); tex.image = im; mat.node_tree.links.new(tex.outputs[0], bs.inputs["Base Color"])
new.data.materials.clear(); new.data.materials.append(mat)
new.name = "Fleety05"; new.data.name = "fleety_05"
bpy.ops.object.select_all(action="DESELECT"); rig.select_set(True); new.select_set(True); bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_image_format="JPEG", export_image_quality=cfg("jpeg", 90),
                          export_animations=False, export_yup=True, export_skins=True)

# ---- the skeleton splice: bone nodes, joint list and inverse bind matrices come from the reference file, byte for byte
def read(path):
    b = open(path, "rb").read(); off = 12; chunks = []
    while off < len(b):
        clen, ctype = struct.unpack_from("<II", b, off); chunks.append([ctype, b[off + 8: off + 8 + clen]]); off += 8 + clen
    return json.loads(chunks[0][1].decode("utf-8")), bytearray(chunks[1][1])
def view(js, i):
    a = js["accessors"][i]; bv = js["bufferViews"][a["bufferView"]]; return a, bv.get("byteOffset", 0) + a.get("byteOffset", 0), bv
g, nbin = read(OUT); ref, rbin = read(REF)
nsk = g["skins"][0]; rsk = ref["skins"][0]
new_names = [g["nodes"][j]["name"] for j in nsk["joints"]]; ref_names = [ref["nodes"][j]["name"] for j in rsk["joints"]]
assert sorted(new_names) == sorted(ref_names), "bone sets differ"
drift = 0.0
for n in ref["nodes"]:
    if n["name"] in new_names:
        m = [q for q in g["nodes"] if q["name"] == n["name"]][0]
        for key, d in (("translation", [0, 0, 0]), ("rotation", [0, 0, 0, 1]), ("scale", [1, 1, 1])):
            drift = max(drift, max(abs(a - b) for a, b in zip(n.get(key, d), m.get(key, d))))
remap = [ref_names.index(n) for n in new_names]
mesh = g["meshes"][0]
for prim in mesh["primitives"]:
    a, off, bv = view(g, prim["attributes"]["JOINTS_0"]); fmt = {5121: "B", 5123: "H"}[a["componentType"]]; step = bv.get("byteStride") or struct.calcsize(fmt) * 4
    wa, woff, wbv = view(g, prim["attributes"]["WEIGHTS_0"]); wstep = wbv.get("byteStride") or 16
    for i in range(a["count"]):
        j = struct.unpack_from("<4" + fmt, nbin, off + i * step); w = struct.unpack_from("<4f", nbin, woff + i * wstep)
        struct.pack_into("<4" + fmt, nbin, off + i * step, *[remap[q] if w[c] > 0 else 0 for c, q in enumerate(j)])
ia, ioff, ibv = view(ref, rsk["inverseBindMatrices"]); ibm = bytes(rbin[ioff: ioff + ia["count"] * 64])
while len(nbin) % 4: nbin.append(0)
g["bufferViews"].append({"buffer": 0, "byteOffset": len(nbin), "byteLength": len(ibm)}); nbin += ibm
g["accessors"].append({"bufferView": len(g["bufferViews"]) - 1, "componentType": 5126, "count": ia["count"], "type": "MAT4"})
nodes = json.loads(json.dumps(ref["nodes"]))
for n in nodes:
    if "mesh" in n: n["mesh"] = 0; n["skin"] = 0
skin = json.loads(json.dumps(rsk)); skin["inverseBindMatrices"] = len(g["accessors"]) - 1
g["nodes"] = nodes; g["skins"] = [skin]; g["scenes"] = json.loads(json.dumps(ref["scenes"])); g["scene"] = ref.get("scene", 0)
for m in g.get("materials", []): m["doubleSided"] = True         # as the reference; the game culls back faces itself
g["buffers"][0]["byteLength"] = len(nbin)
rawj = json.dumps(g, separators=(",", ":")).encode("utf-8"); rawj += b" " * ((4 - len(rawj) % 4) % 4)
body = struct.pack("<II", len(rawj), 0x4E4F534A) + rawj + struct.pack("<II", len(nbin), 0x004E4942) + bytes(nbin)
open(OUT, "wb").write(struct.pack("<III", 0x46546C67, 2, 12 + len(body)) + body)
log("skeleton copied from the reference: %d joints; Blender round-trip drift before the copy was %.2g" % (len(ref_names), drift))
log("RIGGED", OUT, os.path.getsize(OUT), "bytes; vertices in file", sum(g["accessors"][q["attributes"]["POSITION"]]["count"] for q in mesh["primitives"]),
    "triangles", sum(g["accessors"][q["indices"]]["count"] for q in mesh["primitives"]) // 3)
rep.update(bytes=os.path.getsize(OUT), drift=drift)
if REPORT: json.dump(rep, open(REPORT, "w"), indent=1)
