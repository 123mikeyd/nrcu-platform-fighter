extends "res://quark/hurtboxes.gd"
# Emo's receiving capsules. They ride his bones (the top of him follows the Head bone, which owns his upper
# 60%) and their radii grow with him, so a bigger Emo is a bigger target on both facings.
const REGIONS := [
	["Head", Vector3(0, 0.80, 0.0), "Head", Vector3(0, 1.03, 0.0), 0.37],
	["Hips", Vector3(0, 0.36, -0.03), "Spine2", Vector3(0, 0.58, -0.03), 0.38]]

func _spot(bone: String, at: Vector3) -> Vector3:
	var id := skeleton.find_bone(H + bone)
	return skeleton.global_transform * (skeleton.get_bone_global_pose(id) * (skeleton.get_bone_global_rest(id).affine_inverse() * at))

func sync() -> void:
	if not is_instance_valid(skeleton): return
	skeleton.force_update_all_bone_transforms()
	body.global_transform = Transform3D.IDENTITY
	body.collision_layer = 4 if actor.controls_enabled and actor.stocks > 0 else 0
	var big: float = actor.size
	for i in 2:
		var r: Array = REGIONS[i]
		_fit(i, _spot(r[0], r[1]), _spot(r[2], r[3]), float(r[4]) * big)
	for n in 2:
		var side := "Left" if n == 0 else "Right"
		_fit(2 + n, _point(side + "UpLeg"), _point(side + "Foot"), 0.08 * big)
		_fit(4 + n, _point(side + "Arm"), _point(side + "Hand"), 0.07 * big)
