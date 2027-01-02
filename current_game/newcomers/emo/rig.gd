extends "res://newcomers/rig_poses.gd"
# Emo's body: a capsule on two stub legs (11 cm), with his hands in his dungaree pockets.
# The arms are NEVER posed: they stay in the rest pose, so the hands stay in the pockets in every
# move, stance and reaction. Nothing in him bends like a person, so a pose is the WHOLE BODY turned,
# tipped and stretched, plus the one joint he has: the Head bone, which owns the top 60% of the
# capsule (goggle, eye, mouth, hair) and hinges at his middle.
# Pose words (metres are for his small size; everything is multiplied by `size`):
#   hip    (forward, up); with floor = 1 "up" is the height of his lowest point above the ground
#   yaw    turn about his own upright axis (0 = facing the opponent, -PI/2 = facing the camera)
#   tip    the whole body pitched toward the opponent, in the picture (PI/2 = lying head first)
#   bank   the whole body tipped toward the camera (PI/2 = lying with his crown toward the camera)
#   swing  the lying body swung round on the floor (0 = crown straight at the camera when bank is PI/2)
#   pv     height on his own axis that stays put when he tips (0.16 = the hip joints, 0.7 = his middle)
#   floor  1 = he rests on the ground on his lowest point whatever the tilt; 0 = as posed
#   SY     stretched along his own axis (1 = as built; he keeps his volume, so he gets thinner)
#   head   the top of him nodding forward (his own forward)   HB  tilted to his right (the camera side)   HY  turned toward the camera
#   PL     1 = feet planted on the ground by the leg solver, 0 = legs hang from the body
#   LK RK  planted feet: (forward, lift, toward the camera) from where that foot stands     LP RP  toes down
#   LS RS  hanging legs swung forward
#   lean twist LA..RH  kept only so the shared blending has them; lean is added to head. spin is the shared launch tumble.
const FOOT_Y := 0.049
const MIDDLE := 0.70
const DEFAULTS := {"roll": 0.0, "lean": 0.0, "twist": 0.0, "head": 0.0, "HB": 0.0, "HY": 0.0, "tip": 0.0, "bank": 0.0, "swing": 0.0, "pv": 0.16, "floor": 0.0,
	"SY": 1.0, "PL": 1.0, "LK": Vector3.ZERO, "RK": Vector3.ZERO, "LP": 0.0, "RP": 0.0, "LS": 0.0, "RS": 0.0, "GW": 0.0,
	"LA": Vector3.DOWN, "LF": Vector3.DOWN, "LH": Vector3.DOWN, "RA": Vector3.DOWN, "RF": Vector3.DOWN, "RH": Vector3.DOWN}
# rings of his outline: height, half width, half depth, centre depth
const RINGS := [[0.105, 0.24, 0.20, -0.03], [0.17, 0.37, 0.30, -0.03], [0.25, 0.47, 0.36, -0.03], [0.40, 0.49, 0.39, -0.04], [0.58, 0.43, 0.385, -0.025],
	[0.75, 0.39, 0.385, -0.02], [1.00, 0.415, 0.41, 0.0], [1.20, 0.36, 0.38, 0.03], [1.30, 0.32, 0.30, 0.0], [1.37, 0.20, 0.18, -0.03]]
const EXTRA := [Vector3(0, 1.40, -0.03), Vector3(0, 1.03, 0.43), Vector3(0.2, 1.03, 0.43), Vector3(-0.2, 1.03, 0.43), Vector3(0, 1.25, 0.42), Vector3(0, 0.82, 0.41)]
const SOLES := [Vector3(0.10, 0.0, 0.12), Vector3(-0.13, 0.0, 0.11), Vector3(0.10, 0.0, -0.16), Vector3(-0.10, 0.0, -0.16), Vector3(0.21, 0.0, 0.0), Vector3(-0.20, 0.0, 0.0)]
var size := 1.0              # 1 small, 1.5, 2 (his brothers: 0.5)
var lowest := 0.0            # lowest point of the body above the floor under it, after the last pose (for tests)
var taunt_keys := []         # the whole-body part of the taunt, [time, pose]
var winded := 0.0            # 0-1: out of breath after a sigh (he is a little flatter until he has breathed in)
var swell := 0.0             # 0-1-0 while he grows: a wobble laid over the pose
var bored := true            # the idle slump, sigh and glance (his brothers do not have it)
var extra := {}              # laid over the base pose by the fighter for one tick (the stomp of Rampage)
var _hull := PackedVector3Array()
var _soles := PackedVector3Array()
var _body := Basis.IDENTITY
var _turn_now := 0.0
var _unwind := Vector2.ZERO  # (yaw, tip) left over when a spin is cut short: finished the short way, never a snap
var _moving := ""
var _yaw_was := 0.0
var _tip_was := 0.0
var _arm_rest := {}
var _last := {}
var _again := false

func setup(a) -> void:
	super(a)
	reach_scale = 1.0
	ankle_lift = 0.0
	for n in ["Spine2", "Neck", "LeftShoulder", "RightShoulder"]:
		bones[n] = sk.find_bone(H + n)
		rest[n] = sk.get_bone_global_rest(bones[n])
	for n in ["LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"]:
		_arm_rest[bones[n]] = sk.get_bone_rest(bones[n]).basis.get_rotation_quaternion()
	_outline()

# His outline, taken from the mesh itself: the outermost vertex in each of 18 height bands x 20 directions.
# The shoes (below 11 cm) are kept apart, because planted feet are put on the floor by the leg solver.
func _outline() -> void:
	var found := {}
	for mesh in actor.model.find_children("*", "MeshInstance3D", true, false):
		var points: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in points:
			var band := int(clampf(v.y / 1.4, 0.0, 0.999) * 18.0)
			var key := band * 32 + int(fposmod(atan2(v.z + 0.03, v.x), TAU) / TAU * 20.0)
			var far := Vector2(v.x, v.z + 0.03).length_squared()
			if band >= 16: far = v.y      # the crown: the highest in each direction
			if not found.has(key) or far > found[key][0]: found[key] = [far, v]
		break
	_hull.clear()
	_soles.clear()
	for key in found:
		var v: Vector3 = found[key][1]
		if v.y < 0.11: _soles.append(v)
		else: _hull.append(v)
	if _hull.is_empty():      # no mesh to read: the measured rings
		for ring in RINGS:
			for i in 12:
				var a2 := TAU * i / 12.0
				_hull.append(Vector3(cos(a2) * float(ring[1]), float(ring[0]), float(ring[3]) + sin(a2) * float(ring[2])))
		for p in EXTRA: _hull.append(p)
		for p in SOLES: _soles.append(p)

# Every word a move may use has to exist in the standing pose, because moves are blended over it.
func defaults() -> void:
	for key in DEFAULTS:
		if not stand.has(key): stand[key] = DEFAULTS[key]

# Hands back in the pockets: anything shared that moved an arm (the taunt's hand targets, the ledge) is undone.
func pockets() -> void:
	for id in _arm_rest: sk.set_bone_pose_rotation(id, _arm_rest[id])
	sk.force_update_all_bone_transforms()

func base_pose(delta: float) -> Dictionary:
	var pose := super(delta)
	var grounded: bool = actor.is_grounded()
	var still: bool = grounded and absf(actor.velocity.x) < 0.4 and actor.move_name == "" and actor.hitstun <= 0.0
	if bored and still and squat < 0.05 and dip < 0.05 and ouch < 0.05:
		# Bored: every few seconds he glances at nothing, then heaves a little sigh and slumps.
		var t := fposmod(float(actor.frame_clock), 5.6)
		var glance := smoothstep(0.7, 1.0, t) * (1.0 - smoothstep(1.7, 2.1, t))
		var breathe_in := smoothstep(3.1, 3.7, t) * (1.0 - smoothstep(3.7, 3.95, t))
		var slump := smoothstep(3.75, 4.1, t) * (1.0 - smoothstep(4.9, 5.5, t))
		pose.HY = float(pose.HY) + 0.42 * glance
		pose.HB = float(pose.HB) + 0.10 * glance
		pose.SY = float(pose.SY) + 0.05 * breathe_in - 0.055 * slump
		pose.head = float(pose.head) - 0.16 * breathe_in + 0.24 * slump
		pose.tip = float(pose.tip) - 0.05 * breathe_in + 0.03 * slump + 0.018 * sin(float(actor.frame_clock) * 1.3)      # rocking on his heels
	if winded > 0.0 and not aerial.on:
		pose.SY = float(pose.SY) - 0.11 * winded
		pose.head = float(pose.head) + 0.22 * winded
	if swell > 0.0:
		pose.SY = float(pose.SY) + 0.10 * swell * sin(float(actor.frame_clock) * 34.0)
		pose.bank = float(pose.bank) + 0.05 * swell * sin(float(actor.frame_clock) * 27.0)
	if not taunt_keys.is_empty() and actor.get("accepted_taunt") != null:
		for taunt in [actor.summon_warmup, actor.accepted_taunt]:
			if taunt and taunt.active and taunt.get("posed"):
				pose = _keyed(pose, taunt_keys, taunt.elapsed)
				break
	return pose

func _keyed(pose: Dictionary, keys: Array, clock: float) -> Dictionary:
	var i := 0
	while i < keys.size() - 2 and clock >= keys[i + 1][0]: i += 1
	var a: Dictionary = pose if keys[i][1] == null else blend(pose, keys[i][1], 1.0)
	var b: Dictionary = pose if keys[i + 1][1] == null else blend(pose, keys[i + 1][1], 1.0)
	return blend(a, b, smoothstep(0.0, 1.0, clampf((clock - keys[i][0]) / (keys[i + 1][0] - keys[i][0]), 0.0, 1.0)))

# Launched, he is limp: the top of him lolls and his feet kick.
func _flail(pose: Dictionary) -> Dictionary:
	var out := pose.duplicate()
	var t: float = aerial.clock * 14.0
	out.head = float(out.get("head", 0.0)) + 0.22 * sin(t) * tumble_flail
	out.HB = float(out.get("HB", 0.0)) + 0.25 * sin(t * 0.7 + 1.0) * tumble_flail
	out.LS = float(out.get("LS", 0.0)) + 0.6 * sin(t * 1.3) * tumble_flail
	out.RS = float(out.get("RS", 0.0)) + 0.6 * sin(t * 1.3 + 2.4) * tumble_flail
	return out

func _rot(id: int, axis: Vector3, angle: float) -> void:
	if absf(angle) < 0.0005: return
	var t := sk.get_bone_global_pose(id)
	t.basis = Basis(axis.normalized(), angle) * t.basis
	sk.set_bone_global_pose(id, t)
	sk.force_update_all_bone_transforms()

# Write the last pose once more (after shared code has moved his arms), or a pose from outside (the ledge).
func again() -> void:
	if _last.is_empty(): return
	_again = true
	_write(_last)
	_again = false

func write_now(p: Dictionary) -> void:
	_again = true
	_write(p)
	_again = false

func _write(p: Dictionary) -> void:
	sk.reset_bone_poses()
	if not _again: _last = p
	if not extra.is_empty():
		p = p.duplicate()
		for key in extra: p[key] = p[key] + extra[key]
	var model: Node3D = actor.model
	var dt := _dt
	# a spin or roll cut short by a hit or a landing is finished the short way round
	if _again: pass
	elif _now != _moving:
		if _now == "" and dt > 0.0: _unwind = Vector2(wrapf(_yaw_was - float(p.yaw), -PI, PI), wrapf(_tip_was - float(p.get("tip", 0.0)), -PI, PI))
		elif _now != "": _unwind = Vector2.ZERO
		_moving = _now
	if _again: pass
	elif dt > 0.0: _unwind = Vector2(move_toward(_unwind.x, 0.0, dt * 16.0), move_toward(_unwind.y, 0.0, dt * 13.0))
	else: _unwind = Vector2.ZERO
	var yaw: float = float(p.yaw) + _unwind.x
	var own_tip: float = float(p.get("tip", 0.0)) + _unwind.y
	_yaw_was = yaw
	_tip_was = own_tip
	var tip: float = own_tip + float(p.get("spin", 0.0))
	var turn := PI * 0.5 + yaw
	var body := Basis(Vector3.UP, float(p.get("swing", 0.0))) * Basis(Vector3.BACK, -tip) * Basis(Vector3.RIGHT, float(p.get("bank", 0.0))) * Basis(Vector3.UP, turn)
	_body = body
	_turn_now = turn
	# the top of him
	_rot(bones.Head, Vector3.RIGHT, float(p.head) + float(p.lean))
	_rot(bones.Head, Vector3.BACK, float(p.get("HB", 0.0)))
	_rot(bones.Head, Vector3.UP, -float(p.get("HY", 0.0)))
	var planted := clampf(float(p.get("PL", 1.0)), 0.0, 1.0)
	# hanging legs
	for side in ["Left", "Right"]:
		var swing: float = float(p.get(side[0] + "S", 0.0)) * (1.0 - planted)
		_rot(bones[side + "UpLeg"], Vector3.RIGHT, -swing)
	# the body as one piece
	var st := clampf(float(p.get("SY", 1.0)), 0.5, 1.7)
	var thin := 1.0 / sqrt(st)
	var full := body * Basis.from_scale(Vector3(thin, st, thin))
	var pv := Vector3(0.0, float(p.get("pv", 0.16)), 0.0)
	var at := Vector3(p.hip.x, p.hip.y, 0.0) + pv - body * pv
	var low := _lowest(full, planted < 0.98)
	at.y = lerpf(at.y, float(p.hip.y) - low, clampf(float(p.get("floor", 0.0)), 0.0, 1.0))
	# never through the ground, in the air either
	var under := at.y + low
	var ground := 0.0
	if actor.has_method("rig_ground"): ground = float(actor.rig_ground()) / size
	elif not actor.is_grounded() and actor.is_inside_tree():
		ground = -1.0e6
		if aerial.on: ground = (aerial.floor_y - actor.global_position.y) / size
		elif under < 0.0:
			var from: Vector3 = actor.global_position + Vector3(0, 0.3, 0)
			var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (0.5 - under * size), actor.collision_mask)
			ray.exclude = [actor.get_rid()]
			var hit: Dictionary = actor.get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty() and not hit.collider.is_in_group("fighters"): ground = (hit.position.y - actor.global_position.y) / size
	if under < ground: at.y += ground - under
	lowest = (at.y + low - maxf(ground, -1.0e5)) * size
	model.transform = Transform3D(full * size, at * size)
	sk.force_update_all_bone_transforms()
	# planted feet
	if planted > 0.001:
		for side in ["Left", "Right"]:
			var s: String = side[0]
			var k: Vector3 = p[s + "K"]
			var home: Vector3 = Basis(Vector3.UP, turn) * (rest[side + "Foot"] as Transform3D).origin
			var want := Vector3(home.x + k.x, FOOT_Y + maxf(k.y, 0.0) + 0.19 * sin(absf(float(p.get(s + "P", 0.0)))), home.z + k.z)      # a pitched shoe is lifted so its toe stays on the floor
			var world: Vector3 = actor.global_position + Vector3(want.x * actor.facing, want.y, want.z) * size
			var goal: Vector3 = sk.global_transform.affine_inverse() * world
			goal = ((rest[side + "Foot"] as Transform3D).origin).lerp(goal, planted)
			_stub_leg(side, goal, planted, float(p.get(s + "P", 0.0)))
	sk.force_update_all_bone_transforms()

# His whole leg is 11 cm: hip to ankle, with the shoe kept flat on the floor.
func _stub_leg(side: String, goal: Vector3, level: float, pitch: float) -> void:
	var out := -1.0 if side == "Left" else 1.0
	var up: int = bones[side + "UpLeg"]; var low: int = bones[side + "Leg"]; var foot: int = bones[side + "Foot"]
	var hip := sk.get_bone_global_pose(up).origin
	var thigh: float = rest[side + "UpLeg"].origin.distance_to(rest[side + "Leg"].origin)
	var shin: float = rest[side + "Leg"].origin.distance_to(rest[side + "Foot"].origin)
	var line := goal - hip
	var d := clampf(line.length(), 0.04, (thigh + shin) * 0.999)
	line = line.normalized()
	var pole := line.cross(Vector3.RIGHT)
	var sure := pole.length()
	pole = pole + Vector3(0, 0, 1.0 - sure) * 0.6 + Vector3(-out * 0.12, 0, 0)
	pole = (pole - line * pole.dot(line)).normalized()
	var along := (thigh * thigh - shin * shin + d * d) / (2.0 * d)
	var knee := hip + line * along + pole * sqrt(maxf(0.0, thigh * thigh - along * along))
	_aim(side + "UpLeg", side + "Leg", (knee - hip).normalized())
	_aim(side + "Leg", side + "Foot", (hip + line * d - sk.get_bone_global_pose(low).origin).normalized())
	var t := sk.get_bone_global_pose(foot)
	var flat: Basis = _body.inverse() * Basis(Vector3.UP, _turn_now) * Basis(Vector3.RIGHT, pitch) * (rest[side + "Foot"] as Transform3D).basis
	t.basis = Basis(t.basis.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), level))
	sk.set_bone_global_pose(foot, t)

# The lowest point of him for this turn, measured from the model's own origin (small-size metres).
func _lowest(full: Basis, with_soles: bool) -> float:
	var head: Transform3D = sk.get_bone_global_pose(bones.Head) * (rest.Head as Transform3D).affine_inverse()
	var low := 9.0
	for point in _hull:
		var q: Vector3 = head * point if point.y >= 0.62 else point
		low = minf(low, (full * q).y)
	for side in ["Left", "Right"]:      # a hand in its pocket is the outside of him there
		low = minf(low, (full * sk.get_bone_global_pose(bones[side + "Hand"]).origin).y - 0.048)
	if with_soles:      # hanging legs: the shoes go where the leg swings them
		for side in ["Left", "Right"]:
			var foot: Transform3D = sk.get_bone_global_pose(bones[side + "Foot"])
			var moved: Transform3D = foot * (rest[side + "Foot"] as Transform3D).affine_inverse()
			low = minf(low, (full * foot.origin).y - 0.048)
			for point in _soles:
				if (point.x > 0.0) == (side == "Left"): low = minf(low, (full * (moved * point)).y)
	return low

# A point of the rest-pose mesh that rides one bone, where it is now in the world.
func spot(bone: String, at: Vector3) -> Vector3:
	var id: int = bones[bone] if bones.has(bone) else sk.find_bone(H + bone)
	return sk.global_transform * (sk.get_bone_global_pose(id) * (sk.get_bone_global_rest(id).affine_inverse() * at))

# ---------------- getting about ----------------
# Legs a twelfth of his height cannot stride. He bounds: each step is a small leap off one foot with the
# whole capsule rocked onto that side and pitched belly first, squashing as it lands and stretching as it
# leaves. Bigger, he covers the same ground with fewer, longer bounds.
func _gait(delta: float, speed: float) -> Dictionary:
	var jog := smoothstep(1.6, 6.0, speed)
	var sprint := smoothstep(float(gait.jog) + 0.3, float(gait.sprint), speed)
	var length := lerpf(lerpf(0.30, 0.50, clampf(speed / 1.6, 0, 1)), lerpf(2.9, 3.7, sprint), jog) * size      # metres per pair of bounds
	stride = fposmod(stride + speed * delta / length, 1.0)
	var down := lerpf(0.58, lerpf(0.36, 0.30, sprint), jog)      # share of each bound spent on the floor
	var h := fposmod(stride * 2.0, 1.0)
	var air := 0.0 if h < down else sin(PI * (h - down) / (1.0 - down))
	var squash := sin(PI * h / down) if h < down else 0.0
	var swing := cos(TAU * stride)            # +1 as the left foot lands, -1 the right
	var out := {"GW": 1.0, "PL": 1.0, "floor": 0.0, "pv": 0.16}
	out.hip = Vector2(lerpf(0.0, 0.05, jog), lerpf(0.010, lerpf(0.13, 0.18, sprint), jog) * air)
	out.tip = lerpf(0.05, lerpf(0.30, 0.46, sprint), jog) + lerpf(0.02, 0.07, jog) * squash - 0.07 * air * jog
	out.yaw = lerpf(float(stand.yaw), lerpf(-0.40, -0.26, sprint), jog) + lerpf(0.10, 0.17, jog) * swing
	out.bank = lerpf(0.09, 0.15, jog) * sin(TAU * stride)
	out.SY = 1.0 + lerpf(0.01, 0.07, jog) * air - lerpf(0.02, 0.09, jog) * squash
	out.head = lerpf(0.06, lerpf(0.02, 0.10, sprint), jog) - 0.10 * air * jog + 0.14 * squash * jog
	out.HB = -lerpf(0.05, 0.09, jog) * sin(TAU * stride)      # the top of him stays level while the belly rocks
	out.HY = 0.0
	for side in ["L", "R"]:
		var mine := swing if side == "L" else -swing
		var p := fposmod(stride + (0.5 if side == "R" else 0.0), 1.0)
		out[side + "K"] = Vector3(lerpf(0.02, 0.07, jog) * mine, lerpf(0.02, 0.05, jog) * maxf(0.0, -mine) + float(out.hip.y) * 0.9, 0.0)
		out[side + "P"] = 0.45 * maxf(0.0, sin(TAU * p)) * jog
	return out
