extends "res://newcomers/shot.gd"
# The travelling brush stroke. It is as tall as it is drawn, and it lands as an ink splat
# instead of the shared hit spark.
const HALF := 0.42      # half the stroke's height, metres
var inked := true       # false for the pencil sketch of a crossed-out Ink Stroke: no splat

func _physics_process(delta: float) -> void:
	if is_queued_for_deletion(): return
	if is_instance_valid(source) and source.controls_enabled:
		var reach := 0.12 + absf(speed) * delta
		var low := global_position - Vector3(0, HALF, 0); var high := global_position + Vector3(0, HALF, 0)
		for target in get_tree().get_nodes_in_group("fighters"):
			if target == source or not source.can_hit(target): continue
			for shape in target.get_hurtbox_shapes():
				if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
				var cap := shape.shape as CapsuleShape3D
				var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
				var a: Vector3 = shape.to_global(-half); var b: Vector3 = shape.to_global(half)
				a.z = 0.0; b.z = 0.0      # everyone fights on one plane
				var pair := Geometry3D.get_closest_points_between_segments(low, high, a, b)
				if pair[0].distance_to(pair[1]) > reach + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
				contact_hit = {}
				_hit_target(target)
				queue_free()
				return
	super(delta)

func _hit_target(target: Node3D) -> void:
	var painter = source
	var mine: bool = is_instance_valid(painter) and painter.has_method("_splat")
	var keep: Color = painter.body_color if mine else Color.WHITE
	if mine and inked: painter.body_color = Color(0.03, 0.03, 0.04)
	var before: float = target.damage_percent
	super(target)
	if mine:
		painter.body_color = keep
		if inked and target.damage_percent > before: painter._splat(Vector3(global_position.x, global_position.y, 0))
