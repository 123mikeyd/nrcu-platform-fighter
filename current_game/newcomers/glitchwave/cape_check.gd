extends "res://tests/newcomer_kit_base.gd"
# godot --headless --fixed-fps 60 --path . -s res://newcomers/glitchwave/cape_check.gd
# Checklist 3 and 4 for the cape, measured on the drawn cloth and not the bones: every frame of
# every move on both facings. Reports the lowest cape vertex above the floor (ground moves and
# the crouch) and how deep any cape vertex sits inside an arm or a lower leg.
func run() -> void:
	await launch("glitchwave", "teknium")
	var a = arena.fighters[0]; arena.fighters[1].global_position.x = 7
	a.reset_fighter(Vector3.ZERO, true); await ticks(20); a.set_physics_process(false); a.velocity = Vector3.ZERO
	var sk: Skeleton3D = a.skeleton
	var body: MeshInstance3D = a.model.find_children("*", "MeshInstance3D", true, false)[0]
	var data: Array = body.mesh.surface_get_arrays(0); var skin: Skin = body.skin
	var per: int = data[Mesh.ARRAY_BONES].size() / data[Mesh.ARRAY_VERTEX].size()
	var binds := []; var cloth := {}
	for i in skin.get_bind_count():
		var bone := sk.find_bone(skin.get_bind_name(i)) if skin.get_bind_bone(i) < 0 else skin.get_bind_bone(i)
		binds.append([bone, skin.get_bind_pose(i)]); cloth[i] = "CapeSkirt" in sk.get_bone_name(bone)
	var verts := []
	for v in data[Mesh.ARRAY_VERTEX].size():
		var w := 0.0
		for j in per:
			if cloth[data[Mesh.ARRAY_BONES][v * per + j]]: w += data[Mesh.ARRAY_WEIGHTS][v * per + j]
		if w > 0.6: verts.append(v)
	print("cape vertices ", verts.size())
	var limbs := [["LeftArm", "LeftForeArm", 0.045], ["LeftForeArm", "LeftHand", 0.040], ["RightArm", "RightForeArm", 0.045], ["RightForeArm", "RightHand", 0.040], ["LeftLeg", "LeftFoot", 0.050], ["RightLeg", "RightFoot", 0.050]]
	var worst_floor := 9.0; var worst_limb := 0.0
	for face in [1.0, -1.0]:
		a.facing = face; a._visual_root.scale.x = face
		for mv in a.poses.moves.keys() + ["@crouch", "@crouch attack", "@idle"]:
			var held: bool = mv.begins_with("@c"); var clip: String = {"@crouch": "", "@idle": "", "@crouch attack": a.kit.slots.down}.get(mv, mv)
			a.crouch_held = held; a.move_name = clip if held else ""; a.poses.squat = 1.0 if mv == "@crouch attack" else 0.0
			var air: bool = a.kit.normals.get(clip, {}).get("air", false) or clip in ["Cape Warp"]
			a.poses.airy = 1.0 if air else 0.0
			var low := 9.0; var low_at := 0.0; var deep := 0.0; var deep_at := 0.0; var deep_what := ""
			var t := 0.0; a.poses.apply(0.0, clip, 0.0)
			while t < (0.7 if clip == "" else float(a.poses.moves[clip][-1][0])):
				t += 1.0 / 60.0; a.poses.apply(1.0 / 60.0, clip, t)
				var was: String = a.move_name; a.move_name = clip; a.move_clock = t
				var unseen: bool = a._unseen(); a.move_name = was
				if unseen: continue      # between two pictures of him there is nothing to clip
				var pose := []
				for b in binds: pose.append(sk.global_transform * sk.get_bone_global_pose(b[0]) * b[1])
				var segs := []
				for l in limbs: segs.append([a.bone_at(l[0]), a.bone_at(l[1]), l[2], l[0]])
				for v in verts:
					var p := Vector3.ZERO
					for j in per:
						var w: float = data[Mesh.ARRAY_WEIGHTS][v * per + j]
						if w > 0.0: p += w * (pose[data[Mesh.ARRAY_BONES][v * per + j]] * data[Mesh.ARRAY_VERTEX][v])
					if p.y - a.global_position.y < low: low = p.y - a.global_position.y; low_at = t
					for s in segs:
						var inside: float = s[2] - Geometry3D.get_closest_point_to_segment(p, s[0], s[1]).distance_to(p)
						if inside > deep: deep = inside; deep_at = t; deep_what = s[3]
			if not air: worst_floor = minf(worst_floor, low)
			worst_limb = maxf(worst_limb, deep)
			check((air or low > 0.0) and deep < 0.03, "%s face %d: cape lowest %.3f m at %.2f%s, deepest in a limb %.1f cm (%s at %.2f)" % [mv, face, low, low_at, " (in the air)" if air else "", deep * 100, deep_what, deep_at])
	print("CAPE_CHECK_COMPLETE checks=%d failures=%d lowest_on_ground=%.3f deepest_in_limb_cm=%.1f" % [checks, failures, worst_floor, worst_limb * 100]); quit(1 if failures else 0)
