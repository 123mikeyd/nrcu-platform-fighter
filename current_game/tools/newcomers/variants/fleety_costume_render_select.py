"""Select-screen picture for a Fleety costume that is a body of its own (costume 05, fleet/fleety_05.glb).
blender -b --factory-startup -P variants/fleety_costume_render_select.py -- <glb> <out.png> [angle degrees, default 24]
Same lights and camera rules as tools/newcomers/render_select.py and variants/realtimeuk_render_select.py. The picture is
648 x 2128 (twice the size of assets/costume_previews/fleety_01.png); halve it afterwards. He stands at ease with his arms
down, turned a little to the left of the picture like the drawn art of costumes 01 to 04."""
import bpy, sys, math
from mathutils import Vector, Matrix
argv = sys.argv[sys.argv.index("--") + 1:]
glb, o = argv[0], argv[1]; ang = float(argv[2]) if len(argv) > 2 else 24.0
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=glb)
arm = [x for x in bpy.data.objects if x.type == 'ARMATURE'][0]
bpy.context.view_layer.objects.active = arm
def aim(bn, ch, want):
    b = arm.pose.bones[bn]; c = arm.pose.bones[ch]
    now = (c.head - b.head).normalized(); q = now.rotation_difference(Vector(want).normalized())
    mt = b.matrix.copy(); h = mt.to_translation()
    b.matrix = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ mt; bpy.context.view_layer.update()
# x = his left, y = behind him, z = up
aim('RightArm', 'RightForeArm', (-0.13, 0.08, -0.98)); aim('RightForeArm', 'RightHand', (-0.02, -0.20, -0.98))
aim('LeftArm', 'LeftForeArm', (0.14, 0.05, -0.98)); aim('LeftForeArm', 'LeftHand', (0.05, -0.26, -0.96))
aim('LeftUpLeg', 'LeftLeg', (0.10, -0.04, -1)); aim('LeftLeg', 'LeftFoot', (0.05, 0.08, -1))
aim('RightUpLeg', 'RightLeg', (-0.09, 0.02, -1)); aim('RightLeg', 'RightFoot', (-0.05, 0.08, -1))
for n in ('LeftFoot', 'RightFoot'):
    b = arm.pose.bones[n]; rest = arm.data.bones[n].matrix_local.copy(); m = rest.copy(); m.translation = b.matrix.to_translation(); b.matrix = m; bpy.context.view_layer.update()
s = bpy.context.scene; dg = bpy.context.evaluated_depsgraph_get(); pts = []
for x in bpy.data.objects:
    if x.type == 'MESH' and len(x.data.vertices) > 200:
        e = x.evaluated_get(dg); pts += [e.matrix_world @ v.co for v in e.data.vertices]
    elif x.type == 'MESH': x.hide_render = True
a = math.radians(ang); d = Vector((math.sin(a), -math.cos(a), .06)).normalized(); r = Vector((math.cos(a), math.sin(a), 0))
us = [p.dot(r) for p in pts]; zs = [p.z for p in pts]; c = r * ((min(us) + max(us)) / 2) + Vector((0, 0, (min(zs) + max(zs)) / 2))
cd = bpy.data.cameras.new('c'); cam = bpy.data.objects.new('c', cd); s.collection.objects.link(cam); s.camera = cam; cd.type = 'ORTHO'; cam.location = c + d * 8; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
H = (max(zs) - min(zs))
s.render.resolution_x = 648; s.render.resolution_y = 2128; cd.sensor_fit = 'VERTICAL'; cd.ortho_scale = H / .94
w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.42, .45, .52, 1)
for e, p in (((48, 0, 35), 2.6), ((70, 0, -150), 2.2)):
    l = bpy.data.lights.new('l', 'SUN'); l.energy = p; q = bpy.data.objects.new('l', l); q.rotation_euler = [math.radians(v) for v in e]; s.collection.objects.link(q)
s.render.film_transparent = True; s.view_settings.view_transform = 'Standard'; s.render.engine = 'CYCLES'; s.cycles.samples = 96
s.render.filepath = o; bpy.ops.render.render(write_still=True)
print("width of the figure in the picture: %.0f of 648 px" % ((max(us) - min(us)) / cd.ortho_scale * 2128))
