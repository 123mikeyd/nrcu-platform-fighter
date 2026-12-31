extends "res://tests/newcomer_kit_base.gd"
func duck_table() -> void:
	for who in preload("res://scripts/release_scope.gd").PLAYABLE:
		await launch(who,"sahil")
		var a=arena.fighters[0]; var b=arena.fighters[1]
		for action in ["G","F","sideF"]:
			var pair:=[]
			for low in [false,true]:
				await place(a,b,1.12,1)
				if low: key(KEY_DOWN,true)
				await ticks(22)
				if low: check(b.poses.squat>.99,"crouching vs "+who)
				if action=="G": await special_key(0,12)
				else: await hit(KEY_D if action=="sideF" else 0)
				await ticks(65)
				pair.append(b.damage_percent)
				key(KEY_DOWN,false)
			await ticks(3)
			print("DUCK ",who," ",action," ",pair[0]," ",pair[1])
	print("DUCK_COMPLETE checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)

func run() -> void:
	if OS.get_cmdline_user_args().has("duck"):
		await duck_table(); return
	var ground := {"FOCUS": [0, 3.0], "PARALLAX": [1, 10.0], "SKYLIGHT": [KEY_W, 8.0], "HORIZON": [KEY_S, 7.0]}
	for foe in preload("res://scripts/release_scope.gd").PLAYABLE:
		for face in [1, -1]:
			await launch("sahil", foe)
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
			check(a.last_move == "FLASH" and b.damage_percent >= 13.9, "string vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "BLIND SPOT" and b.damage_percent > 9 and a.facing == face, "BLIND SPOT vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["APERTURE", 0, 1.12, 0.8], ["VANISHING POINT", 1, 1.12, 0.6], ["BLACKOUT", KEY_S, 0.12, 3.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(45)
				check(a.last_move == row[0] and b.damage_percent > 0, "%s vs %s face %d dmg %.1f" % [row[0], foe, face, b.damage_percent])
			await place(a, b, 3.0, face)
			await special_key(0); await ticks(50)
			check(a.last_move == "Ink Stroke" and near(b.damage_percent, 6.0), "Ink Stroke vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 1.6, face)
			await special_key(fwd(face)); await ticks(40)
			check(a.last_move == "Samurai Draw" and near(b.damage_percent, 8.0), "Samurai Draw vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 5.0, face); key(fwd(face), true)
			for i in 60:
				await ticks(1)
				if absf(a.global_position.x - b.global_position.x) < 2.0: break
			key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(20)
			check(a.last_move == "SLIPSTREAM" and b.damage_percent > 7.9, "running attack slides in, dmg %.1f did %s" % [b.damage_percent, a.last_move])
			await place(a, b, 6.0, face); b.set_physics_process(false)
			a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(face*.1, 4.7, 0); await ticks(2)
			key(KEY_W, true); key(KEY_F, true)
			for i in 30:
				if i == 3: key(KEY_W, false); key(KEY_F, false)
				b.global_position = a.global_position + Vector3(face*.1, 1.7, 0); await ticks(1)
			b.set_physics_process(true)
			check(a.last_move == "ZENITH" and b.damage_percent > 7.9, "ZENITH overhead, dmg %.1f" % b.damage_percent)
			await place(a,b,1.12,face); await special_key(KEY_W); await ticks(45)
			check(near(b.damage_percent,8),"Boost vs %s %d dmg %.1f" % [foe,face,b.damage_percent])
			await place(a,b,1.12,face); await special_key(KEY_S); await ticks(30)
			check(a.drive and b.damage_percent==0,"Drive switch vs %s %d" % [foe,face])
	await launch("sahil","teknium")
	var a=arena.fighters[0]; var b=arena.fighters[1]
	for face in [1,-1]:
		for row in [[0,1.7,11],[0,4.6,0],[1,1.6,14],[KEY_W,1.12,12],[-1,1.12,3.75]]:
			await place(a,b,row[1],face); await special_key(KEY_S); await ticks(30)
			if row[0]==-1: await hit(0)
			else: await special_key(fwd(face) if row[0]==1 else row[0])
			await ticks(48)
			check(near(b.damage_percent,row[2]),"Drive %s at %.1f dmg %.2f" % [a.last_move,row[1],b.damage_percent])
		await place(a,b,5,face); await special_key(KEY_S); await ticks(30)
		await special_key(KEY_S); await ticks(30); check(not a.drive,"switch back")
		await special_key(KEY_S); a.receive_hit(5,Vector3.RIGHT,3); await ticks(30)
		check(not a.drive and a.move_name=="","hit prevents unfinished switch")
		await place(a,b,5,face); await special_key(KEY_S); await ticks(30); await special_key(0)
		a.receive_hit(5,Vector3.RIGHT,3); await ticks(30)
		check(a.drive and a.move_name=="" and not a.cue.visible,"taking a hit cancels move but retains style")
		await place(a, b, 3.4, face)
		await hit(fwd(face)); await ticks(35)
		check(b.damage_percent == 0, "side slash misses at 3.4")
	# recovery
	await place(a, b, 6.0, 1)
	a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	var low: float = a.global_position.y; var top := low
	await special_key(KEY_W)
	for i in 40:
		await ticks(1); top = maxf(top, a.global_position.y)
	check(top - low > 2.6 and top - low < 5.0, "Mecha Boost rises %.2f m" % (top - low))
	await place(a, b, 6.0, 1); a.global_position.y = 6.0; await ticks(2)
	await special_key(KEY_W); await ticks(40)
	var clock_move: String = a.move_name
	await special_key(KEY_W); await ticks(3)
	check(clock_move == "" and a.move_name == "" and a.recovery_spent, "one Mecha Boost per airtime")
	await place(a, b, 1.12, 1); await special_key(KEY_W); await ticks(45)
	check(b.damage_percent > 7.0 and b.damage_percent < 18.0, "Mecha Boost catches a close opponent, dmg %.1f" % b.damage_percent)
	await place(a, b, 5, 1); await ticks(30)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
	check(drift < 0.012 and sink > 0.07, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	await ticks(60)
	check(a.fx.active_count() == 0, "effects clean themselves up: %d" % a.fx.active_count())
	await special_key(KEY_S); await ticks(30); a.lose_stock(); await ticks(2)
	check(not a.drive and not a.cue.visible,"stock resets style")
	await launch("sahil", "teknium", "bot")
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
	print("SAHIL_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)