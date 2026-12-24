extends "res://scripts/bobo_charge_shot.gd"
## Only this bolt uses the existing solid cyan sphere as its damage core.
## The tapered wake and the hand-to-muzzle discharge never deal damage.
signal confirmed(point: Vector3)
const Hurt = preload("res://scripts/body_hurtboxes.gd")
var core := SphereShape3D.new()
var tail: MeshInstance3D

func _ready() -> void:
	super._ready()
	_visual.name = "DamageCore"
	core.radius = _visual.mesh.radius * _visual.scale.x
	_visual.material_override.albedo_color = Color(0.07, 0.82, 1.0)
	# A small pale center leaves a solid cyan rim on the core, even on a light stage.
	var center := MeshInstance3D.new()
	center.mesh = _visual.mesh
	center.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.86, 1, 1)
	center.material_override = ink
	_visual.add_child(center)
	center.scale = Vector3.ONE * 0.55
	center.position = Vector3(0, 0.025, 0.18)
	tail = MeshInstance3D.new()
	tail.name = "Wake"
	var taper := CylinderMesh.new()
	taper.height = core.radius * 2.8
	taper.bottom_radius = core.radius * 0.69
	taper.top_radius = 0.0
	taper.radial_segments = 12
	tail.mesh = taper
	var wash := ink.duplicate() as StandardMaterial3D
	wash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wash.albedo_color = Color(0.02, 0.68, 0.84, 0.38)
	tail.material_override = wash
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tail)
	align_wake()

func align_wake() -> void:
	tail.rotation.z = direction * PI / 2
	tail.position.x = -direction * (core.radius * 0.67 + tail.mesh.height * 0.5)

func reflect(new_source: Node3D, new_color: Color) -> void:
	super.reflect(new_source, new_color)
	align_wake()

func check_muzzle() -> void:
	check_core(Vector3.ZERO)

func _physics_process(delta: float) -> void:
	if not is_queued_for_deletion() and is_instance_valid(source) and source.controls_enabled and lifetime > delta:
		if check_core(_travel_step(delta)): return
	# Preserve the original ray, scenery and non-pilot proximity fallback.
	super._physics_process(delta)

func check_core(step: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = core
	q.transform.origin = global_position
	q.margin = 0
	q.exclude = [source.get_rid()]
	for fighter in get_tree().get_nodes_in_group("fighters"):
		if not source.can_hit(fighter): q.exclude += [fighter.get_rid()]
	Hurt.prepare(source, q)
	var space := get_world_3d().direct_space_state
	# cast_motion deliberately ignores initial overlaps; test the muzzle and
	# each step's start first, including an entrant who moved into the core.
	var rest := space.get_rest_info(q)
	if rest.is_empty() and step != Vector3.ZERO:
		q.motion = step
		var fractions := space.cast_motion(q)
		if fractions[0] >= 1.0: return false
		q.motion = Vector3.ZERO
		q.transform.origin += step * minf(1.0, fractions[1] + 0.001)
		rest = space.get_rest_info(q)
	if rest.is_empty(): return false
	var body = instance_from_id(rest.collider_id)
	# Do not extend legacy fighter/terrain contact with this query.
	if not is_instance_valid(body) or not body.has_meta("hurtbox_actor"): return false
	var target = Hurt.resolve(body)
	if not source.can_hit(target): return false
	contact_hit = {"collider":body, "shape":rest.shape, "position":rest.point}
	_hit_target(target)
	queue_free()
	return true

func _hit_target(target: Node3D) -> void:
	var before: float = target.damage_percent
	var guarded: bool = target.shielding
	super._hit_target(target)
	if not guarded and target.damage_percent > before:
		confirmed.emit(contact_hit.get("position", global_position))
