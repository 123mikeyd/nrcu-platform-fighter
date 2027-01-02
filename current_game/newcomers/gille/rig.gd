extends "res://newcomers/rig_poses.gd"
# Gille's body on the shared newcomer rig. On top of the shared pose code:
#   roll    the whole body pitched forward about the hips, in radians (Bump lies flat, the slide leans back)
#   FW      0-1: the ankles are given in the world, not in the rolled body, so shoes can stay on the floor
#   LS RS   shoulder shrug in radians (Works On My Machine)
#   habit   the hand nearest the camera keeps hold of his hoodie drawstring while he stands, runs and jumps
#   gait    a run sized for his own legs: a planted shoe moves back at exactly ground speed, and he gains
#           speed by time in the air, not by pedalling
var habit := {}             # {"RA", "RF", "RH"}
var habit_hold := 1.0
var grip := {}              # {"RA", "RF", "RH", "palm"}: the same arm against his chest (see _hold_string)
var _roll := 0.0
var _world_feet := 0.0

func setup(a) -> void:
	super(a)
	for n in ["Spine2", "Neck", "LeftShoulder", "RightShoulder"]:
		var id := sk.find_bone(H + n)
		if id >= 0:
			bones[n] = id
			rest[n] = sk.get_bone_global_rest(id)

# Every channel a move may key has to exist in the standing pose, because moves are blended over it.
func defaults() -> void:
	for row in [["roll", 0.0], ["FW", 0.0], ["LS", 0.0], ["RS", 0.0]]:
		if not stand.has(row[0]): stand[row[0]] = row[1]

func base_pose(delta: float) -> Dictionary:
	var pose := super(delta)
	if habit.is_empty(): return _green(pose, delta)
	var want := 0.0
	if actor.hitstun <= 0.0 and not aerial.on and actor.landing_lag <= 0.12: want = 1.0 - squat
	habit_hold = want if delta <= 0.0 else move_toward(habit_hold, want, delta * (16.0 if want < habit_hold else 6.0))
	# RG is the habit's share of the near arm and GA GF GH that share of the three directions, so that
	# _hold_string can take it back out of any blend. A move key that poses the arm sets them (fighter.gd).
	pose.merge({"RG": 0.0, "GA": Vector3.ZERO, "GF": Vector3.ZERO, "GH": Vector3.ZERO})
	if habit_hold > 0.0:
		var w := smoothstep(0.0, 1.0, habit_hold)
		var bob := 0.03 * sin(TAU * stride * 2.0) * pace      # the fist rides his chest as he runs
		for key in habit:
			pose[key] = (pose[key] as Vector3).lerp(habit[key] + Vector3(0, bob, 0), w)
			pose["G" + key.substr(1)] = (habit[key] + Vector3(0, bob, 0)) * w
		pose["RG"] = w
	return _green(pose, delta)

# ---------------- the green posture ----------------
# Green: he settles. It comes in over a third of a second and is gone on the very tick anything else starts
# (a step, a jump, an attack, a hit), so every move begins from the stance it always did.
#   settle  the green posture, 0-1, on top of standing or crouching and nothing else (the fighter's settled() says when)
var settle := 0.0
const SETTLE_RATE := 3.2
const EASE_OFF := 16.0
var settled := {"lean": -0.17, "head": 0.09, "shoulders": -0.22}      # what green adds to his stance
var _plain := {}            # this tick's pose before the green posture was added
func _green(pose: Dictionary, delta: float) -> Dictionary:
	var online: bool = actor.has_method("settled") and actor.settled()
	# While the near hand is on its way to or from the drawstring (going into the crouch and getting up from it)
	# the posture eases off, and it comes back once the hand has arrived: a chest that leans back under an arm
	# that is still travelling put that hand 2 cm into the hoodie for a few ticks.
	var travelling: bool = not habit.is_empty() and habit_hold > 0.0 and habit_hold < 1.0
	if not online: settle = 0.0
	elif delta > 0.0: settle = move_toward(settle, 0.0 if travelling else 1.0, delta * (EASE_OFF if travelling else SETTLE_RATE))
	if settle > 0.0:
		_plain = pose.duplicate()
		_settle(pose, smoothstep(0.0, 1.0, settle))
	return pose

# He rocks back from the waist with his weight over his heels, his shoulders drop and his chin comes down. Only
# the spine, the shoulders and the head take part. The hips and both legs are left exactly where the stance (or
# the crouch) has them, so his shoes do not move; and the arm keys are not touched, so whatever holds his near
# hand at the drawstring (the habit) goes on holding it. For the same reason the near shoulder stays where it
# is for as long as that hand is on the string (the arm hangs from it: drop it and the hand is dragged down
# his chest and into the hoodie); the far shoulder drops, and in the crouch, where the hand has let go, both do.
# In the crouch the lean is smaller.
func _settle(pose: Dictionary, w: float) -> void:
	var held: float = 0.0 if habit.is_empty() else smoothstep(0.0, 1.0, habit_hold)
	pose.lean += float(settled.lean) * w * (1.0 - 0.45 * squat)
	pose.head += float(settled.head) * w
	pose.LS = float(pose.get("LS", 0.0)) + float(settled.shoulders) * w
	pose.RS = float(pose.get("RS", 0.0)) + float(settled.shoulders) * w * (1.0 - held)

# A blow's freeze holds the body as it was when the blow landed, and nothing is posed again until it ends. Hit
# while settled, he is put back in the plain stance of this same tick first, so the freeze holds the stance and
# not the green posture (called by the fighter the moment damage lands).
func unsettle() -> void:
	if settle > 0.0 and not _plain.is_empty():
		var pose := _plain
		_pose_feet = pose
		pose.hip *= reach_scale
		_yaw = pose.yaw
		_write(pose)
	settle = 0.0
	_plain = {}

# Some of his moves have two bodies under one name (the short and the long slide, the shrug with and
# without its counter, the reach and the toss). The fighter says which is playing.
func apply(delta: float, move: String, clock: float) -> void:
	if move != "" and actor.has_method("pose_clip"):
		var clip: Array = actor.pose_clip(move, clock)
		move = clip[0]; clock = clip[1]
	super(delta, move, clock)

func _write(p: Dictionary) -> void:
	_roll = p.get("roll", 0.0)
	_world_feet = clampf(p.get("FW", 0.0), 0.0, 1.0)
	if absf(_roll) > 0.0005:
		p = p.duplicate()
		p["spin"] = p.get("spin", 0.0) + _roll      # turned with the shared launch roll (quark/poses.gd _spin_body)
	super(p)
	_hold_string(p)

# ---------------- the hand on the drawstring ----------------
# `habit` aims the arm in the world, measured to the bones. His chest leans and turns under it and the hoodie
# is far thicker than the bones: aimed that way the hand sat 13 cm inside his chest. So the habit's share of
# the near arm (RG: 1 standing, 0 in a move that poses the arm) is aimed against the chest itself instead
# (`grip`: his left, up, his front) with the open hand laid on the cloth. Whatever else is in the pose keeps
# its own share. Below 3% of habit nothing is touched, so a move's arm is exactly what its keys say.
func _hold_string(p: Dictionary) -> void:
	var share: float = clampf(p.get("RG", 0.0), 0.0, 1.0)
	var g := smoothstep(0.03, 0.97, share)
	if g <= 0.0 or grip.is_empty() or habit.is_empty(): return
	var chain := ["RightArm", "RightForeArm", "RightHand"]
	if g < 1.0:      # what the move wants of the arm, with the habit taken out of the mix
		var rest_of := func(k: String) -> Vector3: return (p[k] - p["G" + k.substr(1)]) / (1.0 - share)
		if (rest_of.call("RA") as Vector3).length() > 0.1: _aim("RightArm", "RightForeArm", _dir(rest_of.call("RA"), "Right"))
		if (rest_of.call("RF") as Vector3).length() > 0.1: _aim("RightForeArm", "RightHand", _dir(rest_of.call("RF"), "Right"))
		if (rest_of.call("RH") as Vector3).length() > 0.1: _aim_hand("Right", _dir(rest_of.call("RH"), "Right"))
		sk.force_update_all_bone_transforms()
	var before: Array = chain.map(func(n): return sk.get_bone_pose_rotation(bones[n]))
	var chest: Basis = sk.get_bone_global_pose(bones.Spine2).basis * (rest.Spine2.basis as Basis).inverse()
	_aim("RightArm", "RightForeArm", (chest * grip.RA).normalized())
	_aim("RightForeArm", "RightHand", (chest * grip.RF).normalized())
	# The hand: fingers along RH, palm facing `palm`. Most of the turn goes into the forearm, the rest into the wrist.
	var was: Basis = rest.RightHand.basis
	var along0: Vector3 = (was * hand_dir.Right).normalized(); var palm0 := (Vector3.DOWN - along0 * Vector3.DOWN.dot(along0)).normalized()
	var along: Vector3 = (chest * grip.RH).normalized(); var palm: Vector3 = chest * grip.palm
	palm = (palm - along * palm.dot(along)).normalized()
	var want := Basis(along, palm, along.cross(palm)) * Basis(along0, palm0, along0.cross(palm0)).inverse() * was
	var fore := sk.get_bone_global_pose(bones.RightForeArm)
	var line := (sk.get_bone_global_pose(bones.RightHand).origin - fore.origin).normalized()
	var turn := Quaternion(want * sk.get_bone_global_pose(bones.RightHand).basis.inverse())
	fore.basis = Basis(line, 0.6 * 2.0 * atan2(Vector3(turn.x, turn.y, turn.z).dot(line), turn.w)) * fore.basis
	sk.set_bone_global_pose(bones.RightForeArm, fore); sk.force_update_all_bone_transforms()
	var hand := sk.get_bone_global_pose(bones.RightHand)
	hand.basis = want
	sk.set_bone_global_pose(bones.RightHand, hand)
	for i in chain.size(): sk.set_bone_pose_rotation(bones[chain[i]], (before[i] as Quaternion).slerp(sk.get_bone_pose_rotation(bones[chain[i]]), g))
	sk.force_update_all_bone_transforms()

# quark/poses.gd sets the arms and legs; the shoulders come in between.
func _turn(bone: String, axis: Vector3, angle: float) -> void:
	super(bone, axis, angle)
	if bone == "Head" and axis == Vector3.RIGHT:
		for side in ["Left", "Right"]:
			var lift: float = _pose_feet.get(side[0] + "S", 0.0)
			if absf(lift) > 0.0005 and bones.has(side + "Shoulder"):
				var f: Basis = sk.get_bone_global_pose(bones.Spine2).basis * (rest.Spine2.basis as Basis).inverse()
				super(side + "Shoulder", (f * Vector3.BACK).normalized(), lift * (1.0 if side == "Left" else -1.0))

# With FW the ankle is where the pose says in the world: it is turned back by the roll here, and the roll
# that follows (about the same point) puts it there.
func _ankle(side: String, a: Vector3) -> Vector3:
	var goal := super(side, a)
	if _world_feet <= 0.0 or absf(_roll) < 0.0005: return goal
	var model: Node3D = actor.model
	var parent: Node3D = model.get_parent()
	var pivot: Vector3 = sk.get_bone_global_pose(bones.Hips).origin.lerp(sk.get_bone_global_pose(bones.Spine1).origin, spin_centre)
	var to_parent: Transform3D = parent.global_transform.affine_inverse() * sk.global_transform
	var centre: Vector3 = to_parent * pivot
	var undone: Vector3 = centre + Basis(Vector3.BACK, _roll) * (to_parent * goal - centre)
	return goal.lerp(to_parent.affine_inverse() * undone, _world_feet)

# A shoe that is on the floor in a rolled body lies flat on the floor, not flat to the body.
func _leg(side: String, ankle: Vector3) -> void:
	super(side, ankle)
	if _world_feet <= 0.0 or absf(_roll) < 0.0005: return
	var id: int = bones[side + "Foot"]
	var t := sk.get_bone_global_pose(id)
	t.basis = Basis((sk.global_basis.inverse() * Vector3.BACK).normalized(), _roll * _world_feet) * t.basis
	sk.set_bone_global_pose(id, t)

# ---------------- his run ----------------
# The shared gait is written for a 0.70 m leg; on his 0.43 m legs its planted shoes would slide at a third
# of ground speed. Here the stride length follows from how far his own shoe can travel on the floor.
func _gait(delta: float, speed: float) -> Dictionary:
	var jog := smoothstep(1.6, 6.0, speed)
	var sprint := smoothstep(float(gait.jog) + 0.3, float(gait.sprint), speed)
	var front := lerpf(0.27, lerpf(0.31, 0.37, sprint), jog)
	var behind := lerpf(0.33, lerpf(0.45, 0.52, sprint), jog)
	var down := lerpf(lerpf(0.62, 0.50, clampf(speed / 1.6, 0, 1)), lerpf(0.190, 0.165, sprint), jog)      # share of the stride a shoe is down
	var length := (front + behind) * reach_scale / down
	stride = fposmod(stride + speed * delta / length, 1.0)
	var rise := lerpf(0.055, 0.13, jog)
	var kick := lerpf(0.07, lerpf(0.30, 0.40, sprint), jog)
	var out := {"GW": 1.0}
	for side in ["L", "R"]:
		var p := fposmod(stride + (0.5 if side == "R" else 0.0), 1.0)
		var x: float; var y: float; var pitch: float
		if p < down:
			var u := p / down
			x = lerpf(front, -behind, u)
			y = rise * smoothstep(0.5, 1.0, u)
			pitch = lerpf(lerpf(-0.30, -0.08, jog) * (1.0 - smoothstep(0.0, 0.18, u)), 0.75, smoothstep(0.5, 1.0, u))
		else:
			var u := (p - down) / (1.0 - down)
			var pull := -(front + behind) / down * (1.0 - down) * lerpf(0.45, 0.20, jog)
			var u2 := u * u; var u3 := u2 * u
			x = -behind * (2 * u3 - 3 * u2 + 1) + front * (3 * u2 - 2 * u3) + pull * (u3 - 2 * u2 + u) + pull * (u3 - u2)
			y = rise * (1.0 - smoothstep(0.0, 0.8, u)) + kick * sin(PI * pow(u, 0.72))
			pitch = lerpf(0.75, lerpf(-0.30, -0.08, jog), smoothstep(0.15, 0.85, u))
		out[side + "K"] = Vector3(x, 0.148 + y, lerpf(0.11, 0.09, jog))
		out[side + "P"] = pitch
	var turn := cos(TAU * stride)
	var beat := cos(2.0 * TAU * (stride - down * 0.5))      # 1 with a leg straight under him, -1 in mid flight
	var lift := lerpf(0.012 * beat, -0.050 * float(gait.bounce) * beat, jog)
	out.hip = Vector2(lerpf(0.0, 0.06, jog), lerpf(-0.035, -0.075, jog) + lift)
	out.lean = lerpf(0.05, lerpf(0.26, 0.44, sprint), jog) + 0.03 * beat * jog
	out.yaw = lerpf(-0.42, lerpf(-0.30, -0.18, sprint), jog)
	out.head = lerpf(0.0, lerpf(-0.10, -0.22, sprint), jog) + 0.05 * beat
	_pelvis = Vector2(-lerpf(0.13, 0.22, jog) * turn, lerpf(0.055, 0.045, jog) * sin(TAU * stride)) * float(gait.sway)
	out.twist = lerpf(0.10, 0.30, jog) * turn - _pelvis.x
	for side in ["L", "R"]:
		var s := turn if side == "R" else -turn
		var swing := (lerpf(0.0, -0.18, jog) + lerpf(0.38, lerpf(0.80, 1.05, sprint), jog) * s) * float(gait.arm)
		var bend := lerpf(0.35 + 0.15 * s, 1.50 + 0.28 * s, jog)
		out[side + "A"] = Vector3(sin(swing), -cos(swing), lerpf(0.36, 0.58, jog))
		out[side + "F"] = Vector3(sin(swing + bend), -cos(swing + bend), lerpf(0.14, 0.26, jog))
		out[side + "H"] = Vector3(sin(swing + bend + 0.1), -cos(swing + bend + 0.1), lerpf(0.05, 0.15, jog))
	return out
