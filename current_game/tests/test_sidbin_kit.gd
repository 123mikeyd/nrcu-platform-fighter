extends "res://tests/newcomer_kit_base.gd"
# Sidbin through real keys in real matches: every normal on both sides against every roster member,
# Blind Side on fronts and backs, the lens cue, Glint's dazzle, About Face on everyone from both
# sides, Slip Past and Smoke Drift (near a ledge too), recovery limits, cleanup and the CPU.
# Optional: -- <foe id> [<foe id> ...] runs the per-opponent part against those only.
const G60 := 1.0 / 60.0
var report := []          # lines for the log that are measurements, not checks

func boxes(f) -> Vector3:      # middle of the hit areas, measured from the fighter's own position
	var sum := Vector3.ZERO; var n := 0
	for shape in f.get_hurtbox_shapes():
		if shape is CollisionShape3D and not shape.disabled: sum += shape.global_position - f.global_position; n += 1
	return sum / maxf(n, 1)

func up_axis(f) -> float:      # 1 when the drawn body stands upright
	return (f._visual_root.global_basis.orthonormalized() * Vector3.UP).y

func p2(code: Key, hold := 3) -> void:
	key(code, true); await ticks(hold); key(code, false)

func about_face() -> void:
	await special_key(KEY_S); await ticks(14)

func set_back(b, face: int) -> void:      # the opponent turns its back on him
	b.facing = face
	await ticks(2)

func floor_at(a, x: float) -> bool:
	var from := Vector3(x, 0.6, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.2, a.collision_mask)
	var skip: Array[RID] = []
	for f in arena.fighters: skip.append(f.get_rid())
	ray.exclude = skip
	return not a.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func run() -> void:
	var ground := {"BRUSH OFF": [0, 3.0], "ALLEY BOOT": [1, 9.0], "COLLAR UP": [KEY_W, 8.0], "LOOSE CHAIN": [KEY_S, 6.0]}
	var roster: Array = Array(load("res://scripts/release_scope.gd").PLAYABLE)
	var only := OS.get_cmdline_user_args()
	var foes: Array = Array(only) if not only.is_empty() else roster
	for foe in foes:
		for face in [1, -1]:
			await launch("sidbin", foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			var tag := "vs %s face %d" % [foe, face]
			# ---- every ground normal on their front ----
			for label in ground:
				await place(a, b, 1.12, face)
				var dir: int = ground[label][0]
				await hit(fwd(face) if dir == 1 else dir); await ticks(34)
				check(a.last_move == label and near(b.damage_percent, ground[label][1]), "%s %s dmg %.1f did %s" % [label, tag, b.damage_percent, a.last_move])
			await place(a, b, 1.12, face)
			for i in 2:
				await hit(0, 2); await ticks(9)
			await ticks(44)
			check(a.last_move == "COAT SNAP" and near(b.damage_percent, 9.0), "two-hit string %s dmg %.1f did %s" % [tag, b.damage_percent, a.last_move])
			# ---- air normals ----
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "OVER THE SHOULDER" and b.damage_percent > 9 and a.facing == face, "OVER THE SHOULDER %s dmg %.1f did %s" % [tag, b.damage_percent, a.last_move])
			for row in [["SWIRL", 0, 1.12, 0.8], ["HEEL DOWN", 1, 1.12, 0.7], ["LOOKING DOWN", KEY_S, 0.12, 3.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(45)
				check(a.last_move == row[0] and b.damage_percent > 0, "%s %s dmg %.1f" % [row[0], tag, b.damage_percent])
			await place(a, b, 6.0, face); b.set_physics_process(false)
			var top: float = a._top_of(b)
			a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; await ticks(2)
			key(KEY_W, true); key(KEY_F, true)
			for i in 30:
				if i == 3: key(KEY_W, false); key(KEY_F, false)
				b.global_position = a.global_position + Vector3(0.1, 1.85, 0); await ticks(1)
			b.set_physics_process(true)
			check(a.last_move == "LOOKING UP" and b.damage_percent > 7.9, "LOOKING UP overhead %s dmg %.1f (their height %.2f)" % [tag, b.damage_percent, top])
			# ---- Blind Side: the same kick on their front and on their back ----
			var launch_speed := [0.0, 0.0, 0.0, 0.0]; var dealt := [0.0, 0.0, 0.0, 0.0]
			for turn in 4:      # front and back at 0 %, then front and back at 60 %
				await place(a, b, 1.12, face)
				if turn % 2 == 1: await set_back(b, face)
				var from_pct := 0.0 if turn < 2 else 60.0
				b.damage_percent = from_pct
				var marks: int = a.blind_hits
				if foe == "emo" and from_pct == 60.0:
					# Setting 60% starts Zilla's growth on the next tick. Keep the
					# immediate kick as a guard check, then retry on the settled body.
					await hit(fwd(face))
					check(b.grow_clock >= 0.0 and a.move_name == "ALLEY BOOT", "ALLEY BOOT starts during growth %s turn %d" % [tag, turn])
					for i in 40:
						if b.grow_clock < 0.0 and a.move_name == "" and a.attack_cooldown <= 0.0: break
						await ticks(1)
					check(b.damage_percent == from_pct and b.hitstun <= 0.0 and a.blind_hits == marks, "growth guards the first kick %s turn %d" % [tag, turn])
					check(b.grow_clock < 0.0 and b.stage == 2 and near(b.size, 1.5) and a.move_name == "" and a.attack_cooldown <= 0.0, "grown and ready for retry %s turn %d" % [tag, turn])
				await hit(fwd(face))
				for i in 34:
					await ticks(1)
					if b.hitstun > 0: launch_speed[turn] = maxf(launch_speed[turn], b.velocity.length())
				dealt[turn] = b.damage_percent - from_pct
				check(a.blind_hits - marks == turn % 2, "ALLEY BOOT on their %s at %d%% %s: Blind Side hits %d" % ["back" if turn % 2 else "front", from_pct, tag, a.blind_hits - marks])
			var ratio: float = launch_speed[3] / maxf(launch_speed[2], 0.01)
			check(near(dealt[0], 9.0) and near(dealt[1], 12.6) and near(dealt[2], 9.0) and near(dealt[3], 12.6) and launch_speed[1] > launch_speed[0] * 1.1 and ratio > 1.25 and ratio < 1.6,
				"Blind Side %s: front %.1f back %.1f damage; launch at 0%% %.2f then %.2f m/s (x%.2f, the game caps low launches at 9), at 60%% %.2f then %.2f m/s (x%.2f)" % [tag, dealt[0], dealt[1], launch_speed[0], launch_speed[1], launch_speed[1] / maxf(launch_speed[0], 0.01), launch_speed[2], launch_speed[3], ratio])
			# ---- specials ----
			await place(a, b, 3.0, face)
			await special_key(0); await ticks(14)
			var dazzle_seen: bool = a.dazzled.has(b)
			await ticks(40)
			check(a.last_move == "Glint" and near(b.damage_percent, 3.0) and dazzle_seen, "Glint %s dmg %.1f dazzled %s" % [tag, b.damage_percent, dazzle_seen])
			await place(a, b, 1.6, face)
			await special_key(fwd(face)); await ticks(50)
			check(a.last_move == "Smoke Drift" and near(b.damage_percent, 8.4) and (a.global_position.x - b.global_position.x) * face > 0.3, "Smoke Drift %s ends %.2f m behind them, dmg %.1f" % [tag, (a.global_position.x - b.global_position.x) * face, b.damage_percent])
			await place(a, b, 5.0, face); key(fwd(face), true)
			for i in 60:
				await ticks(1)
				if absf(a.global_position.x - b.global_position.x) < 2.1: break
			key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(34)
			check(a.last_move == "SLIP PAST" and near(b.damage_percent, 7.0) and (a.global_position.x - b.global_position.x) * face > 0.3, "SLIP PAST %s ends %.2f m behind them, dmg %.1f did %s" % [tag, (a.global_position.x - b.global_position.x) * face, b.damage_percent, a.last_move])
			await place(a, b, 1.12, face); await special_key(KEY_W); await ticks(45)
			check(a.last_move == "Updraft" and b.damage_percent > 10.9 and b.damage_percent < 16.0, "Updraft %s catches a close opponent, dmg %.1f" % [tag, b.damage_percent])
			# ---- About Face from the front: they end up with their back to him ----
			await place(a, b, 1.12, face); await ticks(20)
			var box_before := boxes(b); var up_before := up_axis(b)
			await about_face()
			var flipped: bool = b.facing == face
			var stumbled: bool = b.hitstun > 0.0
			check(a.last_move == "About Face" and flipped and stumbled and b.damage_percent > 0.0 and b.damage_percent <= 1.5 and a.face_wait > 2.0, "About Face front %s: facing %d -> %d, stumbling %s, dmg %.1f" % [tag, -face, b.facing, stumbled, b.damage_percent])
			var held := true
			for i in 50:
				await ticks(1)
				if b.facing != face: held = false
			check(held and b.hitstun <= 0.0 and a.turned.is_empty(), "About Face front %s: still turned after the stumble, nothing held" % tag)
			var box_turned := boxes(b)
			var hurt_before: float = a.damage_percent
			key(KEY_COMMA, true)
			var kept := true
			for i in 50:
				if i == 3: key(KEY_COMMA, false)
				await ticks(1)
				if b.facing != face: kept = false
			var away_damage: float = a.damage_percent - hurt_before
			check(kept, "About Face front %s: their next attack goes the new way (hit him for %.1f)" % [tag, away_damage])
			# the same fighter turning by itself, for comparison
			await ticks(20)
			key(KEY_RIGHT if face == 1 else KEY_LEFT, true); await ticks(5); key(KEY_RIGHT if face == 1 else KEY_LEFT, false); await ticks(45)
			var box_own := boxes(b)
			check(absf(box_turned.x - box_own.x) < 0.22 and absf(box_turned.y - box_own.y) < 0.22 and absf(box_turned.x + box_before.x) < 0.30 and absf(box_turned.y - box_before.y) < 0.25 and up_axis(b) > 0.95 and up_before > 0.95,
				"About Face front %s: body and hit areas sit as when it turns by itself: turned (%.2f, %.2f) own (%.2f, %.2f) before (%.2f, %.2f)" % [tag, box_turned.x, box_turned.y, box_own.x, box_own.y, box_before.x, box_before.y])
			# ---- About Face from behind: they end up facing him ----
			await place(a, b, 1.12, face); await set_back(b, face); await ticks(10)
			await about_face()
			check(b.facing == -face and b.hitstun > 0.0, "About Face back %s: facing %d -> %d" % [tag, face, b.facing])
			await ticks(50)
			hurt_before = a.damage_percent
			key(KEY_COMMA, true)
			kept = true
			for i in 50:
				if i == 3: key(KEY_COMMA, false)
				await ticks(1)
				if b.facing != -face: kept = false
			check(kept and b.facing == -face, "About Face back %s: their next attack goes at him (hit him for %.1f, turned away it was %.1f)" % [tag, a.damage_percent - hurt_before, away_damage])
			# ---- About Face, then the boot on their back before the stumble ends ----
			await place(a, b, 1.12, face); await ticks(28)
			var marks_before: int = a.blind_hits
			await special_key(KEY_S); await ticks(25)
			await hit(fwd(face))
			var stumble_left := -1.0; var seen: float = b.damage_percent
			for i in 40:
				var st: float = b.hitstun
				await ticks(1)
				if b.damage_percent > seen + 0.5 and stumble_left < 0.0: stumble_left = st
				seen = b.damage_percent
			check(a.last_move == "ALLEY BOOT" and near(b.damage_percent, 13.6) and a.blind_hits - marks_before == 1 and stumble_left > 0.0, "About Face then ALLEY BOOT %s: dmg %.1f, Blind Side, %.2f s of stumble left when it landed" % [tag, b.damage_percent, stumble_left])
			await ticks(170)
			# ---- a turned fighter that is hit, launched or loses a stock ----
			await place(a, b, 1.12, face); await ticks(6)
			await about_face()
			b.hit_source = a; b.damage_percent = 90.0
			b.receive_contact_hit(14.0, Vector3(face * 0.4, 1, 0), 5.5, b.global_position + Vector3(0, 1.0, 0), "body")
			await ticks(2)
			var cleared: bool = a.turned.is_empty()
			await ticks(150)
			# The launch takes Zilla from his small reference body to 104% (double size).
			# Compare the same body landmark at its new scale, with the same world-space tolerance.
			var expected_y := box_before.y
			if foe == "emo":
				check(b.stage == 3 and b.grow_clock < 0.0 and near(b.size, 2.0), "Zilla fully grown after launch %s" % tag)
				expected_y *= 2.0
			check(cleared and a.turned.is_empty() and up_axis(b) > 0.95 and absf(boxes(b).y - expected_y) < 0.35, "About Face %s: launched while turned, nothing left behind (up %.2f, height %.2f expected %.2f)" % [tag, up_axis(b), boxes(b).y, expected_y])
			await place(a, b, 1.12, face); await ticks(6)
			await about_face()
			b.lose_stock(); await ticks(4)
			check(a.turned.is_empty() and a.dazzled.is_empty(), "About Face %s: stock lost while turned, nothing left behind" % tag)
	# ================= the rules, against one opponent =================
	await launch("sidbin", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for face in [1, -1]:
		# the lens cue
		await place(a, b, 1.3, face); await set_back(b, face); await ticks(20)
		var on_behind: float = a.lens_on; var shown: bool = a._lens_root.visible
		await place(a, b, 1.3, face); await ticks(20)
		var on_front: float = a.lens_on
		await place(a, b, 4.2, face); await set_back(b, face); await ticks(20)
		check(on_behind > 0.95 and shown and on_front < 0.05 and a.lens_on < 0.05 and not a._lens_root.visible, "lens cue face %d: behind and close %.2f, in front %.2f, behind but far %.2f" % [face, on_behind, on_front, a.lens_on])
		# Glint: facing him dazzles; back to him only hurts (with the Blind Side bonus)
		for turn in 2:
			await place(a, b, 3.0, face)
			if turn == 1: await set_back(b, face)
			await special_key(0)
			var stun := 0; var acted := false
			var started := false
			for i in 70:
				await ticks(1)
				if b.hitstun > 0.0: stun += 1; started = true
				if started and i == 20: key(KEY_COMMA, true)
				if started and i == 23: key(KEY_COMMA, false)
				if started and i < 40 and b.attack_cooldown > 0.0: acted = true
			if turn == 0: check(near(b.damage_percent, 3.0) and stun >= 32 and stun <= 42 and not acted, "Glint on a facing opponent face %d: dmg %.1f, dazzled %d ticks (%.2f s), could not attack" % [face, b.damage_percent, stun, stun * G60])
			else: check(near(b.damage_percent, 4.2) and stun < 30 and a.dazzled.is_empty(), "Glint on a turned back face %d: dmg %.1f, no dazzle (reeling %d ticks)" % [face, b.damage_percent, stun])
		await place(a, b, 4.9, face); await special_key(0); await ticks(40)
		var far: float = b.damage_percent
		await place(a, b, 4.0, face); await special_key(0); await ticks(40)
		check(far == 0 and near(b.damage_percent, 3.0), "Glint reaches 4.0 m (dmg %.1f) and misses at 4.9 m (dmg %.1f)" % [b.damage_percent, far])
		# About Face: reach, whiff, and the three second wait
		await place(a, b, 2.4, face); await about_face(); await ticks(6)
		var open_for := 0
		for i in 80:
			await ticks(1)
			if a.move_name == "About Face": open_for += 1
		check(b.facing == -face and b.damage_percent == 0 and a.face_wait > 0.0 and open_for > 20, "About Face whiffs at 2.4 m face %d: nobody turned, he is open %d more ticks, wait %.1f s" % [face, open_for, a.face_wait])
		await place(a, b, 1.12, face); await ticks(5)
		var flips := []; var was: float = b.facing; var dims := 0
		for i in 420:
			if i % 8 == 0: key(KEY_S, true); key(KEY_G, true)
			if i % 8 == 3: key(KEY_G, false); key(KEY_S, false)
			await ticks(1)
			if a.last_move == "Lenses Dim" and a.move_clock < 0.02 and a.move_name != "": dims += 1
			if b.facing != was: flips.append(i); was = b.facing
			b.global_position.x = 0.0; a.global_position.x = -face * 1.12      # keep them in reach while he mashes
		var soonest := 9999
		for i in range(1, flips.size()): soonest = mini(soonest, flips[i] - flips[i - 1])
		check(flips.size() >= 2 and soonest >= 180 and dims > 3, "mashing down+G for 7 s face %d: %d turns, soonest %d ticks apart (%.2f s), %d fizzles between" % [face, flips.size(), soonest, soonest * G60, dims])
		await ticks(200)
		# the wait is shown over his head
		await place(a, b, 1.12, face); await about_face(); await ticks(10)
		var shown_wait: bool = a._wait_mark.visible
		await ticks(200)
		check(shown_wait and not a._wait_mark.visible and a.face_wait == 0.0, "About Face wait is shown over his head and goes away")
		# About Face does not interrupt someone it cannot hit
		await place(a, b, 1.12, face); b.damage_percent = 150.0; await about_face(); await ticks(3)
		var high_flip: bool = b.facing == face
		var flew := 0.0
		for i in 40:
			await ticks(1); flew = maxf(flew, b.global_position.y)
		check(high_flip and flew < 0.6, "About Face at 150%% face %d is still only a stumble: turned %s, rose %.2f m" % [face, high_flip, flew])
		# Smoke Drift: he cannot be hit while he is smoke
		await place(a, b, 6.0, face)
		await special_key(fwd(face))
		var took := 0.0; var smoke_count := 0; var hidden := 0
		for i in 40:
			await ticks(1)
			if a.is_smoke():
				smoke_count += 1
				if not a._visual_root.visible: hidden += 1
				a.hit_source = b
				a.receive_contact_hit(5.0, Vector3(-face, 0.3, 0), 3.0, a.global_position + Vector3(0, 1.0, 0), "body")
				took = maxf(took, a.damage_percent)
		check(took == 0.0 and smoke_count >= 14 and smoke_count <= 18 and hidden >= smoke_count - 1 and a._visual_root.visible, "Smoke Drift face %d: untouchable for %d ticks (%.2f s), took %.1f" % [face, smoke_count, smoke_count * G60, took])
		report.append("smoke window %d ticks = %.3f s" % [smoke_count, smoke_count * G60])
		await place(a, b, 6.0, face)
		key(fwd(face), true); key(KEY_G, true); await ticks(3)
		var smoke_yet: bool = a.is_smoke()
		a.hit_source = b; a.receive_contact_hit(5.0, Vector3(-face, 0.3, 0), 3.0, a.global_position + Vector3(0, 1.0, 0), "body")
		key(KEY_G, false); key(fwd(face), false); await ticks(20)
		check(a.last_move == "Smoke Drift" and not smoke_yet and a.damage_percent > 4.0 and a.move_name == "" and a._visual_root.visible, "Smoke Drift face %d: he can be hit before he turns to smoke" % face)
		# one drift per airtime
		await place(a, b, 6.0, face); a.global_position.y = 5.0; a.velocity = Vector3.ZERO; await ticks(2)
		var from_x: float = a.global_position.x
		await special_key(fwd(face)); await ticks(44)
		var first := absf(a.global_position.x - from_x)
		from_x = a.global_position.x
		await special_key(fwd(face)); await ticks(6)
		check(first > 2.5 and a.move_name == "" and a.drift_spent, "one Smoke Drift per airtime face %d: first went %.2f m, second did not start" % [face, first])
		await ticks(60)
		# misses and a hit that interrupts him
		for dir in [0, 1, KEY_W]:
			await place(a, b, 3.6, face)
			await hit(fwd(face) if dir == 1 else dir); await ticks(35)
			check(b.damage_percent == 0, "%s misses at 3.6" % a.last_move)
		await place(a, b, 3.0, face); await hit(KEY_S); await ticks(35)
		check(b.damage_percent == 0, "LOOSE CHAIN misses at 3.0")
		await place(a, b, 1.75, face); await hit(KEY_S); await ticks(35)
		check(near(b.damage_percent, 6.0), "LOOSE CHAIN reaches 1.75 m along the floor, dmg %.1f" % b.damage_percent)
		await place(a, b, -1.0, face); await hit(0); await ticks(30)
		check(b.damage_percent == 0, "backhand does not hit behind him")
		await place(a, b, 1.12, face)
		key(KEY_F, true); await ticks(2); key(KEY_F, false)
		a.receive_hit(9, Vector3(-face, 0.4, 0), 6.0); await ticks(12)
		check(a.move_name == "" and b.damage_percent == 0, "a hit interrupts his strike")
		await place(a, b, 6.0, face); await hit(0, 2); await ticks(40)
		check(a.last_move == "BRUSH OFF" and a.attack_cooldown <= 0 and a.move_name == "", "one tap is one backhand and returns control")
		# Looking Down bounces him off whoever he lands on
		await place(a, b, 0.12, face, 3.0); await hit(KEY_S)
		var rose := false; var low := 9.0
		for i in 50:
			await ticks(1)
			low = minf(low, a.global_position.y)
			if b.damage_percent > 0 and a.velocity.y > 4.0: rose = true
		check(rose and near(b.damage_percent, 9.0), "LOOKING DOWN bounces off them: dmg %.1f, rose again %s" % [b.damage_percent, rose])
	# ================= ledges =================
	await place(a, b, 6.0, 1); await ticks(10)
	var edge := 0.0
	while edge < 40.0 and floor_at(a, edge + 0.1): edge += 0.1
	report.append("stage edge at x = %.1f" % edge)
	for room in [1.7, 0.45]:
		for move in ["Smoke Drift", "SLIP PAST"]:
			await place(a, b, 6.0, 1)
			b.global_position.x = edge - room; b.facing = -1.0
			a.global_position.x = edge - room - (1.7 if move == "Smoke Drift" else 5.2); await ticks(4)
			if move == "Smoke Drift": await special_key(KEY_D)
			else:
				key(KEY_D, true)
				for i in 60:
					await ticks(1)
					if absf(a.global_position.x - b.global_position.x) < 2.1: break
				key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(10); key(KEY_D, false)
			var lowest := 9.0
			for i in 70:
				await ticks(1); lowest = minf(lowest, a.global_position.y)
			var beyond: float = a.global_position.x - b.global_position.x
			var safe: bool = lowest > -0.2 and a.is_grounded() and a.global_position.x <= edge + 0.05 and a.last_move == move
			if room > 1.0: check(safe and beyond > 0.3, "%s with %.1f m of stage behind them: ends %.2f m behind, on the stage (x %.2f, edge %.2f)" % [move, room, beyond, a.global_position.x, edge])
			else: check(safe and not a._sunk_into(b), "%s with %.2f m of stage behind them: stays on the stage and ends clear of them, %.2f m %s (x %.2f, edge %.2f)" % [move, room, absf(beyond), "behind" if beyond > 0 else "in front", a.global_position.x, edge])
	# an air drift is the player's choice: it may leave the stage
	await place(a, b, 6.0, 1); a.global_position = Vector3(edge - 1.0, 2.5, 0); a.velocity = Vector3.ZERO; await ticks(2)
	await special_key(KEY_D); await ticks(30)
	check(a.global_position.x > edge + 0.5, "an air Smoke Drift is free to leave the stage (x %.2f, edge %.2f)" % [a.global_position.x, edge])
	# ================= recovery =================
	await place(a, b, 6.0, 1)
	a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	var low: float = a.global_position.y; var top := low
	await special_key(KEY_W)
	for i in 40:
		await ticks(1); top = maxf(top, a.global_position.y)
	check(top - low > 2.6 and top - low < 5.0, "Updraft rises %.2f m" % (top - low))
	await place(a, b, 6.0, 1); a.global_position.y = 6.0; await ticks(2)
	await special_key(KEY_W); await ticks(44)
	var clock_move: String = a.move_name
	await special_key(KEY_W); await ticks(3)
	check(clock_move == "" and a.move_name == "" and a.recovery_spent, "one Updraft per airtime")
	# ================= props, planted feet, cleanup =================
	await place(a, b, 5, 1); await ticks(30)
	check(not a.poses.shard.visible and not a.poses.chain.visible and not a._lens_root.visible and not a._wait_mark.visible, "nothing is held or lit while he stands")
	await special_key(0); await ticks(12)
	var shard_seen: bool = a.poses.shard.visible
	await ticks(40)
	await hit(KEY_S); await ticks(14)
	var chain_seen: bool = a.poses.chain.visible
	await ticks(40)
	check(shard_seen and chain_seen and not a.poses.shard.visible and not a.poses.chain.visible, "the shard shows only in Glint and the chain only in Loose Chain")
	await place(a, b, 5, 1); await ticks(30)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
	check(drift < 0.012 and sink > 0.07, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	await ticks(60)
	check(a.fx.active_count() == 0, "effects clean themselves up: %d" % a.fx.active_count())
	await place(a, b, 1.12, 1); await about_face(); await ticks(2)
	a.lose_stock(); await ticks(2)
	check(a.face_wait == 0.0 and a.turned.is_empty() and a.dazzled.is_empty() and a.passing.is_empty(), "losing a stock clears the wait and everything he left on others")
	# ================= the CPU =================
	await launch("sidbin", "teknium", "bot")
	a = arena.fighters[0]; b = arena.fighters[1]
	a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
	var used := {}; var dealt := 0.0; var was_at := 0.0
	for i in 5400:
		await ticks(1); used[a.last_move] = true
		dealt += maxf(0.0, b.damage_percent - was_at); was_at = b.damage_percent
		if b.damage_percent > 60 or i % 900 == 899:
			a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true); was_at = 0.0
	used.erase("")
	check(dealt > 10, "CPU lands hits: %.1f with %s" % [dealt, used.keys()])
	report.append("CPU against a standing opponent: %.1f damage in 90 s, %.1f of it from %d Blind Side hits (%.0f%%)" % [a.total_dealt, a.blind_dealt, a.blind_hits, 100.0 * a.blind_dealt / maxf(a.total_dealt, 0.01)])
	# CPU against CPU: how much of his damage is Blind Side when the opponent moves and turns
	await launch("sidbin", "teknium", "bot")
	a = arena.fighters[0]; b = arena.fighters[1]
	b.control_type = "bot"
	a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
	for i in 5400:
		await ticks(1)
		if b.damage_percent > 80 or a.damage_percent > 80 or i % 1350 == 1349:
			a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
	report.append("CPU against CPU Teknium: %.1f damage in 90 s, %.1f of it from %d Blind Side hits (%.0f%%)" % [a.total_dealt, a.blind_dealt, a.blind_hits, 100.0 * a.blind_dealt / maxf(a.total_dealt, 0.01)])
	# the CPU copes with being turned
	await launch("sidbin", "teknium")
	a = arena.fighters[0]; b = arena.fighters[1]
	b.control_type = "bot"
	await place(a, b, 1.12, 1); await about_face()
	var bot_flipped: bool = b.facing == 1.0
	var bot_acted := false
	for i in 240:
		await ticks(1)
		if b.hitstun <= 0.0 and (absf(b.velocity.x) > 1.0 or b.attack_cooldown > 0.0): bot_acted = true
	check(bot_flipped and bot_acted and up_axis(b) > 0.95, "a CPU opponent is turned and carries on afterwards")
	for line in report: print("INFO " + line)
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("SIDBIN_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
