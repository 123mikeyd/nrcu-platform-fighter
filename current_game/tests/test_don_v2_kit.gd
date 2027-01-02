extends "res://tests/newcomer_kit_base.gd"
# New Don Piedro through real keys in real matches: every normal on both sides against every fighter, the RKO on
# every fighter, the POWER LEVEL rules, each special, recovery limits, cleanup and the CPU.
# Optional: -- <foe id> ...   to run the per-fighter part against a few fighters only.
const ME := "don_v2"
func roster() -> Array:
	var ids: Array = FOES.duplicate()
	for id in ["bobo"] + load("res://newcomers/index.gd").ready_ids():
		if not id in ids: ids.append(id)
	return ids
func hold_power(ticks_held: int) -> void:      # hold down + G
	key(KEY_S, true); key(KEY_G, true); await ticks(ticks_held); key(KEY_G, false); key(KEY_S, false)
func upright(b) -> bool:
	return b._visual_root.transform.basis.y.normalized().dot(Vector3.UP) > 0.999 and b._visual_root.position.length() < 0.05      # whichever way it faces
func drawn_at(b) -> float:      # where the body that can be hit is, measured from where the fighter is
	var lo := 1.0e9; var hi := -1.0e9
	for shape in b.get_hurtbox_shapes():
		if shape is CollisionShape3D and not shape.disabled:
			lo = minf(lo, shape.global_position.x - b.global_position.x); hi = maxf(hi, shape.global_position.x - b.global_position.x)
	return (lo + hi) * 0.5 if hi >= lo else 0.0
func floor_at(a, x: float) -> bool:
	var from := Vector3(x, a.global_position.y + 0.5, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.5, a.collision_mask)
	var skip: Array[RID] = []
	for f in arena.fighters: skip.append(f.get_rid())
	ray.exclude = skip
	return not a.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func shots(a) -> int:
	var n := 0
	for p in get_nodes_in_group("projectiles"):
		if p.source == a and not p.is_queued_for_deletion(): n += 1
	return n
func run() -> void:
	var only := OS.get_cmdline_user_args()
	var foes: Array = roster() if only.is_empty() else Array(only)
	var ground := {"CHEST CHOP": [0, 3.0], "KI PALM": [1, 9.0], "HEADBUTT": [KEY_W, 10.0], "WOO CHOP": [KEY_S, 7.0]}
	for foe in foes:
		for face in [1, -1]:
			await launch(ME, foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			for label in ground:
				await place(a, b, 1.12, face)
				var dir: int = ground[label][0]
				await hit(fwd(face) if dir == 1 else dir); await ticks(34)
				check(a.last_move == label and near(b.damage_percent, ground[label][1]), "%s vs %s face %d dmg %.1f did %s" % [label, foe, face, b.damage_percent, a.last_move])
			# F held: the chops keep coming and end on the big one
			await place(a, b, 1.12, face)
			key(KEY_F, true); await ticks(80); key(KEY_F, false); await ticks(30)
			check(a.last_move == "BIG CHOP" and b.damage_percent >= 14.9 and a.ki > 0.2, "held chops vs %s face %d dmg %.1f, ki %.2f, ended on %s" % [foe, face, b.damage_percent, a.ki, a.last_move])
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "HIP ATTACK" and near(b.damage_percent, 11.0) and a.facing == face, "HIP ATTACK vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["SINGLE HURRICANE", 0, 1.12, 0.8, 7.0], ["DOUBLE AXE HANDLE", 1, 1.12, 0.7, 11.0], ["DIVING ELBOW", KEY_S, 0.12, 3.0, 11.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(50)
				check(a.last_move == row[0] and near(b.damage_percent, row[4]), "%s vs %s face %d dmg %.1f did %s" % [row[0], foe, face, b.damage_percent, a.last_move])
			# the RKO: one version, every fighter, both sides, started on the ground and in the air
			for high in [0.0, 1.6]:
				await place(a, b, 1.5, face, high)
				var stood := absf(drawn_at(b))
				await special_key(fwd(face))
				var caught := false; var turned := 0.0
				for i in 80:
					await ticks(1)
					if is_instance_valid(b.caught_by): caught = true; turned = maxf(turned, b._visual_root.global_transform.basis.y.normalized().angle_to(Vector3.UP))
				for i in 240:      # let the victim's own launch reaction finish before looking at how it stands
					if b.hitstun <= 0.0 and b.is_grounded() and b.grab_immunity <= 0.0 and i >= 45: break      # a freed victim cannot be grabbed again for a second
					await ticks(1)
				await ticks(12)
				var moved := absf(absf(drawn_at(b)) - stood)
				check(a.last_move == "RKO" and caught and near(b.damage_percent, 14.0) and turned > 1.2 and a.move_name == "" and a.hold == null and not is_instance_valid(b.caught_by) and upright(b) and moved < 0.35,
					"RKO %s vs %s face %d: held %s, turned %.2f rad, dmg %.1f, victim free and upright %s, its body left %.2f m from where it stands" % ["from the air" if high > 0 else "on the ground", foe, face, caught, turned, b.damage_percent, upright(b), moved])
			await place(a, b, 3.0, face)
			await special_key(0); await ticks(60)
			check(a.last_move == "Spirit Bomb" and near(b.damage_percent, 6.0), "Spirit Bomb, empty bar, vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
	await launch(ME, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var v: Dictionary = a.kit
	for face in [1, -1]:
		# ---- chops ----
		await place(a, b, 1.12, face)
		await hit(0, 2); await ticks(40)
		check(a.last_move == "CHEST CHOP" and near(b.damage_percent, 3.0) and near(a.ki, 0.06) and a.move_name == "" and a.attack_cooldown <= 0, "one tap is one chop, gives the bar 0.06 and returns control: dmg %.1f ki %.2f" % [b.damage_percent, a.ki])
		await place(a, b, 5.0, face)
		await hit(0, 2); await ticks(40)
		check(near(a.ki, 0.0), "a chop that misses adds nothing: ki %.2f" % a.ki)
		await place(a, b, 5.0, face)
		var names := []
		key(KEY_F, true)
		for i in 110:
			await ticks(1)
			if a.move_name != "" and (names.is_empty() or names[-1] != a.move_name): names.append(a.move_name)
		key(KEY_F, false); await ticks(20)
		check(names == ["CHEST CHOP", "CROSS CHOP", "CHEST CHOP", "CROSS CHOP", "BIG CHOP"], "F held chains without a fresh press and stops after the big chop: %s" % [names])
		await place(a, b, 5.0, face)
		for i in 3:
			await hit(0, 2); await ticks(8)
		await ticks(40)
		check(a.last_move == "CHEST CHOP" and a.chop_count == 3, "three presses are three chops: %d, last %s" % [a.chop_count, a.last_move])
		# ---- Ki Palm ----
		await place(a, b, 1.9, face)
		await hit(fwd(face)); await ticks(36)
		check(a.last_move == "KI PALM" and near(b.damage_percent, 9.0) and near(a.ki, 0.08), "Ki Palm reaches 1.9 m and gives the bar 0.08: dmg %.1f ki %.2f" % [b.damage_percent, a.ki])
		await place(a, b, 3.4, face)
		await hit(fwd(face)); await ticks(36)
		check(b.damage_percent == 0 and near(a.ki, 0.0), "Ki Palm misses at 3.4 and adds nothing")
		# ---- Lariat: running, both sides ----
		await place(a, b, 5.0, face); key(fwd(face), true)
		for i in 60:
			await ticks(1)
			if absf(a.global_position.x - b.global_position.x) < 2.0: break
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(24)
		check(a.last_move == "LARIAT" and near(b.damage_percent, 10.0), "running attack is the Lariat, dmg %.1f did %s" % [b.damage_percent, a.last_move])
		await place(a, b, 6.0, face); b.set_physics_process(false)      # someone close behind him, kept there while he runs
		key(fwd(face), true)
		for i in 40:
			if i == 8: key(KEY_F, true)
			if i == 11: key(KEY_F, false)
			b.global_position = a.global_position - Vector3(face * 1.3, 0, 0); await ticks(1)
		key(fwd(face), false); b.set_physics_process(true); await ticks(20)
		check(a.last_move == "LARIAT" and near(b.damage_percent, 10.0), "the Lariat also hits someone behind him, dmg %.1f did %s" % [b.damage_percent, a.last_move])
		# ---- POWER LEVEL: sizes at empty, half and full, by real keys ----
		for row in [[0, 0.0], [int(round((float(v.ki.fill_delay) + 0.5 * float(v.ki.fill_time)) * 60.0)), 0.5], [170, 1.0]]:
			await place(a, b, 3.2, face)
			if row[0] > 0: await hold_power(row[0])
			await ticks(20)
			var bar: float = a.ki
			var bar_drawn: float = float(a._eye.get_shader_parameter("charge"))
			await special_key(0)
			var size := 0.0
			for i in 90:
				await ticks(1)
				for p in get_nodes_in_group("projectiles"):
					if p.source == a: size = maxf(size, p.radius)
			var want := lerpf(float(v.spirit_bomb.damage[0]), float(v.spirit_bomb.damage[1]), bar)
			check(absf(bar - row[1]) < 0.03 and absf(bar_drawn - maxf(bar, 0.001)) < 0.01 and absf(b.damage_percent - want) < 0.06 and a.ki == 0.0,
				"Spirit Bomb at bar %.2f (asked %.1f, drawn %.2f): radius %.2f m, dmg %.1f (want %.1f), bar after %.2f" % [bar, row[1], bar_drawn, size, b.damage_percent, want, a.ki])
		for row in [[0, 0.0], [int(round((float(v.ki.fill_delay) + 0.5 * float(v.ki.fill_time)) * 60.0)), 0.5], [170, 1.0]]:
			await place(a, b, 3.3, face)
			if row[0] > 0: await hold_power(row[0])
			await ticks(20)
			var bar: float = a.ki
			a.global_position.y += 1.5; a.velocity = Vector3.ZERO; await ticks(2)
			await special_key(0); await ticks(70)
			var want := lerpf(float(v.final_flash.damage[0]), float(v.final_flash.damage[1]), bar)
			check(a.last_move == "Final Flash" and absf(bar - row[1]) < 0.03 and absf(b.damage_percent - want) < 0.06 and a.ki == 0.0,
				"Final Flash at bar %.2f: dmg %.1f (want %.1f), bar after %.2f" % [bar, b.damage_percent, want, a.ki])
		# ---- the bar cannot be kept full for free ----
		await place(a, b, 6.0, face)
		var began := Time.get_ticks_msec(); var took := 0
		key(KEY_S, true); key(KEY_G, true)
		for i in 240:
			await ticks(1); took += 1
			if a.ki >= 1.0: break
		key(KEY_G, false); key(KEY_S, false); await ticks(30)
		check(a.ki >= 1.0 and took >= 130, "an empty bar takes %.2f s of holding still to fill" % (took / 60.0))
		await special_key(0); await ticks(50)
		check(a.ki == 0.0 and float(a._eye.get_shader_parameter("charge")) < 0.01, "firing at full empties the bar even on a miss: %.2f" % a.ki)
		for i in 20:
			await hold_power(3); await ticks(22)
		check(a.ki < 0.02, "twenty quick taps of down+G fill nothing: bar %.2f" % a.ki)
		await ticks(30)
		# ---- Power Up is open: any hit stops it, and the bar keeps what it had ----
		await place(a, b, 6.0, face)
		key(KEY_S, true); key(KEY_G, true); await ticks(50)
		var filling: bool = a.move_name == "Power Up"
		a.hit_source = b
		a.receive_contact_hit(3.0, Vector3(-face, 0.2, 0), 1.0, a.global_position + Vector3(0, 1.0, 0), "body")
		await ticks(2)
		var kept: float = a.ki
		await ticks(50)
		key(KEY_G, false); key(KEY_S, false)
		check(filling and kept > 0.2 and a.ki == kept and a.move_name == "" and a.damage_percent > 0, "a hit stops Power Up and the bar keeps %.2f (now %.2f, move '%s')" % [kept, a.ki, a.move_name])
		# ---- the commit point of Spirit Bomb: before the throw the bar is kept, after it the bar is spent ----
		for row in [[10, true], [19, false]]:
			await place(a, b, 6.0, face)
			a.ki = 0.6
			await special_key(0, 2); await ticks(row[0] - 2)
			a.hit_source = b
			a.receive_contact_hit(3.0, Vector3(-face, 0.2, 0), 1.0, a.global_position + Vector3(0, 1.0, 0), "body")
			await ticks(3)
			var thrown := shots(a)
			check((row[1] and a.ki == 0.6 and thrown == 0 and not a._orb.visible) or (not row[1] and a.ki == 0.0 and thrown == 1),
				"hit %d ticks into Spirit Bomb: bar %.2f, orbs in flight %d" % [row[0], a.ki, thrown])
			await ticks(120)
		# ---- the RKO ----
		await place(a, b, 6.0, face)
		await special_key(fwd(face))
		var busy := 0; var low := 9.0
		for i in 120:
			await ticks(1)
			if a.move_name != "": busy = i + 1
			low = minf(low, a.bone_at("Head").y - a.global_position.y)
		check(a.last_move == "RKO" and busy <= 62 and b.damage_percent == 0 and a.facing == face, "an RKO that misses has him free again after %.2f s (head down to %.2f m)" % [busy / 60.0, low])
		await place(a, b, 3.3, face)
		await special_key(fwd(face)); await ticks(80)
		check(b.damage_percent == 0, "the RKO does not reach 3.3 m")
		await place(a, b, 2.4, face)
		await special_key(fwd(face)); await ticks(80)
		check(near(b.damage_percent, 14.0), "the RKO leaps to 2.4 m, dmg %.1f" % b.damage_percent)
		await place(a, b, -1.3, face)
		await special_key(fwd(face)); await ticks(80)
		check(b.damage_percent == 0, "the RKO does not catch someone behind him")
		# Don is hit while he has the head: the victim is let go, unhurt and upright
		await place(a, b, 1.5, face)
		await special_key(fwd(face))
		var had := false
		for i in 40:
			await ticks(1)
			if a.hold != null:
				had = true
				a.receive_hit(5.0, Vector3(-face, 0.4, 0), 3.0)
				break
		await ticks(30)
		check(had and a.hold == null and not is_instance_valid(b.caught_by) and b.damage_percent == 0 and upright(b) and b.grab_immunity > 0, "hitting Don out of the RKO frees the victim unhurt")
		# the victim is hit by someone else while held: the hold lets go
		await place(a, b, 1.5, face)
		await special_key(fwd(face))
		had = false
		for i in 40:
			await ticks(1)
			if a.hold != null:
				had = true
				b.receive_hit(4.0, Vector3(face, 0.4, 0), 3.0)
				break
		await ticks(40)
		check(had and a.hold == null and not is_instance_valid(b.caught_by) and near(b.damage_percent, 4.0) and upright(b), "a hit on the held victim ends the hold: dmg %.1f" % b.damage_percent)
		# at a ledge: he does not leap off, and the victim is not dragged off
		var edge := 0.0
		while floor_at(a, face * (edge + 0.25)) and edge < 30.0: edge += 0.25
		await place(a, b, 1.3, face)
		a.global_position.x = face * (edge - 1.9); b.global_position.x = face * (edge - 0.6); await ticks(2)
		await special_key(fwd(face))
		var out := 0.0
		for i in 80:
			await ticks(1)
			out = maxf(out, a.global_position.x * face - edge)
		check(near(b.damage_percent, 14.0) and out < 0.05 and a.is_grounded(), "RKO at the ledge (%.1f m): dmg %.1f, Don went %.2f m past it" % [edge, b.damage_percent, out])
		await place(a, b, 6.0, face)
		a.global_position.x = face * (edge - 0.8); await ticks(2)
		await special_key(fwd(face)); await ticks(80)
		check(a.is_grounded() and a.global_position.x * face < edge + 0.05, "a missed RKO at the ledge stays on the stage: %.2f m from it" % (edge - a.global_position.x * face))
		# one air RKO per airtime
		await place(a, b, 6.0, face); a.global_position = Vector3(face * (edge + 6.0), 13.0, 0); await ticks(2)      # out over the pit: room to fall
		await special_key(fwd(face)); await ticks(86)      # in the air he keeps the hook out 0.35 s longer
		var again: String = a.move_name
		await special_key(fwd(face)); await ticks(3)
		check(again == "" and a.move_name == "" and not a.is_grounded(), "one RKO per airtime")
		# ---- Blast Off ----
		await place(a, b, 6.0, face)
		a.global_position = Vector3(-3 * face, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
		var from_y: float = a.global_position.y; var top := from_y
		await special_key(KEY_W)
		for i in 50:
			await ticks(1); top = maxf(top, a.global_position.y)
		check(a.last_move == "Blast Off" and top - from_y > 2.8 and top - from_y < 5.0, "Blast Off rises %.2f m" % (top - from_y))
		await place(a, b, 6.0, face); a.global_position.y = 6.0; await ticks(2)
		await special_key(KEY_W); await ticks(42)
		var mid: String = a.move_name
		await special_key(KEY_W); await ticks(3)
		check(mid == "" and a.move_name == "" and a.recovery_spent, "one Blast Off per airtime")
		await place(a, b, 1.12, face); await special_key(KEY_W); await ticks(45)
		check(near(b.damage_percent, 6.0), "Blast Off takes a close opponent up with it, dmg %.1f" % b.damage_percent)
		# one Final Flash per airtime
		await place(a, b, 6.0, face); a.global_position.y = 7.0; await ticks(2)
		await special_key(0); await ticks(45)
		var first: String = a.last_move; a.last_move = ""
		await special_key(0); await ticks(5)
		check(first == "Final Flash" and a.move_name == "" and a.last_move == "", "one Final Flash per airtime")
		await ticks(60)
		# ---- Press: someone overhead ----
		for row in [[2.2, 9.0], [3.6, 0.0]]:
			await place(a, b, 6.0, face); b.set_physics_process(false)
			a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = a.global_position + Vector3(0.1, row[0], 0); await ticks(2)
			key(KEY_W, true); key(KEY_F, true)
			for i in 30:
				if i == 3: key(KEY_W, false); key(KEY_F, false)
				b.global_position = a.global_position + Vector3(0.1, row[0], 0); await ticks(1)
			b.set_physics_process(true)
			check(a.last_move == "PRESS" and near(b.damage_percent, row[1]), "PRESS, feet %.1f m above his: dmg %.1f" % [row[0], b.damage_percent])
		# ---- being hit ends his move; the bar survives ----
		await place(a, b, 1.12, face); a.ki = 0.7
		key(KEY_F, true); await ticks(2); key(KEY_F, false)
		a.receive_hit(9, Vector3(-face, 0.4, 0), 6.0); await ticks(14)
		check(a.move_name == "" and b.damage_percent == 0 and a.ki == 0.7, "a hit interrupts his chop and the bar survives: %.2f" % a.ki)
	# ---- planted feet, cleanup, stock loss ----
	await place(a, b, 5, 1); await ticks(40)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
	check(drift < 0.012 and sink > 0.07, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	await ticks(90)
	check(a.fx.active_count() == 0 and shots(a) == 0 and not a._orb.visible and not a._beam.visible, "effects clean themselves up: %d live" % a.fx.active_count())
	a.ki = 1.0; a.lose_stock(); await ticks(2)
	check(a.ki == 0.0, "losing a stock empties the bar")
	# ---- the CPU can use him ----
	await launch(ME, "teknium", "bot")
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
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("DON_V2_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
