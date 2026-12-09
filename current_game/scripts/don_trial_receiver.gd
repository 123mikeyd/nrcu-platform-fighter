extends MeshInstance3D
var frames_count:=0
var roots:Array=[]
func _ready():
 var p:String="res://assets/don_trial/receiver/"
 var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(p+"meta.json"));frames_count=d.frames.size()
 roots=d.roots
 var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
 var vs:=PackedVector3Array();var uv:=PackedVector2Array();var colors:=PackedVector2Array()
 for i in d.ids.size():
  var a:Array=d.vertices[i];vs.append(Vector3(a[0],a[1],a[2]));a=d.uv[i];uv.append(Vector2(a[0],1.0-float(a[1])));colors.append(Vector2(int(d.ids[i])%2048,int(d.ids[i])/2048))
 arrays[Mesh.ARRAY_VERTEX]=vs;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_TEX_UV2]=colors
 var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);m.custom_aabb=AABB(Vector3(-5,-2,-4),Vector3(10,8,8));mesh=m
 var s:=Shader.new();s.code="""shader_type spatial;render_mode cull_disabled;
uniform sampler2D poses:filter_nearest;uniform sampler2D normals:filter_nearest;uniform sampler2D skin:source_color,filter_linear_mipmap_anisotropic,repeat_disable;uniform float sample_frame=0.0;uniform int count=239;
vec3 pt(sampler2D tex,int id,int frame){return texelFetch(tex,ivec2(id%2048,frame*8+id/2048),0).rgb;}
void vertex(){int id=int(UV2.x+.5)+int(UV2.y+.5)*2048;int a=clamp(int(sample_frame),0,count-1);int b=min(a+1,count-1);VERTEX=mix(pt(poses,id,a),pt(poses,id,b),fract(sample_frame));NORMAL=normalize(mix(pt(normals,id,a),pt(normals,id,b),fract(sample_frame)));}
void fragment(){ALBEDO=texture(skin,UV).rgb;ROUGHNESS=.8;}
"""
 var mat:=ShaderMaterial.new();mat.shader=s
 mat.set_shader_parameter("poses",ImageTexture.create_from_image(Image.create_from_data(2048,frames_count*8,false,Image.FORMAT_RGBF,FileAccess.get_file_as_bytes(p+"positions.bin"))))
 mat.set_shader_parameter("normals",ImageTexture.create_from_image(Image.create_from_data(2048,frames_count*8,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(p+"normals.bin"))))
 var skin:=Image.load_from_file(p+"albedo.png");skin.generate_mipmaps()
 mat.set_shader_parameter("skin",ImageTexture.create_from_image(skin));mat.set_shader_parameter("count",frames_count);material_override=mat
func display(time:float):material_override.set_shader_parameter("sample_frame",clampf(time*60,0,frames_count-1))
func root_at(time:float)->Vector3:
 var p:Array=roots[mini(int(time*60),roots.size()-1)];return Vector3(p[0],0,p[2])
func bind_appearance(target):
 for node in target._visual_root.find_children("*","MeshInstance3D",true,false):
  if node.mesh==null:continue
  for i in node.mesh.get_surface_count():
   var mat=node.get_active_material(i)
   if mat is StandardMaterial3D and mat.albedo_texture:
    material_override.set_shader_parameter("skin",mat.albedo_texture);return
