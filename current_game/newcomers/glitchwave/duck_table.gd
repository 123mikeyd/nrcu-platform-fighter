extends "res://tests/newcomer_kit_base.gd"
# godot --headless --fixed-fps 60 --path . -s res://newcomers/glitchwave/duck_table.gd
# Checklist 14: G, F and side+F from every fighter, thrown at Glitchwave standing and crouching.
func run() -> void:
	for foe in FOES + ["nous_girl"]:
		await launch(foe, "glitchwave")
		var a = arena.fighters[0]; var b = arena.fighters[1]
		for move in [["G", KEY_G, false, [1.12, 3.0]], ["F", KEY_F, false, [1.12]], ["side+F", KEY_F, true, [1.12]]]:
			for gap in move[3]:
				var got := []
				for duck in [false, true]:
					await place(a, b, gap, 1)
					if duck: key(KEY_DOWN, true)
					await ticks(36)
					var head: float = b.bone_at("Head").y - b.global_position.y
					if move[2]: key(KEY_D, true)
					key(move[1], true); await ticks(3); key(move[1], false)
					if move[2]: key(KEY_D, false)
					await ticks(110)
					key(KEY_DOWN, false)
					got.append([b.damage_percent, head])
					await ticks(4)
				var note := "ducked" if got[0][0] > 0.0 and got[1][0] == 0.0 else ("no hit either way" if got[0][0] == 0.0 else "still hits")
				print("DUCK %-10s %-7s at %.2f m: standing %.1f, crouching %.1f (head %.2f -> %.2f)  %s  [%s]" % [foe, move[0], gap, got[0][0], got[1][0], got[0][1], got[1][1], note, a.last_move])
	print("DUCK_TABLE_DONE"); quit()
