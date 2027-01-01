extends "res://newcomers/rig_poses.gd"
# GottZ's body on the shared newcomer rig. Three things are his own:
#   roll    a pose channel that pitches the whole body about the hips (dropkick, trust fall, tumble)
#   pocket  his near hand lives in his jacket pocket until a move needs it
#   gait    a heavy man's run: longer on the ground, shoulders rolling, less spring
const HIP_HEIGHT := 0.98
var tumble_moves := {}        # moves whose limbs turn with the roll (a somersault)
var pocket := {}              # {"at": wrist, "point": fingertips, "elbow": pole, all in rest space, "free": [moves]}
var pocket_hold := 1.0
var _roll := 0.0
var _hip := Vector2.ZERO

func _pivot() -> Vector3:
	return actor.global_position + Vector3(_hip.x * actor.facing, HIP_HEIGHT + _hip.y, 0)

func _write(p: Dictionary) -> void:
	_roll = p.get("roll", 0.0)
	_hip = p.hip
	sk.reset_bone_poses()
	var model: Node3D = actor.model
	var pitch := Basis(Vector3.BACK, -_roll)
	var pivot := Vector3(0, HIP_HEIGHT, 0)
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
	_spin_body(p)    # the shared launch tumble (quark/poses.gd)
	if not pocket.is_empty(): _hold_pocket()

# In a tumble the arms are given in his own frame, not the world's.
func _dir(v: Vector3, side: String) -> Vector3:
	if tumble_moves.has(_now): v = Vector3(v.x * cos(_roll) + v.y * sin(_roll), v.y * cos(_roll) - v.x * sin(_roll), v.z)
	return super(v, side)

func _ankle(side: String, a: Vector3) -> Vector3:
	if not tumble_moves.has(_now): return super(side, a)
	var out := -1.0 if side == "Left" else 1.0
	var p := Vector3(a.x * reach_scale, 0.148 + (a.y - 0.148) * reach_scale + ankle_lift, a.z * out)
	var rel := p - Vector3(0, HIP_HEIGHT, 0)
	rel = Vector3(rel.x * cos(_roll) + rel.y * sin(_roll), rel.y * cos(_roll) - rel.x * sin(_roll), rel.z)
	var world := _pivot() + Vector3(rel.x * actor.facing, rel.y, rel.z)
	return sk.global_transform.affine_inverse() * world

# ---------------- hand in the pocket ----------------
func _hold_pocket() -> void:
	var sprinting: bool = _now == "" and actor.is_grounded() and absf(actor.velocity.x) > float(gait.jog) + 1.2   # the hand comes out to sprint
	var busy: bool = _now in pocket.free or actor.hitstun > 0.0 or sprinting or absf(_roll) > 0.5
	var goal := 0.0 if busy else 1.0
	pocket_hold = goal if _dt <= 0.0 else move_toward(pocket_hold, goal, _dt * (16.0 if busy else 5.5))
	if pocket_hold <= 0.0: return
	var w := smoothstep(0.0, 1.0, pocket_hold)
	var arm := "RightArm"; var fore := "RightForeArm"; var hand := "RightHand"
	var chain: Array = [arm, fore, hand]
	var before: Array = chain.map(func(n): return sk.get_bone_pose_rotation(bones[n]))
	# The pocket sits on the jacket front between the two lower spine bones.
	var low := sk.get_bone_global_pose(bones.Spine) * (rest.Spine as Transform3D).affine_inverse()
	var high := sk.get_bone_global_pose(bones.Spine1) * (rest.Spine1 as Transform3D).affine_inverse()
	var wrist: Vector3 = (low * (pocket.at as Vector3)).lerp(high * (pocket.at as Vector3), 0.5)
	var tips: Vector3 = (low * (pocket.point as Vector3)).lerp(high * (pocket.point as Vector3), 0.5)
	var from := sk.get_bone_global_pose(bones[arm]).origin
	var a: float = rest[arm].origin.distance_to(rest[fore].origin); var b: float = rest[fore].origin.distance_to(rest[hand].origin)
	var line := wrist - from; var d := clampf(line.length(), absf(a - b) + 0.03, (a + b) * 0.99); line = line.normalized()
	var pole: Vector3 = low.basis * (pocket.elbow as Vector3)
	pole = (pole - line * pole.dot(line)).normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	_aim(arm, fore, (line * along + pole * sqrt(maxf(0.0, a * a - along * along))).normalized())
	_aim(fore, hand, (from + line * d - sk.get_bone_global_pose(bones[fore]).origin).normalized())
	_aim_hand("Right", (tips - sk.get_bone_global_pose(bones[hand]).origin).normalized())
	for i in chain.size():
		sk.set_bone_pose_rotation(bones[chain[i]], (before[i] as Quaternion).slerp(sk.get_bone_pose_rotation(bones[chain[i]]), w))
	sk.force_update_all_bone_transforms()
