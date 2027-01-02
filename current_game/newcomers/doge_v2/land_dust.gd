extends Node3D
# The dust of New Doge Man's superhero landing: twelve flat puffs that spread along the floor
# both ways for 0.27 s and are gone. Sizes, spread and colours are the old Doge Man's
# (scripts/doge_hero.gd), copied as numbers. It stays where he landed and cleans itself up.
const LIFE := 0.27
const PALE := Color("f3e4bc")
const TAN := Color("c5b79e")
var puffs: Array[MeshInstance3D] = []
var age := -1.0      # seconds since the landing, -1 when there is none

func _init() -> void:
	name = "LandDust"
	top_level = true
	for i in 12:
		var ball := SphereMesh.new()
		ball.radial_segments = 9; ball.rings = 4
		var mat := StandardMaterial3D.new()
		mat.albedo_color = TAN if i % 3 else PALE
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var puff := MeshInstance3D.new()
		puff.mesh = ball
		puff.material_override = mat
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.visible = false
		add_child(puff)
		puffs.append(puff)

func burst(at: Vector3) -> void:
	global_transform = Transform3D(Basis.IDENTITY, at)
	age = 0.0
	_place()

func clear() -> void:
	age = -1.0
	for p in puffs: p.visible = false

func active() -> bool:
	return age >= 0.0

func shown() -> int:
	var n := 0
	for p in puffs: n += int(p.visible)
	return n

func _process(dt: float) -> void:
	if age < 0.0: return
	age += dt
	if age >= LIFE: clear()
	else: _place()

func _place() -> void:
	var t := age / LIFE
	for i in puffs.size():
		var p := puffs[i]
		var r := 0.08 + 0.7 * t * (1.0 + (i % 4) * 0.38)
		p.visible = true
		p.position = Vector3(r if i % 2 else -r, 0.035 + sin(PI * t) * (0.09 + 0.04 * (i % 3)), 0.12 * (i % 3))
		p.scale = Vector3(0.38, 0.13, 0.25) * (0.2 + sin(PI * t))
