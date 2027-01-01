extends Node3D
# The RKO's hold on its victim. It uses the game's own grab state (victim.caught_by = this node), so the victim
# cannot act and anything that hits them frees them. The victim's whole drawn body is turned over about the point
# Don has hooked and follows his shoulder down to the mat. One rule for every fighter: nothing here knows who the
# victim is, only how tall their hit area is.
const TURN := 1.45        # radians the body is turned over: flat along the mat
const TAKE := 0.07        # seconds to pull the hooked point in to his arm
const SETTLE := 0.14      # seconds the body takes to come back upright after the release
var actor                 # Don
var phase := "rko"        # other grabs are asked for this; it is never "hold" (Teknium's electric grab)
var victim
var elapsed := 0.0
var way := 1.0
var grip := Vector3.ZERO  # the hooked point, measured from the victim's feet while upright
var original: Transform3D # the victim's drawn body before the hold, in the victim's own space
var kept := []            # the same as the victim's code stores it: position, rotation, scale
var parts := []           # every node of the drawn body under that root, as it was when he was caught
var done := false
var settle := 0.0
var angle := 0.0
var shift := Vector3.ZERO

func begin(don, target) -> void:
	actor = don
	victim = target
	way = don.move_heading
	process_priority = 100      # after the victim's own drawing code
	var top := -1.0e9
	for shape in target.get_hurtbox_shapes():
		if shape is CollisionShape3D and not shape.disabled and shape.shape is CapsuleShape3D:
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			top = maxf(top, maxf(shape.to_global(half).y, shape.to_global(-half).y) + cap.radius)
	var tall: float = top - target.global_position.y if top > -1.0e8 else 1.7
	grip = Vector3(0, clampf(tall - 0.30, 0.45, 2.1), 0)
	# Whatever the victim was doing ends, the way every other grab in the game ends it.
	target.cancel_magic()
	target.cancel_for_grab()
	for part in ["don_selected_kit", "don_hurricane", "don_fireball"]:
		var kit = target.get(part)
		if kit != null and kit.has_method("cancel"): kit.cancel()
	if target.has_method("cancel_for_ledge"): target.cancel_for_ledge()
	var drawn: Node3D = target._visual_root
	if target.get("tumble") != null and target.tumble.active: drawn.rotation = Vector3.ZERO      # caught while tumbling: it is held upright
	original = drawn.transform
	kept = [drawn.position, drawn.rotation, drawn.scale]
	for node in drawn.find_children("*", "Node3D", true, false):
		if node is BoneAttachment3D or node.top_level: continue      # those follow a bone or live in the world
		parts.append([node, node.position, node.rotation, node.scale])
	target.caught_by = self
	target.velocity = Vector3.ZERO
	don.add_collision_exception_with(target)
	target.add_collision_exception_with(don)

func _floor_under(x: float) -> bool:
	var from := Vector3(x, victim.global_position.y + 0.4, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.6, victim.collision_mask)
	var skip: Array[RID] = []
	for f in get_tree().get_nodes_in_group("fighters"): skip.append(f.get_rid())
	ray.exclude = skip
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

# Called by the victim every tick while it is caught (scripts/fighter.gd, the "caught" lane).
func follow_caught(delta: float) -> void:
	if done: return
	if not is_instance_valid(actor) or actor.hold != self or not actor.controls_enabled or actor.stocks <= 0:
		release()
		return
	elapsed += delta
	# The victim's own body comes to rest where it will be lying: beyond Don's head, never past a ledge.
	var want: float = actor.global_position.x + way * float(actor.kit.rko.keep)
	var speed := clampf((want - victim.global_position.x) / maxf(delta, 0.001), -9.0, 9.0)
	victim.velocity.x = speed if _floor_under(victim.global_position.x + speed * delta) else 0.0
	victim.velocity.y = minf(victim.velocity.y, 0.0)

# The grab state calls this when the victim is hit by someone else.
func cancel() -> void:
	release()

func hooked_point() -> Vector3:
	return victim.global_position + grip + shift if is_instance_valid(victim) else Vector3.ZERO

func release() -> void:
	if done: return
	done = true
	settle = 0.0
	if is_instance_valid(victim):
		if victim.caught_by == self: victim.caught_by = null
		victim.grab_immunity = 1.0
		if is_instance_valid(actor):
			actor.remove_collision_exception_with(victim)
			victim.remove_collision_exception_with(actor)
	if is_instance_valid(actor) and actor.hold == self: actor.hold = null

func _place(turned: float, moved: Vector3) -> void:
	var feet: Vector3 = victim.global_position
	var at: Vector3 = feet + grip
	var turn := Basis(Vector3.BACK, turned)
	victim._visual_root.global_transform = Transform3D(turn * original.basis, at + moved + turn * (feet + original.origin - at))

# The drawn body goes back exactly as the victim's own code left it. Set part by part: a fighter that faces left is
# mirrored, and a mirrored matrix written whole comes back as a body turned upside down the next time its code
# sets only the scale.
func _give_back() -> void:
	var drawn: Node3D = victim._visual_root
	drawn.position = kept[0]
	drawn.rotation = kept[1]
	drawn.scale = kept[2]
	_still()

# While he is held the nodes of the drawn body stay where they were (its bones still move). Some fighters set their
# body on the floor by nudging a node in world space every frame; done while the body is turned over, that nudge
# would stay behind afterwards as a body drawn a metre away from where the fighter really is.
func _still() -> void:
	for row in parts:
		var node = row[0]
		if not is_instance_valid(node): continue
		if node.position != row[1]: node.position = row[1]
		if node.rotation != row[2]: node.rotation = row[2]
		if node.scale != row[3]: node.scale = row[3]

func _process(delta: float) -> void:
	if not is_instance_valid(victim):
		queue_free()
		return
	if not done:
		if not is_instance_valid(actor) or actor.hold != self:
			release()
		else:
			var v: Dictionary = actor.kit.rko
			angle = way * TURN * smoothstep(float(v.catch_to), float(v.impact_at), actor.move_clock)
			var hook: Vector3 = actor.bone_at("LeftArm") + Vector3(way * 0.14, 0.10, 0)
			shift = (Vector3(hook.x, hook.y, 0) - (victim.global_position + grip)) * smoothstep(0.0, TAKE, elapsed)
			_still()
			_place(angle, shift)
			return
	settle += delta
	var u := smoothstep(0.0, 1.0, settle / SETTLE)
	if u >= 1.0:
		_give_back()
		queue_free()
		return
	_still()
	_place(angle * (1.0 - u), shift * (1.0 - u))

func _exit_tree() -> void:
	if not done: release()
	if is_instance_valid(victim) and settle < SETTLE: _give_back()
