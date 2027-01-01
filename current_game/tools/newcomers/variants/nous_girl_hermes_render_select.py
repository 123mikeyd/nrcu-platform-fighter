# Select-screen picture of Nous Girl in the Hermes armour (assets/costume_previews/nous_girl_05.png).
# blender -b --factory-startup -P variants/nous_girl_hermes_render_select.py -- <nous_girl_hermes.glb> <out.png> <angle>
# The same camera, lights and size as render_select.py, which made the other previews. Her right hand holds the caduceus
# with its foot on the floor at her right side, as Mike modelled it (the same hold as newcomers/nous_girl/staff.gd).
import bpy, sys, math
from mathutils import Vector, Matrix, Quaternion
glb, o, ang = sys.argv[-3:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=glb)
arm = [x for x in bpy.data.objects if x.type == 'ARMATURE'][0]; bpy.context.view_layer.objects.active = arm
P = 'mixamorig_'; pb = arm.pose.bones; rb = arm.data.bones
def turn_bone(b, q):
    mt = b.matrix.copy(); h = mt.to_translation(); b.matrix = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ mt; bpy.context.view_layer.update()
def aim(bn, ch, want):
    b = pb[P + bn]; c = pb[P + ch]; turn_bone(b, (c.head - b.head).normalized().rotation_difference(Vector(want).normalized()))
def across(v, d): return v - d * v.dot(d)
# left arm hangs, a little forward; head turned a touch toward the staff
aim('LeftArm', 'LeftForeArm', (0.20, 0.03, -1)); aim('LeftForeArm', 'LeftHand', (0.12, -0.30, -1))
turn_bone(pb[P + 'Head'], Quaternion((0, 0, 1), math.radians(-10)))
# right arm: fist round the shaft
base = Vector((-0.31, -0.09, 0.012)); d = Vector((0.03, 0.0, 1.0)).normalized(); up = Vector((0, 0, 1))
staff = rb[P + 'Staff']; hand = rb[P + 'RightHand']
shoulder = pb[P + 'RightArm'].head.copy()
fist = base + d * ((shoulder.z - 0.185 - base.z) / d.z)
shaft_rest = (staff.tail_local - staff.head_local).normalized(); reach_rest = staff.head_local - hand.head_local
a = (rb[P + 'RightForeArm'].head_local - rb[P + 'RightArm'].head_local).length; b = (hand.head_local - rb[P + 'RightForeArm'].head_local).length
turn = shaft_rest.rotation_difference(d)
out = across(turn @ reach_rest, d); want = across(fist - (shoulder - up * a * 0.85), d)
turn = Quaternion(d, math.atan2(d.dot(out.cross(want)), out.dot(want))) @ turn
wrist = fist - turn @ reach_rest
line = wrist - shoulder; dist = min(max(line.length, abs(a - b) + 0.03), (a + b) * 0.995); line.normalize()
pole = across(Vector((-0.30, 0.50, -0.80)), line).normalized(); along = (a * a - b * b + dist * dist) / (2 * dist)
aim('RightArm', 'RightForeArm', line * along + pole * math.sqrt(max(0.0, a * a - along * along)))
# the crook of the elbow faces the way the forearm folds
u = pb[P + 'RightArm']; axis = (pb[P + 'RightForeArm'].head - u.head).normalized(); lower = (shoulder + line * dist - pb[P + 'RightForeArm'].head).normalized()
have = across((u.matrix.to_3x3() @ rb[P + 'RightArm'].matrix_local.to_3x3().inverted()) @ Vector((0, -1, 0)), axis); fold = across(lower, axis)
if have.length > 0.05 and fold.length > 0.05: turn_bone(u, Quaternion(axis, math.atan2(axis.dot(have.cross(fold)), have.dot(fold))))
aim('RightForeArm', 'RightHand', lower)
h = pb[P + 'RightHand']; h.matrix = Matrix.Translation(h.head) @ (turn.to_matrix() @ hand.matrix_local.to_3x3()).to_4x4(); bpy.context.view_layer.update()
# the staff: foot on the floor, wings square to the camera
body = [x for x in bpy.data.objects if x.type == 'MESH' and len(x.data.vertices) > 200][0]
gi = body.vertex_groups[P + 'Staff'].index
below = -min((v.co - staff.head_local).dot(shaft_rest) for v in body.data.vertices if any(g.group == gi and g.weight > 0.5 for g in v.groups))
ca = math.radians(float(ang)); right = Vector((math.cos(ca), math.sin(ca), 0)); side = across(right, d).normalized()
m = Matrix((side, d, side.cross(d))).transposed().to_4x4(); m.translation = base + d * below
pb[P + 'Staff'].matrix = m; bpy.context.view_layer.update()
s = bpy.context.scene; dg = bpy.context.evaluated_depsgraph_get(); pts = []
for x in bpy.data.objects:
    if x.type == 'MESH' and len(x.data.vertices) > 200:
        e = x.evaluated_get(dg); pts += [e.matrix_world @ v.co for v in e.data.vertices]
    elif x.type == 'MESH': x.hide_render = True
dv = Vector((math.sin(ca), -math.cos(ca), .06)).normalized(); r = Vector((math.cos(ca), math.sin(ca), 0))
us = [p.dot(r) for p in pts]; zs = [p.z for p in pts]; c = r * ((min(us) + max(us)) / 2) + Vector((0, 0, (min(zs) + max(zs)) / 2))
cd = bpy.data.cameras.new('c'); cam = bpy.data.objects.new('c', cd); s.collection.objects.link(cam); s.camera = cam; cd.type = 'ORTHO'; cam.location = c + dv * 8; cam.rotation_euler = (-dv).to_track_quat('-Z', 'Y').to_euler()
H = (max(zs) - min(zs))
s.render.resolution_x = 764; s.render.resolution_y = 1722; cd.sensor_fit = 'VERTICAL'; cd.ortho_scale = H / .93
w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.42, .45, .52, 1)
for e, p in (((48, 0, 35), 2.6), ((70, 0, -150), 2.2)):
    l = bpy.data.lights.new('l', 'SUN'); l.energy = p; q = bpy.data.objects.new('l', l); q.rotation_euler = [math.radians(v) for v in e]; s.collection.objects.link(q)
s.render.film_transparent = True; s.view_settings.view_transform = 'Standard'; s.render.engine = 'CYCLES'; s.cycles.samples = 96
s.render.filepath = o; bpy.ops.render.render(write_still=True)
print('PREVIEW', o, 'staff below the grip', round(below, 3), 'fist at', [round(v, 3) for v in fist])
