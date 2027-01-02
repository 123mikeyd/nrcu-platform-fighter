extends "res://newcomers/rig_poses.gd"
# Tinuviel's own body rules on top of the shared rig poses:
#   palm  0-1   her right palm turns up to carry the star (pose key)
#   hair  (lift, swing, growth)  asked for by a pose, on top of what the hair does by itself
#   roll  the whole body pitched forward about the hips, for flying poses: the pelvis tips with
#         it, so the gown trails along her legs instead of hanging across them
# Her hair is three bones behind her head. It hangs, streams behind her when she moves, lifts
# when she falls, swings out when she turns, and settles on a spring.
var carry := {}                    # the right arm while it carries the star: RA, RF, RH
var hair_bones: Array[int] = []
var hair_at := Vector3.ZERO
var hair_vel := Vector3.ZERO
var _spin_from := 0.0
const HAIR_SHARE := [0.62, 0.24, 0.14]

func setup(a) -> void:
	super(a)
	for n in ["Hair1", "Hair2", "Hair3"]: hair_bones.append(sk.find_bone(H + n))

# She runs with the star held up in front of her; only her left arm swings.
func _gait(delta: float, speed: float) -> Dictionary:
	var out := super(delta, speed)
	var jog := smoothstep(1.6, 6.0, speed)
	var beat := cos(TAU * stride)
	for key in carry: out[key] = carry[key]
	out.RA = (carry.RA as Vector3) + Vector3(0.10 * jog, 0.02 * beat, 0.0)
	out.RF = (carry.RF as Vector3) + Vector3(0.0, 0.05 * beat * jog - 0.10 * jog, 0.0)
	# The left arm trails like a wing and answers the stride.
	out.LA = Vector3(-0.30 - 0.22 * jog + 0.16 * beat, -0.80, 0.42 + 0.10 * jog)
	out.LF = Vector3(-0.42 - 0.26 * jog + 0.20 * beat, -0.62 + 0.10 * jog, 0.58)
	out.LH = Vector3(-0.5, -0.4, 0.7)
	out.hair = Vector3(0.0, 0.03 * beat * jog, 0.0)
	return out

var _roll := 0.0
func _write(p: Dictionary) -> void:
	_roll = float(p.get("roll", 0.0))
	super(p)
	_palm_up(float(p.get("palm", 0.0)))
	_hair(p.get("hair", Vector3.ZERO))
	actor._dress()

# The shared pose code calls this first, once the model is placed and before any bone is posed.
func _turn(bone: String, axis: Vector3, angle: float) -> void:
	if bone == "Spine" and axis == Vector3.UP and absf(_roll) > 0.001:
		var model: Node3D = actor.model
		var pivot: Vector3 = model.transform * (sk.transform * sk.get_bone_global_pose(bones.Hips).origin)
		var tip := Basis(Vector3.BACK, -_roll)
		model.transform = Transform3D(tip * model.basis, pivot + tip * (model.position - pivot))
	super(bone, axis, angle)

func _palm_up(weight: float) -> void:
	if weight <= 0.01: return
	var fore: int = bones.RightForeArm; var hand: int = bones.RightHand
	var up: Vector3 = (sk.global_basis.inverse() * Vector3.UP).normalized()
	for step in 2:
		var h := sk.get_bone_global_pose(hand)
		var axis: Vector3 = (h.basis * hand_dir.Right).normalized()
		var palm: Vector3 = h.basis * (rest.RightHand.basis.inverse() * Vector3(1, 0, 0))
		palm = palm - axis * palm.dot(axis); var want := up - axis * up.dot(axis)
		if palm.length() < 0.05 or want.length() < 0.2: return
		var roll := clampf(palm.normalized().signed_angle_to(want.normalized(), axis), -1.7, 1.7) * weight
		var id := fore if step == 0 else hand
		var t := sk.get_bone_global_pose(id)
		var about := (h.origin - t.origin).normalized() if step == 0 else axis
		t.basis = Basis(about, roll * (0.6 if step == 0 else 1.0)) * t.basis
		sk.set_bone_global_pose(id, t); sk.force_update_all_bone_transforms()

func _hair(ask: Vector3) -> void:
	var head: Basis = sk.get_bone_global_pose(bones.Head).basis * (rest.Head.basis as Basis).inverse()
	var chest: Basis = sk.get_bone_global_pose(bones.Spine1).basis * (rest.Spine1.basis as Basis).inverse()
	var nod: Vector3 = chest.inverse() * (head * Vector3.UP)      # the head's own tilt on the shoulders
	var v: Vector3 = actor.velocity
	var yaw: float = actor.model.rotation.y
	var spin := 0.0
	if _dt > 0.0: spin = angle_difference(_spin_from, yaw) / _dt
	_spin_from = yaw
	# What the hair does by itself rides a spring; what a move asks for is obeyed at once.
	var want := Vector3(
		-0.8 * atan2(nod.z, nod.y) - 0.55 * _roll + 0.022 * v.x * actor.facing - 0.030 * minf(v.y, 0.0) - 0.012 * maxf(v.y, 0.0) + 0.02 * sin(actor.frame_clock * 1.7) + minf(absf(spin) * 0.035, 0.6),
		clampf(-spin * 0.012, -0.5, 0.5) + 0.02 * sin(actor.frame_clock * 1.1 + 1.0), 0.0)
	if _dt <= 0.0: hair_at = want; hair_vel = Vector3.ZERO
	else:
		hair_vel += ((want - hair_at) * 95.0 - hair_vel * 11.0) * _dt
		hair_at += hair_vel * _dt
	var now := Vector3(clampf(hair_at.x + ask.x, -0.9 if _roll > 0.3 else -0.16, 2.0), hair_at.y + ask.y, maxf(0.0, ask.z))
	var lateral: Vector3 = (head * Vector3.RIGHT).normalized()
	for i in 3:
		var id := hair_bones[i]
		if id < 0: continue
		var t := sk.get_bone_global_pose(id)
		t.basis = Basis(Vector3.UP, now.y * HAIR_SHARE[i]) * Basis(lateral, now.x * HAIR_SHARE[i]) * t.basis
		sk.set_bone_global_pose(id, t)
		if i == 0 and now.z > 0.01: sk.set_bone_pose_scale(id, Vector3(1.0, 1.0 + now.z, 1.0))
		sk.force_update_all_bone_transforms()
