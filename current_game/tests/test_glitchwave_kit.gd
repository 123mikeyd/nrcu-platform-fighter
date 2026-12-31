extends "res://tests/newcomer_kit_base.gd"
# Glitchwave through real keys in real matches: every normal on both sides against every
# fighter, the Echo's rules, each special, recovery limits, the cape, cleanup and the CPU.
func walk(dir: Key, n: int) -> void:
	key(dir, true); await ticks(n); key(dir, false)
func run() -> void:
	var ground := {"TEAR": [0, 4.0], "LAG SPIKE": [1, 9.0], "OVERFLOW": [KEY_W, 8.0], "Z-FIGHT": [KEY_S, 6.0]}
	for foe in FOES + ["nous_girl", "glitchwave"]:
		for face in [1, -1]:
			await launch("glitchwave", foe)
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
			check(a.last_move == "CRASH" and b.damage_percent >= 14.9, "string vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "ROLLBACK" and b.damage_percent > 9 and a.facing == face, "ROLLBACK vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["INFINITE LOOP", 0, 1.12, 0.8], ["SCANLINE", 1, 1.12, 0.6], ["DROPPED FRAME", KEY_S, 0.12, 3.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(45)
				check(a.last_move == row[0] and b.damage_percent > 0, "%s vs %s face %d dmg %.1f" % [row[0], foe, face, b.damage_percent])
			await place(a, b, 3.0, face)
			await special_key(0); await ticks(50)
			check(a.last_move == "Glitch Knife" and near(b.damage_percent, 5.0), "Glitch Knife vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 1.6, face)
			await special_key(fwd(face)); await ticks(40)
			check(a.last_move == "Frame Skip" and near(b.damage_percent, 7.0) and (a.global_position.x - b.global_position.x) * face > 0.6, "Frame Skip cuts through %s face %d dmg %.1f, ends %.2f m past" % [foe, face, b.damage_percent, (a.global_position.x - b.global_position.x) * face])
	await launch("glitchwave", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for face in [1, -1]:
		# ---- the Echo ----
		await place(a, b, 1.12, face); await ticks(90)
		await hit(0); await ticks(100)
		check(near(b.damage_percent, 4.0) and not a.echo_lit(), "an Echo standing in him adds nothing: dmg %.1f" % b.damage_percent)
		# He strikes the air, walks off, and the Echo strikes the same air 1.2 s later.
		for apart in [true, false]:
			await place(a, b, 6.0, face); await ticks(90)
			var spot: float = a.global_position.x
			await hit(0); await ticks(20)
			if apart: await walk(back(face), 26)
			else: await ticks(26)
			b.global_position = Vector3(spot + face * 1.12, 0, 0); b.velocity = Vector3.ZERO
			await ticks(50)
			check(near(b.damage_percent, 2.0 if apart else 0.0) and a.echo_lit() == apart, "Echo %s repeats the strike: dmg %.1f, lit %s, %.2f m away" % ["apart" if apart else "merged", b.damage_percent, a.echo_lit(), absf(a.global_position.x - spot)])
		# The Echo throws its own knife, half as sharp.
		await place(a, b, 6.0, face); await ticks(90)
		var from: float = a.global_position.x
		b.set_physics_process(false); b.global_position = Vector3(from, 9, 0)      # out of the first knife's way
		await special_key(0); await ticks(36)
		await walk(back(face), 22)
		b.global_position = Vector3(from + face * 3.0, 0, 0); b.velocity = Vector3.ZERO; b.set_physics_process(true)
		await ticks(60)
		check(near(b.damage_percent, 2.5), "the Echo's knife does half: dmg %.2f" % b.damage_percent)
		# Rewind: back to where the Echo stands, with a burst there.
		await place(a, b, 6.0, face); await ticks(90)
		from = a.global_position.x
		await walk(fwd(face), 24); await ticks(2)
		var gone: float = absf(a.global_position.x - from)
		b.global_position = Vector3(from - face * 0.9, 0, 0); b.velocity = Vector3.ZERO; await ticks(1)
		var lit: bool = a.echo_lit()
		await special_key(KEY_S); await ticks(30)
		check(lit and a.last_move == "Rewind" and gone > 2.0 and absf(a.global_position.x - from) < 0.25 and near(b.damage_percent, 9.0) and not a.echo.ready_now(), "Rewind returns him %.2f m to the Echo: off by %.2f, dmg %.1f, Echo spent %s" % [gone, absf(a.global_position.x - from), b.damage_percent, not a.echo.ready_now()])
		await special_key(KEY_S); await ticks(30)
		check(a.last_move == "Desync" and absf(a.global_position.x - from) < 0.25, "no Echo apart, no Rewind: did %s" % a.last_move)
		await place(a, b, 1.0, face); await ticks(20)
		await special_key(KEY_S); await ticks(30)
		check(a.last_move == "Desync" and near(b.damage_percent, 4.0), "Desync pulse up close: dmg %.1f" % b.damage_percent)
		# Being hit breaks the Echo, so Rewind cannot undo a launch.
		await place(a, b, 6.0, face); await ticks(90)
		await walk(fwd(face), 24)
		var had: bool = a.echo_lit()
		a.receive_hit(9, Vector3(-face, 0.4, 0), 5.0); await ticks(2)
		check(had and not a.echo.ready_now() and not a.echo_lit() and a.move_name == "", "a hit breaks the Echo and ends his move")
		# ---- Frame Skip ----
		await place(a, b, 6.0, face); await ticks(5)
		from = a.global_position.x
		await special_key(fwd(face), 2); await ticks(34)
		var skip: float = absf(a.global_position.x - from)
		check(skip > 2.8 and skip < 4.2, "Frame Skip covers %.2f m" % skip)
		await place(a, b, 6.0, face); a.global_position.y = 5.0; await ticks(2)
		from = a.global_position.x
		await special_key(fwd(face), 2); await ticks(30)
		var first: float = absf(a.global_position.x - from); from = a.global_position.x
		await special_key(fwd(face), 2); await ticks(8)
		check(first > 2.8 and a.move_name == "" and a.skip_spent, "one Frame Skip per airtime: %.2f m, then refused" % first)
		await ticks(90)
		check(not a.skip_spent and a.is_grounded(), "landing gives the skip back")
		# misses, running attack
		await place(a, b, 3.4, face)
		await hit(fwd(face)); await ticks(35)
		check(b.damage_percent == 0, "LAG SPIKE misses at 3.4")
		await place(a, b, 5.0, face); key(fwd(face), true)
		for i in 60:
			await ticks(1)
			if absf(a.global_position.x - b.global_position.x) < 2.0: break
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(20)
		check(a.last_move == "OVERRUN" and b.damage_percent > 7.9, "running attack flies in, dmg %.1f did %s" % [b.damage_percent, a.last_move])
		# the cape never goes into the ground, standing, crouched or in the low cut
		await place(a, b, 6.0, face); await ticks(30)
		var hem := 9.0
		key(KEY_S, true)
		for i in 70:
			await ticks(1); hem = minf(hem, a.poses.skirt.hem_height())
			if i == 40: key(KEY_F, true)
			if i == 43: key(KEY_F, false)
		key(KEY_S, false); await ticks(10)
		check(a.last_move == "Z-FIGHT" and hem > 0.02, "cape hem stays above the floor through crouch and Z-FIGHT: lowest %.3f" % hem)
	# recovery
	await place(a, b, 6.0, 1)
	a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	var low: float = a.global_position.y; var top := low
	await special_key(KEY_W)
	for i in 40:
		await ticks(1); top = maxf(top, a.global_position.y)
	check(top - low > 2.6 and top - low < 5.0, "Cape Warp rises %.2f m" % (top - low))
	await place(a, b, 6.0, 1); a.global_position.y = 6.0; await ticks(2)
	await special_key(KEY_W); await ticks(42)
	var clock_move: String = a.move_name
	await special_key(KEY_W); await ticks(3)
	check(clock_move == "" and a.move_name == "" and a.recovery_spent, "one Cape Warp per airtime")
	await place(a, b, 6.0, 1); b.set_physics_process(false); b.global_position = Vector3(a.global_position.x + 0.3, 3.3, 0); await ticks(2)
	await special_key(KEY_W)
	for i in 40:
		b.global_position = Vector3(a.global_position.x + 0.3, 3.3, 0) if b.damage_percent == 0 else b.global_position
		await ticks(1)
	b.set_physics_process(true)
	check(near(b.damage_percent, 7.0), "Cape Warp cuts whoever is where he arrives, dmg %.1f" % b.damage_percent)
	# up air, planted feet, cleanup
	await place(a, b, 6.0, 1); b.set_physics_process(false)
	a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.7, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 30:
		if i == 3: key(KEY_W, false); key(KEY_F, false)
		b.global_position = a.global_position + Vector3(0.1, 1.7, 0); await ticks(1)
	b.set_physics_process(true)
	check(a.last_move == "SKYBOX" and b.damage_percent > 7.9, "SKYBOX overhead, dmg %.1f" % b.damage_percent)
	await place(a, b, 5, 1); await ticks(30)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
	check(drift < 0.012 and sink > 0.07, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	await ticks(60)
	check(a.fx.active_count() == 0, "effects clean themselves up: %d" % a.fx.active_count())
	await walk(KEY_D, 24)
	var trailing: bool = a.echo_lit()
	a.poses.knife_gone = 0.4; a.lose_stock(); await ticks(2)
	check(trailing and not a.echo.ready_now() and a.poses.knife_gone == 0.0 and a._visual_root.visible, "losing a stock clears the Echo and gives the knife back")
	await launch("glitchwave", "teknium", "bot")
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
	print("GLITCHWAVE_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
