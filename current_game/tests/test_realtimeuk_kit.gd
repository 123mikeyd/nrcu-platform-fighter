extends "res://tests/newcomer_kit_base.gd"
func run() -> void:
	var ground := {"PEEK": [0, 4.0], "FAN": [1, 9.0], "POP-UP": [KEY_W, 8.0], "UNDERHAND": [KEY_S, 6.0]}
	for foe in preload("res://scripts/release_scope.gd").PLAYABLE:
		for face in [1, -1]:
			# Start clean after the frozen overhead fixture, as in the worked kit.
			await launch("realtimeuk", foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			for label in ground:
				await place(a, b, 1.12, face)
				var dir: int = ground[label][0]
				await hit(fwd(face) if dir == 1 else dir); await ticks(32)
				check(a.last_move == label and near(b.damage_percent, ground[label][1]), "%s vs %s face %d dmg %.1f did %s" % [label, foe, face, b.damage_percent, a.last_move])
			await place(a, b, 1.12, face)
			for i in 3:
				await hit(0, 2); await ticks(9)
			await ticks(40)
			check(a.last_move == "REVEAL" and b.damage_percent >= 14.9, "string vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "BLIND" and b.damage_percent > 9 and a.facing == face, "BLIND vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["ORBIT", 0, 1.12, 0.8], ["PITCH", 1, 1.12, 0.6], ["STAMP", KEY_S, 0.12, 3.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(45)
				check(a.last_move == row[0] and b.damage_percent > 0, "%s vs %s face %d dmg %.1f" % [row[0], foe, face, b.damage_percent])
			# A ray cast from beyond the opponent's near capsule can miss point blank.
			await place(a, b, 1.12, face); await ticks(18)
			await special_key(0); await ticks(32)
			check(near(b.damage_percent, 5), "close Deal vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 3.0, face)
			await special_key(0); await ticks(50)
			check(a.last_move == "Deal" and near(b.damage_percent, 5.0), "Deal vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 1.6, face)
			await special_key(fwd(face)); await ticks(40)
			check(a.last_move == "Cut the Deck" and near(b.damage_percent, 9.0), "Cut the Deck vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 5.0, face); key(fwd(face), true)
			for i in 60:
				await ticks(1)
				if absf(a.global_position.x - b.global_position.x) < 2.0: break
			key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(20)
			check(a.last_move == "RUSH" and b.damage_percent > 7.9, "running attack slides in, dmg %.1f did %s" % [b.damage_percent, a.last_move])
			await place(a, b, 6.0, face); b.set_physics_process(false)
			a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.7, 0); await ticks(2)
			key(KEY_W, true); key(KEY_F, true)
			for i in 30:
				if i == 3: key(KEY_W, false); key(KEY_F, false)
				b.global_position = a.global_position + Vector3(0.1, 1.7, 0); await ticks(1)
			b.set_physics_process(true)
			check(a.last_move == "CROWN" and b.damage_percent > 7.9, "CROWN overhead, dmg %.1f" % b.damage_percent)
	await launch("realtimeuk", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for rank in 3:
		await place(a, b, 3, 1)
		for i in rank:
			await special_key(KEY_S); await ticks(28)
		check(a.rank == rank and a.preview.visible, "stack shows card %d" % rank)
		await special_key(0); await ticks(50)
		check(near(b.damage_percent, [5,8,12][rank]) and a.rank == (rank+1)%3, "deal %d damage %.1f" % [rank, b.damage_percent])
	await place(a,b,1.12,1); await special_key(KEY_S); await ticks(36)
	check(a.rank == 1 and near(b.damage_percent,4), "stack low poke")
	await special_key(KEY_S); a.receive_hit(6,Vector3.UP,4); await ticks(24)
	check(a.rank == 1 and a.move_name == "", "interrupt before commit preserves hand")
	a.lose_stock(); await ticks(2); check(a.rank == 0, "fresh hand on stock loss")
	# recovery
	await place(a, b, 6.0, 1)
	a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	var low: float = a.global_position.y; var top := low
	await special_key(KEY_W)
	for i in 40:
		await ticks(1); top = maxf(top, a.global_position.y)
	check(top - low > 2.6 and top - low < 5.0, "House of Cards rises %.2f m" % (top - low))
	await place(a, b, 6.0, 1); a.global_position.y = 6.0; await ticks(2)
	await special_key(KEY_W); await ticks(40)
	var clock_move: String = a.move_name
	await special_key(KEY_W); await ticks(3)
	check(clock_move == "" and a.move_name == "" and a.recovery_spent, "one House of Cards per airtime")
	await place(a, b, 1.12, 1); await special_key(KEY_W); await ticks(45)
	check(b.damage_percent > 7.0 and b.damage_percent < 18.0, "House of Cards catches a close opponent, dmg %.1f" % b.damage_percent)
	await place(a, b, 5, 1); await ticks(30)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
	check(drift < 0.012 and sink > 0.07, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	await ticks(60)
	check(a.fx.active_count() == 0, "effects clean themselves up: %d" % a.fx.active_count())
	await launch("realtimeuk", "teknium", "bot")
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
	print("REALTIMEUK_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
