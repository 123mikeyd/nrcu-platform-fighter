extends "res://tests/test_quark_kit.gd"
# Every move of a newcomer, frame by frame: knees fold the right way and the skirt stays outside
# the thighs. Skins the skirt by hand, so it measures the drawn cloth and not the bones.
# Optional: -- <id>
# After the moves it also follows a real launch, a flat launch, a forced reel and the mid-air jump tick by tick.
const MAX_STEP := 42.0   # degrees the body may turn in one tick while launched (the tumble never spins faster than 40 rad/s)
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
		# Don's diagonal Bear Trap stays low; straight down WOO squats, strikes and rises.
		var low: String = a.kit.slots.down
		var held_moves := ["@crouch", "@crouch attack"]
		if id == "don_v2":
			low = "BEAR TRAP"
			held_moves.append("@squat chop")
		for mv in a.poses.moves.keys() + held_moves:
			var held: bool = mv.begins_with("@"); var clip: String = {"@crouch": "", "@crouch attack": low, "@squat chop": a.kit.slots.down}.get(mv, mv)
			a.crouch_held = held; a.move_name = clip if held else ""; a.poses.squat = 1.0 if mv in ["@crouch attack", "@squat chop"] else 0.0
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
				if mv == "@squat chop" and absf(t - 0.15) < 0.001:
					check(clip == "WOO CHOP" and a.bone_at("Head").y - a.global_position.y < 1.05, "WOO face %d squats before contact" % face)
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
			if mv == "@squat chop": check(head_top > 1.25, "WOO face %d rises from squat, head %.2f" % [face, head_top])
			elif held: check(head_top < 1.05, "%s face %d stays low, head at most %.2f" % [mv, face, head_top])
			if total > 0: check(deep < 0.03 and bad < total * 0.01, "%s face %d skirt clear of thighs, deepest %.1f cm at %.2f, %.2f%% of samples" % [mv, face, deep * 100, deep_at, 100.0 * bad / total])   # a fighter with no skirt panels has nothing to measure
	# ---- being launched and the mid-air jump, in a real match, every tick (checklist 3, 4, 28, 29) ----
	# The same measures as above (knees, elbows, floor, cloth), taken while the launch tumble turns the body
	# over (a high launch, a flat one and a forced reel) and through the second jump. Also: the body is upright
	# again when the tumble ends, and never turns more than MAX_STEP degrees in one tick (no snap).
	a.set_physics_process(true)
	var foe = arena.fighters[1]
	var tumbling = load("res://scripts/launch_tumble.gd")
	var hips_i := sk.find_bone("mixamorig_Hips")
	for face in [1.0, -1.0]:
		for phase in ["launch", "flat launch", "reel", "mid-air jump"]:
			tumbling.REEL_CHANCE = 1.0 if phase == "reel" else 0.0
			a.reset_fighter(Vector3.ZERO, true); foe.reset_fighter(Vector3(7.0 * face, 0, 0), true)
			await ticks(50)
			a.facing = face; await ticks(2)
			var ground: float = a.global_position.y
			a.hit_source = foe
			match phase:
				"launch":
					a.damage_percent = 65.0
					a.receive_contact_hit(15.0, Vector3(-face * 0.25, 1, 0), 5.5, a.global_position + Vector3(0, 1.0, 0), "body")
				"flat launch":
					a.damage_percent = 80.0
					a.receive_contact_hit(12.0, Vector3(-face, 0.35, 0), 4.0, a.global_position + Vector3(0, 1.0, 0), "body")
				"reel":
					a.damage_percent = 110.0
					a.receive_contact_hit(12.0, Vector3(-face, 0.45, 0), 4.0, a.global_position + Vector3(0, 1.0, 0), "body")
				"mid-air jump":
					a.try_jump()
			var knee := 9.0; var knee_at := 0; var elbow := 9.0; var elbow_at := 0
			var floor_low := 9.0; var floor_what := ""; var floor_at := 0
			var deep := 0.0; var deep_at := 0; var bad := 0; var total := 0
			var seen := 0; var turned := 0.0; var step_max := 0.0; var left_over := -1.0; var jumped := false
			var up_before = null; var was_on := false
			for t in range(1, 150):
				await ticks(1)
				if phase == "mid-air jump" and t == 20: jumped = a.try_jump()
				var on: bool = a.tumble.active if phase != "mid-air jump" else (t >= 20 and t <= 44)
				if was_on and not on and left_over < 0.0: left_over = absf(rad_to_deg(a.poses.aerial.angle))
				was_on = on
				if phase != "mid-air jump" and not on and seen > 0 and t > seen + 14: break      # the landing is measured too
				if phase != "mid-air jump" and not on and seen == 0: continue
				if phase == "mid-air jump" and t < 20: continue
				if phase == "mid-air jump" and t > 44: break
				if on: seen = t
				var up: Vector3 = (sk.global_basis.orthonormalized() * sk.get_bone_global_pose(hips_i).basis.orthonormalized()) * (sk.get_bone_global_rest(hips_i).basis.inverse() * Vector3.UP)
				if up_before != null:
					var d := rad_to_deg((up_before as Vector3).angle_to(up))
					turned += d; step_max = maxf(step_max, d)
				up_before = up
				for s in ["Left", "Right"]:
					var h := sk.get_bone_global_pose(sk.find_bone("mixamorig_%sUpLeg" % s)); var k := sk.get_bone_global_pose(sk.find_bone("mixamorig_%sLeg" % s)).origin; var f := sk.get_bone_global_pose(sk.find_bone("mixamorig_%sFoot" % s)).origin
					var pelvis := sk.get_bone_global_pose(hips_i); var lateral: Vector3 = pelvis.basis * (sk.get_bone_global_rest(hips_i).basis.inverse() * Vector3.RIGHT)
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
				for nm in ["LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "LeftHand", "RightHand", "Head"]:
					var y: float = a.bone_at(nm).y - ground
					if y < floor_low: floor_low = y; floor_what = nm; floor_at = t
				if a.poses.has_method("horn_end"):      # Adolan's horn is as long as he is tall
					for bell in [true, false]:
						var y: float = a.poses.horn_end(bell).y - ground + 0.035      # standing, the horn rests on the floor (1.2 cm); under it is the fault
						if y < floor_low: floor_low = y; floor_what = "horn bell" if bell else "horn tail"; floor_at = t
				if a.poses.skirt and a.poses.skirt.has_method("hem_height"):      # Glitchwave's cape
					var y: float = a.poses.skirt.hem_height() - (ground - a.global_position.y) + 0.045
					if y < floor_low: floor_low = y; floor_what = "cape hem"; floor_at = t
				if not verts.is_empty():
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
							if u < 0.12: continue
							var inside := lerpf(0.074, 0.056, u) - near.distance_to(p)
							if inside > 0.012: bad += 1
							if inside > deep: deep = inside; deep_at = t
			var tag := "@%s face %d" % [phase, face]
			if phase == "mid-air jump": check(jumped, "%s the second jump happens" % tag)
			else:
				check(seen > 0, "%s is a launch (tumble ran to tick %d)" % [tag, seen])
				check(left_over >= 0.0 and left_over < 3.0, "%s body is upright when the tumble ends, %.1f deg left to turn" % [tag, left_over])
				check(step_max <= MAX_STEP, "%s never snaps, most turned in one tick %.1f deg (whole flight %.0f deg)" % [tag, step_max, turned])
			check(knee > 0.2, "%s knee folds forward, worst %.2f at tick %d" % [tag, knee, knee_at])
			check(elbow > 0.6, "%s elbow folds at the crook, worst %.2f at tick %d" % [tag, elbow, elbow_at])
			check(floor_low > 0.045, "%s stays above the floor, lowest %s %.3f at tick %d" % [tag, floor_what, floor_low, floor_at])
			if total > 0: check(deep < 0.03 and bad < total * 0.01, "%s cloth clear of thighs, deepest %.1f cm at tick %d, %.2f%% of samples" % [tag, deep * 100, deep_at, 100.0 * bad / total])
	# An attack pressed 1, 3 and 6 ticks after the second jump starts at once and ends the jump animation on that tick.
	for wait in [1, 3, 6]:
		a.reset_fighter(Vector3.ZERO, true); foe.reset_fighter(Vector3(7, 0, 0), true)
		await ticks(50)
		a.try_jump(); await ticks(20)
		a.try_jump(); await ticks(wait)
		var playing: bool = a.poses.aerial.hop >= 0.0
		key(KEY_F, true)
		var began := -1; var hop_then := 9.0
		for t in 12:
			await ticks(1)
			if t == 2: key(KEY_F, false)
			if began < 0 and a.move_name != "": began = t; hop_then = a.poses.aerial.hop
		check(playing and began == 0 and hop_then < 0.0, "@mid-air jump: F pressed %d ticks in starts %s on tick %d and the jump animation is gone (%.2f)" % [wait, a.last_move, began, hop_then])
		await ticks(40)
	tumbling.REEL_CHANCE = 0.5
	print("NEWCOMER_LEGS_COMPLETE checks=%d failures=%d" % [checks, failures]); quit(1 if failures else 0)
