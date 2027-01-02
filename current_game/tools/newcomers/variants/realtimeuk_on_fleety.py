"""RealtimeUK's body re-skinned onto a copy of Fleety's armature, so he can play Fleety's kit (fleet/runner.gd).

Two steps from the source model:
  1. the usual rig, giving the 1.78 m mixamorig_ GLB:
     blender -b --factory-startup -P variants/realtimeuk_rig_fighter.py -- realtimeuk.json <source/realtimeuk_apose> <mixamo.glb>
  2. this script:
     blender -b --factory-startup --python-exit-code 1 -P variants/realtimeuk_on_fleety.py -- <fleet/fleety.glb> <mixamo.glb> <out realtimeuk.glb> [realtimeuk_on_fleety.json]
Then run Godot's import. Bones come out in Fleety's order already; check with a skeleton compare before trusting it.

How it works
1. Fleety's armature is imported from fleet/fleety.glb and never edited (24 bones, names, parents, rests).
2. RealtimeUK's mesh and weights come from the mixamorig_ GLB.
3. SHAPE: every source bone gets an affine map (stretch/shear, no posing) that re-proportions the body in
   its own A-pose so hips, ankles, shoulders, elbows, wrists, neck and head land on Fleety's joints.
4. POSE: the arms are then carried from the A-pose to Fleety's T-pose rest by rigid rotations about Fleety's
   joints (forearm rolled 45 and hand 90 degrees so the palms face down like Fleety's). The rest shape is
   solved per vertex (inverse linear-blend skinning), so that when the game lowers the arms again the mesh
   returns exactly to the re-proportioned A-pose instead of thinning at the shoulders.
5. WEIGHTS: the source weights are kept under Fleety's bone names, except the knee split and the
   Hips/Spine02/Spine01/Spine split, which are rebuilt around Fleety's joints (the source joints sat elsewhere).
"""
import bpy, bmesh, sys, os, json, math
import numpy as np
from mathutils import Vector, Matrix, Quaternion

argv = sys.argv[sys.argv.index("--") + 1:]
FLEETY, SRC, GLB = argv[0], argv[1], argv[2]
CFG = json.load(open(argv[3])) if len(argv) > 3 else {"fore_roll": 45, "hand_roll": 90}
def cfg(k, d): return CFG.get(k, d)
def log(*a): print("[ruk]", *a, flush=True)

# ------------------------------------------------------------------------------------------- 1. Fleety armature
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=FLEETY)
rig = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
fleety_mesh = [o for o in bpy.data.objects if o.type == "MESH" and o.parent == rig][0]
for o in list(bpy.data.objects):
    if o.type == "MESH" and o is not fleety_mesh: bpy.data.objects.remove(o)
FJ = {b.name: np.array(rig.matrix_world @ b.head_local) for b in rig.data.bones}
FT = {b.name: np.array(rig.matrix_world @ b.tail_local) for b in rig.data.bones}
FBONES = [b.name for b in rig.data.bones]
log("fleety bones", len(FBONES))

# ------------------------------------------------------------------------------------------- 2. source mesh
before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=SRC)
added = [o for o in bpy.data.objects if o not in before]
src_arm = [o for o in added if o.type == "ARMATURE"][0]
new = [o for o in added if o.type == "MESH" and o.parent == src_arm][0]
for o in added:
    if o.type == "MESH" and o is not new: bpy.data.objects.remove(o)
RJ = {b.name.replace("mixamorig_", ""): np.array(src_arm.matrix_world @ b.head_local) for b in src_arm.data.bones}
RTIP = {b.name.replace("mixamorig_", ""): np.array(src_arm.matrix_world @ b.tail_local) for b in src_arm.data.bones}
new.data.transform(new.matrix_world); new.matrix_world = Matrix.Identity(4)
co = np.array([v.co[:] for v in new.data.vertices], dtype=np.float64)
nv = len(co)
gnames = [g.name.replace("mixamorig_", "") for g in new.vertex_groups]
Wr = np.zeros((nv, len(gnames)))
for v in new.data.vertices:
    for g in v.groups: Wr[v.index, g.group] = g.weight
Wr /= Wr.sum(1, keepdims=True)
gi = {n: i for i, n in enumerate(gnames)}
log("source verts", nv, "bones", len(gnames))

# ------------------------------------------------------------------------------------------- 3. SHAPE maps
def affine(lin, t):
    M = np.eye(4); M[:3, :3] = lin; M[:3, 3] = t; return M
def about(lin, src, dst):
    """v -> dst + lin (v - src)"""
    return affine(lin, np.array(dst) - np.array(lin) @ np.array(src))
def arc(a, b):
    return np.array(Vector(a).normalized().rotation_difference(Vector(b).normalized()).to_matrix())
def stretch(d, ratio, thick):
    d = np.array(d) / np.linalg.norm(d); return np.eye(3) * thick + (ratio - thick) * np.outer(d, d)

S = {}
hipR = (RJ["LeftUpLeg"] + RJ["RightUpLeg"] * np.array([-1, 1, 1])) / 2          # mirrored average (x positive)
armR = RJ["LeftArm"]
hipF_z = (FJ["LeftUpLeg"][2] + FJ["RightUpLeg"][2]) / 2
hipF_y = (FJ["LeftUpLeg"][1] + FJ["RightUpLeg"][1]) / 2
hipF_cx = (FJ["LeftUpLeg"][0] + FJ["RightUpLeg"][0]) / 2
armF = (FJ["LeftArm"] + FJ["RightArm"] * np.array([-1, 1, 1])) / 2
# torso: straight vertical stretch hip joint -> shoulder joint, width so the shoulder joints land on Fleety's,
# a small forward shear so the pelvis sits over Fleety's hip joints.
bz = (armF[2] - hipF_z) / (armR[2] - hipR[2]); az = hipF_z - bz * hipR[2]
sx = armF[0] / armR[0]
sy = cfg("torso_depth", 1.0)
hip_shift = cfg("hip_shear", 0.7) * (hipF_y - sy * hipR[1])       # how far the pelvis follows Fleety's hip joints forward
sh_shift = armF[1] - sy * armR[1]
c1 = (sh_shift - hip_shift) / (armR[2] - hipR[2]); c0 = hip_shift - c1 * hipR[2]
x1 = -hipF_cx / (armR[2] - hipR[2]); x0 = hipF_cx - x1 * hipR[2]
Tt = np.array([[sx, 0, x1, x0], [0, sy, c1, c0], [0, 0, bz, az], [0, 0, 0, 1]])
def tmap(p): return (Tt @ np.append(np.array(p, dtype=float), 1.0))[:3]
for n in ["Hips", "Spine", "Spine1", "Spine2", "LeftShoulder", "RightShoulder"]: S[n] = Tt
log("torso map: height x%.3f width x%.3f depth x%.3f, pelvis forward %.3f m, shoulders %.3f m" % (bz, sx, sy, -hip_shift, -sh_shift))

# legs: one straight map hip -> floor (trousers have no knee to preserve), so the sole stays on the floor
kz = hipF_z / hipR[2]
th = cfg("leg_thick", 1.05); tf = cfg("foot_scale", 1.08)
LEG = {}
for side, sg in (("Left", 1.0), ("Right", -1.0)):
    Hr = RJ[side + "UpLeg"]; Ar = RJ[side + "Foot"]; Hf = tmap(Hr); Af = FJ[side + "Foot"]
    # axis of the leg in x,y as a linear function of z (source) -> (target)
    ar_slope = (Hr[:2] - Ar[:2]) / (Hr[2] - Ar[2]); ar0 = Ar[:2] - ar_slope * Ar[2]
    Af_floor_z = Ar[2] * kz
    af_slope = (Hf[:2] - Af[:2]) / (Hf[2] - Af_floor_z); af0 = Af[:2] - af_slope * Af_floor_z
    M = np.eye(4)
    M[0, 0] = th; M[1, 1] = th; M[2, 2] = kz
    M[:2, 2] = af_slope * kz - th * ar_slope; M[:2, 3] = af0 - th * ar0
    S[side + "UpLeg"] = M; S[side + "Leg"] = M
    F = np.eye(4); F[0, 0] = tf; F[1, 1] = tf; F[2, 2] = kz; F[:2, 3] = Af[:2] - tf * Ar[:2]
    S[side + "Foot"] = F; S[side + "ToeBase"] = F
    LEG[side] = {"hip_mesh": Hf, "ankle_src_z": Ar[2] * kz}
log("leg map: length x%.3f thickness x%.3f, foot x%.2f; mesh ankle lands at z=%.3f (Fleety ankle %.3f)" % (kz, th, tf, RJ["LeftFoot"][2] * kz, FJ["LeftFoot"][2]))

# neck and head
neckR = RJ["Neck"]; headR = RJ["Head"]; neckF = FJ["neck"].copy(); headF = FJ["Head"].copy()
neckF[0] = 0.0; headF[0] = 0.0                       # keep his face on his own centre line (Fleety's joints sit 8 mm left)
hs = cfg("head_scale", 1.10); nt = cfg("neck_thick", 1.04)
Rn = arc(headR - neckR, headF - neckF)
S["Neck"] = about(Rn @ stretch(headR - neckR, np.linalg.norm(headF - neckF) / np.linalg.norm(headR - neckR), nt), neckR, neckF)
S["Head"] = about(np.eye(3) * hs, headR, headF)

# arms, A-pose: stretched along their own bones to Fleety's lengths; joints chained from Fleety's shoulder joint
APOSE = {}; G = {n: np.eye(4) for n in gnames}
at = cfg("arm_thick", 1.0); hd = cfg("hand_scale", 1.0)
for side, sg in (("Left", 1.0), ("Right", -1.0)):
    Sh, El, Wr_, Tip = RJ[side + "Arm"], RJ[side + "ForeArm"], RJ[side + "Hand"], RTIP[side + "Hand"]
    fS, fE, fW, fT = FJ[side + "Arm"], FJ[side + "ForeArm"], FJ[side + "Hand"], FT[side + "Hand"]
    lu = np.linalg.norm(fE - fS) / np.linalg.norm(El - Sh); lf = np.linalg.norm(fW - fE) / np.linalg.norm(Wr_ - El)
    aS = fS.copy()                                                   # A-pose joints on Fleety's lengths
    aE = aS + (El - Sh) * lu
    aW = aE + (Wr_ - El) * lf
    S[side + "Arm"] = about(stretch(El - Sh, lu, at), Sh, aS)
    S[side + "ForeArm"] = about(stretch(Wr_ - El, lf, at), El, aE)
    S[side + "Hand"] = about(np.eye(3) * hd, Wr_, aW)
    # rigid pose A -> T about Fleety's joints, with an optional roll of forearm and hand about their own length
    Ru = arc(El - Sh, fE - fS)
    Rf = arc(Ru @ (Wr_ - El), fW - fE) @ Ru
    Rh = arc(Rf @ (Tip - Wr_), fT - fW) @ Rf
    def roll(axis, deg): return np.array(Matrix.Rotation(math.radians(deg) * sg, 3, Vector(axis).normalized()))
    Rf = roll(fW - fE, cfg("fore_roll", 0.0)) @ Rf
    Rh = roll(fT - fW, cfg("hand_roll", 0.0)) @ Rh
    G[side + "Arm"] = about(Ru, aS, fS); G[side + "ForeArm"] = about(Rf, aE, fE); G[side + "Hand"] = about(Rh, aW, fW)
    APOSE[side] = [aS.tolist(), aE.tolist(), aW.tolist()]
    log(side, "arm: upper x%.3f fore x%.3f; A->T upper %.1f deg" % (lu, lf, math.degrees(math.acos(np.clip((np.trace(Ru) - 1) / 2, -1, 1)))))

hom = np.concatenate([co, np.ones((nv, 1))], 1)
Sn = np.stack([S[n] for n in gnames])
a_co = np.einsum("vb,bij,vj->vi", Wr, Sn, hom)[:, :3]              # re-proportioned A-pose
# inverse linear-blend: the rest position u with  sum_b w_b G_b^-1 u = a
Ginv = np.stack([np.linalg.inv(G[n]) for n in gnames])
B = np.einsum("vb,bij->vij", Wr, Ginv)
rest = np.einsum("vij,vj->vi", np.linalg.inv(B), np.concatenate([a_co, np.ones((nv, 1))], 1))[:, :3]
log("A-pose bounds", a_co.min(0).round(3), a_co.max(0).round(3)); log("rest bounds", rest.min(0).round(3), rest.max(0).round(3))

# ------------------------------------------------------------------------------------------- 5. weights
NAME = {"Hips": "Hips", "Spine": "Spine02", "Spine1": "Spine01", "Spine2": "Spine", "Neck": "neck", "Head": "Head"}
fi = {n: i for i, n in enumerate(FBONES)}
Wf = np.zeros((nv, len(FBONES)))
for n in gnames: Wf[:, fi[NAME.get(n, n)]] += Wr[:, gi[n]]
def sm(x): x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)
z = rest[:, 2]
# torso: one share, split by height around Fleety's joints with Fleety's own blend widths
tor = Wf[:, [fi["Hips"], fi["Spine02"], fi["Spine01"], fi["Spine"]]].sum(1)
k1 = sm((z - (FJ["Spine02"][2] + cfg("s02_c", 0.02) - cfg("s02_w", 0.12))) / (2 * cfg("s02_w", 0.12)))
k2 = sm((z - (FJ["Spine01"][2] + cfg("s01_c", 0.02) - cfg("s01_w", 0.09))) / (2 * cfg("s01_w", 0.09)))
k3 = sm((z - (FJ["Spine"][2] + cfg("s_c", 0.04) - cfg("s_w", 0.07))) / (2 * cfg("s_w", 0.07)))
Wf[:, fi["Hips"]] = tor * (1 - k1); Wf[:, fi["Spine02"]] = tor * k1 * (1 - k2)
Wf[:, fi["Spine01"]] = tor * k1 * k2 * (1 - k3); Wf[:, fi["Spine"]] = tor * k1 * k2 * k3
# knees: thigh/shin split around Fleety's knee joint
for side in ("Left", "Right"):
    leg = Wf[:, fi[side + "UpLeg"]] + Wf[:, fi[side + "Leg"]]
    kw = cfg("knee_w", 0.085)
    k = sm((FJ[side + "Leg"][2] + kw - z) / (2 * kw))
    Wf[:, fi[side + "UpLeg"]] = leg * (1 - k); Wf[:, fi[side + "Leg"]] = leg * k
for i in range(nv):
    row = Wf[i]; idx = np.argsort(row)[::-1]; row[idx[4:]] = 0.0; row[row < 0.004] = 0.0; Wf[i] = row / row.sum()

# where Fleety's joints sit inside the fitted body (report)
rep = {}
for n in ["LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "LeftArm", "LeftForeArm", "LeftHand", "neck", "Head"]:
    p = FJ[n]; m = np.abs(rest[:, 2] - p[2]) < 0.025
    if n.endswith("Arm") or n.endswith("Hand"): m = np.abs(rest[:, 0] - p[0]) < 0.02
    elif "Left" in n: m &= rest[:, 0] > 0.02
    elif "Right" in n: m &= rest[:, 0] < -0.02
    if n in ("neck", "Head"): m &= np.abs(rest[:, 0]) < 0.12
    if m.sum() > 3:
        c = (rest[m].min(0) + rest[m].max(0)) / 2; rep[n] = [round(float(x), 3) for x in (p - c)]
log("joint minus middle of the body section around it (x,y,z m)", json.dumps(rep))

# ------------------------------------------------------------------------------------------- bind + export
bpy.ops.object.select_all(action="DESELECT")
new.select_set(True); bpy.context.view_layer.objects.active = new
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
for m in list(new.modifiers): new.modifiers.remove(m)
new.vertex_groups.clear()
bpy.data.objects.remove(src_arm)
for i, v in enumerate(new.data.vertices): v.co = rest[i]
new.data.update()
for n in FBONES:
    j = fi[n]; idx = np.nonzero(Wf[:, j] > 0)[0]
    g = new.vertex_groups.new(name=n)
    for i in idx: g.add([int(i)], float(Wf[i, j]), "REPLACE")
if new.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
bm = bmesh.new(); bm.from_mesh(new.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
bm.to_mesh(new.data); bm.free()
for e in new.data.edges: e.use_edge_sharp = False
for p in new.data.polygons: p.use_smooth = True
new.data.update()
new.name = "RealtimeUK"; new.data.name = "RealtimeUK"
rig.name = "RealtimeUK | Fleety rig"
new.parent = rig
md = new.modifiers.new("Armature", "ARMATURE"); md.object = rig
log("welded verts", len(new.data.vertices), "faces", len(new.data.polygons))

fleety_mesh.hide_render = True; fleety_mesh.hide_set(True)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True); new.select_set(True); bpy.context.view_layer.objects.active = rig
kw = dict(filepath=GLB, export_format="GLB", use_selection=True, export_skins=True, export_animations=False, export_yup=True,
          export_apply=False, export_materials="EXPORT", export_def_bones=False, export_all_influences=False, export_image_format="JPEG")
try:
    bpy.ops.export_scene.gltf(**kw)
except TypeError as e:
    log("export option fallback", e)
    for k in ("export_def_bones", "export_all_influences", "export_image_format"): kw.pop(k, None)
    bpy.ops.export_scene.gltf(**kw)
log("exported", GLB, os.path.getsize(GLB))

log("done")
