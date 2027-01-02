# Select-screen art for Cthulhu: tools/newcomers/render_select.py, fitted to his width instead of his height.
# He is as wide as he is tall (wings), so the stock framing (height fills the card) cuts his head and wings off.
# blender -b -P cthulhu_render_select.py -- <glb> <out.png> <angle>
import bpy,sys,os,math
from mathutils import Vector
glb,o,ang=sys.argv[-3:]
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=glb)
s=bpy.context.scene;dg=bpy.context.evaluated_depsgraph_get();pts=[]
for x in bpy.data.objects:
    if x.type=='MESH' and len(x.data.vertices)>200:
        e=x.evaluated_get(dg);pts+=[e.matrix_world@v.co for v in e.data.vertices]
    elif x.type=='MESH':x.hide_render=True
a=math.radians(float(ang));d=Vector((math.sin(a),-math.cos(a),.06)).normalized();r=Vector((math.cos(a),math.sin(a),0))
us=[p.dot(r) for p in pts];zs=[p.z for p in pts]
H=(max(zs)-min(zs));Wd=(max(us)-min(us))
scale=max(H/.93,Wd/.95*1722/764)          # vertical extent of the picture in metres
feet=0.74                                 # his feet stand this far down the card, so the top 510 rows (the icon) hold all of his head and wings
c=r*((min(us)+max(us))/2)+Vector((0,0,min(zs)+scale*(feet-0.5)))
cd=bpy.data.cameras.new('c');cam=bpy.data.objects.new('c',cd);s.collection.objects.link(cam);s.camera=cam;cd.type='ORTHO';cam.location=c+d*8;cam.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
s.render.resolution_x=764;s.render.resolution_y=1722;cd.sensor_fit='VERTICAL';cd.ortho_scale=scale
w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.42,.45,.52,1)
for e,p in(((48,0,35),2.6),((70,0,-150),2.2)):
    l=bpy.data.lights.new('l','SUN');l.energy=p;q=bpy.data.objects.new('l',l);q.rotation_euler=[math.radians(v) for v in e];s.collection.objects.link(q)
s.render.film_transparent=True;s.view_settings.view_transform='Standard';s.render.engine='CYCLES';s.cycles.samples=96
s.render.filepath=o;bpy.ops.render.render(write_still=True)
