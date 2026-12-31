extends "res://tests/newcomer_kit_base.gd"
# Arts Bro through real keys in real matches: every normal on both sides against every fighter,
# each special, the rules of the Living Sketch, recovery limits, cleanup and the CPU.
func bolts(a) -> int:
	var n := 0
	for s in root.get_tree().get_nodes_in_group("projectiles"):
		if is_instance_valid(s) and not s.is_queued_for_deletion() and s.source == a: n += 1
	return n
func run() -> void:
	var ground := {"PENCIL": [0, 3.0], "BROAD STROKE": [1, 9.0], "HIGHLIGHT": [KEY_W, 8.0], "DROP SHADOW": [KEY_S, 6.0]}
	for foe in FOES + ["nous_girl", "arts_bro"]:
		for face in [1, -1]:
			await launch("arts_bro", foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			for label in ground:
				await place(a, b, 1.12, face)
				var dir: int = ground[label][0]
				await hit(fwd(face) if dir == 1 else dir); await ticks(34)
				check(a.last_move == label and near(b.damage_percent, ground[label][1]), "%s vs %s face %d dmg %.1f did %s" % [label, foe, face, b.damage_percent, a.last_move])
			await place(a, b, 1.12, face)
			for i in 3:
				await hit(0, 2); await ticks(9)
			await ticks(40)
			check(a.last_move == "COLOUR" and b.damage_percent >= 13.9, "string vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "BACKGROUND" and b.damage_percent > 9 and a.facing == face, "BACKGROUND vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["SPLATTER", 0, 1.12, 0.8], ["CROP", 1, 1.12, 0.6], ["DRIP", KEY_S, 0.12, 3.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(45)
				check(a.last_move == row[0] and b.damage_percent > 0, "%s vs %s face %d dmg %.1f" % [row[0], foe, face, b.damage_percent])
			await place(a, b, 3.0, face)
			await special_key(0); await ticks(50)
			check(a.last_move == "Ink Bolt" and near(b.damage_percent, 5.0), "Ink Bolt vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 1.6, face)
			await special_key(fwd(face)); await ticks(40)
			check(a.last_move == "Brush Dash" and near(b.damage_percent, 6.0), "Brush Dash vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
	await launch("arts_bro", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for face in [1, -1]:
		# Drop Shadow lies along the floor both ways, once, with a limit, and his palm is on the floor
		for row in [[-1.12, 6.0], [1.12, 6.0], [-2.4, 0.0], [2.4, 0.0]]:
			await place(a, b, row[0], face); await hit(KEY_S)
			var palm := 9.0
			for i in 36:
				await ticks(1)
				if a.move_name == "DROP SHADOW" and a.move_clock > 0.12 and a.move_clock < 0.30: palm = minf(palm, a.bone_at("LeftHand").y - a.global_position.y)
			check(a.last_move == "DROP SHADOW" and near(b.damage_percent, row[1]) and palm < 0.16, "Drop Shadow at %.2f face %d dmg %.1f, palm %.2f from the floor" % [row[0], face, b.damage_percent, palm])
		# ---- the Living Sketch ----
		await place(a, b, 6.0, face)
		check(a.paint == 3.0 and not a.sketch_alive(), "starts with a full palm and no sketch")
		await special_key(KEY_S); await ticks(34)
		var drawn: bool = a.sketch_alive()
		check(a.last_move == "Living Sketch" and drawn and a.paint == 0.0, "down+G draws the sketch and empties his palm: alive %s paint %.1f" % [drawn, a.paint])
		if drawn: check(near(a.sketch.global_position.x, a.global_position.x + face * float(a.kit.sketch.ahead)), "the sketch stands just in front of him")
		await ticks(40)
		check(a.paint == 0.0, "the palm stays empty while the sketch stands")
		# every Ink Bolt is thrown by the drawing as well
		await special_key(0); await ticks(10)
		check(bolts(a) == 2, "with a sketch standing, G throws two bolts: %d" % bolts(a))
		await ticks(60)
		check(near(b.damage_percent, 9.0), "his bolt (5) and the sketch's (4) both land: %.1f" % b.damage_percent)
		# down+G again bursts it, and the palm then has to refill
		await special_key(KEY_S); await ticks(24)
		check(a.last_move == "Splat" and not a.sketch_alive() and near(b.damage_percent, 9.0), "down+G again bursts it; nobody near, nobody hurt")
		await special_key(KEY_S); await ticks(30)
		check(not a.sketch_alive() and a.last_move == "Splat" and a.paint < 3.0, "no new sketch on an empty palm: paint %.2f" % a.paint)
		await ticks(int(float(a.kit.sketch.refill) * 60.0))
		check(a.paint == 3.0, "the palm refills in %.0f s: %.2f" % [float(a.kit.sketch.refill), a.paint])
		await special_key(KEY_S); await ticks(34)
		check(a.sketch_alive(), "and then he can draw again")
		# it runs out of time on its own
		await ticks(int(float(a.kit.sketch.life) * 60.0) - 20)
		check(not a.sketch_alive() and b.damage_percent < 9.1, "the sketch fades after %.0f s" % float(a.kit.sketch.life))
		# an opponent who touches it is splattered
		await place(a, b, 4.0, face)
		await special_key(KEY_S); await ticks(34)
		check(a.sketch_alive() and b.damage_percent == 0, "a sketch out of reach hurts nobody")
		if a.sketch_alive():
			b.global_position.x = a.sketch.global_position.x + face * 0.45; await ticks(6)
			check(near(b.damage_percent, float(a.kit.sketch.burst)) and not a.sketch_alive(), "touching the sketch bursts it: dmg %.1f" % b.damage_percent)
		# bursting it on command catches whoever is beside it, and only them
		await place(a, b, 2.2, face)
		await special_key(KEY_S); await ticks(34)
		check(a.sketch_alive() and b.damage_percent == 0, "standing beside the sketch is safe: dmg %.1f" % b.damage_percent)
		await special_key(KEY_S); await ticks(24)
		check(near(b.damage_percent, float(a.kit.sketch.burst)) and not a.sketch_alive(), "the burst reaches someone beside it: dmg %.1f" % b.damage_percent)
		# drawn right onto someone, it goes off as soon as it is finished
		await place(a, b, 1.12, face)
		await special_key(KEY_S); await ticks(50)
		check(near(b.damage_percent, float(a.kit.sketch.burst)) and not a.sketch_alive(), "drawn onto an opponent it bursts at once: dmg %.1f" % b.damage_percent)
		# being hit ends his move but not the drawing; losing a stock erases it
		await place(a, b, 6.0, face)
		await special_key(KEY_S); await ticks(34)
		a.receive_hit(9, Vector3(-face, 0.4, 0), 5.0); await ticks(20)
		check(a.sketch_alive() and a.move_name == "", "being hit keeps the sketch but ends his move")
		a.lose_stock(); await ticks(2)
		check(not a.sketch_alive() and a.paint == 3.0, "losing a stock erases the sketch and refills the palm")
		# misses and the running attack
		await place(a, b, 3.4, face)
		await hit(fwd(face)); await ticks(35)
		check(b.damage_percent == 0, "Broad Stroke misses at 3.4")
		await place(a, b, 5.0, face); key(fwd(face), true)
		for i in 60:
			await ticks(1)
			if absf(a.global_position.x - b.global_position.x) < 2.0: break
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(20)
		check(a.last_move == "SMEAR" and b.damage_percent > 7.9, "running attack slides in, dmg %.1f did %s" % [b.damage_percent, a.last_move])
	# recovery
	await place(a, b, 6.0, 1)
	a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	var low: float = a.global_position.y; var top := low
	await special_key(KEY_W)
	for i in 40:
		await ticks(1); top = maxf(top, a.global_position.y)
	check(a.last_move == "Flourish" and top - low > 2.6 and top - low < 5.0, "Flourish rises %.2f m" % (top - low))
	await place(a, b, 6.0, 1); a.global_position.y = 6.0; await ticks(2)
	await special_key(KEY_W); await ticks(40)
	var clock_move: String = a.move_name
	await special_key(KEY_W); await ticks(3)
	check(clock_move == "" and a.move_name == "" and a.recovery_spent, "one Flourish per airtime")
	await place(a, b, 1.12, 1); await special_key(KEY_W); await ticks(45)
	check(b.damage_percent > 5.0 and b.damage_percent < 14.0, "Flourish catches a close opponent, dmg %.1f" % b.damage_percent)
	# up air, planted feet, cleanup
	await place(a, b, 6.0, 1); b.set_physics_process(false)
	a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.9, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 30:
		if i == 3: key(KEY_W, false); key(KEY_F, false)
		b.global_position = a.global_position + Vector3(0.1, 1.9, 0); await ticks(1)
	b.set_physics_process(true)
	check(a.last_move == "SKYLINE" and b.damage_percent > 7.9, "SKYLINE overhead, dmg %.1f" % b.damage_percent)
	await place(a, b, 5, 1); await ticks(30)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
	check(drift < 0.012 and sink > 0.07, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	await ticks(60)
	check(a.fx.active_count() == 0, "effects clean themselves up: %d" % a.fx.active_count())
	await launch("arts_bro", "teknium", "bot")
	a = arena.fighters[0]; b = arena.fighters[1]
	a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
	var used := {}; var dealt := 0.0; var was := 0.0
	for i in 3600:
		await ticks(1); used[a.last_move] = true
		dealt += maxf(0.0, b.damage_percent - was); was = b.damage_percent
		if b.damage_percent > 60 or i % 900 == 899:
			a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true); was = 0.0
	used.erase("")
	check(dealt > 10, "CPU lands hits: %.1f with %s" % [dealt, used.keys()])
	print("ARTS_BRO_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
