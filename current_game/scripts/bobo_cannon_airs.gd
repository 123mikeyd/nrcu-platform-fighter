extends Node
# REVIEW CANDIDATE (Mike 12-15, kit merger): Flownium's three cannon air attacks on the shared Bobo/Flownium kit.
# Source: flownium_cannon_kit.gd in Combined_Doge_Flownium_20261209_v001 (kinds up_air / side_air / neutral_air).
# Gesture = the joint-rotation changes of Flownium's pose samples added to the current air pose (same method as
# bobo_bomb_drop.gd). Pulse timing, radius, damage, push and launch are the source's values, all provisional.
# One hit area for every look: the contact pulse sits at the measured hand exhaust point of the shared skeleton.
# Only the drawn glow moves to the visible look's hands (place_glows).
const HURT = preload("res://scripts/body_hurtboxes.gd")
const CLANK = preload("res://scripts/ssb_clank.gd")
const KINDS := {
	"up_air": {"label": "TWIN UPWARD CANNONS", "pulses": 2},
	"side_air": {"label": "FORWARD CANNON BURST", "pulses": 1},
	"neutral_air": {"label": "TWO-SIDED CANNON PULSE", "pulses": 2},
}
const PULSE_FROM := 0.115
const PULSE_TO := 0.2
const RADIUS := 0.32
const DAMAGE := 7.0
const PUSH := 1.8
const BLEND := 0.06
var actor
var active := false
var kind := ""
var elapsed := 0.0
var duration := 0.4
var attack_facing := 1.0
var libraries := {}
var indices: Array = []
var upper: Array = []
var entry_pose: Array = []
var targets: Array = []
var contacts: Array = []
var serial := 0
var glows: Array = []
var links := []
var pulse_lit := false
func _ready() -> void:
	actor = get_parent()
	var mesh := SphereMesh.new(); mesh.radius = RADIUS; mesh.height = RADIUS * 2.0; mesh.radial_segments = 12; mesh.rings = 6
	var material := StandardMaterial3D.new(); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.65, 1, 1, 0.47); material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 2:
		var glow := MeshInstance3D.new(); glow.name = "CannonPulse%d" % i; glow.mesh = mesh; glow.material_override = material
		actor.add_child.call_deferred(glow); glow.hide(); glows.append(glow)
		var link = preload("res://scripts/flownium_energy.gd").new("AirLink%d" % i, RADIUS)
		actor.add_child.call_deferred(link); links.append(link)
func view():
	return actor._visual_root.get_node("BoboVisual")
func load_poses() -> void:
	if not libraries.is_empty(): return
	var sk: Skeleton3D = view().contact.sk
	for k in KINDS:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/bobo/cannon_%s.json" % k))
		if indices.is_empty():
			for bone in data.bones:
				indices.append(sk.find_bone(bone))
				upper.append(not (bone == "Hips" or "Leg" in bone or "Foot" in bone or "Toe" in bone))
		var samples: Array = []
		for sample in data.samples:
			var frame: Array = []
			for p in sample: frame.append(Quaternion(p[3], p[4], p[5], p[6]))
			samples.append(frame)
		libraries[k] = {"poses": samples, "duration": float(data.duration)}
func allowed() -> bool:
	return actor.special_allowed() and not is_instance_valid(actor.caught_by) and not (actor.ledge_grab and actor.ledge_grab.active())
func begin(move: String) -> bool:
	var a = actor
	if active or not allowed() or a.is_grounded() or a.attack_cooldown > 0 or a.landing_lag > 0 or a.counter_hitstop > 0: return false
	if a.thrust_active or a.down_a_active or not a.special_move.is_empty() or (a.down_air and a.down_air.active) or (a.ground_attacks and a.ground_attacks.active) or (a.bomb_drop and a.bomb_drop.active): return false
	load_poses()
	kind = move; duration = libraries[kind].duration
	active = true; elapsed = 0.0; serial += 1
	attack_facing = a.facing
	targets.clear(); contacts.clear()
	var v = view()
	entry_pose.clear()
	for i in v.contact.sk.get_bone_count(): entry_pose.append(v.contact.sk.get_bone_pose(i))
	v.cancel_locomotion()
	v.airborne = true # keep the fall / landing presentation afterwards
	a.attack_cooldown = duration
	a.last_move = KINDS[kind].label
	present()
	return true
func cancel() -> void:
	pulse_lit = false
	for link in links: link.hide()
	for g in glows: g.hide()
	if not active: return
	active = false; elapsed = 0.0
	actor.attack_cooldown = 0.0
func hand_point(hit: int) -> Vector3:
	var sk: Skeleton3D = view().contact.sk
	var bone := "RightHand" if hit == 1 else "LeftHand"
	var p: Array = actor.special_nozzles["neutral"][bone]
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)) * Vector3(p[0], p[1], p[2])
func pulse_offset(hit: int) -> Vector3:
	if kind == "up_air": return Vector3.UP * 0.52 # beam clears the shorter gauntlet
	if kind == "side_air": return Vector3(attack_facing * 0.25, 0, 0)
	return Vector3(attack_facing * (0.2 if hit == 0 else -0.2), 0, 0)
## Drawn pulses sit on the visible look's hands. The hit area (pulse_center) is the same for every look.
func place_glows() -> void:
	for i in 2:
		if not glows[i].visible:
			links[i].hide()
			continue
		var hand: Vector3 = actor.visual_emitter("RightHand" if i == 1 else "LeftHand", "neutral")
		links[i].place(hand, Transform3D(Basis.IDENTITY, pulse_center(i)))
		var p := hand + pulse_offset(i)
		p.z = actor.global_position.z
		glows[i].global_position = p
func pulse_center(hit: int) -> Vector3:
	var center := hand_point(hit) + pulse_offset(hit)
	center.z = actor.global_position.z
	return center
func present() -> void:
	if not active: return
	var v = view()
	var sk: Skeleton3D = v.contact.sk
	actor.facing = attack_facing
	v.model.rotation.y = attack_facing * PI / 2
	sk.clear_bones_global_pose_override()
	v.current_clip = "CannonAir" # not an AnimationPlayer clip; the next pose_at() restarts cleanly
	var poses: Array = libraries[kind].poses
	var t: float = clampf(elapsed * 120.0, 0, poses.size() - 1)
	var lo := int(t)
	var hi := mini(lo + 1, poses.size() - 1)
	var w := smoothstep(0.0, BLEND, elapsed) * (1.0 - smoothstep(duration - BLEND, duration, elapsed))
	for j in indices.size():
		var bone: int = indices[j]
		var from: Transform3D = entry_pose[bone]
		var fq := from.basis.get_rotation_quaternion()
		var sample: Quaternion = poses[lo][j].slerp(poses[hi][j], t - lo)
		# Arms, spine and head take the authored joint angles directly, so both cannons point where they were aimed.
		# Hips and legs keep the air pose he was already in (copying those laid Bobo flat, as with the bomb drop).
		var rotation: Quaternion = sample if upper[j] else fq * (poses[0][j].inverse() * sample)
		if not upper[j]: rotation = fq
		sk.set_bone_pose_rotation(bone, fq.slerp(rotation, w))
		sk.set_bone_pose_position(bone, from.origin)
	sk.force_update_all_bone_transforms()
	for i in 2:
		glows[i].visible = pulse_lit and i < int(KINDS[kind].pulses)
	place_glows()
func tick(delta: float) -> void:
	if not active: return
	if not allowed() or actor.is_grounded(): cancel(); return
	var start := elapsed
	elapsed = minf(elapsed + delta, duration)
	actor.attack_cooldown = maxf(duration - elapsed, 0.0)
	# Include the final tick that straddles PULSE_TO, just like query below.
	pulse_lit = elapsed >= PULSE_FROM and start <= PULSE_TO
	present()
	if elapsed >= PULSE_FROM and start <= PULSE_TO:
		for h in int(KINDS[kind].pulses): query(h)
	if active and elapsed >= duration: cancel()
func terrain_blocks(point: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(actor.global_position + Vector3.UP, point, 3)
	var exclude: Array[RID] = []
	for fighter in get_tree().get_nodes_in_group("fighters"):
		if fighter is CollisionObject3D: exclude.append(fighter.get_rid())
	q.exclude = exclude
	return not actor.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func query(hit: int) -> void:
	if not active: return
	var center := pulse_center(hit)
	var points := PackedVector3Array()
	for z in [-0.12, 0.12]:
		for j in 16:
			var angle := TAU * j / 16.0
			points.append(Vector3(cos(angle) * RADIUS, sin(angle) * RADIUS, z))
	var shape := ConvexPolygonShape3D.new(); shape.points = points
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape; q.transform = Transform3D(Basis.IDENTITY, center); q.collision_mask = 1 | 4; q.exclude = [actor.get_rid()]; q.margin = 0
	CLANK.strike(actor, "bobo:" + kind, center, center, RADIUS, DAMAGE)
	var hits = preload("res://scripts/scoped_planar_contacts.gd").sample(actor, q, 32)
	for result in hits:
		var target = HURT.resolve(result.collider)
		if not actor.can_hit(target) or target in targets: continue
		var point: Vector3 = result.get("position", center)
		if terrain_blocks(point): continue
		targets.append(target)
		contacts.append({"move": kind, "time": elapsed, "hit": hit, "target": str(target.name), "point": point})
		var launch := Vector3(attack_facing, 0.15, 0) if kind == "side_air" else Vector3(attack_facing * 0.2, 1, 0)
		HURT.deliver(target, DAMAGE, launch, PUSH, result, actor)
		if not active: return
