extends "res://tests/test_quark_kit.gd"
# Every move of a newcomer, frame by frame: knees fold the right way and the skirt stays outside
# the thighs. Skins the skirt by hand, so it measures the drawn cloth and not the bones.
# Optional: -- <id>
func run() -> void:
	var args := OS.get_cmdline_user_args(); var id: String = args[0] if args.size() else "nous_girl"
	await launch(id, "teknium")
	var a = arena.fighters[0]; arena.fighters[1].global_position.x = 7
	a.reset_fighter(Vector3.ZERO, true); await ticks(20); a.set_physics_process(false); a.velocity = Vector3.ZERO
	var sk: Skeleton3D = a.skeleton
	var body: MeshInstance3D = a.model.find_children("*", "MeshInstance3D", true, false)[0]
	var data: Array = body.mesh.surface_get_arrays(0); var skin: Skin = body.skin
	var per: int = data[Mesh.ARRAY_BONES].size() / data[Mesh.ARRAY_VERTEX].size()
	var binds := []; var cloth := {}
	for i in skin.get_bind_count():
		var bone := sk.find_bone(skin.get_bind_name(i)) if skin.get_bind_bone(i) < 0 else skin.get_bind_bone(i)
		binds.append([bone, skin.get_bind_pose(i)]); cloth[i] = "Skirt" in sk.get_bone_name(bone)
	var verts := []
	for v in data[Mesh.ARRAY_VERTEX].size():
		for j in per:
			if cloth[data[Mesh.ARRAY_BONES][v * per + j]] and data[Mesh.ARRAY_WEIGHTS][v * per + j] > 0.3: verts.append(v); break
	print("cloth vertices ", verts.size())
	for face in [1.0, -1.0]:
		a.facing = face; a._visual_root.scale.x = face
		for mv in a.poses.moves.keys() + ["@crouch", "@crouch attack"]:
			var held: bool = mv.begins_with("@"); var clip: String = {"@crouch": "", "@crouch attack": a.kit.slots.down}.get(mv, mv)
			a.crouch_held = held; a.move_name = clip if held else ""; a.poses.squat = 1.0 if mv == "@crouch attack" else 0.0
			var floor_low := 9.0; var floor_what := ""; var head_top := 0.0
			var knee := 9.0; var knee_at := 0.0; var deep := 0.0; var deep_at := 0.0; var bad := 0; var total := 0
			a.poses.airy = 1.0 if a.kit.normals.get(clip, {}).get("air", false) else 0.0
			var elbow := 9.0; var elbow_at := 0.0
			var t := 0.0; a.poses.apply(0.0, clip, 0.0)
			while t < (0.6 if clip == "" else float(a.poses.moves[clip][-1][0])):
				t += 1.0 / 60.0; a.poses.apply(1.0 / 60.0, clip, t)
				for s in ["Left", "Right"]:
					var h := sk.get_bone_global_pose(sk.find_bone("mixamorig_%sUpLeg" % s)); var k := sk.get_bone_global_pose(sk.find_bone("mixamorig_%sLeg" % s)).origin; var f := sk.get_bone_global_pose(sk.find_bone("mixamorig_%sFoot" % s)).origin
					var pelvis := sk.get_bone_global_pose(sk.find_bone("mixamorig_Hips")); var lateral: Vector3 = pelvis.basis * (sk.get_bone_global_rest(sk.find_bone("mixamorig_Hips")).basis.inverse() * Vector3.RIGHT)
					var line := (f - h.origin).normalized(); var off := (k - h.origin) - line * (k - h.origin).dot(line)
					if off.length() > 0.04 and line.cross(lateral).length() > 0.35:
						var v := off.normalized().dot(line.cross(lateral).normalized())
						if v < knee: knee = v; knee_at = t
				for s in ["Left", "Right"]:
					var o := sk.get_bone_global_pose(sk.find_bone("mixamorig_%sArm" % s)).origin; var e := sk.get_bone_global_pose(sk.find_bone("mixamorig_%sForeArm" % s)).origin; var w := sk.get_bone_global_pose(sk.find_bone("mixamorig_%sHand" % s)).origin
					var upper := (e - o).normalized(); var fold := (w - e).normalized(); fold -= upper * fold.dot(upper)
					if fold.length() > 0.45:
						var c: Vector3 = a.poses.crook(s); c -= upper * c.dot(upper)
						if c.normalized().dot(fold.normalized()) < elbow: elbow = c.normalized().dot(fold.normalized()); elbow_at = t
				for n in ["LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "LeftHand", "RightHand"]:
					var y: float = a.bone_at(n).y - a.global_position.y
					if y < floor_low: floor_low = y; floor_what = n
				if held: head_top = maxf(head_top, a.bone_at("Head").y - a.global_position.y) if t > 0.2 else 0.0
				var pose := []
				for b in binds: pose.append(sk.get_bone_global_pose(b[0]) * b[1])
				for v in verts:
					var p := Vector3.ZERO
					for j in per:
						var w: float = data[Mesh.ARRAY_WEIGHTS][v * per + j]
						if w > 0.0: p += w * (pose[data[Mesh.ARRAY_BONES][v * per + j]] * data[Mesh.ARRAY_VERTEX][v])
					total += 1
					for s in ["Left", "Right"]:
						var h := sk.get_bone_global_pose(sk.find_bone("mixamorig_%sUpLeg" % s)).origin; var k := sk.get_bone_global_pose(sk.find_bone("mixamorig_%sLeg" % s)).origin
						var near := Geometry3D.get_closest_point_to_segment(p, h, k); var u := h.distance_to(near) / h.distance_to(k)
						if u < 0.12: continue      # inside the hip joint itself
						var inside := lerpf(0.074, 0.056, u) - near.distance_to(p)
						if inside > 0.012: bad += 1
						if inside > deep: deep = inside; deep_at = t
			check(knee > 0.2, "%s face %d knee folds forward, worst %.2f at %.2f" % [mv, face, knee, knee_at])
			check(elbow > 0.6, "%s face %d elbow folds at the crook, worst %.2f at %.2f" % [mv, face, elbow, elbow_at])
			check(floor_low > 0.045 or a.poses.airy > 0.0, "%s face %d stays above the floor, lowest %s %.3f" % [mv, face, floor_what, floor_low])
			if held: check(head_top < 1.05, "%s face %d stays low, head at most %.2f" % [mv, face, head_top])
			if total > 0: check(deep < 0.03 and bad < total * 0.01, "%s face %d skirt clear of thighs, deepest %.1f cm at %.2f, %.2f%% of samples" % [mv, face, deep * 100, deep_at, 100.0 * bad / total])   # a fighter with no skirt panels has nothing to measure
	print("NEWCOMER_LEGS_COMPLETE checks=%d failures=%d" % [checks, failures]); quit(1 if failures else 0)
