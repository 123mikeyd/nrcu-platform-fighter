extends MeshInstance3D

var direction := 1.0
var is_impact := false
var age := 0.0
var material: ShaderMaterial
func _ready() -> void:
 name = 'KiEnergy'
 add_to_group('don_ki_visuals')
 var quad := QuadMesh.new()
 quad.size = Vector2(3.2,1.6)
 mesh = quad
 material = ShaderMaterial.new()
 material.shader = preload('res://scripts/don_ki_energy.gdshader')
 material_override = material
 cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _process(delta: float) -> void:
 age += delta
 material.set_shader_parameter('facing',direction)
 material.set_shader_parameter('trail',0.0 if is_impact else 1.0)
 if is_impact:
  var t := clampf(age/0.18,0,1)
  material.set_shader_parameter('burst',t)
  material.set_shader_parameter('opacity',1.0-t)
  if t>=1.0:queue_free()
