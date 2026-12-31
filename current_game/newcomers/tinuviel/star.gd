extends "res://newcomers/shot.gd"
# Tinuviel's falling star: the shared newcomer projectile, but it comes down out of the sky at a
# slant and bursts where it lands. Reflection and absorption are still the shared projectile's.
var fall := 6.0     # metres per second downward

const SIZE := 0.20

# The shared projectile is a thin ray, and a slanting ray can slip between two legs. A star has
# size: it lands on any part of an opponent it passes within reach of, in the plane of the fight.
func _physics_process(delta: float) -> void:
	if not is_queued_for_deletion() and is_instance_valid(source) and source.controls_enabled and lifetime > delta:
		var start := global_position; var end := start + _travel_step(delta)
		for target in get_tree().get_nodes_in_group("fighters"):
			if not source.can_hit(target): continue
			for shape in target.get_hurtbox_shapes():
				if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
				var cap := shape.shape as CapsuleShape3D
				var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
				var a: Vector3 = shape.to_global(-half); var b: Vector3 = shape.to_global(half)
				a.z = 0.0; b.z = 0.0
				var pair := Geometry3D.get_closest_points_between_segments(start, end, a, b)
				if pair[0].distance_to(pair[1]) > SIZE + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
				global_position = pair[0]
				contact_hit = {}
				_hit_target(target)
				queue_free()
				return
	super(delta)

func _travel_step(delta: float) -> Vector3:
	return Vector3(direction * speed * delta, -fall * delta, 0)

func _process(delta: float) -> void:
	_age += delta
	if drawing: drawing.rotation.z -= direction * delta * 7.0
	if is_instance_valid(source) and source.get("fx") and fposmod(_age, 0.04) < delta:
		var tail := global_position + Vector3(-direction * speed, fall, 0).normalized() * 0.25 + Vector3(0, 0, 0.3)
		source.fx.streak(tail, tail + Vector3(-direction * speed, fall, 0).normalized() * 0.5, 0.05, 0.20, Color(color, 0.7))

func _exit_tree() -> void:
	if is_instance_valid(source) and source.is_inside_tree() and source.get("fx"):
		source.fx.burst(global_position + Vector3(0, 0.05, 0.3), 7, 0.5, 0.24, color)
