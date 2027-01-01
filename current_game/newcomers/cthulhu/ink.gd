extends "res://newcomers/shot.gd"
# Cthulhu's ink: a glossy black blob thrown in an arc. It is the shared newcomer projectile
# (reflection and absorption included); only the path and the look are its own.
var rise := 5.0          # metres per second upward when it leaves his mouth
var gravity := 16.0
const SIZE := 0.17

func _physics_process(delta: float) -> void:
	rise -= gravity * delta
	# A blob has size: it lands on any part of an opponent it passes within reach of.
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
	return Vector3(direction * speed * delta, rise * delta, 0)

func _process(delta: float) -> void:
	_age += delta
	if drawing:      # it wobbles and stretches along its path
		var way := Vector3(direction * speed, rise, 0).normalized()
		drawing.rotation.z = atan2(way.y, way.x)
		drawing.scale = Vector3(1.25 + 0.12 * sin(_age * 22.0), 0.85 - 0.08 * sin(_age * 22.0), 0.9)
