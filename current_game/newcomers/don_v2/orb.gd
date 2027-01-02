extends "res://newcomers/shot.gd"
# The thrown Spirit Bomb. It leaves his raised palm, comes down to chest height and then runs along the lane.
# Its whole ball hits, not just its centre, and it bursts on the first fighter or wall it touches.
var radius := 0.3
var level := 1.0      # world height it levels out at
var dive := 1.6       # how steeply it comes down, as a share of its speed
var full := false

func _ready() -> void:
	super()
	if drawing and drawing.material_override is ShaderMaterial: drawing.material_override.set_shader_parameter("full_charge", full)

func _travel_step(delta: float) -> Vector3:
	return Vector3(direction * speed * delta, maxf(minf(0.0, level - global_position.y), -speed * dive * delta), 0)

func _process(delta: float) -> void:
	_age += delta
	if drawing: drawing.display(global_position, radius * 1.32, _age)

func _pop() -> void:
	if is_instance_valid(source) and source.get("fx") != null:
		source.fx.ring(global_position + Vector3(0, 0, 0.3), radius * 0.5, radius * 1.7, 0.24, color)
		source.fx.flash(global_position + Vector3(0, 0, 0.3), radius * 1.2, 0.16, Color(0.8, 0.97, 1.0, 0.8))
	queue_free()

func _physics_process(delta: float) -> void:
	if is_queued_for_deletion(): return
	if not is_instance_valid(source) or not source.controls_enabled:
		queue_free()
		return
	lifetime -= delta
	if lifetime <= 0:
		_pop()
		return
	var step := _travel_step(delta)
	var end := global_position + step
	# walls and floors: fighters are tested by their hit areas below
	var ray := PhysicsRayQueryParameters3D.create(global_position, end + step.normalized() * radius * 0.5, source.collision_mask)
	var skip: Array[RID] = []
	for f in get_tree().get_nodes_in_group("fighters"): skip.append(f.get_rid())
	ray.exclude = skip
	if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		_pop()
		return
	global_position = end
	for target in get_tree().get_nodes_in_group("fighters"):
		if not source.can_hit(target): continue
		for shape in target.get_hurtbox_shapes():
			if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			var near := Geometry3D.get_closest_point_to_segment(end, shape.to_global(-half), shape.to_global(half))
			if near.distance_to(end) > radius * 0.9 + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
			contact_hit = {"position": near}
			_hit_target(target)
			_pop()
			return
