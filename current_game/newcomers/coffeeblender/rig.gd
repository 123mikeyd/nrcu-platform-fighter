extends "res://newcomers/rig_poses.gd"
# CoffeeBlender's body: a rigid glass jar on a steel base, two stub feet (skids) and two small claws.
# Nothing in it bends like a person, so a pose is the WHOLE BODY turned, tipped and rolled, plus the
# few parts that do move: the jar rocking on its base, the cream, the claws and the skids.
# Pose words (the shared ones keep their names so the shared blending still works):
#   hip    (forward, up) in metres; on the ground "up" is height above the floor
#   yaw    turn about its own upright axis (-PI/2 = face square to the camera; spins are whole turns of this)
#   tip    the whole body pitched toward the opponent, in the picture (PI/2 = lying cream first, PI = upside down)
#   bank   the whole body tipped toward the camera (PI/2 = lying with the cream toward the camera)
#   pv     height on the body's own axis that stays put when it tips (0 the feet, 0.78 the middle)
#   floor  1 = it stands or lies on the ground whatever the tilt, resting on its lowest corner; 0 = free in the air
#   JT JB  the jar alone rocked on the base, toward the opponent / toward the camera      JY  the jar turned on the base
#   CT CB  the cream leaning toward the opponent / toward the camera      CS CW  cream stretched along / across (1 = as built)
#   LA LF LH / RA RF RH  claws in the body's own frame (front, up, out). L is the spout side, R the handle side.
#   LK RK  skids: (slide forward, lift, 0)      LP RP  skid pitch
#   wob    a spinning top's lean, going round once per turn of yaw
#   lean head  the shared idle breath: added to JT and CT        spin  the shared launch tumble: added to tip
const CENTRE := 0.78
const HULL := [
	Vector3(0.28, 0.0, 0.285), Vector3(-0.28, 0.0, 0.285), Vector3(0.28, 0.0, -0.285), Vector3(-0.28, 0.0, -0.285),
	Vector3(0.325, 0.12, 0.325), Vector3(-0.325, 0.12, 0.325), Vector3(0.325, 0.12, -0.325), Vector3(-0.325, 0.12, -0.325),
	Vector3(0.37, 1.27, 0.0), Vector3(0.26, 1.27, 0.26), Vector3(0.0, 1.27, 0.38), Vector3(-0.26, 1.27, 0.26),
	Vector3(-0.37, 1.27, 0.0), Vector3(-0.26, 1.27, -0.26), Vector3(0.0, 1.27, -0.37), Vector3(0.26, 1.27, -0.26),
	Vector3(0.30, 1.40, 0.0), Vector3(-0.36, 1.40, 0.0), Vector3(0.0, 1.40, 0.28), Vector3(0.0, 1.40, -0.30),
	Vector3(0.0, 1.55, 0.02), Vector3(0.0, 1.20, 0.42), Vector3(0.45, 1.19, 0.0),
	Vector3(-0.55, 1.0, 0.0), Vector3(-0.53, 0.62, 0.0), Vector3(-0.45, 0.50, 0.0)]
const DEFAULTS := {"roll": 0.0, "lean": 0.0, "twist": 0.0, "head": 0.0, "tip": 0.0, "bank": 0.0, "pv": 0.40, "floor": 1.0,
	"JT": 0.0, "JB": 0.0, "JY": 0.0, "CT": 0.0, "CB": 0.0, "CS": 1.0, "CW": 1.0, "wob": 0.0, "LK": Vector3.ZERO, "RK": Vector3.ZERO}
var habit := {}              # the near claw drumming on the glass: {"RA", "RF", "RH", "tap": forearm at the tap, "free": [moves]}
var habit_hold := 0.0
var droop := {}              # laid over everything while they Crash
var taunt_keys := []         # whole-body part of the taunt, [time, pose]
var lowest := 0.0            # the lowest point of the body above the floor under it, after the last pose (for tests)
var _cream := Vector2.ZERO   # the cream is soft: it lags, overshoots and settles
var _cream_v := Vector2.ZERO
var _vx := 0.0
var _tip_was := 0.0
var _yaw_was := 0.0
var _unwind := Vector2.ZERO  # (yaw, tip) left over when a spin or flip is cut short: finished the short way, never a snap
var _moving := ""
var _in_model := Transform3D.IDENTITY
var _foot_rest := {}

func setup(a) -> void:
	super(a)
	reach_scale = 1.0
	ankle_lift = 0.0
	for n in ["Spine2", "Neck", "Cream", "LeftShoulder", "RightShoulder"]:
		bones[n] = sk.find_bone(H + n)
		rest[n] = sk.get_bone_global_rest(bones[n])
	_in_model = (a.model as Node3D).global_transform.affine_inverse() * sk.global_transform
	for side in ["Left", "Right"]: _foot_rest[side] = sk.get_bone_global_rest(bones[side + "Foot"])

# Every word a move may use has to exist in the standing pose, because moves are blended over it.
func defaults() -> void:
	for key in DEFAULTS:
		if not stand.has(key): stand[key] = DEFAULTS[key]

func base_pose(delta: float) -> Dictionary:
	var pose := super(delta)
	var grounded: bool = actor.is_grounded()
	# the mid-air jump: the jar spins once on its base, like the blades kicking in
	if aerial.hop >= 0.0: pose.JY = float(pose.JY) - TAU * smoothstep(0.0, 0.27, aerial.hop)
	# Crash: everything sags
	var sag: float = actor.get("sag") if actor.get("sag") != null else 0.0
	if sag > 0.0 and not droop.is_empty() and not aerial.on: pose = blend(pose, droop, sag * (1.0 - ouch) * (1.0 - 0.6 * airy))
	# Buzzed: they cannot keep still
	var buzz: float = actor.get("buzz") if actor.get("buzz") != null else 0.0
	if buzz > 0.0:
		var t: float = actor.frame_clock
		pose.hip += Vector2(0.012 * sin(t * 71.0), (0.010 * absf(sin(t * 53.0))) if grounded else 0.0) * buzz
		pose.JB = float(pose.JB) + 0.035 * sin(t * 61.0) * buzz
		pose.CB = float(pose.CB) + 0.10 * sin(t * 47.0) * buzz
		for key in ["LA", "RA", "LF", "RF"]: pose[key] = pose[key] + Vector3(0.10 * sin(t * 67.0 + key.unicode_at(0)), 0.12 * sin(t * 59.0 + key.unicode_at(1)), 0.0) * buzz
	# the habit: the claw nearest the camera drums on the glass
	if not habit.is_empty():
		var want := 1.0 if fposmod(actor.frame_clock, 4.6) > 3.0 else 0.0      # a burst of drumming every few seconds
		if actor.move_name in habit.free or actor.hitstun > 0.0 or aerial.on or not grounded or squat > 0.3 or sag > 0.5 or absf(actor.velocity.x) > 6.5: want = 0.0
		habit_hold = want if delta <= 0.0 else move_toward(habit_hold, want, delta * (14.0 if want < habit_hold else 5.0))
		if habit_hold > 0.0:
			var w := smoothstep(0.0, 1.0, habit_hold)
			pose.JB = float(pose.JB) + 0.045 * sin(actor.frame_clock * 10.0) * w      # and the jar rocks with it, impatient
			var beat := fposmod(actor.frame_clock * (1.7 if buzz > 0.0 else 0.62), 1.0)
			var tap := maxf(0.0, sin(beat * TAU * 3.0)) if beat < 0.34 else 0.0      # two quick taps, then a rest
			pose.RA = (pose.RA as Vector3).lerp(habit.RA, w)
			pose.RF = (pose.RF as Vector3).lerp((habit.RF as Vector3).lerp(habit.tap, tap), w)
			pose.RH = (pose.RH as Vector3).lerp(habit.RH, w)
	# the taunt: a bounce and a wiggle under the claws the shared taunt moves
	if not taunt_keys.is_empty():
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

# Launched, the claws and cream flap; the skids stay on the base.
func _flail(pose: Dictionary) -> Dictionary:
	var out := pose.duplicate()
	var t: float = aerial.clock * 15.0
	var n := 0.0
	for key in ["LA", "RF", "RA", "LF"]:
		out[key] = out[key] + Vector3(sin(t + n), cos(t * 0.8 + n * 1.7), 0.0) * 0.45 * tumble_flail
		n += 1.9
	out.CB = float(out.get("CB", 0.0)) + 0.25 * sin(t * 0.7) * tumble_flail
	return out

func _rot(id: int, axis: Vector3, angle: float) -> void:
	if absf(angle) < 0.0005: return
	var t := sk.get_bone_global_pose(id)
	t.basis = Basis(axis.normalized(), angle) * t.basis
	sk.set_bone_global_pose(id, t)
	sk.force_update_all_bone_transforms()

func _claw(v: Vector3, side: String) -> Vector3:      # (front, up, out) to the skeleton's own axes
	return Vector3(v.z * (1.0 if side == "Left" else -1.0), v.y, v.x).normalized()

func _write(p: Dictionary) -> void:
	sk.reset_bone_poses()
	var model: Node3D = actor.model
	var dt := _dt
	# a spin or flip cut short by a hit or a landing is finished the short way round
	if _now != _moving:
		if _now == "" and dt > 0.0: _unwind = Vector2(wrapf(_yaw_was - float(p.yaw), -PI, PI), wrapf(_tip_was - float(p.get("tip", 0.0)), -PI, PI))
		elif _now != "": _unwind = Vector2.ZERO
		_moving = _now
	if dt > 0.0: _unwind = Vector2(move_toward(_unwind.x, 0.0, dt * 16.0), move_toward(_unwind.y, 0.0, dt * 13.0))
	else: _unwind = Vector2.ZERO
	var yaw: float = float(p.yaw) + _unwind.x
	var own_tip: float = float(p.get("tip", 0.0)) + _unwind.y
	var tip: float = own_tip + float(p.get("spin", 0.0))
	var turn := PI * 0.5 + yaw
	var wob: float = p.get("wob", 0.0)      # a spinning top leans round once per turn
	var body := Basis(Vector3.BACK, -(tip + wob * cos(yaw))) * Basis(Vector3.RIGHT, float(p.get("bank", 0.0)) + wob * sin(yaw)) * Basis(Vector3.UP, turn)
	var seen := Basis(Vector3.UP, -turn)
	var fore := seen * Vector3.BACK        # turning about this tips a part toward the opponent
	var side_on := seen * Vector3.RIGHT    # and about this, toward the camera
	# the jar on its base
	_rot(bones.Spine, Vector3.UP, float(p.get("JY", 0.0)))
	_rot(bones.Spine, fore, -(float(p.get("JT", 0.0)) + float(p.lean)))
	_rot(bones.Spine, side_on, float(p.get("JB", 0.0)))
	# the cream: where the pose wants it, plus what its own weight does
	var want := Vector2(float(p.get("CT", 0.0)) + float(p.head), float(p.get("CB", 0.0)))
	if dt > 0.0:
		var vx: float = actor.velocity.x * actor.facing
		var shove := clampf(-(vx - _vx) / dt * 0.0035, -0.32, 0.32) + clampf(-(own_tip - _tip_was) / dt * 0.035, -0.4, 0.4)
		_vx = vx
		_cream_v += ((want + Vector2(shove, 0.0) - _cream) * 240.0 - _cream_v * 11.0) * dt
		_cream += _cream_v * dt
		_cream = _cream.clamp(Vector2(-1.1, -0.9), Vector2(1.1, 0.9))
	else:
		_cream = want; _cream_v = Vector2.ZERO; _vx = actor.velocity.x * actor.facing
	_tip_was = own_tip
	_yaw_was = yaw
	_rot(bones.Head, fore, -_cream.x * 0.6)
	_rot(bones.Head, side_on, _cream.y * 0.6)
	_rot(bones.Cream, fore, -_cream.x)
	_rot(bones.Cream, side_on, _cream.y)
	var cs: float = p.get("CS", 1.0); var cw: float = p.get("CW", 1.0)
	if absf(cs - 1.0) > 0.001 or absf(cw - 1.0) > 0.001:
		sk.set_bone_pose_scale(bones.Head, Vector3(lerpf(1.0, cw, 0.5), 1.0 + (cs - 1.0) * 0.12, lerpf(1.0, cw, 0.5)))
		sk.set_bone_pose_scale(bones.Cream, Vector3(cw, cs, cw))
		sk.force_update_all_bone_transforms()
	# claws and skids
	for side in ["Left", "Right"]:
		var s: String = side[0]
		_aim(side + "Arm", side + "ForeArm", _claw(p[s + "A"], side))
		_aim(side + "ForeArm", side + "Hand", _claw(p[s + "F"], side))
		# RISE and HURT point the claws opposite ways. At their zero midpoint
		# keep the hand aligned with its forearm rather than aiming at no direction.
		var claw := _claw(p[s + "H"], side)
		if not claw.is_zero_approx(): _aim_hand(side, claw)
		var k: Vector3 = p[s + "K"]
		var pitch: float = p.get(s + "P", 0.0)
		if k.length() > 0.0005 or absf(pitch) > 0.0005:
			var t: Transform3D = _foot_rest[side]
			t.origin += Vector3(0.0, maxf(k.y, 0.0), k.x)
			t.basis = Basis(Vector3.RIGHT, -pitch) * t.basis
			sk.set_bone_global_pose(bones[side + "Foot"], t)
	sk.force_update_all_bone_transforms()
	# the body as one piece
	var pv := Vector3(0.0, float(p.get("pv", 0.4)), 0.0)
	var at := Vector3(p.hip.x, p.hip.y, 0.0) + pv - body * pv
	var low := _lowest(body)
	at.y = lerpf(at.y, float(p.hip.y) - low, clampf(float(p.get("floor", 1.0)), 0.0, 1.0))
	# never through the ground, in the air either
	var under := at.y + low
	var ground := 0.0
	if not actor.is_grounded() and actor.is_inside_tree():
		ground = -1.0e6
		if aerial.on: ground = aerial.floor_y - actor.global_position.y
		elif under < 0.0:
			var from: Vector3 = actor.global_position + Vector3(0, 0.3, 0)
			var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (0.5 - under), actor.collision_mask)
			ray.exclude = [actor.get_rid()]
			var hit: Dictionary = actor.get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty() and not hit.collider.is_in_group("fighters"): ground = hit.position.y - actor.global_position.y
	if under < ground: at.y += ground - under
	lowest = at.y + low - maxf(ground, -1.0e5)
	model.transform = Transform3D(body, at)
	sk.force_update_all_bone_transforms()

# The lowest point of the body for this turn, measured from the model's own origin.
func _lowest(body: Basis) -> float:
	var low := 9.0
	for point in HULL: low = minf(low, (body * (point as Vector3)).y)
	for side in ["Left", "Right"]:
		var hand: Transform3D = _in_model * sk.get_bone_global_pose(bones[side + "Hand"])
		low = minf(low, (body * hand.origin).y - 0.03)
		low = minf(low, (body * (hand.origin + (hand.basis * (hand_dir[side] as Vector3)).normalized() * 0.10)).y - 0.012)
		var foot: Transform3D = _in_model * sk.get_bone_global_pose(bones[side + "Foot"]) * (_foot_rest[side] as Transform3D).affine_inverse()
		var x := 0.20 if side == "Left" else -0.20
		for z in [0.285, -0.285]: low = minf(low, (body * (foot * Vector3(x, 0.0, z))).y)
	return low

# A point of the rest-pose mesh that rides one bone, where it is now in the world.
func spot(bone: String, at: Vector3) -> Vector3:
	var id: int = bones[bone] if bones.has(bone) else sk.find_bone(H + bone)
	return sk.global_transform * (sk.get_bone_global_pose(id) * (sk.get_bone_global_rest(id).affine_inverse() * at))

# ---------------- getting about ----------------
# The skids are a few centimetres long, so there is no stride. They travel the way a heavy appliance is
# walked across a floor: rocked onto one corner, swung round it, dropped, then the other corner. At speed
# each swing is a hop with both skids off the ground, the body pitched forward and the cream trailing.
func _gait(delta: float, speed: float) -> Dictionary:
	var jog := smoothstep(1.6, 6.0, speed)
	var sprint := smoothstep(float(gait.jog) + 0.3, float(gait.sprint), speed)
	var length := lerpf(lerpf(0.42, 0.70, clampf(speed / 1.6, 0, 1)), lerpf(3.0, 3.9, sprint), jog)     # metres per pair of hops
	stride = fposmod(stride + speed * delta / length, 1.0)
	var down := lerpf(0.55, lerpf(0.34, 0.28, sprint), jog)      # share of each hop spent on the floor
	var h := fposmod(stride * 2.0, 1.0)
	var air := 0.0 if h < down else sin(PI * (h - down) / (1.0 - down))
	var squash := sin(PI * h / down) if h < down else 0.0
	var swing := cos(TAU * stride)            # +1 as the spout-side skid lands, -1 the handle side
	var out := {"GW": 1.0}
	out.hip = Vector2(lerpf(0.0, 0.04, jog), lerpf(0.012, lerpf(0.13, 0.19, sprint), jog) * air)
	out.tip = lerpf(0.05, lerpf(0.24, 0.40, sprint), jog) + lerpf(0.02, 0.09, jog) * squash - 0.06 * air * jog
	out.yaw = lerpf(float(stand.yaw), lerpf(-0.80, -0.62, sprint), jog) + lerpf(0.16, 0.34, jog) * swing
	out.bank = lerpf(0.05, 0.10, jog) * sin(TAU * stride)
	out.pv = 0.40
	out.floor = 1.0
	out.JT = -0.05 * air * jog + 0.04 * squash
	out.CT = -lerpf(0.05, 0.30, jog) - 0.18 * air * jog + 0.22 * squash
	out.CS = 1.0 + 0.16 * air * jog - 0.14 * squash
	out.CW = 1.0 + 0.08 * squash
	# skids: the one that just pushed off trails and droops, the one about to land reaches
	for side in ["L", "R"]:
		var mine := swing if side == "L" else -swing
		out[side + "K"] = Vector3(0.03 * mine * jog, (0.012 + 0.030 * jog) * air * (0.6 + 0.4 * mine), 0.0)
		out[side + "P"] = 0.25 * air * mine * jog
	# claws pump like a toddler's arms, one up as the other goes down
	for side in ["L", "R"]:
		var s := swing if side == "L" else -swing
		var lift := lerpf(0.15, 0.55, jog) * s + lerpf(-0.45, -0.05, jog)
		out[side + "A"] = Vector3(0.10, lift, 0.95)
		out[side + "F"] = Vector3(0.25, lift + lerpf(0.25, 0.75, jog), 0.55)
		out[side + "H"] = Vector3(0.25, lift + lerpf(0.25, 0.9, jog), 0.35)
	return out
