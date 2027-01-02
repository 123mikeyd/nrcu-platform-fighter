extends "res://tests/newcomer_kit_base.gd"
# Tinuviel through real keys in real matches: every normal on both sides against every fighter,
# each special, the star and Lullaby rules, her slow fall, recovery limits, cleanup and the CPU.
func stars_on(a, b) -> int: return a.star_count(b)
# Stand them apart again without a reset, which would take her stars away.
func again(a, b, gap: float, face: int) -> void:
	await ticks(30)
	b.damage_percent = 0.0; a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO
	a.global_position = Vector3(-face * gap, 0, 0); b.global_position = Vector3.ZERO
	a.facing = face; b.facing = -face
	await ticks(3)
func run() -> void:
	var ground := {"GLINT": [0, 3.0], "CRESCENT": [1, 9.0], "FIRST STAR": [KEY_W, 8.0], "NIPHREDIL": [KEY_S, 6.0]}
	for foe in FOES + preload("res://newcomers/index.gd").ready_ids():
		for face in [1, -1]:
			await launch("tinuviel", foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			for label in ground:
				await place(a, b, 1.12, face)
				var dir: int = ground[label][0]
				await hit(fwd(face) if dir == 1 else dir); await ticks(34)
				check(a.last_move == label and near(b.damage_percent, ground[label][1]), "%s vs %s face %d dmg %.1f did %s" % [label, foe, face, b.damage_percent, a.last_move])
			await place(a, b, 1.12, face)
			for i in 3:
				await hit(0, 2); await ticks(9)
			await ticks(44)
			check(a.last_move == "PIROUETTE" and b.damage_percent >= 13.9, "string vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "TRESSES" and b.damage_percent > 9 and a.facing == face, "TRESSES vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["STARWHEEL", 0, 1.12, 0.8], ["COMET", 1, 1.12, 0.6], ["FALLING STAR", KEY_S, 0.12, 3.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(45)
				check(a.last_move == row[0] and b.damage_percent > 0, "%s vs %s face %d dmg %.1f" % [row[0], foe, face, b.damage_percent])
			await place(a, b, 3.0, face)
			await special_key(0); await ticks(60)
			check(a.last_move == "Starfall" and near(b.damage_percent, 6.0) and stars_on(a, b) == 1, "Starfall vs %s face %d dmg %.1f stars %d" % [foe, face, b.damage_percent, stars_on(a, b)])
			await place(a, b, 1.9, face)
			await special_key(fwd(face)); await ticks(40)
			check(a.last_move == "Hair Lash" and near(b.damage_percent, 8.0) and stars_on(a, b) == 1, "Hair Lash vs %s face %d dmg %.1f stars %d" % [foe, face, b.damage_percent, stars_on(a, b)])
			await place(a, b, 5.0, face); key(fwd(face), true)
			for i in 60:
				await ticks(1)
				if absf(a.global_position.x - b.global_position.x) < 2.0: break
			key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(20)
			check(a.last_move == "NIGHTINGALE" and b.damage_percent > 7.9, "NIGHTINGALE vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 6.0, face); b.set_physics_process(false)
			a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.7, 0); await ticks(2)
			key(KEY_W, true); key(KEY_F, true)
			for i in 25:
				if i == 3: key(KEY_W, false); key(KEY_F, false)
				b.global_position = a.global_position + Vector3(0.1, 1.7, 0); await ticks(1)
			b.set_physics_process(true)
			check(a.last_move == "CORONA" and b.damage_percent > 7.9, "CORONA vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 1.12, face); await special_key(KEY_W); await ticks(55)
			check(b.damage_percent > 0 and stars_on(a,b) == 1, "Moonrise vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 1.6, face); await special_key(KEY_S); await ticks(35)
			check(near(b.damage_percent, 2.0), "Lullaby vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
	await launch("tinuviel", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for face in [1, -1]:
		# Niphredil bloom on both sides, once, and have a limit
		for row in [[-1.12, 6.0], [1.12, 6.0], [-2.4, 0.0], [2.4, 0.0]]:
			await place(a, b, row[0], face); await hit(KEY_S)
			var palm := 9.0
			for i in 36:
				await ticks(1)
				if a.move_name == "NIPHREDIL" and a.move_clock > 0.13 and a.move_clock < 0.30: palm = minf(palm, a.bone_at("RightHand").y - a.global_position.y)
			check(a.last_move == "NIPHREDIL" and near(b.damage_percent, row[1]) and palm < 0.30, "Niphredil at %.2f face %d dmg %.1f, palm %.2f from the floor" % [row[0], face, b.damage_percent, palm])
		# stars: one per special that hits, three at most, and they fade
		a.stars.clear()
		await place(a, b, 3.0, face)
		for n in 4:
			await again(a, b, 3.0, face)
			await special_key(0); await ticks(60)
			check(stars_on(a, b) == mini(n + 1, 3), "Starfall %d leaves %d stars" % [n + 1, stars_on(a, b)])
		await again(a, b, 6.0, face); await special_key(0); await ticks(60)
		check(stars_on(a, b) == 3 and b.damage_percent == 0, "a Starfall that misses hangs nothing")
		await again(a, b, 1.12, face); await hit(0); await ticks(30)
		check(stars_on(a, b) == 3 and b.damage_percent > 0, "a normal hangs no star")
		await ticks(int(a.kit.star.life * 60.0) + 10)
		check(stars_on(a, b) == 0, "stars fade when she leaves them alone")
		# Lullaby
		await place(a, b, 1.6, face); await special_key(KEY_S); await ticks(30)
		check(a.last_move == "Lullaby" and near(b.damage_percent, 2.0) and b.sleep_remaining <= 0, "Lullaby with no star only brushes: dmg %.1f sleep %.2f" % [b.damage_percent, b.sleep_remaining])
		var naps := []
		for n in [1, 2, 3]:
			await place(a, b, 1.6, face); await ticks(100)      # past the foe's sleep immunity
			for i in n: a.hang_star(b)
			await special_key(KEY_S); await ticks(22)
			naps.append(b.sleep_remaining)
			check(b.sleep_remaining > 0.6 * n and stars_on(a, b) == 0, "Lullaby on %d stars: asleep %.2f s, stars taken (%d left)" % [n, b.sleep_remaining, stars_on(a, b)])
		check(naps[2] > naps[1] and naps[1] > naps[0], "more stars, longer sleep: %s" % [naps])
		await place(a, b, 1.12, face); await ticks(100)
		a.hang_star(b); await special_key(KEY_S)
		for i in 60:
			await ticks(1)
			if a.move_name == "" and a.attack_cooldown <= 0: break
		var asleep: float = b.sleep_remaining
		await hit(0); await ticks(20)
		check(asleep > 0 and b.sleep_remaining <= 0 and b.damage_percent > 2.5, "a hit wakes the sleeper: was %.2f, now %.2f" % [asleep, b.sleep_remaining])
		await place(a, b, 4.0, face); await ticks(100)
		a.hang_star(b); await special_key(KEY_S); await ticks(40)
		check(b.sleep_remaining <= 0 and stars_on(a, b) == 1 and b.damage_percent == 0, "Lullaby out of range does nothing and keeps the star")
		a.stars.clear()
		await place(a, b, 6.0, face); a.hang_star(b)
		key(KEY_G, true); await ticks(2); key(KEY_G, false)
		a.receive_hit(9, Vector3(-face, 0.4, 0), 5.0); await ticks(20)
		check(stars_on(a, b) == 1 and a.move_name == "", "being hit ends her move but leaves the stars she hung")
		a.stars.clear()
		# misses and the running attack
		await place(a, b, 3.4, face)
		await hit(fwd(face)); await ticks(35)
		check(b.damage_percent == 0, "Crescent misses at 3.4")
		await place(a, b, -1.3, face)
		await special_key(fwd(face)); await ticks(40)
		check(b.damage_percent == 0, "Hair Lash does not hit behind her")
		await place(a, b, 1.0, face)
		await special_key(0); await ticks(60)
		check(b.damage_percent == 0, "Starfall passes over someone right next to her")
		await place(a, b, 5.0, face); key(fwd(face), true)
		for i in 60:
			await ticks(1)
			if absf(a.global_position.x - b.global_position.x) < 2.0: break
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(20)
		check(a.last_move == "NIGHTINGALE" and b.damage_percent > 7.9, "running attack glides in, dmg %.1f did %s" % [b.damage_percent, a.last_move])
	# recovery
	await place(a, b, 6.0, 1)
	a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	var low: float = a.global_position.y; var top := low
	await special_key(KEY_W)
	for i in 50:
		await ticks(1); top = maxf(top, a.global_position.y)
	check(top - low > 2.6 and top - low < 5.0, "Moonrise rises %.2f m" % (top - low))
	await place(a, b, 6.0, 1); a.global_position.y = 6.0; await ticks(2)
	await special_key(KEY_W); await ticks(50)
	var clock_move: String = a.move_name
	await special_key(KEY_W); await ticks(3)
	check(clock_move == "" and a.move_name == "" and a.recovery_spent, "one Moonrise per airtime")
	await ticks(200)
	check(not a.recovery_spent and a.is_grounded(), "landing gives Moonrise back")
	await place(a, b, 1.12, 1); await special_key(KEY_W); await ticks(55)
	check(b.damage_percent > 5.0 and b.damage_percent < 12.0 and stars_on(a, b) == 1, "Moonrise catches a close opponent once, dmg %.1f stars %d" % [b.damage_percent, stars_on(a, b)])
	# light as a leaf
	await place(a, b, 6.0, 1); a.global_position.y = 9.0; a.velocity = Vector3.ZERO; await ticks(2)
	var fastest := 0.0
	for i in 50:
		await ticks(1); fastest = maxf(fastest, -a.velocity.y)
	check(fastest > 6.0 and fastest <= float(a.kit.float.fall) + 0.5, "she drifts down at %.1f m/s" % fastest)
	await place(a, b, 6.0, 1); a.global_position.y = 9.0; a.velocity = Vector3.ZERO; await ticks(2)
	key(KEY_S, true); fastest = 0.0
	for i in 50:
		await ticks(1); fastest = maxf(fastest, -a.velocity.y)
	key(KEY_S, false)
	check(fastest > 12.0, "holding down drops her at %.1f m/s" % fastest)
	# up air, planted feet, cleanup
	await place(a, b, 6.0, 1); b.set_physics_process(false)
	a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.7, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 30:
		if i == 3: key(KEY_W, false); key(KEY_F, false)
		b.global_position = a.global_position + Vector3(0.1, 1.7, 0); await ticks(1)
	b.set_physics_process(true)
	check(a.last_move == "CORONA" and b.damage_percent > 7.9, "CORONA overhead, dmg %.1f did %s" % [b.damage_percent, a.last_move])
	await place(a, b, 5, 1); await ticks(40)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0; var hem := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
		for n in 24: hem = minf(hem, a.bone_at("Skirt%02db" % n).y - a.global_position.y)
	check(drift < 0.012 and sink > 0.07 and hem > 0.2, "idle feet planted: drift %.4f ankle %.3f, gown fold lowest %.2f" % [drift, sink, hem])
	# kneeling: the gown folds along the floor, it does not sink through it
	key(KEY_S, true); await ticks(40)
	var tip := 9.0
	for n in 24:
		var t: Transform3D = a.skeleton.global_transform * a.skeleton.get_bone_global_pose(a.skeleton.find_bone("mixamorig_Skirt%02db" % n))
		tip = minf(tip, minf(t.origin.y, (t * Vector3(0, 0.38, 0)).y) - a.global_position.y)
	key(KEY_S, false)
	check(tip > 0.02, "kneeling, the gown stays on top of the floor: lowest panel point %.3f" % tip)
	await ticks(90)
	check(a.fx.active_count() == 0, "effects clean themselves up: %d" % a.fx.active_count())
	a.hang_star(b); await ticks(2)
	b.lose_stock(); b.controls_enabled = false; await ticks(3); b.controls_enabled = true
	check(stars_on(a, b) == 0, "stars leave an opponent who loses a stock")
	a.hang_star(b); a.lose_stock(); await ticks(2)
	check(stars_on(a, b) == 0 and not a._hung[0].visible, "losing a stock clears her stars")
	await launch("tinuviel", "teknium", "bot")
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
	print("TINUVIEL_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)