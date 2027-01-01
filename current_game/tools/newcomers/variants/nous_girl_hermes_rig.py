"""Nous Girl's Hermes armour body (costume 05) skinned onto the skeleton of the body that is already in the game.

blender -b --factory-startup --python-exit-code 1 -P variants/nous_girl_hermes_rig.py -- nous_girl_hermes.json <source/nous_girl_hermes> <newcomers/nous_girl/nous_girl.glb> <out newcomers/nous_girl/nous_girl_hermes.glb>

Her first body still builds the old way: rig_fighter.py with nous_girl.json and source/nous_girl.

How it works
1. REFERENCE. nous_girl.glb is read for its 70 joints (22 body bones and 48 skirt bones). The skeleton is never rebuilt: at the
   end the bone nodes, the joint list and the inverse bind matrices are copied from that file, and ONE bone is added after
   them, mixamorig_Staff, child of the right hand. Both bodies therefore have the same skeleton by construction.
2. MESH. Mike's mesh is one piece. It is scaled so the body without the staff is the spec height. The staff is cut off where
   it passes through her fist (the fist and the shaft are closed again) and becomes its own piece, rigid on the Staff bone.
3. WEIGHTS. A throwaway armature stands at the new mesh's own joints (spec "joints": legs apart, left arm hanging, right arm
   bent). Blender's automatic weights, then rules: head, hair, cap and cap wings rigid on Head; each arm is a tube found by
   walking the mesh up from the fist; a leg never follows the other leg; boots and boot wings rigid on Foot.
4. REST SHAPE. Every bone gets a map (turn about the joint, stretch along the bone to the reference length, optional change
   of thickness) that carries the modelled pose onto the reference rest pose. The rest position is solved per vertex by
   inverse skinning. This is where the body is re-proportioned; the ratios are printed.
5. EXPORT. Smooth normals, one material on the one texture, a second UV set that marks what lights up in the game
   (x = where along the cap the light passes, or -1 for parts that pulse; y = how strongly), then the skeleton splice.
All landmarks in the JSON are metres on the scaled mesh: x to her left, y to her back, z up.
"""
import bpy, bmesh, sys, os, json, struct, heapq, math
import numpy as np
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index('--') + 1:]
spec = json.load(open(argv[0])); SRC, REF, OUT = argv[1], argv[2], argv[3]
def cfg(k, d): return spec.get(k, d)
def log(*a): print('[hermes]', *a, flush=True)
P = 'mixamorig_'

# ------------------------------------------------------------------ 1. reference joints
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=REF)
ref_rig = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
FJ = {}; FD = {}
for b in ref_rig.data.bones:
    h = np.array(ref_rig.matrix_world @ b.head_local); t = np.array(ref_rig.matrix_world @ b.tail_local)
    FJ[b.name[len(P):]] = h; FD[b.name[len(P):]] = (t - h) / np.linalg.norm(t - h)
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
FJ['HeadTop'] = FJ['Head'] + np.array([0, 0, 0.25])
for s in ('Left', 'Right'):
    FJ[s + 'HandTip'] = FJ[s + 'Hand'] + FD[s + 'Hand'] * 0.12
    FJ[s + 'ToeTip'] = FJ[s + 'ToeBase'] + FD[s + 'ToeBase'] * 0.08
log('reference joints', len(FD), 'hips', FJ['Hips'].round(4))

# ------------------------------------------------------------------ 2. the new mesh, and the staff cut off it
bpy.ops.import_scene.fbx(filepath=os.path.join(SRC, 'model.fbx'))
ob = [o for o in bpy.data.objects if o.type == 'MESH'][0]
mw = ob.matrix_world.copy(); ob.parent = None; ob.data.transform(mw); ob.matrix_world.identity()
for o in list(bpy.data.objects):
    if o is not ob: bpy.data.objects.remove(o)
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
zz = [v.co.z for v in ob.data.vertices]; lo = min(zz); raw = max(zz) - lo
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=raw * 1e-5); bpy.ops.object.mode_set(mode='OBJECT')
im = bpy.data.images.load(os.path.join(SRC, 'albedo.png')); iw, ih = im.size
px = np.empty(iw * ih * 4, np.float32); im.pixels.foreach_get(px); px = px.reshape(ih, iw, 4)
def colours(o):
    n = len(o.data.vertices); c = np.zeros((n, 3)); cnt = np.zeros(n); uv = o.data.uv_layers[0].data
    for l in o.data.loops:
        u = uv[l.index].uv; c[l.vertex_index] += px[int(u[1] % 1 * (ih - 1)), int(u[0] % 1 * (iw - 1)), :3]; cnt[l.vertex_index] += 1
    return c / np.maximum(cnt, 1)[:, None]
def edges_of(o): return np.array([e.vertices[:] for e in o.data.edges])
def pieces(n, ED, keep):
    comp = np.arange(n)
    def root(a):
        while comp[a] != a: comp[a] = comp[comp[a]]; a = comp[a]
        return a
    for a, b in ED:
        if keep[a] and keep[b]:
            ra, rb = root(a), root(b)
            if ra != rb: comp[ra] = rb
    return np.array([root(i) if keep[i] else -1 for i in range(n)])
c0 = np.array([v.co[:] for v in ob.data.vertices], dtype=np.float64); c0[:, 2] -= lo
col0 = colours(ob); ED0 = edges_of(ob); sc = spec['staff']
k = spec['height'] / raw
for _ in range(3):                                   # the scale depends on the body's top, which needs the staff gone
    cs = c0 * k
    fist = np.linalg.norm(cs - np.array(sc['fist']), axis=1) < sc['fist_radius']
    comp = pieces(len(cs), ED0, ~fist); ids, cnt = np.unique(comp[comp >= 0], return_counts=True)
    body_id = ids[np.argmax(cnt)]; parts = [i for i, c in zip(ids, cnt) if i != body_id and c >= 20]
    staff = np.isin(comp, parts)
    shaft = comp == min(parts, key=lambda i: cs[comp == i][:, 2].min())           # the plain shaft below her hand
    a0 = cs[shaft].mean(0); _, _, vt = np.linalg.svd(cs[shaft] - a0); ad = vt[0] * (1 if vt[0][2] > 0 else -1)
    off = cs - a0; far = np.linalg.norm(off - np.outer(off @ ad, ad), axis=1)
    ring = fist & (col0[:, 2] < sc['gold'] * col0[:, 0]) & (far < sc['ring'])
    staff |= ring
    k = spec['height'] / c0[~staff][:, 2].max()
shaft_r = float(np.median(far[shaft]))
# her hair: the blue vertices of her head, and the dark strands joined to them (the shaded underside of the bob)
hr = spec['hair']
blue = (col0[:, 2] > col0[:, 0] * 1.25) & (col0[:, 2] > col0[:, 1] * 1.05)
strand = (blue | (col0.max(1) < hr['dark'])) & (cs[:, 2] > hr['floor'])
hair0 = blue & (cs[:, 2] > hr['seed'])
while True:
    n0 = int(hair0.sum())
    fa = hair0[ED0[:, 0]] & strand[ED0[:, 1]]; fb = hair0[ED0[:, 1]] & strand[ED0[:, 0]]
    hair0[ED0[fa, 1]] = True; hair0[ED0[fb, 0]] = True
    if int(hair0.sum()) == n0: break
log('scale', round(k, 5), 'staff verts', int(staff.sum()), 'of', len(cs), '(ring in the fist', int(ring.sum()), ') shaft radius', round(shaft_r, 4), 'axis', ad.round(3))
for v in ob.data.vertices: v.co = Vector(cs[v.index])
fc = np.array(sc['fist'])
bm = bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table(); uvl = bm.loops.layers.uv.active
part = bm.verts.layers.int.new('part'); hairl = bm.verts.layers.int.new('hair'); stubl = bm.verts.layers.int.new('stub')
for v in bm.verts: v[part] = int(staff[v.index]); v[hairl] = int(hair0[v.index])
mixed = [f for f in bm.faces if 0 < sum(v[part] for v in f.verts) < len(f.verts)]
bmesh.ops.delete(bm, geom=mixed, context='FACES')
caps = {}
for kind in (0, 1):                                  # close the fist (0) and the two ends of the shaft (1)
    open_ = [e for e in bm.edges if len(e.link_faces) == 1 and all(v[part] == kind and (v.co - Vector(fc)).length < sc['fist_radius'] * 1.7 for v in e.verts)]
    new = bmesh.ops.holes_fill(bm, edges=open_, sides=0)['faces']; caps[kind] = new
    around = [q[uvl].uv.copy() for f in new for l in f.loops for q in l.vert.link_loops if q.face not in new]
    around.sort(key=lambda u: float(px[int(u[1] % 1 * (ih - 1)), int(u[0] % 1 * (iw - 1)), :3].sum()))
    for f in new:                                    # one plain colour from the rim (lit skin on the fist), not a smear of the texture
        f.smooth = True
        for l in f.loops:
            if around: l[uvl].uv = around[len(around) * 3 // 4]
log('cut faces', len(mixed), 'fist closed with', len(caps[0]), 'faces, shaft ends with', len(caps[1]))
# a plain length of shaft through the fist, so the staff is whole when it leaves her hand
ts = (cs[staff] - a0) @ ad; tf = (fc - a0) @ ad
gold_uv = max([l[uvl].uv.copy() for v in bm.verts if 0 <= v.index < len(shaft) and shaft[v.index] for l in v.link_loops],
              key=lambda u: float(px[int(u[1] % 1 * (ih - 1)), int(u[0] % 1 * (iw - 1)), :3].sum()))      # the brightest gold of the shaft
p0 = a0 + ad * (ts[ts < tf].max() - 0.012); p1 = a0 + ad * (ts[ts > tf].min() + 0.012)
ux = np.cross(ad, [0, 1, 0]); ux /= np.linalg.norm(ux); uy = np.cross(ad, ux); rows = []
for p in (p0, p1):
    row = []
    for q in range(8):
        t = 2 * math.pi * q / 8; v = bm.verts.new(Vector(p + (ux * math.cos(t) + uy * math.sin(t)) * shaft_r)); v[part] = 1; row.append(v)
    rows.append(row)
tube = [bm.faces.new((rows[0][q], rows[0][(q + 1) % 8], rows[1][(q + 1) % 8], rows[1][q])) for q in range(8)]
bmesh.ops.recalc_face_normals(bm, faces=tube)
for f in tube:
    f.smooth = True
    for l in f.loops: l[uvl].uv = gold_uv
# Mike's mesh is one skin: the tips of the bob run into her shoulders and collar. The faces that join hair to body are
# taken off the hair and left on the body as short tufts lying on her shoulders, so the bob can turn with her head
# without pulling the shoulders after it.
cutz = spec['head']['cut']; tuft = {}
joined = [f for f in bm.faces if any(v[hairl] for v in f.verts) and any(not v[hairl] and v[part] == 0 and v.co.z < cutz for v in f.verts)]
for f in joined:
    uvs = [l[uvl].uv.copy() for l in f.loops]; vs = []
    for v in f.verts:
        if v[hairl]:
            if v not in tuft:
                q = bm.verts.new(v.co); q[part] = 0; q[hairl] = 0; q[stubl] = 1; tuft[v] = q
            vs.append(tuft[v])
        else: vs.append(v)
    bm.faces.remove(f); nf = bm.faces.new(vs); nf.smooth = True
    for l, uv in zip(nf.loops, uvs): l[uvl].uv = uv
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
closed = []
for lay in (stubl, hairl):                           # close the top of each tuft and the cut end of each strand
    open_ = [e for e in bm.edges if len(e.link_faces) == 1 and all(v[lay] for v in e.verts)]
    new = bmesh.ops.holes_fill(bm, edges=open_, sides=0)['faces']; closed.append(len(new))
    for f in new:
        f.smooth = True
        for l in f.loops:
            src = [q for q in l.vert.link_loops if q.face not in new]
            if src: l[uvl].uv = src[0][uvl].uv
for q in tuft.values():                              # and press the tufts down: they keep 40% of their height
    if not q.is_valid: continue
    base = [e.other_vert(q) for e in q.link_edges if not e.other_vert(q)[stubl]]
    if base: q.co = q.co.lerp(min(base, key=lambda b: (b.co - q.co).length).co, 0.6)
log('hair verts', int(hair0.sum()), '; faces that joined hair to shoulders and collar:', len(joined), 'left on the body as tufts with', len(tuft), 'verts; closed with', closed[0], 'faces on the tufts and', closed[1], 'on the strands')
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
bm.to_mesh(ob.data); bm.free()
grip = a0 + ad * ((fc - a0) @ ad)                    # where the shaft passes through the middle of her fist
# two objects from here on: the body and the staff
st = ob.copy(); st.data = ob.data.copy(); bpy.context.scene.collection.objects.link(st)
for o, keep in ((ob, 0), (st, 1)):
    b = bmesh.new(); b.from_mesh(o.data); lay = b.verts.layers.int['part']
    bmesh.ops.delete(b, geom=[v for v in b.verts if v[lay] != keep], context='VERTS'); b.to_mesh(o.data); b.free()
co = np.array([v.co[:] for v in ob.data.vertices], dtype=np.float64); nv = len(co)
sco = np.array([v.co[:] for v in st.data.vertices], dtype=np.float64)
hair = np.array([a.value for a in ob.data.attributes['hair'].data]) > 0
tufts = np.array([a.value for a in ob.data.attributes['stub'].data]) > 0
col = colours(ob); ED = edges_of(ob)
log('body verts', nv, 'triangles', sum(len(p.vertices) - 2 for p in ob.data.polygons), 'bounds', co.min(0).round(3), co.max(0).round(3))
log('staff verts', len(sco), 'triangles', sum(len(p.vertices) - 2 for p in st.data.polygons), 'length', round(float(((sco - a0) @ ad).max() - ((sco - a0) @ ad).min()), 3),
    'below the grip', round(float(-((sco - grip) @ ad).min()), 3), 'above', round(float(((sco - grip) @ ad).max()), 3))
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
comp = pieces(nv, ED, np.ones(nv, bool)); ids, cnt = np.unique(comp, return_counts=True); main = comp == ids[np.argmax(cnt)]
log('body pieces', len(ids), 'loose verts', int((~main).sum()))

# ------------------------------------------------------------------ 3. weights
S = {n: np.array(p, dtype=np.float64) for n, p in spec['joints'].items()}
chain = [('Hips', None, 'Spine'), ('Spine', 'Hips', 'Spine1'), ('Spine1', 'Spine', 'Spine2'), ('Spine2', 'Spine1', 'Neck'), ('Neck', 'Spine2', 'Head'), ('Head', 'Neck', 'HeadTop')]
for s in ('Left', 'Right'):
    chain += [(s + 'Shoulder', 'Spine2', s + 'Arm'), (s + 'Arm', s + 'Shoulder', s + 'ForeArm'), (s + 'ForeArm', s + 'Arm', s + 'Hand'), (s + 'Hand', s + 'ForeArm', s + 'HandTip'),
              (s + 'UpLeg', 'Hips', s + 'Leg'), (s + 'Leg', s + 'UpLeg', s + 'Foot'), (s + 'Foot', s + 'Leg', s + 'ToeBase'), (s + 'ToeBase', s + 'Foot', s + 'ToeTip')]
tmp = bpy.data.objects.new('Tmp', bpy.data.armatures.new('Tmp')); bpy.context.scene.collection.objects.link(tmp)
bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active = tmp; bpy.ops.object.mode_set(mode='EDIT')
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
for i in np.where(bare)[0]: W[i] = near(co[i])
def sm(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def norm(): W[:] = W / np.maximum(W.sum(1, keepdims=True), 1e-9)
def smooth(mask, iters):
    for _ in range(iters):
        norm(); acc = np.zeros_like(W); np.add.at(acc, ED[:, 0], W[ED[:, 1]]); np.add.at(acc, ED[:, 1], W[ED[:, 0]])
        acc /= np.maximum(acc.sum(1, keepdims=True), 1e-9); W[mask] = .5 * W[mask] + .5 * acc[mask]
norm()

# --- head: face, cap, cap wings and the whole bob are one rigid piece
hc = spec['head']
head = ((z >= hc['cut']) & ~tufts) | hair
def head_rule():
    W[head] = 0; W[head, ix['Head']] = 1; W[~head, ix['Head']] = 0
    for i in np.where(W.sum(1) < 1e-4)[0]: W[i, ix['Neck']] = 1
    norm()
head_rule()
log('head verts', int(head.sum()), 'lowest', round(float(z[head].min()), 3))

# --- arms: the tube from the fist to the armpit
TUBE = {}
def arm_rule(side, blend=True):
    ac = spec['arm_tube'][side]; D = TUBE[side]; tube = D < ac['armpit']
    hand = 1 - sm(ac['wrist'][0], ac['wrist'][1], D); upper = sm(ac['elbow'][0], ac['elbow'][1], D); own = sm(ac['armpit'], ac['blend'], D)
    off = ~tube
    W[off, ix[side + 'ForeArm']] = 0; W[off, ix[side + 'Hand']] = 0
    W[off & (z < ac['arm_floor']), ix[side + 'Arm']] = 0
    if not blend: return tube
    t = np.zeros((nv, len(names)))
    t[:, ix[side + 'Hand']] = hand; t[:, ix[side + 'ForeArm']] = (1 - hand) * (1 - upper); t[:, ix[side + 'Arm']] = (1 - hand) * upper
    for n in names:
        if n not in (side + 'Arm', side + 'ForeArm', side + 'Hand', side + 'Shoulder', 'Spine2'): W[tube, ix[n]] = 0
    W[tube, ix[side + 'ForeArm']] = 0; W[tube, ix[side + 'Hand']] = 0
    for i in np.where(tube & (W.sum(1) < 1e-4))[0]: W[i, ix[side + 'Arm']] = 1
    norm()
    W[tube] = W[tube] * (1 - own[tube])[:, None] + t[tube] * own[tube][:, None]
    return tube
for side in ('Left', 'Right'):
    d = S[side + 'HandTip'] - S[side + 'Hand']; d /= np.linalg.norm(d)
    m = np.linalg.norm(co - S[side + 'HandTip'], axis=1) < 0.10
    tip = int(np.where(m)[0][np.argmax((co[m] - S[side + 'Hand']) @ d)]); TUBE[side] = walk(tip)
    tube = arm_rule(side)
    log(side, 'arm tube verts', int(tube.sum()), 'fist verts', int((TUBE[side] < spec['arm_tube'][side]['wrist'][0]).sum()), 'tube bounds', co[tube].min(0).round(3), co[tube].max(0).round(3))
norm()

# --- legs, boots and boot wings
lc = spec['legs']; FOOT = {}
for side, other, sg in (('Left', 'Right', 1.0), ('Right', 'Left', -1.0)):
    mine = ((x - lc['mid']) * sg > 0) & (z < lc['crotch'])
    for n in ('UpLeg', 'Leg', 'Foot', 'ToeBase'): W[mine, ix[other + n]] = 0
    kn, an = S[side + 'Leg'], S[side + 'Foot']; t = (z - an[2]) / (kn[2] - an[2]); axis = an[None, :2] + t[:, None] * (kn - an)[None, :2]
    rad = np.linalg.norm(co[:, :2] - axis, axis=1)
    near_leg = np.linalg.norm(co[:, :2] - an[None, :2], axis=1) < 0.22
    wing = mine & near_leg & (z < lc['wing_z']) & (rad > lc['wing_r'])
    boot = mine & near_leg & (z < lc['foot_cut'][0])
    FOOT[side] = (wing | boot, mine & near_leg & ~wing & ~boot & (z < lc['foot_cut'][1]))
def foot_rule():
    for side in ('Left', 'Right'):
        rigid, band = FOOT[side]
        W[rigid] = 0; W[rigid, ix[side + 'Foot']] = 1
        f = 1 - sm(lc['foot_cut'][0], lc['foot_cut'][1], z[band])
        W[band] = W[band] * (1 - f)[:, None]; W[band, ix[side + 'Foot']] += f
        W[:, ix[side + 'ToeBase']] = 0
    norm()
torso = z > lc['torso_z']
for n in ('LeftUpLeg', 'RightUpLeg', 'LeftLeg', 'RightLeg', 'LeftFoot', 'RightFoot'): W[torso, ix[n]] = 0
low = z < lc['shin_z']
leg_bones = [s_ + n for s_ in ('Left', 'Right') for n in ('UpLeg', 'Leg', 'Foot', 'ToeBase')]
for n in names:
    if n not in leg_bones: W[low, ix[n]] = 0
for i in np.where(W.sum(1) < 1e-4)[0]: W[i] = near(co[i])
norm(); foot_rule()
for side in ('Left', 'Right'): log(side, 'boot and wing verts rigid on the foot', int(FOOT[side][0].sum()), 'blended above', int(FOOT[side][1].sum()))
rigid_all = head | FOOT['Left'][0] | FOOT['Right'][0]
for r in spec.get('smooth', []):
    m = ~rigid_all & (z >= r['z'][0]) & (z <= r['z'][1])
    for side in ('Left', 'Right'):
        if not r.get('sleeve', False): m &= ~(TUBE[side] < spec['arm_tube'][side]['armpit'])
    smooth(m, r.get('iters', 3)); log('smooth', r, int(m.sum()))
head_rule(); foot_rule()
for side in ('Left', 'Right'): arm_rule(side, False)
for n in ('LeftUpLeg', 'RightUpLeg', 'LeftLeg', 'RightLeg', 'LeftFoot', 'RightFoot'): W[torso, ix[n]] = 0
norm()
for i in np.where(~main)[0]:
    j = np.where(main)[0][np.argmin(np.linalg.norm(co[main] - co[i], axis=1))]; W[i] = W[j]
head_rule()
solid = np.where(~tufts & ~head)[0]                  # a tuft moves with the piece of shoulder it lies on
for i in np.where(tufts)[0]:
    W[i] = W[solid[np.argmin(np.linalg.norm(co[solid] - co[i], axis=1))]]
o4 = np.argsort(-W, 1)[:, 4:]; np.put_along_axis(W, o4, 0, 1); W[W < 0.004] = 0; norm()
bad_arm = 0
for side in ('Left', 'Right'):
    tube = TUBE[side] < spec['arm_tube'][side]['armpit']
    bad_arm += int(((W[:, ix[side + 'ForeArm']] + W[:, ix[side + 'Hand']] > 0.001) & ~tube).sum())
log('AUDIT forearm or hand weight off the arms:', bad_arm, ' Head weight off the head:', int((W[~head, ix['Head']] > 0.001).sum()), ' head verts not rigid:', int((W[head, ix['Head']] < 0.999).sum()),
    ' boot verts not rigid:', int(sum((W[FOOT[s][0], ix[s + 'Foot']] < 0.999).sum() for s in ('Left', 'Right'))))

# ------------------------------------------------------------------ 4. rest shape on the reference skeleton
def about(lin, src, dst):
    M = np.eye(4); M[:3, :3] = lin; M[:3, 3] = np.array(dst) - np.array(lin) @ np.array(src); return M
def arc(a, b): return np.array(Vector(a).normalized().rotation_difference(Vector(b).normalized()).to_matrix())
def frame(a, c):
    a = np.array(a) / np.linalg.norm(a); c = np.array(c) - a * (np.array(c) @ a); c /= np.linalg.norm(c); return np.stack([a, c, np.cross(a, c)], 1)
def stretch(d, ratio, thick):
    d = np.array(d) / np.linalg.norm(d); return np.eye(3) * thick + (ratio - thick) * np.outer(d, d)
def length(a, b): return float(np.linalg.norm(np.array(b) - np.array(a)))
def thick_of(kind, ratio):
    t = spec.get('thick', {}).get(kind, 1.0); return math.sqrt(ratio) if t == 'auto' else float(t)
ang = lambda R: math.degrees(math.acos(np.clip((np.trace(R) - 1) / 2, -1, 1)))
M = {}; RAT = {}
R = np.eye(3); ROT = {}
for n, nxt in (('Hips', 'Spine'), ('Spine', 'Spine1'), ('Spine1', 'Spine2'), ('Spine2', 'Neck'), ('Neck', 'Head')):
    R = arc(R @ (S[nxt] - S[n]), FJ[nxt] - FJ[n]) @ R; r = length(FJ[n], FJ[nxt]) / length(S[n], S[nxt]); RAT[n] = r; ROT[n] = R
    M[n] = about(R @ stretch(S[nxt] - S[n], r, thick_of('spine', r)), S[n], FJ[n])
hs = hs_ = cfg('head_scale', 1.0)
M['Head'] = about(np.eye(3) * hs, S['Head'], FJ['Head']); RAT['Head'] = hs
for side in ('Left', 'Right'):
    sh, ar, fo, ha, ti = [S[side + n] for n in ('Shoulder', 'Arm', 'ForeArm', 'Hand', 'HandTip')]
    fsh, far_, ffo, fha, fti = [FJ[side + n] for n in ('Shoulder', 'Arm', 'ForeArm', 'Hand', 'HandTip')]
    Rs = arc(ROT['Spine2'] @ (ar - sh), far_ - fsh) @ ROT['Spine2']; r = length(fsh, far_) / length(sh, ar); RAT[side + 'Shoulder'] = r
    M[side + 'Shoulder'] = about(Rs @ stretch(ar - sh, r, 1.0), sh, fsh)
    # the upper arm is turned so that the crook of the elbow (where the modelled forearm folds to) faces forward, as the game expects
    Ru = frame(ffo - far_, [0, -1, 0]) @ frame(fo - ar, ha - fo).T
    Rf = arc(Ru @ (ha - fo), fha - ffo) @ Ru; Rh = arc(Rf @ (ti - ha), fti - fha) @ Rf
    lu = length(far_, ffo) / length(ar, fo); lf = length(ffo, fha) / length(fo, ha); RAT[side + 'Arm'] = lu; RAT[side + 'ForeArm'] = lf
    M[side + 'Arm'] = about(Ru @ stretch(fo - ar, lu, thick_of('arm', lu)), ar, far_)
    M[side + 'ForeArm'] = about(Rf @ stretch(ha - fo, lf, thick_of('arm', lf)), fo, ffo)
    M[side + 'Hand'] = about(Rh * cfg('hand_scale', 1.0), ha, fha); ROT[side + 'Hand'] = Rh
    log(side, 'arm: upper x%.3f, forearm x%.3f of the modelled length; turned %.1f, %.1f, %.1f degrees to the reference rest' % (lu, lf, ang(Ru), ang(Rf), ang(Rh)))
    hp, kn, an, tb = [S[side + n] for n in ('UpLeg', 'Leg', 'Foot', 'ToeBase')]
    fhp, fkn, fan, ftb = [FJ[side + n] for n in ('UpLeg', 'Leg', 'Foot', 'ToeBase')]
    Rt = arc(kn - hp, fkn - fhp); Rk = arc(Rt @ (an - kn), fan - fkn) @ Rt
    lt = length(fhp, fkn) / length(hp, kn); ls = length(fkn, fan) / length(kn, an); RAT[side + 'UpLeg'] = lt; RAT[side + 'Leg'] = ls
    M[side + 'UpLeg'] = about(Rt @ stretch(kn - hp, lt, thick_of('leg', lt)), hp, fhp)
    M[side + 'Leg'] = about(Rk @ stretch(an - kn, ls, thick_of('leg', ls)), kn, fkn)
    # the boot stays flat on the floor: turned about the upright axis only, and squashed so the sole meets the floor
    yaw = math.atan2(ftb[0] - fan[0], -(ftb[1] - fan[1])) - math.atan2(tb[0] - an[0], -(tb[1] - an[1]))
    Ry = np.array(Matrix.Rotation(yaw, 3, 'Z')); sz = fan[2] / an[2]; RAT[side + 'Foot'] = sz
    M[side + 'Foot'] = about(Ry @ np.diag([1, 1, sz]), an, fan); M[side + 'ToeBase'] = M[side + 'Foot']
    log(side, 'leg: thigh x%.3f, shin x%.3f, boot height x%.3f; turned %.1f, %.1f degrees, boot %.1f about the upright' % (lt, ls, sz, ang(Rt), ang(Rk), math.degrees(yaw)))
log('spine: ' + ', '.join('%s x%.3f' % (n, RAT[n]) for n in ('Hips', 'Spine', 'Spine1', 'Spine2', 'Neck')))
leg_s = length(S['LeftUpLeg'], S['LeftLeg']) + length(S['LeftLeg'], S['LeftFoot']) + S['LeftFoot'][2]
leg_f = length(FJ['LeftUpLeg'], FJ['LeftLeg']) + length(FJ['LeftLeg'], FJ['LeftFoot']) + FJ['LeftFoot'][2]
tor_s = S['Neck'][2] - S['LeftUpLeg'][2]; tor_f = FJ['Neck'][2] - FJ['LeftUpLeg'][2]
log('RE-PROPORTION leg (hip joint to floor along the bones) %.3f m -> %.3f m (x%.3f); hip joint to neck %.3f m -> %.3f m (x%.3f); neck to top %.3f m -> %.3f m' %
    (leg_s, leg_f, leg_f / leg_s, tor_s, tor_f, tor_f / tor_s, spec['height'] - S['Neck'][2], FJ['Head'][2] - FJ['Neck'][2] + hs_ * (spec['height'] - S['Head'][2])))
Minv = np.stack([np.linalg.inv(M[n]) for n in names])
B = np.einsum('vb,bij->vij', W, Minv)
rest = np.einsum('vij,vj->vi', np.linalg.inv(B), np.concatenate([co, np.ones((nv, 1))], 1))[:, :3]
Mh = M['RightHand']
srest = (np.concatenate([sco, np.ones((len(sco), 1))], 1) @ Mh.T)[:, :3]
log('rest bounds: body', rest.min(0).round(3), rest.max(0).round(3), 'height', round(float(rest[:, 2].max() - rest[:, 2].min()), 4), ' staff', srest.min(0).round(3), srest.max(0).round(3))
# the Staff bone: head where the shaft passes through her fist, along the shaft, its side axis along the caduceus wings
gF = Mh[:3, :3] @ grip + Mh[:3, 3]; uF = Mh[:3, :3] @ ad; uF /= np.linalg.norm(uF)
top_ = (sc['head_from'] - a0[2]) / ad[2]                # the caduceus head starts this far along the shaft
hv = sco[((sco - a0) @ ad) > top_]; hoff = hv - hv.mean(0); hoff -= np.outer(hoff @ ad, ad)
span = np.linalg.svd(hoff)[2][0]; span -= ad * (span @ ad); span /= np.linalg.norm(span)
nF = Mh[:3, :3] @ np.cross(span, ad); nF /= np.linalg.norm(nF)
if os.environ.get('HERMES_DUMP'): np.savez(os.environ['HERMES_DUMP'], co=co, rest=rest, W=W, names=np.array(names), head=head, sco=sco, srest=srest)

# ------------------------------------------------------------------ 5. what lights up (second UV set), bind and export
gc = spec['glow']
white = (col.min(1) > 0.62) & (col.max(1) - col.min(1) < 0.22)
hx = S['Head'][0]
capwing = head & (z > gc['cap_wing_z']) & (abs(x - hx) > gc['cap_wing_r']) & ~hair & white      # the feathers, not the cap
bootwing = np.zeros(nv, bool)
for side in ('Left', 'Right'):
    rigid, _ = FOOT[side]; an = S[side + 'Foot']
    bootwing |= rigid & (z > lc['foot_cut'][0] * 0.55) & (np.linalg.norm(co[:, :2] - an[None, :2], axis=1) > lc['wing_r'] * 1.25) & (y > an[1] - 0.03)
glow_b = np.zeros((nv, 2)); glow_b[:, 0] = -1.0
glow_b[capwing, 0] = np.clip((x[capwing] - (hx - gc['cap_half'])) / (2 * gc['cap_half']), 0, 1); glow_b[capwing, 1] = 1.0
glow_b[bootwing, 1] = 1.0
sh_ = (sco - a0) @ ad
glow_s = np.zeros((len(sco), 2)); glow_s[:, 0] = -1.0; glow_s[:, 1] = sm(top_, top_ + 0.05, sh_)
log('glow: cap wing verts', int(capwing.sum()), 'boot wing verts', int(bootwing.sum()), 'staff head verts', int((glow_s[:, 1] > 0.5).sum()))
bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active = ob
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
for md in list(ob.modifiers): ob.modifiers.remove(md)
bpy.data.objects.remove(tmp)
ob.vertex_groups.clear()
for i, v in enumerate(ob.data.vertices): v.co = Vector(rest[i])
for i, v in enumerate(st.data.vertices): v.co = Vector(srest[i])
for o, g in ((ob, glow_b), (st, glow_s)):
    lay = o.data.uv_layers.new(name='Glow')
    for l in o.data.loops: lay.data[l.index].uv = (float(g[l.vertex_index, 0]), 1.0 - float(g[l.vertex_index, 1]))   # glTF stores v upside down
    for a in [a for a in o.data.attributes if a.name in ('part', 'hair', 'stub')]: o.data.attributes.remove(a)
gs = {n: ob.vertex_groups.new(name=P + n) for n in names}
for i in range(nv):
    for j in np.nonzero(W[i] > 0)[0]: gs[names[j]].add([i], float(W[i, j]), 'REPLACE')
st.vertex_groups.clear(); st.vertex_groups.new(name=P + 'Staff').add(list(range(len(sco))), 1.0, 'REPLACE')
bpy.ops.object.select_all(action='DESELECT'); st.select_set(True); ob.select_set(True); bpy.context.view_layer.objects.active = ob
bpy.ops.object.join()
before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=REF)
rig = [o for o in bpy.data.objects if o not in before and o.type == 'ARMATURE'][0]
for o in [o for o in bpy.data.objects if o not in before and o is not rig]: bpy.data.objects.remove(o)
bpy.ops.object.select_all(action='DESELECT'); rig.select_set(True); bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='EDIT')
inv = rig.matrix_world.inverted()
sb = rig.data.edit_bones.new(P + 'Staff'); sb.head = inv @ Vector(gF); sb.tail = inv @ Vector(gF + uF * 0.25); sb.parent = rig.data.edit_bones[P + 'RightHand']
sb.align_roll(inv.to_3x3() @ Vector(nF)); sb.use_deform = True
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active = ob
if ob.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
for e in ob.data.edges: e.use_edge_sharp = False
for p in ob.data.polygons: p.use_smooth = True
ob.data.update()
for old in list(bpy.data.materials): bpy.data.materials.remove(old)
for old in [m for m in bpy.data.meshes if m is not ob.data]: bpy.data.meshes.remove(old)
for old in list(bpy.data.images): bpy.data.images.remove(old)
im = bpy.data.images.load(os.path.join(SRC, 'albedo.png')); im.name = 'albedo'
size = int(cfg('texture', 0))
if size and im.size[0] > size: im.scale(size, size)
mat = bpy.data.materials.new('body'); mat.use_nodes = True; nt = mat.node_tree; bs = nt.nodes['Principled BSDF']
bs.inputs['Roughness'].default_value = cfg('roughness', 0.85); bs.inputs['Metallic'].default_value = 0
t = nt.nodes.new('ShaderNodeTexImage'); t.image = im; nt.links.new(t.outputs[0], bs.inputs['Base Color'])
ob.data.materials.clear(); ob.data.materials.append(mat)
for p in ob.data.polygons: p.material_index = 0
ob.name = 'Body'; ob.data.name = 'model'
ob.parent = rig; md = ob.modifiers.new('Armature', 'ARMATURE'); md.object = rig
bpy.ops.object.select_all(action='DESELECT'); rig.select_set(True); ob.select_set(True); bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_image_format='JPEG', export_image_quality=90, export_animations=False, export_yup=True, export_skins=True)

# ---- the skeleton splice: bone nodes, joint list and inverse bind matrices come from the reference file, byte for byte; the Staff bone is added after them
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
assert sorted(new_names) == sorted(ref_names + [P + 'Staff']), 'bone sets differ'
drift = 0.0
for n in ref['nodes']:
    if n['name'] in new_names:
        m = [q for q in new['nodes'] if q['name'] == n['name']][0]
        for key, d in (('translation', [0, 0, 0]), ('rotation', [0, 0, 0, 1]), ('scale', [1, 1, 1])):
            drift = max(drift, max(abs(a - b) for a, b in zip(n.get(key, d), m.get(key, d))))
n_ref = len(ref_names)
remap = [ref_names.index(n) if n in ref_names else n_ref for n in new_names]      # the Staff bone is joint number 70, after all of hers
mesh = new['meshes'][0]
for prim in mesh['primitives']:
    a, off, bv = view(new, prim['attributes']['JOINTS_0']); fmt = {5121: 'B', 5123: 'H'}[a['componentType']]; step = bv.get('byteStride') or struct.calcsize(fmt) * 4
    wa, woff, wbv = view(new, prim['attributes']['WEIGHTS_0']); wstep = wbv.get('byteStride') or 16
    for i in range(a['count']):
        j = struct.unpack_from('<4' + fmt, nbin, off + i * step); w = struct.unpack_from('<4f', nbin, woff + i * wstep)
        struct.pack_into('<4' + fmt, nbin, off + i * step, *[remap[q] if w[c] > 0 else 0 for c, q in enumerate(j)])
ia, ioff, ibv = view(ref, rsk['inverseBindMatrices']); ibm = bytes(rbin[ioff: ioff + ia['count'] * 64])
sa, soff, sbv = view(new, nsk['inverseBindMatrices']); si = new_names.index(P + 'Staff'); ibm += bytes(nbin[soff + si * 64: soff + si * 64 + 64])
while len(nbin) % 4: nbin.append(0)
new['bufferViews'].append({'buffer': 0, 'byteOffset': len(nbin), 'byteLength': len(ibm)}); nbin += ibm
new['accessors'].append({'bufferView': len(new['bufferViews']) - 1, 'componentType': 5126, 'count': n_ref + 1, 'type': 'MAT4'})
staff_node = {k_: v_ for k_, v_ in [q for q in new['nodes'] if q['name'] == P + 'Staff'][0].items() if k_ in ('name', 'translation', 'rotation', 'scale')}
nodes = json.loads(json.dumps(ref['nodes']))
for n in nodes:
    if 'mesh' in n: n['mesh'] = 0; n['skin'] = 0
hand = [n for n in nodes if n['name'] == P + 'RightHand'][0]; hand['children'] = hand.get('children', []) + [len(nodes)]
nodes.append(staff_node)
skin = json.loads(json.dumps(rsk)); skin['inverseBindMatrices'] = len(new['accessors']) - 1; skin['joints'] = skin['joints'] + [len(nodes) - 1]
new['nodes'] = nodes; new['skins'] = [skin]; new['scenes'] = json.loads(json.dumps(ref['scenes'])); new['scene'] = ref.get('scene', 0)
for m in new.get('materials', []): m['doubleSided'] = True         # as the reference; the game culls back faces itself
new['buffers'][0]['byteLength'] = len(nbin)
rawj = json.dumps(new, separators=(',', ':')).encode('utf-8'); rawj += b' ' * ((4 - len(rawj) % 4) % 4)
body = struct.pack('<II', len(rawj), 0x4E4F534A) + rawj + struct.pack('<II', len(nbin), 0x004E4942) + bytes(nbin)
open(OUT, 'wb').write(struct.pack('<III', 0x46546C67, 2, 12 + len(body)) + body)
log('skeleton copied from the reference: %d joints, plus the Staff bone as joint %d; Blender round-trip drift before the copy was %.2g' % (n_ref, n_ref, drift))
log('RIGGED', OUT, os.path.getsize(OUT), 'bytes; surfaces', len(mesh['primitives']), 'verts in file', sum(new['accessors'][q['attributes']['POSITION']]['count'] for q in mesh['primitives']),
    'triangles', sum(new['accessors'][q['indices']]['count'] for q in mesh['primitives']) // 3, 'uv sets', sum(1 for a in mesh['primitives'][0]['attributes'] if a.startswith('TEXCOORD')))
