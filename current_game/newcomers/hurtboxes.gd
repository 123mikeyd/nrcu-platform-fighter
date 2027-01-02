extends "res://quark/hurtboxes.gd"
# Quark's receiving capsules, sized from the newcomer's kit ("body" in moves.json).
func sync() -> void:
	if not is_instance_valid(skeleton): return
	skeleton.force_update_all_bone_transforms()
	body.global_transform = Transform3D.IDENTITY
	body.collision_layer = 4 if actor.controls_enabled and actor.stocks > 0 else 0
	var d: Dictionary = actor.kit.body
	var hips := _point("Hips"); var neck := _point("Neck"); var head := _point("Head")
	var up := (head - neck).normalized() if head.distance_to(neck) > 0.01 else Vector3.UP
	_fit(0, head + up * float(d.head[0]), head + up * float(d.head[1]), float(d.head[2]))
	_fit(1, hips.lerp(neck, 0.18), hips.lerp(neck, 0.77), float(d.torso))
	for n in 2:
		var side := "Left" if n == 0 else "Right"
		_fit(2 + n, _point(side + "UpLeg"), _point(side + "Foot"), float(d.leg))
		_fit(4 + n, _point(side + "Arm"), _point(side + "Hand"), float(d.arm))
