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
	if habit.is_empty(): return pose
	var want := 0.0
	if actor.hitstun <= 0.0 and not aerial.on and actor.landing_lag <= 0.12: want = 1.0 - squat
	habit_hold = want if delta <= 0.0 else move_toward(habit_hold, want, delta * (16.0 if want < habit_hold else 6.0))
	if habit_hold > 0.0:
		var w := smoothstep(0.0, 1.0, habit_hold)
		var bob := 0.03 * sin(TAU * stride * 2.0) * pace      # the fist rides his chest as he runs
		for key in habit: pose[key] = (pose[key] as Vector3).lerp(habit[key] + Vector3(0, bob, 0), w)
	return pose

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
		out[side + "A"] = Vector3(sin(swing), -cos(swing), lerpf(0.24, 0.36, jog))
		out[side + "F"] = Vector3(sin(swing + bend), -cos(swing + bend), lerpf(0.04, -0.12, jog))
		out[side + "H"] = Vector3(sin(swing + bend + 0.1), -cos(swing + bend + 0.1), lerpf(0.0, -0.2, jog))
	return out
