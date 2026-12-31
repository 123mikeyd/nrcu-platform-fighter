extends "res://tests/newcomer_kit_base.gd"
# Adolan through real keys in real matches: every normal on both sides against every fighter,
# the horn and its three brothers, each special, recovery limits, cleanup and the CPU.
func away(a) -> int: return a.brothers.size() - a.home_count()
func run() -> void:
	var ground := {"PRICK": [0, 3.0], "LANCE": [1, 9.0], "SUN SPIKES": [KEY_W, 8.0], "ANKLE BITER": [KEY_S, 6.0]}
	for foe in preload("res://scripts/release_scope.gd").PLAYABLE:
		for face in [1, -1]:
			await launch("adolan", foe)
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
			check(a.last_move == "BELL RINGER" and b.damage_percent >= 12.9, "string vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "TOLL" and b.damage_percent > 9 and a.facing == face, "TOLL vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["SUN WHEEL", 0, 1.12, 0.8], ["SKY LANCE", 1, 1.12, 0.6], ["PIKE DROP", KEY_S, 0.12, 3.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(45)
				check(a.last_move == row[0] and b.damage_percent > 0, "%s vs %s face %d dmg %.1f" % [row[0], foe, face, b.damage_percent])
			await place(a, b, 5.0, face); key(fwd(face), true)
			for i in 60:
				await ticks(1)
				if absf(a.global_position.x - b.global_position.x) < 2.4: break
			key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(20)
			check(a.last_move == "JOUST" and b.damage_percent > 7.9, "JOUST vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 6.0, face); b.velocity = Vector3.ZERO
			a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(face * 0.1, 4.7, 0); await ticks(2)
			key(KEY_W, true); key(KEY_F, true)
			for i in 30:
				if i == 3: key(KEY_W, false); key(KEY_F, false)
				await ticks(1)
			check(a.last_move == "FANFARE" and b.damage_percent > 7.9, "FANFARE vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 3.0, face)
			await special_key(0); await ticks(70)
			check(a.last_move == "Horn Call" and near(b.damage_percent, 6.0) and away(a) == 1, "Horn Call vs %s face %d: one brother, dmg %.1f, away %d" % [foe, face, b.damage_percent, away(a)])
			await place(a, b, 2.2, face)
			await special_key(fwd(face)); await ticks(50)
			check(a.last_move == "Spear Vault" and near(b.damage_percent, 8.0), "Spear Vault vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
	await launch("adolan", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var home_ticks := int(float(a.kit.brothers.home) * 60.0)
	for face in [1, -1]:
		# ---- the horn: a tap is one brother, and he is gone for a while
		await place(a, b, 3.0, face)
		check(a.home_count() == 3, "three brothers at home to start")
		await special_key(0); await ticks(22)
		var out := 0; var shown := 0
		for br in a.brothers:
			if br.job == "charge": out += 1
			if br.visible: shown += 1
		check(out == 1 and shown == 1 and a.home_count() == 2, "a tap sends one brother: out %d shown %d home %d" % [out, shown, a.home_count()])
		await ticks(120)
		check(near(b.damage_percent, 6.0) and shown == 1 and a.brothers[0].job == "" and not a.brothers[0].visible and a.home_count() == 2, "he hits once for 6, leaves, and is not home yet: dmg %.1f home %d" % [b.damage_percent, a.home_count()])
		await ticks(home_ticks - 30)
		check(a.home_count() == 3, "he is home again after %.0f seconds: home %d" % [float(a.kit.brothers.home), a.home_count()])
		# ---- holding G calls one more every beat of the horn
		await place(a, b, 3.0, face)
		key(KEY_G, true); await ticks(34); key(KEY_G, false); await ticks(80)
		check(near(b.damage_percent, 12.0) and a.home_count() == 1, "a longer blast calls two: dmg %.1f home %d" % [b.damage_percent, a.home_count()])
		await place(a, b, 3.0, face)
		key(KEY_G, true); await ticks(90); key(KEY_G, false); await ticks(60)
		check(near(b.damage_percent, 18.0) and a.home_count() == 0 and a.move_name == "", "a full blast calls all three and no more: dmg %.1f home %d" % [b.damage_percent, a.home_count()])
		# ---- nobody home: the horn only toots
		for br in a.brothers: br.send_home(5.0)
		await place_keep(a, b, 1.3, face)
		await special_key(0); await ticks(50)
		check(a.last_move == "Horn Call" and near(b.damage_percent, 2.0) and a.home_count() == 0, "nobody home, the horn toots for 2: dmg %.1f" % b.damage_percent)
		for br in a.brothers: br.send_home(5.0)
		await place_keep(a, b, 3.0, face)
		await special_key(0); await ticks(60)
		check(b.damage_percent == 0, "the toot does not reach 3 m: dmg %.1f" % b.damage_percent)
		# ---- being hit while blowing lets the named brothers go
		await place(a, b, 6.0, face)
		key(KEY_G, true); await ticks(14)
		var named := 0
		for br in a.brothers:
			if br.job == "called": named += 1
		a.receive_hit(9, Vector3(-face, 0.4, 0), 5.0); key(KEY_G, false); await ticks(20)
		check(named == 1 and a.home_count() == 3 and a.move_name == "", "a hit ends the call and nobody is sent: named %d home %d" % [named, a.home_count()])
		# ---- brothers stop at the edge of the stage
		await place(a, b, 6.0, face); await special_key(0)
		var far := 0.0; var fell := 0.0
		for i in 110:
			await ticks(1)
			if a.brothers[0].visible: far = maxf(far, absf(a.brothers[0].global_position.x)); fell = minf(fell, a.brothers[0].global_position.y)
		check(far < 13.0 and fell > -0.2, "a brother never runs off the stage: reached %.1f, lowest %.2f" % [far, fell])
		# ---- Hypno Eye
		await place(a, b, 1.8, face)
		await special_key(KEY_S); await ticks(22)
		check(a.last_move == "Hypno Eye" and b.sleep_remaining > 0.2 and b.damage_percent == 0, "Hypno Eye puts a watching opponent under: sleep %.2f" % b.sleep_remaining)
		await place(a, b, 1.8, face); b.facing = face; await ticks(1)
		await special_key(KEY_S); await ticks(22)
		check(b.sleep_remaining <= 0 and near(b.damage_percent, 2.0), "looking away breaks it: sleep %.2f dmg %.1f" % [b.sleep_remaining, b.damage_percent])
		await place(a, b, 3.2, face)
		await special_key(KEY_S); await ticks(22)
		check(b.sleep_remaining <= 0 and b.damage_percent == 0, "Hypno Eye has a range")
		await place(a, b, -1.8, face)
		await special_key(KEY_S); await ticks(22)
		check(b.sleep_remaining <= 0 and b.damage_percent == 0, "Hypno Eye does nothing behind him")
		# ---- misses, running attack, staying low
		await place(a, b, 3.4, face)
		await hit(fwd(face)); await ticks(35)
		check(b.damage_percent == 0, "LANCE misses at 3.4")
		await place(a, b, -1.12, face)
		await hit(0); await ticks(30)
		check(b.damage_percent == 0, "PRICK does not hit behind him")
		await place(a, b, 5.0, face); key(fwd(face), true)
		for i in 60:
			await ticks(1)
			if absf(a.global_position.x - b.global_position.x) < 2.4: break
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(20)
		check(a.last_move == "JOUST" and b.damage_percent > 7.9, "running attack is JOUST, dmg %.1f did %s" % [b.damage_percent, a.last_move])
		await place(a, b, 1.12, face); key(KEY_S, true); await ticks(30)
		var crown := 0.0
		key(KEY_F, true); await ticks(3); key(KEY_F, false)
		for i in 45:
			await ticks(1); crown = maxf(crown, a.bone_at("Head").y - a.global_position.y)
		key(KEY_S, false); await ticks(20)
		check(near(b.damage_percent, 6.0) and crown < 0.62, "he stays down through the crouch attack: head bone at most %.2f" % crown)
	# ---- recovery
	await place(a, b, 6.0, 1)
	a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	var low: float = a.global_position.y; var top := low
	await special_key(KEY_W)
	for i in 45:
		await ticks(1); top = maxf(top, a.global_position.y)
	var with_brother: float = top - low
	check(a.last_move == "Spiral Lift" and with_brother > 2.6 and with_brother < 5.0 and away(a) == 1, "Spiral Lift on a brother rises %.2f m and spends him" % with_brother)
	await place(a, b, 6.0, 1); for br in a.brothers: br.send_home(5.0)
	a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	low = a.global_position.y; top = low
	await special_key(KEY_W)
	for i in 45:
		await ticks(1); top = maxf(top, a.global_position.y)
	check(top - low > 1.2 and top - low < with_brother - 0.8, "alone he rises less: %.2f against %.2f m" % [top - low, with_brother])
	await place(a, b, 6.0, 1); a.global_position.y = 6.0; await ticks(2)
	await special_key(KEY_W); await ticks(42)
	var clock_move: String = a.move_name
	await special_key(KEY_W); await ticks(3)
	check(clock_move == "" and a.move_name == "" and a.recovery_spent, "one Spiral Lift per airtime")
	await place(a, b, 6.0, 1); a.global_position.y = 7.0; await ticks(2)
	var from: float = a.global_position.x
	await special_key(KEY_D); await ticks(44)
	var first: float = a.global_position.x - from
	await special_key(KEY_D); await ticks(6)
	check(first > 2.0 and a.move_name == "" and a.vault_spent, "one Spear Vault per airtime: went %.2f m" % first)
	await place(a, b, 1.12, 1); await special_key(KEY_W); await ticks(45)
	check(b.damage_percent > 7.0 and b.damage_percent < 18.0, "Spiral Lift catches a close opponent, dmg %.1f" % b.damage_percent)
	# ---- up air, planted feet, cleanup
	await place(a, b, 6.0, 1); b.set_physics_process(false)
	a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 5.0, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 30:
		if i == 3: key(KEY_W, false); key(KEY_F, false)
		b.global_position = a.global_position + Vector3(0.1, 2.0, 0); await ticks(1)
	b.set_physics_process(true)
	check(a.last_move == "FANFARE" and b.damage_percent > 7.9, "FANFARE overhead, dmg %.1f" % b.damage_percent)
	await place(a, b, 5, 1); await ticks(30)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
	check(drift < 0.012 and sink > 0.05, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	await ticks(60)
	check(a.fx.active_count() == 0, "effects clean themselves up: %d" % a.fx.active_count())
	await place(a, b, 6.0, 1); key(KEY_G, true); await ticks(60); key(KEY_G, false); await ticks(12)
	var running := 0
	for br in a.brothers:
		if br.visible: running += 1
	a.lose_stock(); await ticks(2)
	var left := 0
	for br in a.brothers:
		if br.visible or br.job != "": left += 1
	check(running >= 2 and left == 0 and a.home_count() == 3, "losing a stock clears the brothers: %d were out, %d left, %d home" % [running, left, a.home_count()])
	await launch("adolan", "teknium", "bot")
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
	print("ADOLAN_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)

# place(), but the brothers stay wherever the test has just put them.
func place_keep(a, b, gap: float, face: int) -> void:
	var rest := []
	for br in a.brothers: rest.append(br.away)
	await place(a, b, gap, face)
	for i in rest.size(): a.brothers[i].send_home(rest[i])