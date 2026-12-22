extends Node
# REVIEW CANDIDATE (Mike 12-12: "I would like to see the down B from Flownium on bobo, the bomb drop").
# Flownium's Fuse Orb Drop gesture and orb, played on Bobo: the joint-rotation changes of Flownium's cannon_orb
# poses added to Bobo's current pose, with Bobo's own bone lengths and hip height. 0.40 s gesture, orb released at 0.15 s, at most two live orbs.
const DURATION := 0.4
const RELEASE := 0.15
const BLEND := 0.06
var actor
var active := false
var elapsed := 0.0
var airborne := false
var attack_facing := 1.0
var libraries := {}
var indices: Array = []
var hips_slot := -1
var entry_pose: Array = []
var orbs: Array = []
var orb_serial := 0
var orb_spawned := false
var serial := 0
func _ready() -> void:
	actor = get_parent()
func view():
	return actor._visual_root.get_node("BoboVisual")
func load_poses() -> void:
	if not libraries.is_empty(): return
	var sk: Skeleton3D = view().contact.sk
	for kind in ["ground", "air"]:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/bobo/bomb_drop_%s.json" % kind))
		if indices.is_empty():
			for bone in data.bones: indices.append(sk.find_bone(bone))
			hips_slot = data.bones.find("Hips")
		var samples: Array = []
		for sample in data.samples:
			var frame: Array = []
			for p in sample: frame.append(Quaternion(p[3], p[4], p[5], p[6]))
			samples.append(frame)
		libraries[kind] = samples
func live_orbs() -> int:
	orbs = orbs.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion())
	return orbs.size()
func allowed() -> bool:
	return actor.special_allowed() and not is_instance_valid(actor.caught_by) and not (actor.ledge_grab and actor.ledge_grab.active())
func begin() -> bool:
	var a = actor
	if active or not allowed() or a.attack_cooldown > 0 or a.landing_lag > 0 or a.counter_hitstop > 0: return false
	if a.thrust_active or a.down_a_active or not a.special_move.is_empty() or (a.down_air and a.down_air.active) or (a.ground_attacks and a.ground_attacks.active): return false
	if live_orbs() >= 2: return false
	load_poses()
	airborne = not a.is_grounded()
	active = true
	elapsed = 0.0
	orb_spawned = false
	serial += 1
	attack_facing = a.facing
	var v = view()
	entry_pose.clear()
	for i in v.contact.sk.get_bone_count(): entry_pose.append(v.contact.sk.get_bone_pose(i))
	v.cancel_locomotion()
	if airborne: v.airborne = true # keep the fall / landing presentation after an air drop
	else: a.velocity.x = 0
	a.attack_cooldown = DURATION
	a.last_move = "BOMB DROP"
	present()
	return true
func cancel() -> void:
	if not active: return
	active = false
	elapsed = 0.0
	actor.attack_cooldown = 0.0
func present() -> void:
	if not active: return
	var v = view()
	var sk: Skeleton3D = v.contact.sk
	actor.facing = attack_facing
	v.model.rotation.y = attack_facing * PI / 2
	sk.clear_bones_global_pose_override()
	v.current_clip = "BombDrop" # not an AnimationPlayer clip; the next pose_at() restarts cleanly
	var poses: Array = libraries["air" if airborne else "ground"]
	var t: float = clampf(elapsed * 120.0, 0, poses.size() - 1)
	var lo := int(t)
	var hi := mini(lo + 1, poses.size() - 1)
	var w_in := smoothstep(0.0, BLEND, elapsed)
	var w_out := 1.0 - smoothstep(DURATION - BLEND, DURATION, elapsed)
	for j in indices.size():
		var bone: int = indices[j]
		var rotation: Quaternion = poses[lo][j].slerp(poses[hi][j], t - lo)
		var from: Transform3D = entry_pose[bone]
		# Only the gesture's change from its own first frame is applied, on top of the pose Bobo was in.
		# Copying Flownium's absolute pose laid Bobo flat in the air (his jump poses use a different hip angle).
		rotation = from.basis.get_rotation_quaternion() * (poses[0][j].inverse() * rotation)
		# Bobo keeps his own bone offsets and hip height; only joint rotations come from Flownium's gesture.
		sk.set_bone_pose_rotation(bone, from.basis.get_rotation_quaternion().slerp(rotation, w_in * w_out))
		sk.set_bone_pose_position(bone, from.origin)
	sk.force_update_all_bone_transforms()
func nozzle() -> Vector3:
	var sk: Skeleton3D = view().contact.sk
	var p: Array = actor.special_nozzles["neutral"]["LeftHand"]
	var point: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LeftHand")) * Vector3(p[0], p[1], p[2])
	point.z = actor.global_position.z
	return point
func tick(delta: float) -> void:
	if not active: return
	if not allowed() or airborne == actor.is_grounded(): cancel(); return
	elapsed = minf(elapsed + delta, DURATION)
	if not airborne: actor.velocity.x = 0
	actor.attack_cooldown = maxf(DURATION - elapsed, 0.0)
	present()
	if elapsed >= RELEASE and not orb_spawned:
		orb_spawned = true
		spawn_orb()
	if elapsed >= DURATION: cancel()
func spawn_orb() -> void:
	if live_orbs() >= 2: return
	var orb = load("res://scripts/bobo_fuse_orb.gd").new()
	orb.source = actor
	var speeds := [0.9, 1.3, 1.1, 0.8]
	orb.velocity = Vector3(attack_facing * speeds[orb_serial % 4], -0.8 - 0.15 * (orb_serial % 3), 0)
	orb_serial += 1
	actor.get_parent().add_child(orb)
	orb.global_position = nozzle()
	orbs.append(orb)
