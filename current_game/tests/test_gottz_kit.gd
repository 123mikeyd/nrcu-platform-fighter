extends "res://tests/newcomer_kit_base.gd"
# GottZ through real keys in real matches: every normal on both sides against every fighter,
# the padding and X-mark rules, each special, recovery limits, cleanup and the CPU.
# Optional: -- <costume id>   ("01" Street Rider, the default; "02" the earlier outfit). 03 and 04 are Street Rider dyes. The kit is shared.
const WIND := "Haymaker (wind-up)"
var costume := ""
# The shared launch(), with GottZ in the costume under test. Another GottZ on the far side keeps the default.
func launch(who: String, foe: String, kind := "human") -> void:
	var config = load("res://scripts/match_config.gd")
	if arena: arena.free()
	arena = load("res://scenes/main.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	var slots = config.default_slots()
	slots[0].character = who; slots[0].kind = kind
	slots[1].character = foe; slots[1].kind = "human"
	slots[2].kind = "empty"; slots[3].kind = "empty"
	for s in [slots[0], slots[1]]: s.costume = config.default_costume(s.character)
	if who == "gottz": slots[0].costume = costume
	if not arena.start_match(slots, false):
		check(false, "match starts: %s vs %s" % [who, foe]); print(config.validate(slots, false)); quit(1); return
	arena._cancel_ready()
	await ticks(8)
	for f in arena.fighters: f.controls_enabled = true
func power(a) -> float: return float(a._trim.get_shader_parameter("power"))
func brace() -> void:
	key(KEY_S, true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(KEY_S, false)
func run() -> void:
	var config = load("res://scripts/match_config.gd"); var index = load("res://newcomers/index.gd")
	var args := OS.get_cmdline_user_args()
	costume = args[0] if args.size() else config.default_costume("gottz")
	var rider := costume != "02"
	# ---- the name and the costume list ----
	check(index.FIGHTERS.gottz.name == "GottZ" and config.NAMES[config.CHARACTERS.find("gottz")] == "GottZ" and load("res://scripts/roster.gd").display_name("gottz") == "GottZ", "players read GottZ, with a capital Z")
	check(config.costume_ids("gottz") == ["01", "02", "03", "04"] and config.default_costume("gottz") == "01" and config.valid_costume("gottz", "02") and config.valid_costume("gottz", "03") and config.valid_costume("gottz", "04") and not config.valid_costume("gottz", "05"), "four costumes, 01 the default: %s" % [config.costume_ids("gottz")])
	check(config.costume_name("gottz", "01") == "Street Rider" and config.costume_name("gottz", "02") == "Padded Jacket", "costume names: %s, %s" % [config.costume_name("gottz", "01"), config.costume_name("gottz", "02")])
	check(ResourceLoader.exists(config.costume_portrait("gottz", "01")) and ResourceLoader.exists(config.costume_portrait("gottz", "02")), "both costume previews exist")
	check(config.costume_ids("adolan") == ["01", "02", "03", "04"] and config.costume_name("adolan", "01") == "Original", "Adolan now has four looks")
	for dye in ["03", "04"]:
		check(ResourceLoader.exists(config.costume_portrait("gottz", dye)) and ResourceLoader.exists(index.costume("gottz", dye).albedo), "preview and Street Rider dye " + dye)
	check(config.costume_ids("fixture_no_looks") == ["01"] and config.costume_name("fixture_no_looks", "01") == "Original" and index.costumes("fixture_no_looks").is_empty() and config.costume_ids("teknium").size() == 4, "fighters with no costumes entry answer as before")
	# ---- both bodies stand on one skeleton ----
	var bodies := []; var scenes := []
	for look in index.costumes("gottz"):
		var scene: Node3D = load(look.get("model", index.FIGHTERS.gottz.model)).instantiate(); root.add_child(scene); scenes.append(scene)
		bodies.append(scene.find_children("*", "Skeleton3D", true, false)[0])
	var same: bool = bodies[0].get_bone_count() == 22 and bodies[1].get_bone_count() == 22; var worst := 0.0
	for i in bodies[0].get_bone_count():
		same = same and bodies[0].get_bone_name(i) == bodies[1].get_bone_name(i) and bodies[0].get_bone_parent(i) == bodies[1].get_bone_parent(i)
		var p: Transform3D = bodies[0].get_bone_rest(i); var q: Transform3D = bodies[1].get_bone_rest(i)
		for k in 3: worst = maxf(worst, (p.basis[k] - q.basis[k]).length())
		worst = maxf(worst, (p.origin - q.origin).length())
	check(same and worst == 0.0, "both bodies: 22 bones, same names, order and parents, rest poses differ by %s" % worst)
	var tall := []
	for scene in scenes:
		var box: AABB = scene.find_children("*", "MeshInstance3D", true, false)[0].get_aabb(); tall.append(box.position.y + box.size.y)
		scene.queue_free()
	check(absf(tall[0] - 1.85) < 0.005 and absf(tall[1] - 1.85) < 0.005, "both bodies stand 1.85 m: %.3f, %.3f" % [tall[0], tall[1]])
	await launch("gottz", "teknium")
	var me = arena.fighters[0]
	check(me.costume_id == costume and me.model.scene_file_path == index.costume("gottz", costume).get("model", index.FIGHTERS.gottz.model) and me.skeleton.get_bone_count() == 22, "costume %s wears %s" % [costume, me.model.scene_file_path.get_file()])
	# ---- what lights up: the visor on the Street Rider, the magenta piping on the earlier outfit ----
	await place(me, arena.fighters[1], 4.0, 1); await ticks(30)
	var shader: String = me._trim.shader.resource_path.get_file()
	check(shader == ("visor_glow.gdshader" if rider else "trim_glow.gdshader") and (me._halo != null) == rider and me.glow == (me.AMBER if rider else me.MAGENTA), "costume %s lights %s; effects are %s" % [costume, shader, "amber" if rider else "magenta"])
	var dark := power(me); var halo0: float = me._halo.scale.x if rider else 0.0
	me.marks = 1; await ticks(3); var one := power(me)
	me.marks = 3; await ticks(3); var three := power(me); var halo3: float = me._halo.scale.x if rider else 1.0
	check(dark == 0.0 and one > 0.3 and three > one * 2.5 and (not rider or (me._halo.visible and halo3 > halo0 * 1.3)), "it is brighter for each stored X: %.2f, %.2f, %.2f%s" % [dark, one, three, (", visor light %.2f to %.2f" % [halo0, halo3]) if rider else ""])
	me.marks = 0; await ticks(3)
	await brace(); await ticks(8)
	var guard_low := 9.0; var guard_high := 0.0
	for i in 14:
		await ticks(1); guard_low = minf(guard_low, power(me)); guard_high = maxf(guard_high, power(me))
	check(me.move_name == "Brace" and guard_low > 0.5 and guard_high > guard_low + 0.5, "it pulses while he Braces: %.2f to %.2f" % [guard_low, guard_high])
	await ticks(40)
	check(power(me) == 0.0, "and goes out after the Brace: %.2f" % power(me))
	key(KEY_G, true); await ticks(50)
	var before_full := power(me)
	var peak := 0.0
	for i in 14:
		await ticks(1); peak = maxf(peak, power(me))
	key(KEY_G, false); await ticks(60)
	check(before_full == 0.0 and peak > 2.0, "it flashes when the Haymaker is full: %.2f then %.2f" % [before_full, peak])
	var ground := {"SWAT": [0, 5.0], "STIFF ARM": [1, 11.0], "TIME CHECK": [KEY_W, 9.0], "DOORSTOP": [KEY_S, 8.0]}
	for foe in FOES + ["nous_girl", "gottz"]:
		for face in [1, -1]:
			await launch("gottz", foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			for label in ground:
				await place(a, b, 1.12, face)
				var dir: int = ground[label][0]
				await hit(fwd(face) if dir == 1 else dir); await ticks(36)
				check(a.last_move == label and near(b.damage_percent, ground[label][1]), "%s vs %s face %d dmg %.1f did %s" % [label, foe, face, b.damage_percent, a.last_move])
			# before the string: its headbutt floors Don Piedro, and his floored body shoves an airborne fighter away
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "TRUST FALL" and b.damage_percent > 11 and a.facing == face, "TRUST FALL vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			await place(a, b, 1.12, face)
			for i in 3:
				await hit(0, 2); await ticks(9)
			await ticks(46)
			check(a.last_move == "DOME" and b.damage_percent >= 18.9, "string vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["CANNONBALL", 0, 1.12, 0.8], ["BOTH BOOTS", 1, 1.12, 0.6], ["DEAD WEIGHT", KEY_S, 0.12, 3.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(50)
				check(a.last_move == row[0] and b.damage_percent > 0, "%s vs %s face %d dmg %.1f did %s" % [row[0], foe, face, b.damage_percent, a.last_move])
			await place(a, b, 1.2, face)
			await special_key(0); await ticks(55)
			check(a.last_move == "Haymaker" and near(b.damage_percent, 10.0), "Haymaker tap vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			await place(a, b, 1.8, face)
			await special_key(fwd(face)); await ticks(45)
			check(a.last_move == "Shoulder Check" and near(b.damage_percent, 9.0), "Shoulder Check vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
	await launch("gottz", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for face in [1, -1]:
		# ---- the padding: Brace soaks a hit, keeps him where he is and lights an X ----
		await place(a, b, 4.0, face)
		await brace(); await ticks(5)
		var stood: float = a.global_position.x
		a.receive_hit(10, Vector3(-face, 0.4, 0), 6.0); await ticks(6)
		check(near(a.damage_percent, 5.0) and a.marks == 1 and a.move_name == "Brace" and a.hitstun <= 0 and absf(a.global_position.x - stood) < 0.05 and a._pips[0].visible and not a._pips[1].visible,
			"Brace halves a hit, holds his ground and lights one X: dmg %.1f marks %d move %s moved %.2f" % [a.damage_percent, a.marks, a.move_name, absf(a.global_position.x - stood)])
		for i in 4:
			a.receive_hit(4, Vector3(-face, 0.4, 0), 6.0); await ticks(2)
		check(a.marks == 3 and near(a.damage_percent, 13.0), "four more soaked hits stop at three X: marks %d dmg %.1f" % [a.marks, a.damage_percent])
		await ticks(45)
		check(a.move_name == "" and a.marks == 3, "Brace ends by itself and the X marks stay: %s %d" % [a.move_name, a.marks])
		var was: float = a.damage_percent
		a.receive_hit(8, Vector3(-face, 0.4, 0), 5.0); await ticks(24)
		check(near(a.damage_percent, was + 8.0) and a.marks == 3 and a.move_name == "", "a hit outside Brace does full damage and keeps the X marks: +%.1f marks %d" % [a.damage_percent - was, a.marks])
		await place(a, b, 4.0, face); a.marks = 0
		await brace(); await ticks(36)
		a.receive_hit(10, Vector3(-face, 0.4, 0), 6.0); await ticks(20)
		check(near(a.damage_percent, 10.0) and a.marks == 0, "the end of Brace is open: dmg %.1f marks %d" % [a.damage_percent, a.marks])
		# ---- Haymaker spends them ----
		for row in [[0, 3, 10.0], [1, 3, 14.0], [3, 3, 22.0], [0, 70, 18.0], [3, 70, 30.0]]:
			await place(a, b, 1.2, face); a.marks = row[0]
			await special_key(0, row[1]); await ticks(60)
			check(a.last_move == "Haymaker" and near(b.damage_percent, row[2]) and a.marks == 0, "Haymaker with %d X held %d ticks does %.0f: dmg %.1f, marks left %d" % [row[0], row[1], row[2], b.damage_percent, a.marks])
		await place(a, b, 5.0, face); a.marks = 2
		await special_key(0); await ticks(60)
		check(b.damage_percent == 0 and a.marks == 0 and a.move_name == "", "a missed Haymaker still spends the X marks")
		await place(a, b, 5.0, face)
		key(KEY_G, true); await ticks(30)
		var winding: bool = a.move_name == WIND and a.charging and a.poses.pocket_hold < 0.2
		await ticks(75)
		var swung: bool = a.move_name == "Haymaker"
		key(KEY_G, false); await ticks(50)
		check(winding and swung and a.move_name == "" and not a.charging, "a held Haymaker winds up, lets go by itself and returns control: %s %s %s" % [winding, swung, a.move_name])
		await place(a, b, 5.0, face)
		key(KEY_G, true); await ticks(20)
		a.receive_hit(6, Vector3(-face, 0.4, 0), 5.0); await ticks(3); key(KEY_G, false); await ticks(30)
		check(a.move_name == "" and not a.charging and near(a.damage_percent, 6.0), "a hit during the wind-up stops it: %s charging %s dmg %.1f" % [a.move_name, a.charging, a.damage_percent])
		# ---- Shoulder Check takes one hit on the jacket ----
		await place(a, b, 6.0, face)
		await special_key(fwd(face)); await ticks(4)
		a.receive_hit(10, Vector3(-face, 0.4, 0), 6.0); await ticks(2)
		var kept: bool = a.move_name == "Shoulder Check" and near(a.damage_percent, 5.0) and a.marks == 1
		a.receive_hit(10, Vector3(-face, 0.4, 0), 6.0); await ticks(3)
		check(kept and a.move_name == "" and near(a.damage_percent, 15.0) and a.marks == 1, "Shoulder Check soaks one hit and the second stops him: kept %s dmg %.1f marks %d" % [kept, a.damage_percent, a.marks])
		await place(a, b, 6.0, face); a.marks = 0
		var from: float = a.global_position.x
		await special_key(fwd(face)); await ticks(45)
		var went := absf(a.global_position.x - from)
		check(went > 2.0 and went < 4.2 and a.move_name == "", "Shoulder Check travels %.2f m" % went)
		# ---- the hand in the pocket ----
		await place(a, b, 5.0, face); await ticks(40)
		var idle_hold: float = a.poses.pocket_hold
		var gap_idle: float = a.bone_at("RightHand").distance_to(a.bone_at("Spine"))
		check(idle_hold > 0.99 and gap_idle < 0.34, "idle: near hand in the pocket (hold %.2f, %.2f m from his waist)" % [idle_hold, gap_idle])
		# ---- normals: misses, behind, interruption, running attack ----
		for dir in [0, 1, KEY_W, KEY_S]:
			await place(a, b, 3.4, face)
			await hit(fwd(face) if dir == 1 else dir); await ticks(40)
			check(b.damage_percent == 0, "%s misses at 3.4" % a.last_move)
		await place(a, b, -1.0, face)
		await hit(0); await ticks(30)
		check(b.damage_percent == 0, "SWAT does not hit behind him")
		await place(a, b, 6.0, face)
		for i in 3: await hit(0, 2)
		await ticks(80)
		check(a.last_move == "DOME" and a.move_name == "", "three fast taps on a miss still finish the string")
		await place(a, b, 6.0, face)
		await hit(0, 2); await ticks(40)
		check(a.last_move == "SWAT" and a.attack_cooldown <= 0 and a.move_name == "", "one tap is one swat and returns control")
		await place(a, b, 1.12, face)
		key(KEY_F, true); await ticks(2); key(KEY_F, false)
		a.receive_hit(9, Vector3(-face, 0.4, 0), 6.0); await ticks(12)
		check(a.move_name == "" and b.damage_percent == 0, "a hit interrupts his strike")
		await place(a, b, 5.0, face); key(fwd(face), true)
		for i in 60:
			await ticks(1)
			if absf(a.global_position.x - b.global_position.x) < 2.1: break
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(24)
		check(a.last_move == "BIG BOOT" and near(b.damage_percent, 10.0), "running attack is Big Boot, dmg %.1f did %s" % [b.damage_percent, a.last_move])
		# ---- Dead Weight: he lands sitting and has to get up ----
		await place(a, b, 6.0, face, 3.0)
		await hit(KEY_S)
		var sat := false; var dived := false
		for i in 70:
			await ticks(1)
			dived = dived or (a.move_name == "DEAD WEIGHT" and a.velocity.y < -12.0)
			sat = sat or (a.move_name == "Sit" and a.is_grounded() and a.bone_at("Hips").y - a.global_position.y < 0.45)
		check(dived and sat and a.move_name == "" and a.last_move == "DEAD WEIGHT", "Dead Weight dives, lands sitting and gets up: dived %s sat %s now '%s'" % [dived, sat, a.move_name])
	# a real attack into a real Brace, from another GottZ
	await launch("gottz", "gottz")
	a = arena.fighters[0]; b = arena.fighters[1]
	await place(a, b, 1.12, 1)
	await brace(); await ticks(3)
	b.basic_attack(Vector2.ZERO, false); await ticks(24)
	check(near(a.damage_percent, 2.5) and a.marks == 1 and a.hitstun <= 0, "a real Swat into Brace: dmg %.1f marks %d" % [a.damage_percent, a.marks])
	# a heavy man is harder to launch
	await launch("gottz", "teknium")
	a = arena.fighters[0]; b = arena.fighters[1]
	await place(a, b, 5.0, 1)
	a.receive_hit(10, Vector3(-1, 0.4, 0), 6.0); b.receive_hit(10, Vector3(1, 0.4, 0), 6.0)
	check(a.velocity.length() < b.velocity.length() * 0.95 and a.velocity.length() > b.velocity.length() * 0.7, "the same hit launches him slower: %.2f against %.2f" % [a.velocity.length(), b.velocity.length()])
	await ticks(40)
	# recovery
	await place(a, b, 6.0, 1)
	a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	var low: float = a.global_position.y; var top := low
	await special_key(KEY_W)
	for i in 40:
		await ticks(1); top = maxf(top, a.global_position.y)
	check(top - low > 2.3 and top - low < 4.0, "Rising Knee rises %.2f m" % (top - low))
	await place(a, b, 6.0, 1); a.global_position.y = 6.0; await ticks(2)
	await special_key(KEY_W); await ticks(42)
	var clock_move: String = a.move_name
	await special_key(KEY_W); await ticks(3)
	check(clock_move == "" and a.move_name == "" and a.recovery_spent, "one Rising Knee per airtime")
	await place(a, b, 1.12, 1); await special_key(KEY_W); await ticks(45)
	check(near(b.damage_percent, 13.0), "Rising Knee catches a close opponent three times, dmg %.1f" % b.damage_percent)
	# up air, planted feet, cleanup
	await place(a, b, 6.0, 1); b.set_physics_process(false)
	a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.9, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 30:
		if i == 3: key(KEY_W, false); key(KEY_F, false)
		b.global_position = a.global_position + Vector3(0.1, 1.9, 0); await ticks(1)
	b.set_physics_process(true)
	check(a.last_move == "HEADER" and near(b.damage_percent, 9.0), "HEADER overhead, dmg %.1f" % b.damage_percent)
	await place(a, b, 5, 1); await ticks(30)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
	check(drift < 0.012 and sink > 0.07, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	await ticks(60)
	check(a.fx.active_count() == 0, "effects clean themselves up: %d" % a.fx.active_count())
	a.marks = 3; a.lose_stock(); await ticks(2)
	check(a.marks == 0 and not a._pips[0].visible, "losing a stock clears the X marks")
	await launch("gottz", "teknium", "bot")
	a = arena.fighters[0]; b = arena.fighters[1]
	a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
	var used := {}; var dealt := 0.0; var before := 0.0
	for i in 3600:
		await ticks(1); used[a.last_move] = true
		dealt += maxf(0.0, b.damage_percent - before); before = b.damage_percent
		if b.damage_percent > 60 or i % 900 == 899:
			a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true); before = 0.0
	used.erase("")
	check(dealt > 10, "CPU lands hits: %.1f with %s" % [dealt, used.keys()])
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("GOTTZ_KIT_COMPLETE costume=%s checks=%d failures=%d" % [costume, checks, failures])
	quit(1 if failures else 0)
