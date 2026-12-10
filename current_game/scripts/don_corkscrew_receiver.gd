extends MeshInstance3D
var frames_count:=0
var roots:Array=[]
var times:Array=[]
var native_target
var recovery_ready:=false
var recovery_root:=Vector3.ZERO
var recovery_matches:=0
var recovery_total:=0
var source_time:=0.0
var restored:=false
var recovery_metadata:Dictionary={}
var recovery_endpoint:PackedByteArray
var corkscrew_lane:="front"
var fitted_path:String
var source_metadata:Dictionary
func _ready():
 var p:String="res://assets/don_corkscrew/"+corkscrew_lane+"/"
 fitted_path=p
 var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(p+"meta.json"));frames_count=d.frames.size()
 roots=d.receiver_roots;source_metadata=d
 times=d.times
 var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
 var vs:=PackedVector3Array();var uv:=PackedVector2Array();var colors:=PackedVector2Array()
 for vertex in d.receiver_ids.size():


  var i:int=(vertex/3)*3+[0,2,1][vertex%3]
  var a:Array=d.receiver_vertices[i];vs.append(Vector3(a[0],a[1],a[2]));a=d.receiver_uv[i];uv.append(Vector2(a[0],1.0-float(a[1])));colors.append(Vector2(int(d.receiver_ids[i])%2048,int(d.receiver_ids[i])/2048))
 arrays[Mesh.ARRAY_VERTEX]=vs;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_TEX_UV2]=colors
 var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);m.custom_aabb=AABB(Vector3(-5,-2,-4),Vector3(10,8,8));mesh=m
 var s:=Shader.new();s.code="""shader_type spatial;render_mode cull_disabled;
uniform sampler2D poses:filter_nearest;uniform sampler2D normals:filter_nearest;uniform sampler2D skin:source_color,filter_linear_mipmap_anisotropic,repeat_disable;uniform float sample_frame=0.0;uniform int count=239;
uniform sampler2D recovery:filter_nearest;uniform sampler2D recovery_normals:filter_nearest;uniform float recovery_weight=0.0;uniform vec3 recovery_offset=vec3(0.0);
vec3 pt(sampler2D tex,int id,int frame){return texelFetch(tex,ivec2(id%2048,frame*8+id/2048),0).rgb;}
void vertex(){int id=int(UV2.x+.5)+int(UV2.y+.5)*2048;int a=clamp(int(sample_frame),0,count-1);int b=min(a+1,count-1);VERTEX=mix(pt(poses,id,a),pt(poses,id,b),fract(sample_frame));NORMAL=normalize(mix(pt(normals,id,a),pt(normals,id,b),fract(sample_frame)));if(recovery_weight>0.0){VERTEX=mix(VERTEX,pt(recovery,id,0)+recovery_offset,recovery_weight);NORMAL=normalize(mix(NORMAL,pt(recovery_normals,id,0),recovery_weight));}}
void fragment(){ALBEDO=texture(skin,UV).rgb;ROUGHNESS=.8;}
"""
 var mat:=ShaderMaterial.new();mat.shader=s
 mat.set_shader_parameter("poses",ImageTexture.create_from_image(Image.create_from_data(2048,frames_count*8,false,Image.FORMAT_RGBF,FileAccess.get_file_as_bytes(fitted_path+"receiver_positions.bin"))))
 mat.set_shader_parameter("normals",ImageTexture.create_from_image(Image.create_from_data(2048,frames_count*8,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(fitted_path+"receiver_normals.bin"))))
 mat.set_shader_parameter("skin",load("res://assets/costumes/doge_man/01_Original.png"));mat.set_shader_parameter("count",frames_count);material_override=mat
func display(time:float):
 source_time=time
 material_override.set_shader_parameter("sample_frame",index_at(time))
 if time>=2.95 and not recovery_ready and is_instance_valid(native_target):prepare_recovery()
 if recovery_ready:
  material_override.set_shader_parameter("recovery_weight",smoothstep(3.0,float(times[-1]),time))
  material_override.set_shader_parameter("recovery_offset",global_basis.inverse()*(native_target.global_position-recovery_root))
func uv_key(v:Vector2)->Vector2i:return Vector2i(roundi(v.x*100000),roundi(v.y*100000))
func prepare_recovery():
 var uvmap:Dictionary={}
 for node in native_target._visual_root.find_children("*","MeshInstance3D",true,false):
  if node.mesh==null or not node.visible:continue
  var baked:Mesh=node.bake_mesh_from_current_skeleton_pose() if node.skin!=null else node.mesh
  for s in baked.get_surface_count():
   var arr:Array=baked.surface_get_arrays(s)
   var vs:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV];var ns:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
   for i in uv.size():
    var key:Vector2i=uv_key(uv[i])
    if not uvmap.has(key):uvmap[key]=[]
    uvmap[key].append([to_local(node.to_global(vs[i])),(global_basis.inverse()*node.global_basis*ns[i]).normalized()])
 if recovery_metadata.is_empty():recovery_metadata=JSON.parse_string(FileAccess.get_file_as_string("res://assets/don_rko_accepted/meta.json"))
 if recovery_endpoint.is_empty():recovery_endpoint=FileAccess.get_file_as_bytes(fitted_path+"receiver_positions.bin")
 var d:Dictionary=recovery_metadata
 var poses:PackedByteArray=recovery_endpoint
 var out:=PackedByteArray();out.resize(16384*12);var normals:=out.duplicate()
 recovery_total=d.receiver_ids.size();recovery_matches=0
 for i in recovery_total:
  var uv:=Vector2(d.receiver_uv[i][0],1.0-float(d.receiver_uv[i][1]));var key:Vector2i=uv_key(uv)
  if not uvmap.has(key):continue
  recovery_matches+=1
  var id:int=int(d.receiver_ids[i]);var at:int=((d.frames.size()-1)*16384+id)*12
  var endpoint:=Vector3(poses.decode_float(at),poses.decode_float(at+4),poses.decode_float(at+8))
  var best:Array=uvmap[key][0];var distance:float=endpoint.distance_squared_to(best[0])
  for candidate in uvmap[key]:
   var dd:float=endpoint.distance_squared_to(candidate[0])
   if dd<distance:best=candidate;distance=dd
  for axis in 3:out.encode_float(id*12+axis*4,best[0][axis]);normals.encode_float(id*12+axis*4,best[1][axis])
 recovery_ready=recovery_matches==recovery_total
 if not recovery_ready:push_error("RKO native recovery UV correspondence incomplete");return
 recovery_root=native_target.global_position
 material_override.set_shader_parameter("recovery",ImageTexture.create_from_image(Image.create_from_data(2048,8,false,Image.FORMAT_RGBF,out)))
 material_override.set_shader_parameter("recovery_normals",ImageTexture.create_from_image(Image.create_from_data(2048,8,false,Image.FORMAT_RGBF,normals)))
func index_at(time:float)->float:
 var n:int=times.size()-1
 if time>=float(times[n-1]):return n-1+clampf(inverse_lerp(float(times[n-1]),float(times[n]),time),0,1)
 return clampf(time*60,0,n)
func root_at(time:float)->Vector3:
 var f:float=index_at(time);var i:int=int(f);var j:int=mini(i+1,roots.size()-1)
 var p:Array=roots[i];var q:Array=roots[j]
 return Vector3(p[0],0,p[2]).lerp(Vector3(q[0],0,q[2]),f-i)
func bind_appearance(target):
 native_target=target
 for node in target._visual_root.find_children("*","MeshInstance3D",true,false):
  if node.mesh==null:continue
  for i in node.mesh.get_surface_count():
   var mat=node.get_active_material(i)
   if mat is StandardMaterial3D and mat.albedo_texture:
    material_override.set_shader_parameter("skin",mat.albedo_texture);return
func restore():
 if restored:return
 restored=true
 if not is_instance_valid(native_target) or not is_instance_valid(native_target.caught_by):return
 if not native_target.controls_enabled or native_target.stocks<=0 or source_time>=3.65:return
 var bridge=load("res://scripts/don_rko_doge_handoff.gd").new()
 native_target.add_child(bridge);bridge.bind(native_target,self)
 bridge.recovery_metadata=source_metadata.duplicate(true);bridge.recovery_metadata.frames=[0]
 bridge.recovery_endpoint=bridge.material_override.get_shader_parameter("poses").get_image().get_data()
