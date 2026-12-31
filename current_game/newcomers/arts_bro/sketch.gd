extends Node3D
# The Living Sketch: a life-size drawing of Arts Bro, standing where he drew it.
# It only draws itself and keeps time. The rules live in fighter.gd.
const MODEL := "res://newcomers/arts_bro/arts_bro.glb"
var life := 8.0
var age := 0.0
var facing := 1.0
var flash := 0.0
var hand := Vector3(0.42, 1.12, 0)   # its right palm, from its feet, facing right
var _mat: ShaderMaterial
var _ring: MeshInstance3D
var _figure: Node3D

func build(snap: Dictionary, face: float, seconds: float, ring_mesh: Mesh, ring_mat: Material) -> void:
	life = seconds
	hand = snap.get("palm", hand)
	facing = face
	_figure = Node3D.new()
	_figure.name = "Figure"
	_figure.scale.x = face
	add_child(_figure)
	var copy: Node3D = load(MODEL).instantiate()
	copy.transform = snap.model
	_figure.add_child(copy)
	var sk: Skeleton3D = copy.find_children("*", "Skeleton3D", true, false)[0]
	for i in mini(sk.get_bone_count(), snap.bones.size()):
		var t: Transform3D = snap.bones[i]
		sk.set_bone_pose_position(i, t.origin)
		sk.set_bone_pose_rotation(i, t.basis.get_rotation_quaternion())
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://newcomers/arts_bro/sketch.gdshader")
	for mesh in copy.find_children("*", "MeshInstance3D", true, false):
		var src = mesh.get_active_material(0)
		if src is BaseMaterial3D: _mat.set_shader_parameter("tex", src.albedo_texture)
		mesh.material_override = _mat
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring = MeshInstance3D.new()
	_ring.name = "TimeLeft"
	_ring.mesh = ring_mesh
	_ring.material_override = ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_show()

func left() -> float:
	return clampf(1.0 - age / life, 0.0, 1.0)

# Right palm of the drawing, where its paint sits.
func palm() -> Vector3:
	return global_position + Vector3(facing * hand.x, hand.y + 0.12, 0)

func _process(delta: float) -> void:
	age += delta
	flash = maxf(0.0, flash - delta * 4.0)
	_show()

func _show() -> void:
	var grow := smoothstep(0.0, 0.22, age)
	_figure.scale = Vector3(facing * lerpf(0.82, 1.0, grow), lerpf(0.04, 1.0, grow), lerpf(0.82, 1.0, grow))
	_figure.position.y = 0.012 * sin(age * 2.6)
	_mat.set_shader_parameter("clock", age)
	_mat.set_shader_parameter("flash", flash)
	_mat.set_shader_parameter("fade", smoothstep(0.0, 0.10, left()))
	# The ring at its feet closes as its time runs out.
	var r := lerpf(0.16, 0.62, left())
	_ring.position = Vector3(0, 0.04, 0)
	_ring.scale = Vector3(r, 0.35, r)
