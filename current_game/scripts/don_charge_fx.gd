extends Node3D
# Original procedural audition art/audio; no sampled voice or licensed recording.
var orb:MeshInstance3D
var shell:MeshInstance3D
var core:MeshInstance3D
var traces:MeshInstance3D
var audio:AudioStreamPlayer
var burst:AudioStreamPlayer
var phase:=0.0
var fired:=false
var charging:=false
func mat(c:Color)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color=c;m.cull_mode=BaseMaterial3D.CULL_DISABLED
 return m
func mesh_node(mesh:Mesh,color:Color)->MeshInstance3D:
 var n:=MeshInstance3D.new();n.mesh=mesh;n.material_override=mat(color);add_child(n);return n
func _ready():
 top_level=true;global_transform=Transform3D.IDENTITY
 var sphere:=SphereMesh.new();sphere.radius=.16;sphere.height=.32
 orb=mesh_node(sphere,Color(.86,.99,1))
 var tube:=CylinderMesh.new();tube.top_radius=.34;tube.bottom_radius=.16;tube.height=1; tube.radial_segments=32
 shell=mesh_node(tube,Color(.015,.5,1))
 shell.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 shell.material_override.albedo_color=Color(.015,.55,1,.42)
 shell.material_override.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 var inner:=CylinderMesh.new();inner.top_radius=.23;inner.bottom_radius=.075;inner.height=1;inner.radial_segments=32
 core=mesh_node(inner,Color(.85,1,1))
 traces=mesh_node(ImmediateMesh.new(),Color(.5,.95,1))
 var sustain:AudioStreamWAV=load('res://assets/don_charge_audio/charge_sustain.wav').duplicate()
 sustain.loop_mode=AudioStreamWAV.LOOP_FORWARD;sustain.loop_begin=198450;sustain.loop_end=286650
 audio=AudioStreamPlayer.new();audio.stream=sustain;audio.volume_db=-14;audio.bus='SFX';audio.max_polyphony=1;add_child(audio)
 burst=AudioStreamPlayer.new();burst.stream=load('res://assets/don_charge_audio/release.wav');burst.volume_db=-10;add_child(burst)
 stop()
func begin():
 if charging:return
 charging=true;phase=0;fired=false;show();traces.show();burst.stop();audio.play()
func stop():
 charging=false
 hide()
 if audio:audio.stop()
 if burst:burst.stop()
func line(mesh:ImmediateMesh,a:Vector3,b:Vector3,width:float):
 var side:Vector3=(b-a).cross(Vector3(0,0,1)).normalized()*width
 mesh.surface_add_vertex(a-side);mesh.surface_add_vertex(a+side);mesh.surface_add_vertex(b+side)
 mesh.surface_add_vertex(a-side);mesh.surface_add_vertex(b+side);mesh.surface_add_vertex(b-side)
func charge(p:Vector3,amount:float):
 phase+=1.0/60;orb.show();shell.hide();core.hide();orb.global_position=p
 orb.scale=Vector3.ONE*(.35+amount*.8)
 var m:ImmediateMesh=traces.mesh;m.clear_surfaces();m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 9:
  var angle:float=i*TAU/9+phase*.35
  var dir:=Vector3(cos(angle),sin(angle),sin(angle*2)*.2)
  var extent:float=(.25+amount*.55)*(.8+.2*sin(phase*6+i))
  line(m,p+dir*.12,p+dir*extent,.006+amount*.008)
 m.surface_end()
func release_effect(p:Vector3,end:Vector3,t:float):
 if not fired:charging=false;audio.stop();burst.play();fired=true
 orb.show();shell.show();core.show();orb.global_position=p;orb.scale=Vector3.ONE*1.35
 var dir:Vector3=(end-p).normalized();var length:float=p.distance_to(end)
 for n in [shell,core]:
  n.global_position=(p+end)*.5;n.rotation.z=-atan2(dir.x,dir.y);n.scale=Vector3(1,length,1)
 var side:=Vector3(-dir.y,dir.x,0);var m:ImmediateMesh=traces.mesh;m.clear_surfaces();m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 for strand in 3:
  for i in 45:
   var u:float=i/45.0;var v:float=(i+1)/45.0
   var a:float=u*TAU*1.6-t*13+strand*TAU/3;var b:float=v*TAU*1.6-t*13+strand*TAU/3
   line(m,p+dir*(u*length)+side*sin(a)*(.17+u*.28)+Vector3(0,0,cos(a)*.2),p+dir*(v*length)+side*sin(b)*(.17+v*.28)+Vector3(0,0,cos(b)*.2),.016)
 for i in 48:
  var a:float=i/48.0*TAU*.85+t*5;var b:float=(i+1)/48.0*TAU*.85+t*5
  line(m,p+Vector3(cos(a),sin(a),.03)*(.55+t*.3),p+Vector3(cos(b),sin(b),.03)*(.55+t*.3),.025)
 for i in 15:
  var u:float=fposmod(i*.177+t*1.8,1);var off:float=sin(i*9.2)*(.35+u*.3)
  var q:Vector3=p+dir*(u*length)+side*off
  line(m,q,q+dir*.11,.025)
 m.surface_end()
