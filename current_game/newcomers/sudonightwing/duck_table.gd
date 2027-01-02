extends "res://tests/newcomer_kit_base.gd"
# godot --headless --fixed-fps 60 --path . -s res://newcomers/sudonightwing/duck_table.gd
# Checklist 14: G, F and side+F from every fighter, thrown at SudoNightwing standing and crouching, on each side.
func run() -> void:
	var ids: Array = FOES.duplicate()
	for id in ["bobo"] + load("res://newcomers/index.gd").ready_ids():
		if not id in ids: ids.append(id)
	var ducked := [0, 0]; var hits := [0, 0]
	for foe in ids:
		await launch(foe, "sudonightwing")
		var a = arena.fighters[0]; var b = arena.fighters[1]
		for side in [0, 1]:
			for move in [["G", KEY_G, false, [1.12, 3.0]], ["F", KEY_F, false, [1.12]], ["side+F", KEY_F, true, [1.12]]]:
				for gap in move[3]:
					var got := []
					for duck in [false, true]:
						await place(a, b, gap, 1)
						b.side = side      # set directly: drawing the sword here would hit the fighter being tested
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
					if got[0][0] > 0.0: hits[side] += 1
					if note == "ducked": ducked[side] += 1
					print("DUCK %s-Side %-13s %-7s at %.2f m: standing %.1f, crouching %.1f (head %.2f -> %.2f)  %s  [%s]" % ["AB"[side], foe, move[0], gap, got[0][0], got[1][0], got[0][1], got[1][1], note, a.last_move])
	print("DUCK_TOTAL A-Side crouch ducks %d of %d attacks that hit him standing; B-Side crouch ducks %d of %d" % [ducked[0], hits[0], ducked[1], hits[1]])
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("DUCK_TABLE_DONE"); quit()
