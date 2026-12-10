extends Node3D

var kit
var tongues:Array=[]
func setup(owner_kit):
 kit=owner_kit
 for i in 12:
  var node:=MeshInstance3D.new();var mesh:=CylinderMesh.new();mesh.top_radius=0;mesh.bottom_radius=.035;mesh.height=.24;mesh.radial_segments=5;mesh.rings=1;node.mesh=mesh
  var mat:=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.albedo_color=Color(1,.22+.035*i,.025);mat.emission_enabled=true;mat.emission=Color(1,.18,.015);mat.emission_energy_multiplier=.8;node.material_override=mat;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(node);tongues.append(node)
 hide()
func _process(_dt):
 if not is_instance_valid(kit) or not kit.active:hide();return
 show();var center:=Vector3.ZERO;var ids:Array=kit.upper_regions.RightHand
 for id in ids:center+=kit.view.to_global(kit.position_at(kit.upper,int(id),kit.elapsed))
 global_position=center/maxi(1,ids.size())
 var strength:float=1.0-smoothstep(.75,1.08,kit.elapsed)
 for i in tongues.size():
  var angle:float=i*2.39996+kit.elapsed*7;var node:MeshInstance3D=tongues[i]
  node.position=Vector3(cos(angle)*.095,.09+sin(angle*2)*.025,sin(angle)*.095);node.rotation=Vector3(.3*sin(angle),0,.3*cos(angle));node.scale=Vector3.ONE*strength*(.75+.25*sin(kit.elapsed*29+i))
