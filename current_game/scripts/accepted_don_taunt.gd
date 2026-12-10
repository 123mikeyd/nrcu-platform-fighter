extends RefCounted
const ROOT="res://assets/accepted_taunts/"
static var positions:ImageTexture
static var normals:ImageTexture
static var masks:ImageTexture
var view
var material:ShaderMaterial
var aura:Node3D
var aura_mat:StandardMaterial3D
func setup(v):
 view=v
 if positions==null:
  positions=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,684,false,Image.FORMAT_RGBF,FileAccess.get_file_as_bytes(ROOT+"don_positions.bin")))
  normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,684,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(ROOT+"don_normals.bin")))
  masks=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,4,false,Image.FORMAT_RGBF,FileAccess.get_file_as_bytes(ROOT+"don_mask.bin")))
 material=ShaderMaterial.new();material.shader=load(ROOT+"don.gdshader")
 material.set_shader_parameter("positions_tex",positions);material.set_shader_parameter("normals_tex",normals);material.set_shader_parameter("mask_tex",masks)
 material.set_shader_parameter("albedo_tex",view.material.get_shader_parameter("painted_albedo"));material.set_shader_parameter("pbr_tex",view.material.get_shader_parameter("painted_pbr"))
 aura=Node3D.new();aura.name="AcceptedGoldenBearVisualOnly";view.add_child(aura)
 aura.scale=Vector3.ONE*1.1513537594120151
 aura_mat=StandardMaterial3D.new();aura_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;aura_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;aura_mat.cull_mode=BaseMaterial3D.CULL_DISABLED

 for j in 10:
  var verts=PackedVector3Array();var indices=PackedInt32Array();var side:float=-1.0 if j%2 else 1.0;var idx:int=j/2
  for k in 25:
   var t:float=k/24.0;var z:float=.12+.13*(idx%3)+t*(1.75-.12*(idx%3));var x:float=side*(.48+.065*idx+.09*sin(t*5+idx)-.22*t*t);var y:float=.40+.018*idx;var w:float=.018*pow(sin(PI*t),2)
   verts.append(Vector3(-y,z,-(x-w)));verts.append(Vector3(-y,z,-(x+w)))
   if k>0:indices.append_array(PackedInt32Array([2*k-2,2*k-1,2*k+1,2*k-2,2*k+1,2*k]))
  var arrays=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_INDEX]=indices
  var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  var instance=MeshInstance3D.new();instance.mesh=mesh;instance.material_override=aura_mat;instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;aura.add_child(instance)
 aura.hide()
func present(time:float,facing:float):
 view.rotation.y=0 if facing>0 else PI
 view.body.material_override=material
 material.set_shader_parameter("sample_frame",clampf(time*60,0,170));material.set_shader_parameter("source_frame",1.0+time*30.0)
 var f:float=1.0+time*30.0
 var flash:bool=(f>=17 and f<20) or (f>=22 and f<25)
 aura.visible=flash or f>=25
 aura_mat.albedo_color=Color(1,.52,.035,.38 if flash else .20)
 aura.position=Vector3(.018645069540329864,.009760443183420398,-.0004209269078660049)+Vector3.UP*.12*1.1513537594120151*clampf((f-25)/61.0,0,1)
func clear():
 if is_instance_valid(view):view.body.material_override=view.material
 if is_instance_valid(aura):aura.hide()
