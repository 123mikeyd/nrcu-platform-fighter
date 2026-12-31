extends "res://tests/newcomer_kit_base.gd"
# prints joint heights for the held crouch and for moves at given times:  -- MOVE:time ...
func run() -> void:
	await launch("glitchwave", "teknium")
	var a = arena.fighters[0]; arena.fighters[1].global_position.x = 7
	a.reset_fighter(Vector3.ZERO, true); await ticks(20); a.set_physics_process(false); a.velocity = Vector3.ZERO
	for spec in ["@crouch:0"] + Array(OS.get_cmdline_user_args()):
		var p: PackedStringArray = spec.split(":"); var mv: String = p[0]; var held := mv == "@crouch"
		a.crouch_held = held or mv in a.poses.low_moves; a.move_name = "" if held else mv; a.poses.squat = 1.0 if a.crouch_held else 0.0
		a.poses.airy = 1.0 if a.kit.normals.get(mv, {}).get("air", false) else 0.0
		for i in 40: a.poses.apply(1.0 / 60.0, a.move_name, float(p[1]))
		var line: String = str(spec) + ": "
		for n in ["Hips", "Head", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "LeftHand", "RightHand"]:
			var v: Vector3 = a.bone_at(n) - a.global_position
			line += "%s(%.2f,%.2f,%.2f) " % [n.replace("Left", "L").replace("Right", "R"), v.x, v.y, v.z]
		print(line + " hem %.3f" % a.poses.skirt.hem_height())
	quit()
