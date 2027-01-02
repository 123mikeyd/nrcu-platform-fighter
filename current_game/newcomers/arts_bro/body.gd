extends "res://newcomers/rig_poses.gd"
# Arts Bro's body. Two things are his own: the robe (robe.gd) and the open right palm that
# carries his paint while he stands, runs and jumps.
var carry := {}           # RA, RF, RH of the carrying arm

func setup(a) -> void:
	super(a)
	if skirt:
		skirt = preload("res://newcomers/arts_bro/robe.gd").new()
		skirt.setup(a, sk)

func _gait(delta: float, speed: float) -> Dictionary:
	var out := super(delta, speed)
	if carry.is_empty(): return out
	var jog := smoothstep(1.6, 6.0, speed)
	var sprint := smoothstep(float(gait.jog) + 0.3, float(gait.sprint), speed)
	var bob := cos(2.0 * TAU * stride)
	# Running, the palm stays level in front of him and the elbow rides the stride.
	# Sprinting, he lets it trail out to the side so the paint streams behind.
	var ra: Vector3 = carry.RA + Vector3(-0.12 * jog + 0.03 * bob * jog, 0.0, 0.05 * jog)
	var rf: Vector3 = carry.RF + Vector3(0.0, 0.04 * bob * jog - 0.10 * jog, 0.0)
	out.RA = ra.lerp(Vector3(-0.45, -0.52, 0.73), sprint)
	out.RF = rf.lerp(Vector3(-0.30, -0.15, 0.94), sprint)
	out.RH = (carry.RH as Vector3).lerp(Vector3(-0.2, 0.0, 0.98), sprint)
	# The free arm pumps for two.
	if sprint > 0.0:
		out.LA = (out.LA as Vector3).lerp(Vector3(-0.50, -0.50, 0.71), sprint)
		out.LF = (out.LF as Vector3).lerp(Vector3(-0.34, -0.14, 0.93), sprint)
		out.LH = (out.LH as Vector3).lerp(Vector3(-0.2, 0.0, 0.98), sprint)
	return out

# His standing pose as bone transforms, for the Living Sketch. Leaves the body as it was.
func snapshot_stand() -> Dictionary:
	var keep := []
	for i in sk.get_bone_count(): keep.append(sk.get_bone_pose(i))
	var was_model: Transform3D = actor.model.transform
	var robe = skirt; skirt = null
	var was_ear := ear; ear = {}
	var pose := stand.duplicate()
	pose.merge({"LP": 0.0, "RP": 0.0, "GW": 0.0})
	_pose_feet = pose
	pose.hip *= reach_scale
	var was_now := _now; var was_yaw := _yaw
	_now = ""; _yaw = pose.yaw
	_write(pose)
	var out := {"model": actor.model.transform, "bones": []}
	var hand: Vector3 = sk.global_transform * sk.get_bone_global_pose(bones.RightHand).origin - actor.global_position
	out.palm = Vector3(hand.x * actor.facing, hand.y, 0)
	for i in sk.get_bone_count(): out.bones.append(sk.get_bone_pose(i))
	for i in sk.get_bone_count():
		sk.set_bone_pose_position(i, keep[i].origin)
		sk.set_bone_pose_rotation(i, keep[i].basis.get_rotation_quaternion())
	sk.force_update_all_bone_transforms()
	actor.model.transform = was_model
	skirt = robe; ear = was_ear; _now = was_now; _yaw = was_yaw
	return out
