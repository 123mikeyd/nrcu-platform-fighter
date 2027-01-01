# Select-screen art for either of GottZ's bodies. From tools/newcomers/render_select.py, with his own pose:
#   blender -b --factory-startup -P variants/gottz_render_select.py -- <body.glb> <out.png> <angle, degrees>
# Near hand at his jacket pocket, the other arm hanging. Whatever is amber in the texture (the Street Rider's visor,
# helmet discs and collar piping) is lit, as it is in a match. Output: 382 x 861, transparent. The icon is its top 510 rows.
import bpy, sys, math
from mathutils import Vector, Matrix
glb, o, ang = sys.argv[-3:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=glb)
arm = [x for x in bpy.data.objects if x.type == 'ARMATURE'][0]
bpy.context.view_layer.objects.active = arm
for s, d, f in (('Left', Vector((.20, -.04, -1)), Vector((.10, -.22, -1))), ('Right', Vector((-.40, .44, -.80)), Vector((.50, -.66, -.56)))):
    for bn, ch, want in ((s + 'Arm', s + 'ForeArm', d), (s + 'ForeArm', s + 'Hand', f)):
        b = arm.pose.bones['mixamorig_' + bn]; c = arm.pose.bones['mixamorig_' + ch]
        now = (c.head - b.head).normalized(); q = now.rotation_difference(want.normalized())
        mt = b.matrix.copy(); h = mt.to_translation(); b.matrix = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ mt; bpy.context.view_layer.update()
# the visor glows
for mat in bpy.data.materials:
    if not mat.use_nodes: continue
    nt = mat.node_tree; bs = nt.nodes.get('Principled BSDF'); tex = [n for n in nt.nodes if n.type == 'TEX_IMAGE']
    if not bs or not tex: continue
    sep = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(tex[0].outputs[0], sep.inputs[0])
    def math_node(op, a, b):
        n = nt.nodes.new('ShaderNodeMath'); n.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: nt.links.new(v, n.inputs[i])
        return n.outputs[0]
    warm = math_node('GREATER_THAN', math_node('SUBTRACT', sep.outputs[0], sep.outputs[2]), 0.12)     # red well above blue
    gold = math_node('GREATER_THAN', math_node('SUBTRACT', sep.outputs[1], sep.outputs[2]), 0.05)     # and green above blue: amber, not magenta
    mask = math_node('MULTIPLY', math_node('MULTIPLY', warm, gold), math_node('LESS_THAN', sep.outputs[2], 0.05))   # and almost no blue: not skin
    nt.links.new(tex[0].outputs[0], bs.inputs['Emission Color']); nt.links.new(math_node('MULTIPLY', mask, 6.0), bs.inputs['Emission Strength'])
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
s.render.resolution_percentage = 50
s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'
s.render.filepath = o; bpy.ops.render.render(write_still=True)
print('SELECT', o)
