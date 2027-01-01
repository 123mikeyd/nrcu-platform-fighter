"""GottZ's Street Rider body (costume 01) skinned onto the skeleton of the body that is already in the game.

blender -b --factory-startup --python-exit-code 1 -P variants/gottz_street_rider_rig.py -- gottz_street_rider.json <source/gottz_street_rider> <newcomers/gottz/gottz.glb> <out newcomers/gottz/gottz_street_rider.glb>

The earlier body still builds the old way: variants/gottz_rig_fighter.py with gottz.json and source/gottz_apose.

How it works
1. REFERENCE. gottz.glb is read for its 22 joints. Its skeleton is never rebuilt: at the end the bone nodes, the skin's joint
   list and the inverse bind matrices are copied from it into the new file, so both bodies have the same skeleton by construction.
2. MESH. The Street Rider is welded, scaled to the spec height (helmet top) and stood on the floor.
3. WEIGHTS. A throwaway armature stands at the reference joints, except the arms, which follow the new mesh (it stands with
   its arms down; the reference rests in an A-pose). Blender's automatic weights, then:
     helmet   rigid on Head (found from the crown down, so the collar it touches is left out); nothing else follows Head
     arms     the sleeve is a tube that touches the jacket: it is found by walking the mesh up from the fingertips, weighted
              along its own length, and nothing off the tube may follow a forearm or hand
     legs     never the other leg; the jacket (above "jacket_z") never follows a thigh
4. REST SHAPE. Each arm bone gets a map (turn about the joint, stretch along the bone to the reference length) that carries the
   hanging arm into the reference A-pose. The rest position is solved per vertex by inverse skinning, so that when the game
   lowers the arms again the sleeve returns to Mike's shape instead of thinning at the shoulder.
5. EXPORT. Smooth normals, two materials on the one texture (leather with a sheen, matte helmet), then the skeleton splice from step 1.
All landmarks in the JSON are metres on the scaled mesh: x to his left, y to his back, z up.
"""
import bpy, sys, os, json, struct, heapq, math
import numpy as np
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index('--') + 1:]
spec = json.load(open(argv[0])); SRC, REF, OUT = argv[1], argv[2], argv[3]
def cfg(k, d): return spec.get(k, d)
def log(*a): print('[rider]', *a, flush=True)
P = 'mixamorig_'

# ------------------------------------------------------------------ 1. reference joints
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=REF)
ref_rig = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
FJ = {b.name[len(P):]: np.array(ref_rig.matrix_world @ b.head_local) for b in ref_rig.data.bones}
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
for side, sg in (('Left', 1.0), ('Right', -1.0)):
    for n, p in spec['ref_tips'].items():
        if n != 'HeadTop': FJ[side + n] = np.array([p[0] * sg, p[1], p[2]])
FJ['HeadTop'] = np.array(spec['ref_tips']['HeadTop'])
log('reference joints', len([n for n in FJ if not n.endswith('Tip') and n != 'HeadTop']), 'hips', FJ['Hips'].round(4))

# ------------------------------------------------------------------ 2. the new mesh
bpy.ops.import_scene.fbx(filepath=os.path.join(SRC, 'model.fbx'))
ob = [o for o in bpy.data.objects if o.type == 'MESH'][0]
mw = ob.matrix_world.copy(); ob.parent = None; ob.data.transform(mw); ob.matrix_world.identity()
for o in list(bpy.data.objects):
    if o is not ob: bpy.data.objects.remove(o)
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
zz = [v.co.z for v in ob.data.vertices]; lo = min(zz); raw = max(zz) - lo; k = spec['height'] / raw
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=raw * 1e-5); bpy.ops.object.mode_set(mode='OBJECT')
for v in ob.data.vertices: v.co = Vector((v.co.x * k, v.co.y * k, (v.co.z - lo) * k))
co = np.array([v.co[:] for v in ob.data.vertices], dtype=np.float64); nv = len(co)
ED = np.array([e.vertices[:] for e in ob.data.edges])
log('mesh verts', nv, 'triangles', sum(len(p.vertices) - 2 for p in ob.data.polygons), 'scale', round(k, 4), 'bounds', co.min(0).round(3), co.max(0).round(3))
x, y, z = co.T

adj = [[] for _ in range(nv)]
for a, b in ED:
    l = float(np.linalg.norm(co[a] - co[b])); adj[a].append((b, l)); adj[b].append((a, l))
def walk(src):
    """distance along the mesh surface from one vertex"""
    D = np.full(nv, 1e9); D[src] = 0.0; h = [(0.0, int(src))]
    while h:
        d, u = heapq.heappop(h)
        if d > D[u]: continue
        for v, l in adj[u]:
            if d + l < D[v]: D[v] = d + l; heapq.heappush(h, (d + l, v))
    return D
# loose pieces (two boot buckles) copy the weights of the nearest vertex of the body
comp = np.arange(nv)
def root(a):
    while comp[a] != a: comp[a] = comp[comp[a]]; a = comp[a]
    return a
for a, b in ED:
    ra, rb = root(a), root(b)
    if ra != rb: comp[ra] = rb
comp = np.array([root(i) for i in range(nv)]); ids, cnt = np.unique(comp, return_counts=True); main = comp == ids[np.argmax(cnt)]
log('pieces', len(ids), 'loose verts', int((~main).sum()))

# ------------------------------------------------------------------ 3. weights
S = dict(FJ)                      # where the throwaway armature stands: reference joints, but the new mesh's own arms
for side, sg in (('Left', 1.0), ('Right', -1.0)):
    for n, p in spec['arm'].items(): S[side + n] = np.array([p[0] * sg, p[1], p[2]])
chain = [('Hips', None, 'Spine'), ('Spine', 'Hips', 'Spine1'), ('Spine1', 'Spine', 'Spine2'), ('Spine2', 'Spine1', 'Neck'), ('Neck', 'Spine2', 'Head'), ('Head', 'Neck', 'HeadTop')]
for s in ('Left', 'Right'):
    chain += [(s + 'Shoulder', 'Spine2', s + 'Arm'), (s + 'Arm', s + 'Shoulder', s + 'ForeArm'), (s + 'ForeArm', s + 'Arm', s + 'Hand'), (s + 'Hand', s + 'ForeArm', s + 'HandTip'),
              (s + 'UpLeg', 'Hips', s + 'Leg'), (s + 'Leg', s + 'UpLeg', s + 'Foot'), (s + 'Foot', s + 'Leg', s + 'ToeBase'), (s + 'ToeBase', s + 'Foot', s + 'ToeTip')]
tmp = bpy.data.objects.new('Tmp', bpy.data.armatures.new('Tmp')); bpy.context.scene.collection.objects.link(tmp)
bpy.context.view_layer.objects.active = tmp; bpy.ops.object.mode_set(mode='EDIT')
for n, par, tail in chain:
    b = tmp.data.edit_bones.new(P + n); b.head = Vector(S[n]); b.tail = Vector(S[tail])
    if par: b.parent = tmp.data.edit_bones[P + par]
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); tmp.select_set(True); bpy.context.view_layer.objects.active = tmp
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
names = [c[0] for c in chain]; ix = {n: i for i, n in enumerate(names)}
W = np.zeros((nv, len(names)))
for v in ob.data.vertices:
    for g in v.groups:
        n = ob.vertex_groups[g.group].name[len(P):]
        if n in ix: W[v.index, ix[n]] = g.weight
bare = W.sum(1) < 1e-4; log('automatic weights missing on', int(bare.sum()), 'of', nv)
A_ = np.array([S[c[0]] for c in chain]); T_ = np.array([S[c[2]] for c in chain])
def near(p):
    d = T_ - A_; t = np.clip(((p - A_) * d).sum(1) / (d * d).sum(1), 0, 1); r = np.linalg.norm(p - (A_ + d * t[:, None]), axis=1); w = 1 / (r + .01) ** 5; return w / w.sum()
for i in np.where(bare & main)[0]: W[i] = near(co[i])
def sm(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def norm(): W[:] = W / np.maximum(W.sum(1, keepdims=True), 1e-9)
def smooth(mask, iters):
    for _ in range(iters):
        norm(); acc = np.zeros_like(W); np.add.at(acc, ED[:, 0], W[ED[:, 1]]); np.add.at(acc, ED[:, 1], W[ED[:, 0]])
        acc /= np.maximum(acc.sum(1, keepdims=True), 1e-9); W[mask] = .5 * W[mask] + .5 * acc[mask]
norm()

# --- helmet: from the crown down. The collar touches its back rim, so the rule is distance along the surface, and under the chin a plane.
hc = spec['helmet']
crown = walk(int(np.argmax(z)))
plane = hc['chin'][1] + (hc['back'][1] - hc['chin'][1]) / (hc['back'][0] - hc['chin'][0]) * (y - hc['chin'][0])
helmet = (crown < hc['reach']) | ((z > plane + 0.004) & (crown < hc['chin_reach']) & (y < 0.03))
helmet &= ~((y > hc['collar_y']) & (z < hc['collar_z']))
W[helmet] = 0; W[helmet, ix['Head']] = 1
W[~helmet, ix['Head']] = 0
for i in np.where(W.sum(1) < 1e-4)[0]: W[i, ix['Neck']] = 1
norm()
log('helmet verts', int(helmet.sum()), 'lowest', round(float(z[helmet].min()), 3))

# --- arms: the tube from the fingertips to the armpit
ac = spec['arm_tube']; TUBE = {}
for side, sg in (('Left', 1.0), ('Right', -1.0)):
    m = (x * sg > 0.24) & (z > 0.7) & (z < 1.0)
    tip = int(np.where(m)[0][np.argmin(z[m])]); D = walk(tip); TUBE[side] = D
    tube = D < ac['armpit']
    if (x[tube] * sg).min() < 0.12: raise SystemExit('arm tube leaked into the body: lower arm_tube.armpit')
    hand = 1 - sm(ac['wrist'][0], ac['wrist'][1], D)              # 1 on the glove
    upper = sm(ac['elbow'][0], ac['elbow'][1], D)                 # 1 above the elbow
    own = sm(ac['armpit'], ac['blend'], D)                        # 1 = this far down the sleeve the weights are the tube's own
    t = np.zeros((nv, len(names)))
    t[:, ix[side + 'Hand']] = hand; t[:, ix[side + 'ForeArm']] = (1 - hand) * (1 - upper); t[:, ix[side + 'Arm']] = (1 - hand) * upper
    # off the sleeve nothing follows this forearm or hand; the upper arm only pulls on the shoulder
    off = ~tube
    W[off, ix[side + 'ForeArm']] = 0; W[off, ix[side + 'Hand']] = 0
    W[off & (z < ac['arm_floor']), ix[side + 'Arm']] = 0
    # on the sleeve nothing follows the body below the shoulder
    for n in names:
        if n not in (side + 'Arm', side + 'ForeArm', side + 'Hand', side + 'Shoulder', 'Spine2'): W[tube, ix[n]] = 0
    W[tube, ix[side + 'ForeArm']] = 0; W[tube, ix[side + 'Hand']] = 0
    for i in np.where(tube & (W.sum(1) < 1e-4))[0]: W[i, ix[side + 'Arm']] = 1
    norm()
    W[tube] = W[tube] * (1 - own[tube])[:, None] + t[tube] * own[tube][:, None]
    log(side, 'sleeve verts', int(tube.sum()), 'glove', int((hand > 0.999).sum()))
norm()

# --- legs and jacket
lc = spec['legs']
for side, other, sg in (('Left', 'Right', 1.0), ('Right', 'Left', -1.0)):
    mine = (x * sg > lc['mid']) & (z < lc['crotch'])
    for n in ('UpLeg', 'Leg', 'Foot', 'ToeBase'): W[mine, ix[other + n]] = 0
jacket = z > lc['jacket_z']
for n in ('LeftUpLeg', 'RightUpLeg', 'LeftLeg', 'RightLeg'): W[jacket, ix[n]] = 0
low = z < lc['shin_z']
for n in ('Hips', 'Spine', 'Spine1', 'Spine2'): W[low, ix[n]] = 0
for i in np.where(W.sum(1) < 1e-4)[0]: W[i] = near(co[i])
norm()
free = ~helmet
for r in spec.get('smooth', []):
    m = free & (z >= r['z'][0]) & (z <= r['z'][1]) & (abs(x) >= r.get('absx', [0, 9])[0]) & (abs(x) <= r.get('absx', [0, 9])[1])
    for side in ('Left', 'Right'):
        if not r.get('sleeve', False): m &= ~(TUBE[side] < ac['armpit'])
    smooth(m, r.get('iters', 3)); log('smooth', r, int(m.sum()))
W[~helmet, ix['Head']] = 0; norm()
for side in ('Left', 'Right'):                                     # smoothing must not undo the arm rule
    off = ~(TUBE[side] < ac['armpit'])
    W[off, ix[side + 'ForeArm']] = 0; W[off, ix[side + 'Hand']] = 0
norm()
for i in np.where(~main)[0]:
    j = np.where(main)[0][np.argmin(np.linalg.norm(co[main] - co[i], axis=1))]; W[i] = W[j]
o4 = np.argsort(-W, 1)[:, 4:]; np.put_along_axis(W, o4, 0, 1); W[W < 0.004] = 0; norm()

# audit: these must be zero
bad_arm = 0; bad_body = 0
for side in ('Left', 'Right'):
    tube = TUBE[side] < ac['armpit']
    bad_arm += int(((W[:, ix[side + 'ForeArm']] + W[:, ix[side + 'Hand']] > 0.001) & ~tube).sum())
    body = [ix[n] for n in names if n not in (side + 'Arm', side + 'ForeArm', side + 'Hand', side + 'Shoulder', 'Spine2')]
    bad_body += int((W[np.ix_(tube & (TUBE[side] < ac['blend']), body)].sum(1) > 0.001).sum())
log('AUDIT forearm or hand weight off the sleeves:', bad_arm, ' body weight on the sleeves:', bad_body, ' Head weight off the helmet:', int((W[~helmet, ix['Head']] > 0.001).sum()),
    ' helmet verts not rigid:', int((W[helmet, ix['Head']] < 0.999).sum()))

# ------------------------------------------------------------------ 4. rest shape on the reference skeleton
def about(lin, src, dst):
    M = np.eye(4); M[:3, :3] = lin; M[:3, 3] = np.array(dst) - np.array(lin) @ np.array(src); return M
def arc(a, b): return np.array(Vector(a).normalized().rotation_difference(Vector(b).normalized()).to_matrix())
def stretch(d, ratio, thick):
    d = np.array(d) / np.linalg.norm(d); return np.eye(3) * thick + (ratio - thick) * np.outer(d, d)
M = {n: np.eye(4) for n in names}
at = cfg('arm_thick', 1.0); hs = cfg('hand_scale', 1.0)
for side in ('Left', 'Right'):
    sS, sE, sW, sT = S[side + 'Arm'], S[side + 'ForeArm'], S[side + 'Hand'], S[side + 'HandTip']
    fS, fE, fW, fT = FJ[side + 'Arm'], FJ[side + 'ForeArm'], FJ[side + 'Hand'], FJ[side + 'HandTip']
    lu = np.linalg.norm(fE - fS) / np.linalg.norm(sE - sS); lf = np.linalg.norm(fW - fE) / np.linalg.norm(sW - sE)
    Ru = arc(sE - sS, fE - fS); Rf = arc(Ru @ (sW - sE), fW - fE) @ Ru; Rh = arc(Rf @ (sT - sW), fT - fW) @ Rf
    M[side + 'Arm'] = about(Ru @ stretch(sE - sS, lu, at), sS, fS)
    M[side + 'ForeArm'] = about(Rf @ stretch(sW - sE, lf, at), sE, fE)
    M[side + 'Hand'] = about(Rh * hs, sW, fW)
    ang = lambda R: math.degrees(math.acos(np.clip((np.trace(R) - 1) / 2, -1, 1)))
    log(side, 'arm: upper x%.3f, forearm x%.3f of the mesh length; carried %.1f, %.1f, %.1f degrees to the reference rest' % (lu, lf, ang(Ru), ang(Rf), ang(Rh)))
Minv = np.stack([np.linalg.inv(M[n]) for n in names])
B = np.einsum('vb,bij->vij', W, Minv)
rest = np.einsum('vij,vj->vi', np.linalg.inv(B), np.concatenate([co, np.ones((nv, 1))], 1))[:, :3]
log('rest bounds', rest.min(0).round(3), rest.max(0).round(3), 'height', round(float(rest[:, 2].max() - rest[:, 2].min()), 4))
if os.environ.get('RIDER_DUMP'): np.savez(os.environ['RIDER_DUMP'], co=co, rest=rest, W=W, names=np.array(names), helmet=helmet, tubeL=TUBE['Left'], tubeR=TUBE['Right'])

# ------------------------------------------------------------------ 5. bind and export
bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active = ob
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
for md in list(ob.modifiers): ob.modifiers.remove(md)
bpy.data.objects.remove(tmp)
ob.vertex_groups.clear()
for i, v in enumerate(ob.data.vertices): v.co = Vector(rest[i])
ob.data.update()
before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=REF)
rig = [o for o in bpy.data.objects if o not in before and o.type == 'ARMATURE'][0]
for o in [o for o in bpy.data.objects if o not in before and o is not rig]: bpy.data.objects.remove(o)
gs = {n: ob.vertex_groups.new(name=P + n) for n in names}
for i in range(nv):
    for j in np.nonzero(W[i] > 0)[0]: gs[names[j]].add([i], float(W[i, j]), 'REPLACE')
bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active = ob
if ob.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
for e in ob.data.edges: e.use_edge_sharp = False
for p in ob.data.polygons: p.use_smooth = True
ob.data.update()
hard = math.radians(cfg('helmet_hard_edge', 0))
if hard > 0:                                                       # the helmet is a hard shell: keep its creases
    import bmesh
    bm = bmesh.new(); bm.from_mesh(ob.data); bm.edges.ensure_lookup_table(); n_hard = 0
    for e in bm.edges:
        if len(e.link_faces) == 2 and helmet[e.verts[0].index] and helmet[e.verts[1].index] and e.calc_face_angle(0) > hard: e.smooth = False; n_hard += 1
    bm.to_mesh(ob.data); bm.free(); log('helmet hard edges', n_hard)
for old in list(bpy.data.materials): bpy.data.materials.remove(old)
for old in [m for m in bpy.data.meshes if m is not ob.data]: bpy.data.meshes.remove(old)
for old in list(bpy.data.images): bpy.data.images.remove(old)
im = bpy.data.images.load(os.path.join(SRC, 'albedo.png')); im.name = 'albedo'
def material(name, rough):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; bs = nt.nodes['Principled BSDF']
    bs.inputs['Roughness'].default_value = rough; bs.inputs['Metallic'].default_value = 0
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = im; nt.links.new(t.outputs[0], bs.inputs['Base Color'])
    return m
# two materials on one texture: the leather has a sheen, the graphite helmet is matte
ob.data.materials.clear(); ob.data.materials.append(material('body', cfg('roughness', 0.85))); ob.data.materials.append(material('helmet', cfg('helmet_roughness', 0.85)))
n_helm = 0
for p in ob.data.polygons:
    p.material_index = 1 if all(helmet[v] for v in p.vertices) else 0; n_helm += p.material_index
log('helmet faces', n_helm, 'of', len(ob.data.polygons))
ob.name = 'Body'; ob.data.name = 'model'
ob.parent = rig; md = ob.modifiers.new('Armature', 'ARMATURE'); md.object = rig
bpy.ops.object.select_all(action='DESELECT'); rig.select_set(True); ob.select_set(True); bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_image_format='JPEG', export_image_quality=92, export_animations=False, export_yup=True, export_skins=True)

# ---- the skeleton splice: bone nodes, joint list and inverse bind matrices come from the reference file, byte for byte
def read(path):
    b = open(path, 'rb').read(); off = 12; chunks = []
    while off < len(b):
        clen, ctype = struct.unpack_from('<II', b, off); chunks.append([ctype, b[off + 8: off + 8 + clen]]); off += 8 + clen
    return json.loads(chunks[0][1].decode('utf-8')), bytearray(chunks[1][1])
def view(js, i):
    a = js['accessors'][i]; bv = js['bufferViews'][a['bufferView']]; return a, bv.get('byteOffset', 0) + a.get('byteOffset', 0), bv
new, nbin = read(OUT); ref, rbin = read(REF)
nsk = new['skins'][0]; rsk = ref['skins'][0]
new_names = [new['nodes'][j]['name'] for j in nsk['joints']]; ref_names = [ref['nodes'][j]['name'] for j in rsk['joints']]
assert sorted(new_names) == sorted(ref_names), 'bone sets differ'
# how far Blender's round trip had drifted (for the log only; the reference values are what gets written)
drift = 0.0
for n in ref['nodes']:
    if n['name'] in new_names:
        m = [q for q in new['nodes'] if q['name'] == n['name']][0]
        for key, d in (('translation', [0, 0, 0]), ('rotation', [0, 0, 0, 1]), ('scale', [1, 1, 1])):
            drift = max(drift, max(abs(a - b) for a, b in zip(n.get(key, d), m.get(key, d))))
remap = [ref_names.index(n) for n in new_names]                    # joint number in the export -> joint number in the reference
mesh = new['meshes'][0]
for prim in mesh['primitives']:
    a, off, bv = view(new, prim['attributes']['JOINTS_0']); fmt = {5121: 'B', 5123: 'H'}[a['componentType']]; step = bv.get('byteStride') or struct.calcsize(fmt) * 4
    wa, woff, wbv = view(new, prim['attributes']['WEIGHTS_0']); wstep = wbv.get('byteStride') or 16
    for i in range(a['count']):
        j = struct.unpack_from('<4' + fmt, nbin, off + i * step); w = struct.unpack_from('<4f', nbin, woff + i * wstep)
        struct.pack_into('<4' + fmt, nbin, off + i * step, *[remap[q] if w[c] > 0 else 0 for c, q in enumerate(j)])
ia, ioff, ibv = view(ref, rsk['inverseBindMatrices']); ibm = bytes(rbin[ioff: ioff + ia['count'] * 64])
while len(nbin) % 4: nbin.append(0)
new['bufferViews'].append({'buffer': 0, 'byteOffset': len(nbin), 'byteLength': len(ibm)}); nbin += ibm
new['accessors'].append({'bufferView': len(new['bufferViews']) - 1, 'componentType': 5126, 'count': ia['count'], 'type': 'MAT4'})
nodes = json.loads(json.dumps(ref['nodes']))
for n in nodes:
    if 'mesh' in n: n['mesh'] = 0; n['skin'] = 0
skin = json.loads(json.dumps(rsk)); skin['inverseBindMatrices'] = len(new['accessors']) - 1
new['nodes'] = nodes; new['skins'] = [skin]; new['scenes'] = json.loads(json.dumps(ref['scenes'])); new['scene'] = ref.get('scene', 0)
for m in new.get('materials', []): m['doubleSided'] = True         # as the reference; the game culls back faces itself
new['buffers'][0]['byteLength'] = len(nbin)
rawj = json.dumps(new, separators=(',', ':')).encode('utf-8'); rawj += b' ' * ((4 - len(rawj) % 4) % 4)
body = struct.pack('<II', len(rawj), 0x4E4F534A) + rawj + struct.pack('<II', len(nbin), 0x004E4942) + bytes(nbin)
open(OUT, 'wb').write(struct.pack('<III', 0x46546C67, 2, 12 + len(body)) + body)
log('skeleton copied from the reference: %d joints; Blender round-trip drift before the copy was %.2g' % (len(ref_names), drift))
log('RIGGED', OUT, os.path.getsize(OUT), 'bytes; surfaces', len(mesh['primitives']), 'verts in file', sum(new['accessors'][q['attributes']['POSITION']]['count'] for q in mesh['primitives']), 'triangles', sum(new['accessors'][q['indices']]['count'] for q in mesh['primitives']) // 3)
