extends MeshInstance3D
var kit
var material:ShaderMaterial
func setup(owner_kit):
 kit=owner_kit
 scale=Vector3.ONE*1.0
 var d:Dictionary=kit.upper
 var vs:=PackedVector3Array();var uv:=PackedVector2Array();var ids:=PackedVector2Array()
 for i in d.triangle_ids.size():
  var id:int=int(d.triangle_ids[i]);vs.append(kit.position_at(d,id,0));uv.append(Vector2(d.uv[i][0],1-float(d.uv[i][1])));ids.append(Vector2(id%2048,id/2048))
 var a:Array=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=vs;a[Mesh.ARRAY_TEX_UV]=uv;a[Mesh.ARRAY_TEX_UV2]=ids
 var mesh_new:=ArrayMesh.new();mesh_new.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);mesh_new.custom_aabb=AABB(Vector3(-8,-3,-4),Vector3(16,12,8));mesh=mesh_new
 var shader_new:=Shader.new();shader_new.code="""shader_type spatial;render_mode cull_disabled;
 uniform sampler2D poses:filter_nearest;uniform sampler2D normals:filter_nearest;uniform sampler2D skin:source_color,filter_linear_mipmap;
 uniform float frame=0.0;uniform int rows=8;uniform int count=85;
 vec3 pt(sampler2D tex,int id,int f){return texelFetch(tex,ivec2(id%2048,f*rows+id/2048),0).rgb;}
 void vertex(){int id=int(UV2.x+.5)+2048*int(UV2.y+.5);int a=clamp(int(frame),0,count-1);int b=min(a+1,count-1);VERTEX=mix(pt(poses,id,a),pt(poses,id,b),fract(frame));NORMAL=normalize(mix(pt(normals,id,a),pt(normals,id,b),fract(frame)));}
 void fragment(){ALBEDO=texture(skin,UV).rgb;ROUGHNESS=.8;}
 """
 material=ShaderMaterial.new();material.shader=shader_new
 var skin=kit.base_view.model.find_children("*","MeshInstance3D",true,false)[0].get_active_material(0).albedo_texture
 material.set_shader_parameter("skin",skin);material_override=material;hide()
func display(d:Dictionary,t:float):

 position.y=0
 material.set_shader_parameter("poses",d.positions);material.set_shader_parameter("normals",d.normals);material.set_shader_parameter("rows",d.rows);material.set_shader_parameter("count",d.frames.size());material.set_shader_parameter("frame",clampf(t*60,0,d.frames.size()-1));show()
