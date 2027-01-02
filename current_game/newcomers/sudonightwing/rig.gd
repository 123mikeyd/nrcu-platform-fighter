extends "res://newcomers/rig_poses.gd"
# SudoNightwing's body on the shared newcomer rig. Four things are his own:
#   sides   two sets of stance, run, crouch and jump, blended by which side of the record he is on
#   roll    a pose channel that pitches the whole body about the hips (side kick lean, Backspin, Mirror Ball)
#   BL, GR  where the ninjato points in his hand, and how far that hand has gone to the hilt on his back
#   habit   on the A-Side the camera-side hand rests on the headphones round his neck
var hip_height := 0.93
var tumble_moves := {}        # moves whose limbs are given in his own frame and turn with the roll
var look := [{}, {}]          # per side: stand, crouch, land, rise, fall, bounce, run (arms laid over the gait)
var moves_b := {}             # the same move with the blade in his hand
var side_mix := 0.0           # 0 A-Side, 1 B-Side: what the body shows now
var gear                      # sword, scabbard and record (gear.gd)
var habit := {}               # {"at": wrist, "point": fingertips, "elbow": pole, in rest space for his LEFT side, "free": [moves]}
var habit_hold := 1.0
var blade := Vector3(0.7, 0.7, 0.0)
var grab := 0.0
var clock := 0.0
var turning := false
var _roll := 0.0
var _hip := Vector2.ZERO
var _hop_turn := 0.0
var _with_blade := {}

func setup(a) -> void:
	super(a)
	for n in ["Spine2", "Neck"]:
		bones[n] = sk.find_bone(H + n)
		rest[n] = sk.get_bone_global_rest(bones[n])
	hip_height = rest.Hips.origin.y

func ready() -> void:      # after the fighter has filled in moves and moves_b
	_with_blade = moves.duplicate()
	_with_blade.merge(moves_b, true)

# ---------------- which side the body shows ----------------
func base_pose(delta: float) -> Dictionary:
	var want := 1.0 if actor.blade_shown(actor.move_name, actor.move_clock) else 0.0
	side_mix = want if delta <= 0.0 else move_toward(side_mix, want, delta * 7.0)
	var w := smoothstep(0.0, 1.0, side_mix)
	var a: Dictionary = look[0]; var b: Dictionary = look[1]
	if w <= 0.0:
		stand = a.stand; crouch = a.crouch; land = a.land; rise = a.rise; fall = a.fall
	elif w >= 1.0:
		stand = b.stand; crouch = b.crouch; land = b.land; rise = b.rise; fall = b.fall
	else:
		stand = blend(a.stand, b.stand, w); crouch = blend(a.crouch, b.crouch, w); land = blend(a.land, b.land, w)
		rise = blend(a.rise, b.rise, w); fall = blend(a.fall, b.fall, w)
	bounce = lerpf(float(a.bounce), float(b.bounce), w)
	if w < 1.0:      # the DJ never quite stands still: he rocks, nods and keeps time with his loose hand
		var beat := sin(actor.frame_clock * bounce_rate)
		var g := 1.0 - w
		stand = stand.duplicate()
		stand.head = float(stand.head) + 0.08 * g * absf(beat)
		stand.twist = float(stand.twist) + 0.07 * g * beat
		stand.LF = stand.LF + Vector3(0.12, 0.08, 0.0) * g * beat
		stand.hip = stand.hip + Vector2(0.012 * g * beat, 0.0)
	return super(delta)

# The B-Side run: low, both arms trailing, the blade behind him.
func _gait(delta: float, speed: float) -> Dictionary:
	var out := super(delta, speed)
	out["BL"] = stand.BL
	out["GR"] = 0.0
	out["roll"] = 0.0
	if side_mix > 0.0:
		var run_b: Dictionary = look[1].run.duplicate()
		run_b["lean"] = float(out.lean) + 0.20
		run_b["hip"] = out.hip + Vector2(0.03, -0.07)
		run_b["head"] = float(out.head) - 0.16
		out = blend(out, run_b, smoothstep(0.0, 1.0, side_mix) * smoothstep(1.6, 6.0, speed))
	return out

# The mid-air jump is a pirouette: one tight turn, arms in, then thrown open.
func air_shape(pose: Dictionary, delta: float) -> Dictionary:
	pose = super(pose, delta)
	_hop_turn = 0.0
	if aerial.hop >= 0.0:
		_hop_turn = -TAU * smoothstep(0.0, 1.0, clampf(aerial.hop / 0.27, 0.0, 1.0))
		pose.yaw += _hop_turn
	return pose

func apply(delta: float, move: String, at: float) -> void:
	clock = at
	var keep: Dictionary = moves
	if moves_b.has(move) and actor.blade_shown(move, at): moves = _with_blade
	turning = body_feet.has(move)
	super(delta, move, at)
	moves = keep

# ---------------- writing the pose ----------------
func _pivot() -> Vector3:
	return actor.global_position + Vector3(_hip.x * actor.facing, hip_height + _hip.y, 0)

func _write(p: Dictionary) -> void:
	_roll = p.get("roll", 0.0)
	_hip = p.hip
	blade = p.get("BL", blade)
	grab = clampf(p.get("GR", 0.0), 0.0, 1.0)
	turning = body_feet.has(_now) or _hop_turn != 0.0
	sk.reset_bone_poses()
	var model: Node3D = actor.model
	var pitch := Basis(Vector3.BACK, -_roll)
	var pivot := Vector3(0, hip_height, 0)
	model.basis = pitch * Basis(Vector3.UP, PI * 0.5 + p.yaw)
	model.position = Vector3(p.hip.x, p.hip.y, 0) + pivot - pitch * pivot
	sk.force_update_all_bone_transforms()
	_turn("Spine", Vector3.UP, p.twist * 0.5)
	_turn("Spine", Vector3.RIGHT, p.lean * 0.6)
	_turn("Spine1", Vector3.UP, p.twist * 0.5)
	_turn("Spine1", Vector3.RIGHT, p.lean * 0.4)
	_turn("Head", Vector3.UP, -p.twist * 0.55)
	_turn("Head", Vector3.RIGHT, p.head - p.lean * 0.35)
	for side in ["Left", "Right"]:
		var s: String = side[0]
		_aim(side + "Arm", side + "ForeArm", _dir(p[s + "A"], side))
		_aim(side + "ForeArm", side + "Hand", _dir(p[s + "F"], side))
		_aim_hand(side, _dir(p[s + "H"], side))
		_leg(side, p[s + "K"])
	sk.force_update_all_bone_transforms()
	if gear: gear.place()                      # the scabbard follows the back before the hand goes to it
	if grab > 0.0 and gear:
		var wrist: Vector3 = gear.hilt_wrist()
		_reach("Right", wrist, Vector3(-0.55, 0.45, 0.70), smoothstep(0.0, 1.0, grab), gear.seat.origin - wrist)
	_spin_body(p)                              # the shared launch tumble (quark/poses.gd)
	if not habit.is_empty(): _hold_phones()
	if gear: gear.fit()

func _dir(v: Vector3, side: String) -> Vector3:
	var w := Vector3(v.x, v.y, v.z * (-1.0 if side == "Left" else 1.0))
	if turning: w = w.rotated(Vector3.UP, _yaw - float(stand.yaw))
	if tumble_moves.has(_now): w = Vector3(w.x * cos(_roll) + w.y * sin(_roll), w.y * cos(_roll) - w.x * sin(_roll), w.z)
	return (sk.global_basis.inverse() * Vector3(w.x * actor.facing, w.y, w.z)).normalized()

func _ankle(side: String, a: Vector3) -> Vector3:
	var out := -1.0 if side == "Left" else 1.0
	var p := Vector3(a.x * reach_scale, 0.148 + (a.y - 0.148) * reach_scale + ankle_lift, a.z * out)
	if turning: p = p.rotated(Vector3.UP, _yaw - float(stand.yaw))
	if not tumble_moves.has(_now):
		return sk.global_transform.affine_inverse() * (actor.global_position + Vector3(p.x * actor.facing, p.y, p.z))
	var rel := p - Vector3(0, hip_height, 0)
	rel = Vector3(rel.x * cos(_roll) + rel.y * sin(_roll), rel.y * cos(_roll) - rel.x * sin(_roll), rel.z)
	return sk.global_transform.affine_inverse() * (_pivot() + Vector3(rel.x * actor.facing, rel.y, rel.z))

# A planted shoe stays level on the floor while the body is pitched over it (a side kick's lean, the knee slide).
func _leg(side: String, ankle: Vector3) -> void:
	super(side, ankle)
	if absf(_roll) < 0.001 or tumble_moves.has(_now): return
	var w := 1.0 - smoothstep(0.25, 0.55, ankle.y)
	if w <= 0.0: return
	var foot: int = bones[side + "Foot"]
	var t := sk.get_bone_global_pose(foot)
	var rel: Basis = (actor._visual_root.global_transform.affine_inverse() * sk.global_transform).basis.orthonormalized()
	t.basis = (rel.inverse() * Basis(Vector3.BACK, _roll * w) * rel) * t.basis
	sk.set_bone_global_pose(foot, t)

# ---------------- a hand sent to a point ----------------
# Two-bone reach in skeleton space, laid over the posed arm by w. `point` is where the hand then aims.
func _reach(side: String, wrist: Vector3, pole: Vector3, w: float, along_hand = null) -> void:
	if w <= 0.0: return
	var arm := side + "Arm"; var fore := side + "ForeArm"; var hand := side + "Hand"
	var chain: Array = [arm, fore, hand]
	var before: Array = chain.map(func(n): return sk.get_bone_pose_rotation(bones[n]))
	var from := sk.get_bone_global_pose(bones[arm]).origin
	var a: float = rest[arm].origin.distance_to(rest[fore].origin); var b: float = rest[fore].origin.distance_to(rest[hand].origin)
	var line := wrist - from; var d := clampf(line.length(), absf(a - b) + 0.03, (a + b) * 0.99); line = line.normalized()
	pole = (pole - line * pole.dot(line)).normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	_aim(arm, fore, (line * along + pole * sqrt(maxf(0.0, a * a - along * along))).normalized())
	_aim(fore, hand, (from + line * d - sk.get_bone_global_pose(bones[fore]).origin).normalized())
	if along_hand != null: _aim_hand(side, (along_hand as Vector3).normalized())
	for i in chain.size():
		sk.set_bone_pose_rotation(bones[chain[i]], (before[i] as Quaternion).slerp(sk.get_bone_pose_rotation(bones[chain[i]]), w))
	sk.force_update_all_bone_transforms()

# The headphones are one rigid piece riding the upper chest and the neck (the rig's own weights, 0.6 and 0.4).
func phones() -> Transform3D:
	var chest: Transform3D = sk.get_bone_global_pose(bones.Spine2) * (rest.Spine2 as Transform3D).affine_inverse()
	var neck: Transform3D = sk.get_bone_global_pose(bones.Neck) * (rest.Neck as Transform3D).affine_inverse()
	return chest.interpolate_with(neck, 0.4)

func _hold_phones() -> void:
	var sprinting: bool = _now == "" and actor.is_grounded() and absf(actor.velocity.x) > float(gait.jog) + 1.2
	var busy: bool = side_mix > 0.0 or _now in habit.free or actor.hitstun > 0.0 or sprinting or (aerial.tuck > 0.0 or aerial.thrown > 0.0)
	var goal := 0.0 if busy else 1.0
	habit_hold = goal if _dt <= 0.0 else move_toward(habit_hold, goal, _dt * (20.0 if busy else 6.0))
	if habit_hold <= 0.0: return
	var at: Transform3D = phones()
	var flip := Vector3(-1, 1, 1)      # written for his left side, worn on the right
	var wrist: Vector3 = at * ((habit.at as Vector3) * flip)
	var tips: Vector3 = at * ((habit.point as Vector3) * flip)
	var pole: Vector3 = at.basis * ((habit.elbow as Vector3) * flip)
	_reach("Right", wrist, pole, smoothstep(0.0, 1.0, habit_hold), tips - wrist)

# Where the sword is: in the hand or in the scabbard. The picture tools ask with a move and a time only.
func sword_in_hand() -> bool:
	return actor.blade_shown(_now, clock)
