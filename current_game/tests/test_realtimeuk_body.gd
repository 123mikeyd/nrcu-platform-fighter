extends "res://tests/newcomer_kit_base.gd"
# The body checks of tests/test_newcomer_legs.gd for a fighter on Fleety's skeleton (that test drives
# kit_fighter poses by mixamorig_ bone names, so it cannot run on this rig). Every move is played with real
# keys on both facings and measured on every tick:
#   knees fold forward, nothing below the floor while grounded, feet clear of the floor plane, and the hands
#   stay behind his back through the kicks that do not need them. The five air attacks start 1.6 m up, so each
#   one lands part-way through and the landing is measured too.
# godot --headless --fixed-fps 60 --path . -s res://tests/test_realtimeuk_body.gd [-- fleety]
const ROWS := {
	"idle": ["ground", [], 60], "run": ["ground", [[0, "D", "HOLD"]], 70], "jump": ["ground", [[0, "", "SPACE"]], 60],
	"Business Casual": ["ground", [[0, "", "F"]], 24], "Double Kick": ["ground", [[0, "", "F"], [8, "", "F"]], 54], "Low Kick": ["ground", [[0, "", "F"], [8, "S", "F"]], 44],
	"Spinning Back Kick": ["cent", [[0, "", "F"], [8, "", "F"], [30, "", "F"]], 82],
	"Executive Decision": ["ground", [[0, "D", "F"]], 38], "Promotion": ["ground", [[0, "W", "F"]], 32], "Budget Cuts": ["ground", [[0, "S", "F"]], 32],
	"Late for Work": ["run", [[0, "D", "F"]], 40], "air F": ["air", [[0, "", "F"]], 34], "air forward F": ["air", [[0, "D", "F"]], 36],
	"air back F": ["air", [[0, "A", "F"]], 34], "air up F": ["air", [[0, "W", "F"]], 38], "air down F": ["air", [[0, "S", "F"]], 44],
	"Loose Change": ["ground", [[0, "", "G"]], 26], "Overdraft": ["ground", [[0, "D", "G"]], 34], "Corporate Ladder": ["ground", [[0, "W", "G"]], 100], "Insufficient Funds": ["ground", [[0, "S", "G"]], 30],
	"taunt": ["ground", [[0, "", "E"]], 170],
}
func code(k: String, face: int) -> Key:
	return {"D": fwd(face), "A": back(face), "W": KEY_W, "S": KEY_S, "F": KEY_F, "G": KEY_G, "E": KEY_E, "SPACE": KEY_SPACE}[k]
func run() -> void:
	var args := OS.get_cmdline_user_args(); var id: String = args[0] if args.size() else "realtimeuk"
	await launch(id, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var sk: Skeleton3D = a.sk
	var mesh: MeshInstance3D = a.model.find_children("*", "MeshInstance3D", true, false)[0]
	var data: Array = mesh.mesh.surface_get_arrays(0); var skin: Skin = mesh.skin
	var per: int = data[Mesh.ARRAY_BONES].size() / data[Mesh.ARRAY_VERTEX].size()
	var binds := []
	for i in skin.get_bind_count(): binds.append([sk.find_bone(skin.get_bind_name(i)) if skin.get_bind_bone(i) < 0 else skin.get_bind_bone(i), skin.get_bind_pose(i)])
	print("skinned vertices ", data[Mesh.ARRAY_VERTEX].size(), " influences ", per)
	for face in [1, -1]:
		for label in ROWS:
			var row: Array = ROWS[label]
			await place(a, b, 6.5, face); b.global_position.x = -face * 14.0; b.set_physics_process(false)
			a.global_position.x = -face * 3.0; await ticks(40)
			if row[0] == "cent": a.last_cent = true
			if row[0] == "air": a.position.y = 1.6; a.velocity = Vector3.ZERO; await ticks(2)
			if row[0] == "run":
				key(fwd(face), true); await ticks(34)
			var knee := 9.0; var knee_at := 0; var low := 9.0; var low_what := ""; var low_at := 0; var held := []
			var mesh_low := 9.0; var mesh_at := 0; var hands := 0.0; var mesh_bone := ""
			for t in row[2]:
				for press in row[1]:
					if press[0] == t:
						if press[1] != "": key(code(press[1], face), true); held.append([t + 3, code(press[1], face)])
						if press[2] == "HOLD": held[-1][0] = 9999; continue
						key(code(press[2], face), true); held.append([t + 3, code(press[2], face)])
				for h in held:
					if h[0] == t: key(h[1], false)
				await ticks(1)
				sk.force_update_all_bone_transforms()
				var pelvis := sk.get_bone_global_pose(sk.find_bone("Hips")); var lateral: Vector3 = pelvis.basis * (sk.get_bone_global_rest(sk.find_bone("Hips")).basis.inverse() * Vector3.RIGHT)
				for s in ["Left", "Right"]:
					var h := sk.get_bone_global_pose(sk.find_bone(s + "UpLeg")).origin; var k := sk.get_bone_global_pose(sk.find_bone(s + "Leg")).origin; var f := sk.get_bone_global_pose(sk.find_bone(s + "Foot")).origin
					var line := (f - h).normalized(); var off := (k - h) - line * (k - h).dot(line)
					if off.length() > 0.04 and line.cross(lateral).length() > 0.35:
						var v := off.normalized().dot(line.cross(lateral).normalized())
						if v < knee: knee = v; knee_at = t
				if a.is_grounded():
					for n in ["LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "LeftHand", "RightHand", "LeftToeBase", "RightToeBase"]:
						var y: float = a._limb_at(n).y - a.global_position.y
						if y < low: low = y; low_what = n; low_at = t
					# the drawn mesh, skinned by hand: lowest vertex against the floor
					var pose := []
					for bind in binds: pose.append(sk.global_transform * sk.get_bone_global_pose(bind[0]) * bind[1])
					for v in range(0, data[Mesh.ARRAY_VERTEX].size(), 3):
						var q := Vector3.ZERO
						for j in per:
							var w: float = data[Mesh.ARRAY_WEIGHTS][v * per + j]
							if w > 0.0: q += w * (pose[data[Mesh.ARRAY_BONES][v * per + j]] * data[Mesh.ARRAY_VERTEX][v])
						if q.y - a.global_position.y < mesh_low:
							mesh_low = q.y - a.global_position.y; mesh_at = t; var best := 0.0
							for j in per:
								if data[Mesh.ARRAY_WEIGHTS][v * per + j] > best: best = data[Mesh.ARRAY_WEIGHTS][v * per + j]; mesh_bone = sk.get_bone_name(binds[data[Mesh.ARRAY_BONES][v * per + j]][0])
				if id == "realtimeuk": hands = maxf(hands, a.behind)
			for h in held: key(h[1], false)
			key(fwd(face), false); b.set_physics_process(true); await ticks(20)
			if label.begins_with("air "): label = "%s (%s)" % [a.last_move, label]
			check(knee > 0.2, "%s face %d knees fold forward, worst %.2f at tick %d" % [label, face, knee, knee_at])
			check(low > 0.03, "%s face %d joints stay above the floor, lowest %s %.3f at tick %d" % [label, face, low_what, low, low_at])
			check(mesh_low > -0.03, "%s face %d drawn body stays above the floor, lowest point %.3f (%s) at tick %d" % [label, face, mesh_low, mesh_bone, mesh_at])
			if id == "realtimeuk" and label in ["Executive Decision", "Promotion", "Budget Cuts", "Queue Jump (air down F)", "idle", "run", "jump"]:
				check(hands > 0.99, "%s face %d camera-side hand stays behind his back" % [label, face])
	print("REALTIMEUK_BODY_COMPLETE id=%s checks=%d failures=%d" % [id, checks, failures]); quit(1 if failures else 0)
