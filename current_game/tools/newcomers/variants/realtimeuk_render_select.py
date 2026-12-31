"""Select-screen art for RealtimeUK on Fleety's skeleton: his idle bearing, hands clasped behind his back.
blender -b --factory-startup -P render_select_ruk.py -- <glb> <out.png> <angle degrees>
Same camera, lights and size as tools/newcomers/render_select.py (764x1722, halved afterwards)."""
import bpy, sys, math
from mathutils import Vector, Matrix
glb, o, ang = sys.argv[-3:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=glb)
arm = [x for x in bpy.data.objects if x.type == 'ARMATURE'][0]
bpy.context.view_layer.objects.active = arm
def aim(bn, ch, want):
    b = arm.pose.bones[bn]; c = arm.pose.bones[ch]
    now = (c.head - b.head).normalized(); q = now.rotation_difference(Vector(want).normalized())
    mt = b.matrix.copy(); h = mt.to_translation()
    b.matrix = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ mt; bpy.context.view_layer.update()
# x = his left, y = behind him, z = up
aim('RightArm', 'RightForeArm', (-0.30, 0.42, -0.85)); aim('RightForeArm', 'RightHand', (0.80, 0.42, -0.42))
aim('LeftArm', 'LeftForeArm', (0.30, 0.42, -0.85)); aim('LeftForeArm', 'LeftHand', (-0.80, 0.42, -0.36))
aim('LeftUpLeg', 'LeftLeg', (0.10, -0.05, -1)); aim('LeftLeg', 'LeftFoot', (0.04, 0.10, -1))
aim('RightUpLeg', 'RightLeg', (-0.12, 0.02, -1)); aim('RightLeg', 'RightFoot', (-0.05, 0.08, -1))
for n in ('LeftFoot', 'RightFoot'):
    b = arm.pose.bones[n]; rest = arm.data.bones[n].matrix_local.copy(); m = rest.copy(); m.translation = b.matrix.to_translation(); b.matrix = m; bpy.context.view_layer.update()
s = bpy.context.scene; dg = bpy.context.evaluated_depsgraph_get(); pts = []
for x in bpy.data.objects:
    if x.type == 'MESH' and len(x.data.vertices) > 200:
        e = x.evaluated_get(dg); pts += [e.matrix_world @ v.co for v in e.data.vertices]
    elif x.type == 'MESH': x.hide_render = True
a = math.radians(float(ang)); d = Vector((math.sin(a), -math.cos(a), .06)).normalized(); r = Vector((math.cos(a), math.sin(a), 0))
us = [p.dot(r) for p in pts]; zs = [p.z for p in pts]; c = r * ((min(us) + max(us)) / 2) + Vector((0, 0, (min(zs) + max(zs)) / 2))
cd = bpy.data.cameras.new('c'); cam = bpy.data.objects.new('c', cd); s.collection.objects.link(cam); s.camera = cam; cd.type = 'ORTHO'; cam.location = c + d * 8; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
H = (max(zs) - min(zs))
s.render.resolution_x = 764; s.render.resolution_y = 1722; cd.sensor_fit = 'VERTICAL'; cd.ortho_scale = H / .93
w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.42, .45, .52, 1)
for e, p in (((48, 0, 35), 2.6), ((70, 0, -150), 2.2)):
    l = bpy.data.lights.new('l', 'SUN'); l.energy = p; q = bpy.data.objects.new('l', l); q.rotation_euler = [math.radians(v) for v in e]; s.collection.objects.link(q)
s.render.film_transparent = True; s.view_settings.view_transform = 'Standard'; s.render.engine = 'CYCLES'; s.cycles.samples = 96
s.render.filepath = o; bpy.ops.render.render(write_still=True)
