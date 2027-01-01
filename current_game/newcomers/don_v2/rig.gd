extends "res://newcomers/rig_poses.gd"
# New Don Piedro's body on the shared newcomer rig. On top of the shared pose code:
#   roll    the whole body pitched forward about the hips (flat on his back in the RKO: roll with the body turned round)
#   neck    chin down at the neck joint, on top of "head"
#   LS RS   shoulder shrug in radians
#   clasp   a point in front of his chest (forward, up, 0) that both wrists go to; "grip" 0-1 is how much (Final
#           Flash, Double Axe Handle, Bear Trap). His arms are short, so two aimed arms never quite meet by themselves.
#   pads    his shoulder pads are bones of their own (LeftPad, RightPad): each tips up with its arm, so a raised
#           arm lifts the pad instead of going through it
#   habit   the arm nearest the camera stays cocked at his chest, the chop hand loaded, while he stands and runs
# The shared launch tumble (quark/poses.gd _spin_body) is applied last, as in gottz/rig.gd.
var hip_height := 0.98
var pad_from := -0.25       # arm elevation in radians (0 = level, 1.57 = straight up) where the pad starts to lift
var pad_follow := 0.85      # pad lift per radian of arm lift after that
var pad_max := 1.05
var cocked := {}            # {"RA", "RF", "RH"}: the loaded chop hand
var cock_hold := 0.0
var _roll := 0.0

func setup(a) -> void:
	super(a)
	for n in ["Spine2", "Neck", "LeftShoulder", "RightShoulder", "LeftPad", "RightPad"]:
		var id := sk.find_bone(H + n)
		if id >= 0:
			bones[n] = id
			rest[n] = sk.get_bone_global_rest(id)
	hip_height = rest.Hips.origin.y

# Every channel a move may key has to exist in the standing pose, because moves are blended over it.
func defaults() -> void:
	for row in [["roll", 0.0], ["neck", 0.0], ["LS", 0.0], ["RS", 0.0], ["grip", 0.0], ["clasp", Vector3(0.45, -0.2, 0.0)]]:
		if not stand.has(row[0]): stand[row[0]] = row[1]

func base_pose(delta: float) -> Dictionary:
	var pose := super(delta)
	if cocked.is_empty(): return pose
	var want := 0.0
	if actor.is_grounded() and actor.hitstun <= 0.0 and not aerial.on and absf(actor.velocity.x) < float(gait.jog) + 1.2: want = 1.0 - squat
	cock_hold = want if delta <= 0.0 else move_toward(cock_hold, want, delta * (14.0 if want < cock_hold else 6.0))
	if cock_hold > 0.0:
		var w := smoothstep(0.0, 1.0, cock_hold)
		for key in cocked: pose[key] = (pose[key] as Vector3).lerp(cocked[key], w)
	return pose

func _write(p: Dictionary) -> void:
	_roll = p.get("roll", 0.0)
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
	_turn_in("Neck", "Spine2", Vector3.RIGHT, p.get("neck", 0.0))
	_turn("Head", Vector3.UP, -p.twist * 0.55)
	_turn("Head", Vector3.RIGHT, p.head - p.lean * 0.35)
	for side in ["Left", "Right"]:
		var s: String = side[0]
		_turn_in(side + "Shoulder", "Spine2", Vector3.BACK, p.get(s + "S", 0.0) * (1.0 if side == "Left" else -1.0))
		_aim(side + "Arm", side + "ForeArm", _dir(p[s + "A"], side))
		_aim(side + "ForeArm", side + "Hand", _dir(p[s + "F"], side))
		_aim_hand(side, _dir(p[s + "H"], side))
		_leg(side, p[s + "K"])
	var grip: float = p.get("grip", 0.0)
	if grip > 0.001: _clasp(p.clasp, clampf(grip, 0.0, 1.0))
	for side in ["Left", "Right"]: _lift_pad(side)
	sk.force_update_all_bone_transforms()
	_spin_body(p)    # the shared launch tumble (quark/poses.gd)

# A planted foot stays flat on the floor when the body is rolled over it; the shared code keeps it flat to the body.
func _leg(side: String, ankle: Vector3) -> void:
	super(side, ankle)
	var planted := 1.0 - smoothstep(0.25, 0.55, ankle.y)
	if absf(_roll) < 0.0005 or planted <= 0.0: return
	var id: int = bones[side + "Foot"]
	var t := sk.get_bone_global_pose(id)
	t.basis = Basis((sk.global_basis.inverse() * Vector3.BACK).normalized(), _roll * planted) * t.basis
	sk.set_bone_global_pose(id, t)

# Turn a bone about an axis that is fixed to another bone.
func _turn_in(bone: String, frame: String, axis: Vector3, angle: float) -> void:
	if absf(angle) < 0.0005 or not bones.has(bone): return
	var f: Basis = sk.get_bone_global_pose(bones[frame]).basis * (rest[frame].basis as Basis).inverse()
	_turn(bone, (f * axis).normalized(), angle)

# The pad turns about a point inside the shoulder: its outer edge rises and its inner edge slides under the head,
# like armour pushed up by the shoulder beneath it. Read from where the upper arm ended up, once per pose.
func _lift_pad(side: String) -> void:
	if not bones.has(side + "Pad"): return
	var chest: Basis = sk.get_bone_global_pose(bones.Spine2).basis * (rest.Spine2.basis as Basis).inverse()
	var dir: Vector3 = (sk.get_bone_global_pose(bones[side + "ForeArm"]).origin - sk.get_bone_global_pose(bones[side + "Arm"]).origin).normalized()
	var seen: Vector3 = chest.inverse() * dir                     # the arm's direction as the chest sees it
	var lift := clampf((asin(clampf(seen.y, -1.0, 1.0)) - pad_from) * pad_follow, 0.0, pad_max)
	_turn(side + "Pad", (chest * Vector3.BACK).normalized(), lift * (1.0 if side == "Left" else -1.0))

# After something else has moved his arms (the taunt), fit the pads to them again.
func refit_pads() -> void:
	for side in ["Left", "Right"]:
		if not bones.has(side + "Pad"): continue
		sk.set_bone_pose_rotation(bones[side + "Pad"], sk.get_bone_rest(bones[side + "Pad"]).basis.get_rotation_quaternion())
	sk.force_update_all_bone_transforms()
	for side in ["Left", "Right"]: _lift_pad(side)

# Both wrists to one point in front of the chest, elbows down and out.
func _clasp(at: Vector3, w: float) -> void:
	var chest := sk.get_bone_global_pose(bones.Spine2)
	var frame: Basis = chest.basis * (rest.Spine2.basis as Basis).inverse()
	var world: Vector3 = sk.global_transform * chest.origin + Vector3(at.x * actor.facing, at.y, at.z)
	var goal: Vector3 = sk.global_transform.affine_inverse() * world
	var lateral: Vector3 = (frame * Vector3.RIGHT).normalized()
	for side in ["Left", "Right"]:
		var out := 1.0 if side == "Left" else -1.0
		var arm: String = side + "Arm"; var fore: String = side + "ForeArm"; var hand: String = side + "Hand"
		var chain: Array = [arm, fore, hand]
		var before: Array = chain.map(func(n): return sk.get_bone_pose_rotation(bones[n]))
		var wrist: Vector3 = goal + lateral * 0.075 * out
		var from := sk.get_bone_global_pose(bones[arm]).origin
		var a: float = rest[arm].origin.distance_to(rest[fore].origin); var b: float = rest[fore].origin.distance_to(rest[hand].origin)
		var line := wrist - from; var d := clampf(line.length(), absf(a - b) + 0.03, (a + b) * 0.985); line = line.normalized()
		var pole: Vector3 = frame * Vector3(0.75 * out, -0.60, -0.25)
		pole = (pole - line * pole.dot(line)).normalized()
		var along := (a * a - b * b + d * d) / (2.0 * d)
		_aim(arm, fore, (line * along + pole * sqrt(maxf(0.0, a * a - along * along))).normalized())
		var fore_dir: Vector3 = (from + line * d - sk.get_bone_global_pose(bones[fore]).origin).normalized()
		_aim(fore, hand, fore_dir)
		_aim_hand(side, fore_dir)
		for i in chain.size():
			sk.set_bone_pose_rotation(bones[chain[i]], (before[i] as Quaternion).slerp(sk.get_bone_pose_rotation(bones[chain[i]]), w))
		sk.force_update_all_bone_transforms()
