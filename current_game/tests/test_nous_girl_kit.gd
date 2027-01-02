extends "res://tests/test_quark_kit.gd"
# Nous Girl through real keys in real matches: every normal on both sides against every
# fighter, the beat and Groove rules, each special, recovery limits, cleanup and the CPU.
func on_beat(a) -> void:   # wait until a press will be read right on the beat
	for i in 90:
		var p := fposmod(a.frame_clock + 1.0 / 60.0, float(a.kit.beat.period))
		if p < 0.017: return
		await ticks(1)
func off_beat(a) -> void:
	for i in 90:
		var p := fposmod(a.frame_clock, float(a.kit.beat.period))
		if p > 0.18 and p < 0.24: return
		await ticks(1)
func special_key(dir: int, hold := 3) -> void:
	if dir: key(dir, true)
	key(KEY_G, true); await ticks(hold); key(KEY_G, false)
	if dir: key(dir, false)
func near(x: float, y: float) -> bool: return absf(x - y) < 0.06
func run() -> void:
	var ground := {"SNARE": [0, 4.0], "TURNTABLE": [1, 9.0], "TREBLE KICK": [KEY_W, 8.0], "BREAKBEAT": [KEY_S, 6.0]}
	for foe in FOES + ["nous_girl"]:
		for face in [1, -1]:
			await launch("nous_girl", foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			for label in ground:
				await place(a, b, 1.12, face); await off_beat(a)
				var dir: int = ground[label][0]
				await hit(fwd(face) if dir == 1 else dir); await ticks(32)
				check(a.last_move == label and near(b.damage_percent, ground[label][1]), "%s vs %s face %d dmg %.1f did %s" % [label, foe, face, b.damage_percent, a.last_move])
			await place(a, b, 1.12, face); await off_beat(a)
			for i in 3:
				await hit(0, 2); await ticks(9)
			await ticks(40)
			check(a.last_move == "KICK DRUM" and b.damage_percent >= 14.9, "string vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "REWIND" and b.damage_percent > 9 and a.facing == face, "REWIND vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["FEEDBACK", 0, 1.12, 0.8], ["SIDE B", 1, 1.12, 0.6], ["BASS STOMP", KEY_S, 0.12, 3.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(45)
				check(a.last_move == row[0] and b.damage_percent > 0, "%s vs %s face %d dmg %.1f" % [row[0], foe, face, b.damage_percent])
			await place(a, b, 3.0, face); await off_beat(a)
			await special_key(0); await ticks(50)
			check(a.last_move == "Bass Note" and near(b.damage_percent, 5.0), "Bass Note vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 1.6, face); await off_beat(a)
			await special_key(fwd(face)); await ticks(40)
			check(a.last_move == "Beat Step" and near(b.damage_percent, 6.0), "Beat Step vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
	await launch("nous_girl", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for face in [1, -1]:
		# Breakbeat goes all the way round: it catches someone behind her, once, and has a limit
		for row in [[-1.12, 6.0], [1.12, 6.0], [-2.4, 0.0], [2.4, 0.0]]:
			await place(a, b, row[0], face); await off_beat(a); await hit(KEY_S)
			var palm := 9.0
			for i in 36:
				await ticks(1)
				if a.move_name == "BREAKBEAT" and a.move_clock > 0.12 and a.move_clock < 0.32: palm = minf(palm, a.bone_at("LeftHand").y - a.global_position.y)
			check(a.last_move == "BREAKBEAT" and near(b.damage_percent, row[1]) and palm < 0.16, "Breakbeat at %.2f face %d dmg %.1f, palm %.2f from the floor" % [row[0], face, b.damage_percent, palm])
		await place(a, b, 1.12, face); await on_beat(a)
		await hit(0); await ticks(30)
		check(near(b.damage_percent, 5.2) and a.groove == 1, "on the beat: x1.3 and one Groove, dmg %.2f groove %d" % [b.damage_percent, a.groove])
		await place(a, b, 1.12, face); await off_beat(a)
		await hit(0); await ticks(30)
		check(a.groove == 0, "off the beat stores nothing")
		await place(a, b, 5.0, face); await on_beat(a)
		await hit(0); await ticks(30)
		check(a.groove == 0, "an on-beat miss stores nothing")
		await place(a, b, 3.0, face); await on_beat(a)
		await special_key(0); await ticks(50)
		check(near(b.damage_percent, 8.0) and a.groove == 1, "on-beat Bass Note does 8 and stores Groove, dmg %.2f groove %d" % [b.damage_percent, a.groove])
		for level in 4:
			await place(a, b, 1.0, face); a.groove = level; await off_beat(a)
			await special_key(KEY_S); await ticks(30)
			check(near(b.damage_percent, [5.0, 9.0, 14.0, 20.0][level]) and a.groove == 0, "Drop at Groove %d dmg %.1f, spent" % [level, b.damage_percent])
		await place(a, b, 6.0, face); a.groove = 3
		a.receive_hit(9, Vector3(-face, 0.4, 0), 5.0); await ticks(20)
		check(a.groove == 3 and a.move_name == "", "being hit keeps Groove but ends her move")
		# linking Beat Step
		await place(a, b, 6.0, face); await off_beat(a)
		var from: float = a.global_position.x
		await special_key(fwd(face), 2); await ticks(24)
		var single := absf(a.global_position.x - from)
		await place(a, b, 6.0, face); await ticks(5)
		for i in 60:
			if fposmod(a.frame_clock, 0.5) > 0.27 and fposmod(a.frame_clock, 0.5) < 0.30: break
			await ticks(1)
		from = a.global_position.x
		await special_key(fwd(face), 2); await on_beat(a); await special_key(fwd(face), 2); await ticks(24)
		check(a.step_links == 1 and absf(a.global_position.x - from) > single * 1.5, "Beat Step links on the beat: %.2f then %.2f m, links %d" % [single, absf(a.global_position.x - from), a.step_links])
		await place(a, b, 3.4, face)
		await hit(fwd(face)); await ticks(35)
		check(b.damage_percent == 0, "side kick misses at 3.4")
		await place(a, b, 5.0, face); key(fwd(face), true)
		for i in 60:
			await ticks(1)
			if absf(a.global_position.x - b.global_position.x) < 2.0: break
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(20)
		check(a.last_move == "CROWD SURF" and b.damage_percent > 7.9, "running attack slides in, dmg %.1f did %s" % [b.damage_percent, a.last_move])
	# recovery
	await place(a, b, 6.0, 1)
	a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	var low: float = a.global_position.y; var top := low
	await special_key(KEY_W)
	for i in 40:
		await ticks(1); top = maxf(top, a.global_position.y)
	check(top - low > 2.6 and top - low < 5.0, "Volume Up rises %.2f m" % (top - low))
	await place(a, b, 6.0, 1); a.global_position.y = 6.0; await ticks(2)
	await special_key(KEY_W); await ticks(40)
	var clock_move: String = a.move_name
	await special_key(KEY_W); await ticks(3)
	check(clock_move == "" and a.move_name == "" and a.recovery_spent, "one Volume Up per airtime")
	await place(a, b, 1.12, 1); await off_beat(a); await special_key(KEY_W); await ticks(45)
	check(b.damage_percent > 7.0 and b.damage_percent < 18.0, "Volume Up catches a close opponent, dmg %.1f" % b.damage_percent)
	# up air, planted feet, cleanup
	await place(a, b, 6.0, 1); b.set_physics_process(false)
	a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.7, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 30:
		if i == 3: key(KEY_W, false); key(KEY_F, false)
		b.global_position = a.global_position + Vector3(0.1, 1.7, 0); await ticks(1)
	b.set_physics_process(true)
	check(a.last_move == "HIGH NOTE" and b.damage_percent > 7.9, "HIGH NOTE overhead, dmg %.1f" % b.damage_percent)
	await place(a, b, 5, 1); await ticks(30)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
	check(drift < 0.012 and sink > 0.07, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	await ticks(60)
	check(a.fx.active_count() == 0, "effects clean themselves up: %d" % a.fx.active_count())
	a.groove = 3; a.lose_stock(); await ticks(2)
	check(a.groove == 0, "losing a stock clears Groove")
	await launch("nous_girl", "teknium", "bot")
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
	print("NOUS_GIRL_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
