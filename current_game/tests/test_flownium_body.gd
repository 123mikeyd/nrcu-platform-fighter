extends "res://tests/newcomer_kit_base.gd"
# Flownium's three bodies, every move with real keys on both facings, measured on every tick:
# knees fold forward, no joint below the floor while grounded, and the drawn mesh (skinned by hand, every
# third vertex) stays above the floor. Model: test_realtimeuk_body.gd.
#   godot --headless --fixed-fps 60 --path . -s res://tests/test_flownium_body.gd
const COMMON := {"idle": ["ground", [], 260], "run": ["ground", [[0, "D", "HOLD"]], 70], "sprint": ["ground", [[0, "D", ""], [5, "D", "HOLD"]], 80], "jump twice": ["ground", [[0, "", "SPACE"], [24, "", "SPACE"]], 90],
	"crouch": ["ground", [[0, "S", "HOLD"]], 50], "land": ["air", [], 50], "flinch": ["hurt", [], 30], "tumble": ["launch", [], 110], "taunt": ["ground", [[0, "", "E"]], 170], "down G": ["ground", [[0, "S", "G"]], 70]}
const MOVES := {
	1: {"JAB": ["ground", [[0, "", "F"]], 24], "GAUNTLET CROSS": ["ground", [[0, "", "F"], [6, "", "F"]], 44], "GAUNTLET HOOK": ["ground", [[0, "D", "F"]], 36], "PISTON UPPERCUT": ["ground", [[0, "W", "F"]], 38],
		"SHIN KICK": ["ground", [[0, "S", "F"]], 30], "SHOULDER BARGE": ["run", [[0, "D", "F"]], 40], "FLARE SPIN": ["air", [[0, "", "F"]], 40], "DRIVE": ["air", [[0, "D", "F"]], 40], "BACK BURNER": ["air", [[0, "A", "F"]], 40],
		"SKYHOOK": ["air", [[0, "W", "F"]], 40], "HAMMER DROP": ["air", [[0, "S", "F"]], 50], "Rocket Punch": ["ground", [[0, "", "G"]], 50], "Burst Step": ["ground", [[0, "D", "G"]], 30], "Gauntlet Haul": ["ground", [[0, "W", "G"]], 110]},
	2: {"TWIN JAB": ["ground", [[0, "", "F"]], 28], "BACKHAND": ["ground", [[0, "", "F"], [8, "", "F"]], 50], "OVERHEAD CHOP": ["ground", [[0, "D", "F"]], 48], "TWIN RISER": ["ground", [[0, "W", "F"]], 42],
		"HYDRAULIC SWEEP": ["ground", [[0, "S", "F"]], 44], "THRUSTER SHOULDER": ["run", [[0, "D", "F"]], 46], "GYRO": ["air", [[0, "", "F"]], 40], "DOUBLE HAMMER": ["air", [[0, "D", "F"]], 42], "BACK FIST": ["air", [[0, "A", "F"]], 40],
		"UPLINK": ["air", [[0, "W", "F"]], 40], "PILE DRIVER": ["air", [[0, "S", "F"]], 54], "Charge Shot": ["ground", [[0, "", "G"]], 60], "Thruster Dash": ["ground", [[0, "D", "G"]], 50], "Thruster Lift": ["ground", [[0, "W", "G"]], 120]},
	3: {"HAYMAKER": ["ground", [[0, "", "F"]], 54], "SHOULDER CHARGE": ["ground", [[0, "D", "F"]], 56], "RISING TWO-FIST": ["ground", [[0, "W", "F"]], 50], "GROUND SLAM": ["ground", [[0, "S", "F"]], 62],
		"METEOR FIST": ["air", [[0, "D", "F"]], 54], "SKYBREAKER": ["air", [[0, "W", "F"]], 52], "DROPSHIP": ["air", [[0, "S", "F"]], 70], "hover": ["ground", [[0, "", "SPACE"], [6, "", "SPACEHOLD"]], 150],
		"Palm Beam": ["ground", [[0, "", "G"]], 74], "Ram Jet": ["ground", [[0, "D", "G"]], 70], "Full Burn": ["ground", [[0, "W", "G"]], 140]}}
func code(k: String, face: int) -> Key:
	return {"D": fwd(face), "A": back(face), "W": KEY_W, "S": KEY_S, "F": KEY_F, "G": KEY_G, "E": KEY_E, "SPACE": KEY_SPACE, "SPACEHOLD": KEY_SPACE}[k]
func run() -> void:
	await launch("flownium", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var sk: Skeleton3D = a.sk
	load("res://scripts/launch_tumble.gd").REEL_CHANCE = 0.0
	for st in [1, 2, 3]:
		var mesh: MeshInstance3D = a.skins[st]
		var data: Array = mesh.mesh.surface_get_arrays(0); var skin: Skin = mesh.skin
		var per: int = data[Mesh.ARRAY_BONES].size() / data[Mesh.ARRAY_VERTEX].size()
		var binds := []
		for i in skin.get_bind_count(): binds.append([sk.find_bone(skin.get_bind_name(i)) if skin.get_bind_bone(i) < 0 else skin.get_bind_bone(i), skin.get_bind_pose(i)])
		print("stage ", st, " skinned vertices ", data[Mesh.ARRAY_VERTEX].size(), " influences ", per)
		var rows: Dictionary = COMMON.duplicate(); rows.merge(MOVES[st])
		for face in [1, -1]:
			for label in rows:
				var row: Array = rows[label]
				await place(a, b, 6.5, face); b.global_position.x = -face * 14.0; b.set_physics_process(false)
				a.global_position.x = -face * 3.0; a.set_stage(st, false); await ticks(30)
				if row[0] in ["air"]: a.position.y = 1.6; a.velocity = Vector3.ZERO; await ticks(2)
				if row[0] == "run":
					key(fwd(face), true); await ticks(34)
				if row[0] == "hurt": a.hit_source = b; a.receive_contact_hit(7.9 if st != 3 else 9.0, Vector3(-face, 0.2, 0), 1.0, a.global_position + Vector3(0, 1, 0), "body")
				if row[0] == "launch": a.damage_percent = 60.0; a.hit_source = b; a.receive_contact_hit(15.0, Vector3(face * 0.2, 1.0, 0), 5.0, a.global_position + Vector3(0, 1, 0), "body")
				var knee := 9.0; var knee_at := 0; var low := 9.0; var low_what := ""; var low_at := 0; var held := []
				var mesh_low := 9.0; var mesh_at := 0; var mesh_bone := ""; var did := ""
				for t in row[2]:
					for press in row[1]:
						if press[0] == t:
							if press[1] != "": key(code(press[1], face), true); held.append([t + 3, code(press[1], face)])
							if press[2] == "HOLD": held[-1][0] = 9999; continue
							if press[2] == "": continue
							key(code(press[2], face), true); held.append([t + (9999 if press[2] == "SPACEHOLD" else 3), code(press[2], face)])
					for h in held:
						if h[0] == t: key(h[1], false)
					await ticks(1)
					if a.move_name != "": did = a.move_name
					sk.force_update_all_bone_transforms()
					var pelvis := sk.get_bone_global_pose(sk.find_bone("Hips")); var lateral: Vector3 = pelvis.basis * (sk.get_bone_global_rest(sk.find_bone("Hips")).basis.inverse() * Vector3.RIGHT)
					for s in ["Left", "Right"]:
						var h := sk.get_bone_global_pose(sk.find_bone(s + "UpLeg")).origin; var k := sk.get_bone_global_pose(sk.find_bone(s + "Leg")).origin; var f := sk.get_bone_global_pose(sk.find_bone(s + "Foot")).origin
						var line := (f - h).normalized(); var off := (k - h) - line * (k - h).dot(line)
						if off.length() > 4.0 and line.cross(lateral).length() > 0.35:      # skeleton units are centimetres
							var v := off.normalized().dot(line.cross(lateral).normalized())
							if v < knee: knee = v; knee_at = t
					if a.is_grounded() and not (a.tumble and a.tumble.active):
						for n in ["LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "LeftHand", "RightHand", "LeftToeBase", "RightToeBase"]:
							var y: float = a.bone_at(n).y - a.global_position.y
							if y < low: low = y; low_what = n; low_at = t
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
				for h in held: key(h[1], false)
				key(fwd(face), false); b.set_physics_process(true); await ticks(20)
				var name := "stage %d %s face %d" % [st, label, face]
				if MOVES[st].has(label) and label != "hover": check(did == label or a.last_move == label, "%s was played (%s)" % [name, a.last_move])
				check(knee > 0.2, "%s knees fold forward, worst %.2f at tick %d" % [name, knee, knee_at])
				check(low > 0.03, "%s joints stay above the floor, lowest %s %.3f at tick %d" % [name, low_what, low, low_at])
				check(mesh_low > -0.03, "%s drawn body stays above the floor, lowest point %.3f (%s) at tick %d" % [name, mesh_low, mesh_bone, mesh_at])
	arena.free(); arena = null      # leave nothing alive at exit
	await process_frame; await process_frame
	print("FLOWNIUM_BODY_COMPLETE checks=%d failures=%d" % [checks, failures]); quit(1 if failures else 0)
