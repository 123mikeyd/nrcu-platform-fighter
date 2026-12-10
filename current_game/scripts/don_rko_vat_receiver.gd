extends MeshInstance3D

var native_vat:=true
var sampling_ready:=false
var source_time:=0.0
var target
var kit
var data:Dictionary
var payload:PackedByteArray
var entry:Array=[]
var contact_id:=0
var contact_offset:=Vector3.ZERO
var bind_error:=0.0
var socket_id:=0
var start_time:=0.0
var start_origin:=Vector3.ZERO
var victim_origin:=Vector3.ZERO
var root_displacement:=Vector3.ZERO
var restored:=false
var view
const P="res://assets/rko_receiving/don_native/"
func _ready():
 var cached:Dictionary=preload("res://scripts/rko_source_cache.gd").native_vat()
 data=cached.meta;payload=cached.bytes
func index_at(t:float)->float:
 var n:int=data.times.size()-1
 if t>=data.times[n-1]:return n-1+clampf(inverse_lerp(data.times[n-1],data.times[n],t),0,1)
 return clampf(t*30,0,n)
func raw(id:int,t:float)->Vector3:
 var f:float=index_at(t);var a:int=int(f);var b:int=mini(a+1,data.times.size()-1)
 var i:int=(a*8192+id)*12;var j:int=(b*8192+id)*12
 return Vector3(payload.decode_float(i),payload.decode_float(i+4),payload.decode_float(i+8)).lerp(Vector3(payload.decode_float(j),payload.decode_float(j+4),payload.decode_float(j+8)),f-a)
func source_root(t:float)->Vector3:
 var f:float=index_at(t);var a:int=int(f);var b:int=mini(a+1,data.times.size()-1)
 return Vector3(data.roots[a][0],0,data.roots[a][2]).lerp(Vector3(data.roots[b][0],0,data.roots[b][2]),f-a)
func bind_native(victim,owner_kit,id:int,point:Vector3):
 target=victim;kit=owner_kit;socket_id=id;start_time=kit.elapsed;victim_origin=target.global_position
 view=target._visual_root.get_node("DonPiedroVisual")
 var h=target.get_node("BodyHurtboxes");h.sync()
 var captured:Array=[];var best:=INF
 for i in 7770:
  var p:Vector3=h.vertex(i);captured.append(p)
  if p.distance_squared_to(point)<best:best=p.distance_squared_to(point);contact_id=i
 contact_offset=captured[contact_id]-point
 rotation.y=0 if kit.direction>0 else PI
 global_position=point-global_basis*raw(contact_id,start_time);start_origin=global_position
 var bytes:=PackedByteArray();bytes.resize(8192*12)
 for i in 7770:
  var p:Vector3=to_local(captured[i]);entry.append(p)
  for axis in 3:bytes.encode_float(i*12+axis*4,p[axis])
 mesh=view.body.mesh.duplicate();mesh.custom_aabb=AABB(Vector3(-8,-4,-5),Vector3(16,10,10))
 var shader:=Shader.new();shader.code="""shader_type spatial;render_mode cull_disabled;
 uniform sampler2D poses:filter_nearest;uniform sampler2D normals:filter_nearest;uniform sampler2D entry:filter_nearest;uniform sampler2D skin:source_color,filter_linear_mipmap_anisotropic;
 uniform float frame=0.;uniform int count=112;uniform float enter=0.;uniform float finish=0.;uniform vec3 offset=vec3(0.);
 vec3 pt(sampler2D tex,int id,int f){return texelFetch(tex,ivec2(id%2048,f*4+id/2048),0).rgb;}
 void vertex(){int id=int(UV2.x+.5);int a=clamp(int(frame),0,count-1);int b=min(a+1,count-1);vec3 p=mix(pt(poses,id,a),pt(poses,id,b),fract(frame));VERTEX=mix(mix(pt(entry,id,0),p,enter),pt(entry,id,0)+offset,finish);NORMAL=normalize(mix(pt(normals,id,a),pt(normals,id,b),fract(frame)));}
 void fragment(){ALBEDO=texture(skin,UV).rgb;ROUGHNESS=.8;}
 """
 var mat:=ShaderMaterial.new();mat.shader=shader;material_override=mat
 var cached:Dictionary=preload("res://scripts/rko_source_cache.gd").native_vat()
 mat.set_shader_parameter("poses",cached.positions)
 mat.set_shader_parameter("normals",cached.normals)
 mat.set_shader_parameter("entry",ImageTexture.create_from_image(Image.create_from_data(2048,4,false,Image.FORMAT_RGBF,bytes)))
 mat.set_shader_parameter("skin",view.material.get_shader_parameter("painted_albedo"));mat.set_shader_parameter("count",data.times.size())
 view.manual_review=true;target._visual_root.hide();sampling_ready=true;display(start_time)


 for i in 7770:bind_error=maxf(bind_error,to_global(entry[i]).distance_to(captured[i]))
 assert(bind_error<.00001,"Native VAT receiver moved at bind")
func recovery_offset()->Vector3:return global_basis.inverse()*(target.global_position-victim_origin+start_origin-global_position)
func world_vertex(id:int)->Vector3:
 var p:Vector3=entry[id].lerp(raw(id,source_time),smoothstep(start_time,start_time+.12,source_time))
 return to_global(p.lerp(entry[id]+recovery_offset(),smoothstep(3.55,float(data.times[-1]),source_time)))
func display(t:float):
 if restored or not sampling_ready:return
 source_time=t
 if t<1.0:
  var attacker=kit.actor._visual_root.get_node("DonPiedroVisual")
  var socket:Vector3=attacker.to_global(kit.position_at(kit.clip("rko"),socket_id,minf(kit.elapsed,kit.impact_time())))
  global_position=socket+contact_offset-global_basis*entry[contact_id].lerp(raw(contact_id,t),smoothstep(start_time,start_time+.12,t))
  global_position.y=lerpf(global_position.y,victim_origin.y,smoothstep(.78,1.0,t))
 else:global_position.y=victim_origin.y
 root_displacement=Vector3((global_position.x-start_origin.x)*kit.direction+source_root(t).x-source_root(start_time).x,0,0)
 material_override.set_shader_parameter("frame",index_at(t));material_override.set_shader_parameter("enter",smoothstep(start_time,start_time+.12,t));material_override.set_shader_parameter("finish",smoothstep(3.55,float(data.times[-1]),t));material_override.set_shader_parameter("offset",recovery_offset())
func root_at(_t:float)->Vector3:return root_displacement
func restore():
 if restored:return
 if sampling_ready and is_instance_valid(target) and is_instance_valid(kit) and target.caught_by==kit and target.controls_enabled and target.stocks>0 and source_time<3.55:
  var bridge=preload("res://scripts/don_rko_vat_handoff.gd").new();target.add_child(bridge);bridge.bind(target,self)
 restored=true;sampling_ready=false
 if is_instance_valid(target):target._visual_root.show()
 if is_instance_valid(view):view.manual_review=false
func _exit_tree():restore()
