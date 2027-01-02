extends Node3D
# Ink on an opponent: for a short time they walk, run and drift through the air at a fraction of
# their speed (their attacks are untouched) and are visibly stained. It slows them through the
# game's own hook for slow ground (every fighter asks the "goo_puddles" group how fast it may go),
# so it works the same on every fighter.
var source: Node3D           # who spat it; the stain goes when he loses a stock
var target: Node3D
var lifetime := 1.5
var slow := 0.5              # the share of their own speed they keep
var SPEED_MULTIPLIER := 0.5  # what the game's hook reads; worked out for this fighter each time it asks
var _asking := 0
var _blobs: Array[MeshInstance3D] = []
var _drips: Array = []
var _veil: StandardMaterial3D
var _veiled: Array = []      # [mesh, what its overlay was]
var _age := 0.0

func _ready() -> void:
	add_to_group("goo_puddles")
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(0.015, 0.015, 0.03)
	ink.roughness = 0.12
	ink.metallic = 0.3
	ink.metallic_specular = 1.0
	var ball := SphereMesh.new(); ball.radius = 1.0; ball.height = 2.0; ball.radial_segments = 12; ball.rings = 6
	for i in 10:
		var blob := MeshInstance3D.new()
		blob.mesh = ball
		blob.material_override = ink
		blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(blob)
		_blobs.append(blob)
	for i in 4:
		var drip := MeshInstance3D.new()
		drip.mesh = ball
		drip.material_override = ink
		drip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(drip)
		_drips.append([drip, i * 0.23])
	_veil = StandardMaterial3D.new()
	_veil.albedo_color = Color(0.0, 0.0, 0.02, 0.55)
	_veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_veil.roughness = 0.2
	if is_instance_valid(target):
		for mesh in target.find_children("*", "MeshInstance3D", true, false):
			if mesh.material_overlay == null and mesh.is_visible_in_tree() and mesh.mesh != null and mesh.skin != null:
				_veiled.append([mesh, mesh.material_overlay])
				mesh.material_overlay = _veil
	_place()

# The hook takes the smaller of the fighter's own pace and ours, so a fighter who is already slow
# (Sovthpaw, Mephisto, Don) would hardly notice a fixed number. We ask what their pace is without
# us, and answer with that share of it: everyone loses the same fraction of their own speed.
func affects(fighter: Node3D) -> bool:
	if fighter != target or lifetime <= 0.0 or is_queued_for_deletion() or _asking == 1: return false
	if _asking == 2:
		SPEED_MULTIPLIER = 0.001
		return true
	_asking = 1
	var whole: float = fighter.ground_speed_multiplier()          # without the ink
	_asking = 2
	var probe: float = fighter.ground_speed_multiplier()          # with a marker in the hook: what comes after it
	_asking = 0
	var rest_of_it: float = probe / 0.001
	SPEED_MULTIPLIER = (whole / rest_of_it) * slow if rest_of_it > 0.0001 and whole > 0.0 else slow
	return true

func refresh(seconds: float) -> void:
	lifetime = maxf(lifetime, seconds)

func _top() -> float:
	var top := 1.7
	if target.has_method("get_hurtbox_shapes"):
		var best := -1.0e9
		for shape in target.get_hurtbox_shapes():
			if shape is CollisionShape3D and not shape.disabled and shape.shape is CapsuleShape3D:
				var cap := shape.shape as CapsuleShape3D
				var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
				best = maxf(best, maxf(shape.to_global(half).y, shape.to_global(-half).y) + cap.radius)
		if best > -1.0e8: top = clampf(best - target.global_position.y, 0.6, 3.2)
	return top

func _place() -> void:
	if not is_instance_valid(target): return
	var tall := _top()
	var fade := clampf(lifetime / 0.3, 0.0, 1.0)
	global_position = target.global_position
	for i in _blobs.size():
		var a := i * 2.399
		var h := tall * (0.22 + 0.70 * fposmod(i * 0.381, 1.0))
		var size := (0.045 + 0.075 * fposmod(i * 0.618, 1.0)) * (0.5 + 0.5 * fade) * clampf(tall / 1.7, 0.7, 1.3)
		_blobs[i].position = Vector3(cos(a) * 0.26, h, 0.30 + 0.06 * sin(a))
		_blobs[i].scale = Vector3(size * (1.0 + 0.5 * fposmod(i * 0.77, 1.0)), size * (1.0 + 0.9 * fposmod(i * 0.29, 1.0) + 0.15 * sin(_age * 5.0 + i)), size * 0.5)
	for row in _drips:
		var k := fposmod(_age * 1.3 + float(row[1]), 1.0)
		var a := float(row[1]) * 9.0
		row[0].position = Vector3(cos(a) * 0.22, tall * (0.55 - 0.50 * k * k), 0.34)
		row[0].scale = Vector3(0.035, 0.07, 0.03) * (1.0 - 0.6 * k) * fade
	_veil.albedo_color.a = 0.55 * fade

func _physics_process(delta: float) -> void:
	_age += delta
	lifetime -= delta
	if lifetime <= 0.0 or not is_instance_valid(target) or not is_instance_valid(source) or target.stocks <= 0 or not target.controls_enabled:
		queue_free()
		return
	_place()

func _process(_delta: float) -> void:
	_place()

func _exit_tree() -> void:
	for row in _veiled:
		if is_instance_valid(row[0]) and row[0].material_overlay == _veil: row[0].material_overlay = row[1]
