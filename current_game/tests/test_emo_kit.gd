extends "res://tests/newcomer_kit_base.gd"
# Emo through real keys in real matches: every normal and special on both sides against every fighter at his
# small and his biggest size, the Zilla rules (sizes, when he grows, what size is worth), the Heavy Sigh's push
# and its breath rule, Rampage's one hit of armour, the recovery, the Little Brothers, cleanup and the CPU.
# Optional: -- <foe id> ...   the per-fighter part against those fighters only;  @rules  only the rules part.
const ME := "emo"
const DT := 1.0 / 60.0
const GROUND := {"WHATEVER": [0, 6.0], "GOGGLE BONK": [1, 11.0], "EYE ROLL": [KEY_W, 9.0], "FLOP": [KEY_S, 8.0]}
func roster() -> Array:
	var ids: Array = FOES.duplicate()
	for id in ["bobo"] + load("res://newcomers/index.gd").ready_ids():
		if not id in ids: ids.append(id)
	return ids
func idle(a) -> void:      # wait until he can act again
	for i in 300:
		if a.move_name == "" and a.attack_cooldown <= 0.0 and a.hitstun <= 0.0 and a.landing_lag <= 0.0 and a.is_grounded(): return
		await ticks(1)
# Set his own damage and wait for the size that goes with it.
func grow(a, percent: float) -> void:
	a.damage_percent = percent
	for i in 90:
		await ticks(1)
		if a.stage == a.want_stage() and a.grow_clock < 0.0: return
# place(), then his size (1, 2 or 3), then the gap. place() resets him, so the size is set after it, far away.
func stand(a, b, gap: float, face: int, stage := 1, height := 0.0) -> void:
	await place(a, b, 6.5 * signf(gap), face)
	if stage > 1: await grow(a, 50.0 if stage == 2 else 100.0)
	a.position = Vector3(-face * gap, height if height > 0.0 else a.position.y, 0); b.position.x = 0
	a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO
	a.facing = face; b.facing = -face
	await ticks(1)
func hurt(a, b, damage: float, push: float, lift := 0.3) -> void:
	a.hit_source = b
	a.receive_contact_hit(damage, Vector3(-a.facing, lift, 0), push, a.global_position + Vector3(0, 0.7 * a.size, 0), "body")
func live(a) -> int:
	var n := 0
	for br in a.brothers:
		if br.job != "" or br.visible: n += 1
	return n

func foes_part(foes: Array) -> void:
	for foe in foes:
		for face in [1, -1]:
			await launch(ME, foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			for stage in [1, 3]:
				var big: bool = stage == 3
				var s: float = 2.0 if big else 1.0
				var more: float = float(a.kit.zilla.damage[stage - 1])
				var near_gap := 1.40 if big else 1.12
				var tag := "%s vs %s face %d" % ["BIG" if big else "small", foe, face]
				for label in GROUND:
					await stand(a, b, near_gap, face, stage)
					var dir: int = GROUND[label][0]
					await hit(fwd(face) if dir == 1 else dir); await ticks(46)
					check(a.last_move == label and near(b.damage_percent, GROUND[label][1] * more), "%s %s dmg %.1f did %s" % [label, tag, b.damage_percent, a.last_move])
				await stand(a, b, -near_gap, face, stage, 0.7)
				await hit(back(face), 14); await ticks(32)
				check(a.last_move == "COLD SHOULDER" and near(b.damage_percent, 10.0 * more) and a.facing == face, "COLD SHOULDER %s dmg %.1f did %s" % [tag, b.damage_percent, a.last_move])
				for row in [["TUMBLE DRY", 0, near_gap, 0.8, 0.0], ["LEAN IN", 1, near_gap, 0.3 if big else 0.6, 10.0], ["DEAD WEIGHT", KEY_S, 0.12, 3.0, 10.0]]:
					await stand(a, b, row[2], face, stage, row[3])
					await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(52)
					check(a.last_move == row[0] and b.damage_percent > 0 and (row[4] == 0.0 or near(b.damage_percent, row[4] * more)), "%s %s dmg %.1f did %s" % [row[0], tag, b.damage_percent, a.last_move])
				# up air, the opponent held overhead
				await stand(a, b, 6.0, face, stage); b.set_physics_process(false)
				a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1 * face, 3.0 + 1.7 * s, 0); await ticks(2)
				key(KEY_W, true); key(KEY_F, true)
				for i in 30:
					if i == 3: key(KEY_W, false); key(KEY_F, false)
					b.global_position = a.global_position + Vector3(0.1 * face, 1.7 * s, 0); await ticks(1)
				b.set_physics_process(true)
				check(a.last_move == "NOT LISTENING" and near(b.damage_percent, 9.0 * more), "NOT LISTENING overhead %s dmg %.1f did %s" % [tag, b.damage_percent, a.last_move])
				await place(a, b, 5.0, face); await ticks(40)      # the opponent was overhead: let them land first
				# specials
				await stand(a, b, 3.0 if big else 2.0, face, stage); await ticks(4)
				var from: float = b.global_position.x
				await special_key(0); await ticks(70)
				check(a.last_move == "Heavy Sigh" and near(b.damage_percent, 3.0 * more) and (b.global_position.x - from) * face > 0.5, "Heavy Sigh %s dmg %.1f pushed %.2f m" % [tag, b.damage_percent, (b.global_position.x - from) * face])
				await stand(a, b, 2.9 if big else 2.2, face, stage)
				await special_key(fwd(face)); await ticks(70)
				check(a.last_move == "Rampage" and near(b.damage_percent, 12.0 * more), "Rampage %s dmg %.1f did %s" % [tag, b.damage_percent, a.last_move])
				await stand(a, b, 0.12, face, stage, 2.3)
				await special_key(KEY_W); await ticks(50)
				check(a.last_move == "Big Huff" and near(b.damage_percent, 4.0 * more), "Big Huff blows on %s under him, dmg %.1f" % [tag, b.damage_percent])
				await place(a, b, 5.0, face); await ticks(30)
				await stand(a, b, 3.2 if big else 2.5, face, stage)
				await special_key(KEY_S); await ticks(110)
				check(a.last_move == "Little Brothers" and b.damage_percent > 4.9 and b.damage_percent < 5.0 * stage + 0.06 and live(a) == 0, "Little Brothers %s: %d came, dmg %.1f (5 each; a brother misses if the one before knocked the opponent out of his way), %d still there" % [tag, stage, b.damage_percent, live(a)])
				# running attack
				await stand(a, b, 6.0, face, stage); key(fwd(face), true)
				for i in 70:
					await ticks(1)
					if absf(a.global_position.x - b.global_position.x) < (3.0 if big else 2.1): break
				key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(26)
				check(a.last_move == "PILL ROLL" and near(b.damage_percent, 9.0 * more), "PILL ROLL %s dmg %.1f did %s" % [tag, b.damage_percent, a.last_move])
			if face == 1:      # how far one full sigh moves this fighter, at each size
				var far := []
				for stage in [1, 2, 3]:
					var gap: float = [1.8, 2.3, 2.8][stage - 1]
					await stand(a, b, gap, 1, stage); await ticks(4)
					var x0: float = b.global_position.x
					key(KEY_G, true); await ticks(80); key(KEY_G, false)
					var most := 0.0
					for i in 50:
						await ticks(1)
						if b.global_position.y > -0.5: most = maxf(most, b.global_position.x - x0)
					far.append(most)
					await idle(a)
				print("INFO one full Heavy Sigh pushes %-14s %.2f m small, %.2f m at x1.5, %.2f m at x2 (8 m is the edge of the stage)" % [foe, far[0], far[1], far[2]])
				check(far[0] > 0.7 and far[1] > far[0] and far[2] > far[1], "Heavy Sigh pushes %s further at each size" % foe)


# ---------------- measuring ----------------
# Does `dir`+F (or G) from `gap` reach a pinned opponent? Air moves start from `height`; `offset` keeps the opponent there.
func reaches(a, b, gap: float, stage: int, dir: int, height := 0.0, above := 0.0) -> bool:
	await stand(a, b, gap, 1, stage, height)
	b.set_physics_process(false); b.global_position = Vector3(0, above if above != 0.0 else b.global_position.y, 0)
	var hold := Vector3(b.global_position.x - a.global_position.x, b.global_position.y - a.global_position.y, 0)
	key(KEY_F, true)
	if dir: key(dir, true)
	for i in 50:
		if above != 0.0: b.global_position = a.global_position + hold
		await ticks(1)
		if i == 2:
			key(KEY_F, false)
			if dir: key(dir, false)
		if b.damage_percent > 0.0: break
	b.set_physics_process(true)
	return b.damage_percent > 0.0
# The furthest gap (or height) at which the move still lands, to 5 cm.
func reach_of(a, b, stage: int, dir: int, lo: float, hi: float, height := 0.0, vertical := 0.0) -> float:
	for i in 6:
		var mid := (lo + hi) * 0.5
		var landed: bool = await reaches(a, b, mid if vertical == 0.0 else 0.12, stage, dir, height, 0.0 if vertical == 0.0 else height + mid * vertical)
		if landed: lo = mid
		else: hi = mid
	return lo
# The speed the move sends an opponent at 60 % away with, from point-blank.
func launch_of(a, b, stage: int, dir: int, gap: float, height := 0.0, above := 0.0, run := false) -> float:
	await stand(a, b, 6.0 if run else gap, 1, stage, height)
	if above != 0.0:
		b.set_physics_process(false); b.global_position = Vector3(0.1, a.global_position.y + above, 0); await ticks(1)
	b.damage_percent = 60.0
	if run:
		key(KEY_D, true)
		for i in 70:
			await ticks(1)
			if absf(a.global_position.x - b.global_position.x) < (3.0 if stage == 3 else (2.5 if stage == 2 else 2.1)): break
	key(KEY_F, true)
	if dir: key(dir, true)
	var top := 0.0; var since := -1
	for i in 70:
		if above != 0.0 and since < 0: b.global_position = Vector3(a.global_position.x + 0.1, a.global_position.y + above, 0)
		await ticks(1)
		if i == 2:
			key(KEY_F, false)
			if dir and not run: key(dir, false)
		if b.damage_percent > 60.01 and since < 0:
			since = 0; b.set_physics_process(true)
		if since >= 0:
			since += 1; top = maxf(top, b.velocity.length())
			if since > 26: break
	key(KEY_D, false)
	b.set_physics_process(true)
	return top

func rules_part() -> void:
	await launch(ME, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var z: Dictionary = a.kit.zilla
	# ---------------- Zilla: the size at each damage ----------------
	await place(a, b, 6.0, 1)
	for row in [[0.0, 1], [49.0, 1], [50.0, 2], [99.0, 2], [100.0, 3], [150.0, 3]]:
		await grow(a, row[0]); await ticks(20)
		var want: float = float(z.sizes[row[1] - 1])
		var crown: float = a.poses.spot("Head", Vector3(0, 1.40, -0.03)).y - a.global_position.y
		var top := 0.0
		for shape in a.get_hurtbox_shapes(): top = maxf(top, shape.global_position.y + shape.shape.height * 0.5 - a.global_position.y)
		check(a.stage == row[1] and is_equal_approx(a.size, want) and absf(crown - 1.40 * want) < 0.12 * want and absf(top - 1.40 * want) < 0.12 * want, "at %.0f %% of his own damage he is size %d (x%.1f): crown %.2f m, receiving capsules reach %.2f m" % [row[0], a.stage, a.size, crown, top])
	var tag = a.get_node("PlayerLabel")
	check(tag.position.y > 1.4 * a.size + 1.0 and not a.has_node("Zilla") and a.get_children().filter(func(n): return n is Label3D and n.visible and n.text != "" and n != tag).is_empty(), "nothing is shown over his head but the player tag, which sits %.2f m above his crown" % (tag.position.y - 1.4 * a.size))
	# a new stock, through the real blast zone, and a new match
	var stocks_before: int = a.stocks
	a.global_position = Vector3(0, -60, 0)
	for i in 600:
		await ticks(1)
		if a.stocks < stocks_before and a.controls_enabled and a.global_position.y > -5.0: break
	await ticks(30)
	check(a.stocks == stocks_before - 1 and a.stage == 1 and a.size == 1.0 and a._pill.shape.radius < 0.56 and a.damage_percent == 0.0, "a new stock starts small again: stocks %d, size x%.1f" % [a.stocks, a.size])
	await grow(a, 120.0)
	var was_big: bool = a.stage == 3
	await launch(ME, "teknium")
	a = arena.fighters[0]; b = arena.fighters[1]
	await ticks(20)
	check(was_big and a.stage == 1 and a.size == 1.0, "a new match starts small again (he was size 3 when the last one ended: %s)" % was_big)
	# ---------------- growth waits ----------------
	# for hitstun
	await place(a, b, 3.0, 1); a.damage_percent = 45.0; await ticks(2)
	await hurt(a, b, 8.0, 3.0)
	var early := 0; var stunned := 0; var after := -1
	for i in 200:
		await ticks(1)
		if a.hitstun > 0.0 or (a.tumble and a.tumble.active):
			stunned += 1
			if a.stage != 1 or a.size != 1.0: early += 1
		elif a.stage == 2:
			after = i + 1 - stunned; break
	check(a.damage_percent >= 50.0 and stunned > 5 and early == 0 and after >= 0 and after <= 16, "crossing 50 %% in hitstun: he stays small for the %d ticks he is stunned and swells %d ticks after he is free" % [stunned, after])
	await ticks(40)
	# for a launch
	await place(a, b, 3.0, 1); await grow(a, 92.0)
	await hurt(a, b, 14.0, 5.5, 1.0)
	early = 0; stunned = 0; after = -1; var tumbled := 0
	for i in 400:
		await ticks(1)
		if a.hitstun > 0.0 or (a.tumble and a.tumble.active) or a.landing_lag > 0.0:
			stunned += 1
			if a.tumble and a.tumble.active: tumbled += 1
			if a.stage != 2 or a.size != 1.5: early += 1
		elif a.stage == 3:
			after = i + 1 - stunned; break
	check(a.damage_percent >= 100.0 and tumbled > 10 and early == 0 and after >= 0 and after <= 16, "crossing 100 %% in a launch: he stays x1.5 through %d ticks of tumble and swells %d ticks after it" % [tumbled, after])
	# for a move of his own, and the growth does not make him safe
	await place(a, b, 5.0, 1); await grow(a, 40.0)
	await hit(KEY_D); await ticks(3)
	a.damage_percent = 60.0
	early = 0; var busy := 0
	for i in 60:
		await ticks(1)
		if a.move_name != "" or a.attack_cooldown > 0.0:
			busy += 1
			if a.stage != 1: early += 1
		else: break
	await ticks(6)
	var growing: bool = a.stage == 2 and a.grow_clock >= 0.0
	var pct: float = a.damage_percent
	await hurt(a, b, 5.0, 2.0); await ticks(2)
	check(busy > 20 and early == 0 and growing and a.damage_percent > pct and a.hitstun > 0.0, "crossing a line during his own move (%d ticks of Goggle Bonk): the size waits for the move to end, and a hit in the middle of the swell still lands (hitstun %.2f)" % [busy, a.hitstun])
	await ticks(60)
	# ---------------- what size is worth: reach and launch of every normal ----------------
	print("INFO reach is the furthest gap between centres at which the move still lands on a standing Teknium (for the air moves: see each line); launch is the speed it gives Teknium at 60 %")
	var table := {}
	var plan := [
		["WHATEVER", 0, "g"], ["GOGGLE BONK", KEY_D, "g"], ["EYE ROLL", KEY_W, "g"], ["FLOP", KEY_S, "g"], ["PILL ROLL", KEY_D, "run"],
		["TUMBLE DRY", 0, "air"], ["LEAN IN", KEY_D, "air"], ["NOT LISTENING", KEY_W, "up"], ["DEAD WEIGHT", KEY_S, "down"]]
	for row in plan:
		var line := []
		for stage in [1, 2, 3]:
			var s: float = float(z.sizes[stage - 1])
			var near_gap: float = [1.12, 1.25, 1.40][stage - 1]
			var reach := 0.0; var speed := 0.0
			match row[2]:
				"g":
					reach = await reach_of(a, b, stage, row[1], 0.6, 5.5)
					speed = await launch_of(a, b, stage, row[1], near_gap)
				"run":
					speed = await launch_of(a, b, stage, row[1], near_gap, 0.0, 0.0, true)
				"air":
					reach = await reach_of(a, b, stage, row[1], 0.3, 7.5, 0.5)
					speed = await launch_of(a, b, stage, row[1], near_gap, 0.5)
				"up":
					reach = await reach_of(a, b, stage, row[1], 0.5, 6.5, 3.0, 1.0)
					speed = await launch_of(a, b, stage, row[1], 0.12, 3.0, 1.5 * s)
				"down":
					speed = await launch_of(a, b, stage, row[1], 0.12, 3.0)
			line.append([reach, speed])
		table[row[0]] = line
		var what: String = {"g": "reach", "run": "(travels)", "air": "reach from 0.5 m up", "up": "reach above his feet", "down": "(falls onto them)"}[row[2]]
		print("INFO %-14s %s  small %.2f m / x1.5 %.2f m / x2 %.2f m   launch  %.1f / %.1f / %.1f m/s" % [row[0], what, line[0][0], line[1][0], line[2][0], line[0][1], line[1][1], line[2][1]])
		var grows: bool = line[2][1] > line[1][1] and line[1][1] > line[0][1]
		if row[2] in ["g", "air", "up"]: grows = grows and line[2][0] > line[1][0] + 0.15 and line[1][0] > line[0][0] + 0.15
		check(grows, "%s reaches further and launches harder at each size" % row[0])
	# Cold Shoulder hits behind him: measured on the far side
	var behind := []
	for stage in [1, 2, 3]:
		var near_gap: float = [1.12, 1.25, 1.40][stage - 1]
		await stand(a, b, -near_gap, 1, stage, 0.7); b.damage_percent = 60.0
		await hit(KEY_A, 14)
		var top := 0.0
		for i in 40:
			await ticks(1); top = maxf(top, b.velocity.length())
		behind.append(top)
	print("INFO COLD SHOULDER  (behind him)  launch  %.1f / %.1f / %.1f m/s" % behind)
	check(behind[2] > behind[1] and behind[1] > behind[0] and behind[0] > 3.0, "COLD SHOULDER launches harder at each size")

	# ---------------- Heavy Sigh: it cannot pin anyone ----------------
	var edges: Array = a.ledge_grab.ledges()
	var right := -99.0
	for l in edges:
		if l.side > 0.0 and absf(l.edge.y - a.global_position.y) < 0.3: right = maxf(right, l.edge.x)
	for stage in [1, 3]:
		# the opponent one metre from the edge, his back to it
		await stand(a, b, 2.0, 1, stage)
		b.global_position.x = right - 1.0; a.global_position.x = right - 1.0 - (2.0 if stage == 1 else 3.0); await ticks(3)
		key(KEY_G, true)
		var locked := 0; var longest := 0; var off := -1; var fell := false
		for i in 240:
			await ticks(1)
			if i == 80: key(KEY_G, false)
			if b.hitstun > 0.0 or (b.tumble and b.tumble.active): locked += 1
			else: locked = 0
			longest = maxi(longest, locked)
			if off < 0 and b.global_position.x > right: off = i + 1
		check(off > 0 and longest * DT < 1.6, "a full sigh at size %d one metre from the ledge blows the opponent off the stage after %.2f s; the longest they could not act was %.2f s" % [stage, off * DT, longest * DT])
	# one pulse of it, alone
	var pulse_stun := []
	for pct3 in [0.0, 100.0]:
		await stand(a, b, 1.8, 1); b.damage_percent = pct3
		var x_then: float = b.global_position.x
		await special_key(0)
		var first_hit := -1; var stun := 0
		for i in 40:
			await ticks(1)
			if b.damage_percent > pct3 + 0.01 and first_hit < 0: first_hit = i
			if first_hit >= 0 and i - first_hit < 11 and b.hitstun > 0.0: stun += 1
		pulse_stun.append(stun)
		await idle(a); await ticks(150)
	print("INFO one pulse of the sigh (1.5 damage) keeps the opponent from acting for %.2f s at 0 %% and %.2f s at 100 %%; the pulses are %.2f s apart" % [pulse_stun[0] * DT, pulse_stun[1] * DT, float(a.kit.sigh.pulse)])
	# G held, and G mashed, for 20 s at someone who is put back in the breath every time he is free (the worst case)
	for row in [[1, "held", 90, 88], [3, "held", 90, 88], [1, "mashed", 9, 4], [3, "mashed", 9, 4]]:
		var stage: int = row[0]
		var gap: float = 1.8 if stage == 1 else 2.8
		await stand(a, b, gap, 1, stage)
		var locked := 0; var longest := 0; var blows := 0; var blowing := 0; var longest_blow := 0; var gaps := []; var since := -1; var coughs := 0; var total_locked := 0
		var was_sigh := false
		for i in 1200:
			if i % int(row[2]) == 0: key(KEY_G, true)
			if i % int(row[2]) == int(row[3]): key(KEY_G, false)
			await ticks(1)
			if b.hitstun <= 0.0 and not (b.tumble and b.tumble.active) and b.is_grounded() and absf(b.global_position.x - a.global_position.x) > gap:
				b.global_position.x = a.global_position.x + gap; b.velocity = Vector3.ZERO
			if a.global_position.y < -3.0 or b.global_position.y < -3.0 or absf(b.global_position.x) > 7.0:
				b.global_position = Vector3(1.0, 0.1, 0); b.velocity = Vector3.ZERO; a.global_position = Vector3(1.0 - gap, a.global_position.y, 0)
			b.damage_percent = minf(b.damage_percent, 40.0)
			var sighing: bool = a.move_name == "Heavy Sigh" and not a.sigh_done and a.move_clock >= float(a.kit.sigh.start)
			if sighing:
				if not was_sigh:
					blows += 1
					if since >= 0: gaps.append(since)
				blowing += 1; longest_blow = maxi(longest_blow, blowing); since = 0
			else:
				blowing = 0
				if since >= 0: since += 1
			if a.move_name == "Cough" and a.move_clock < 0.02: coughs += 1
			was_sigh = sighing
			if b.hitstun > 0.0 or (b.tumble and b.tumble.active):
				locked += 1; total_locked += 1
			else: locked = 0
			longest = maxi(longest, locked)
		key(KEY_G, false)
		var soonest := 99999
		for g in gaps: soonest = mini(soonest, g)
		check(blows >= 4 and longest_blow * DT < 1.6 and soonest * DT > 1.0 and longest * DT < 1.8, "size %d, G %s for 20 s: %d sighs, the longest %.2f s, the soonest next one %.2f s after the last ended, %d coughs; the longest the opponent could not act was %.2f s, %.0f %% of the 20 s in all" % [stage, row[1], blows, longest_blow * DT, soonest * DT, coughs, longest * DT, 100.0 * total_locked / 1200.0])
		await idle(a); await ticks(160)
	# out of breath shows on him, and the breath comes back
	await place(a, b, 6.0, 1); await ticks(30)
	var tall: float = a.poses.spot("Head", Vector3(0, 1.40, -0.03)).y - a.global_position.y
	key(KEY_G, true); await ticks(90); key(KEY_G, false); await idle(a); await ticks(6)
	var flat: float = a.poses.spot("Head", Vector3(0, 1.40, -0.03)).y - a.global_position.y
	var lock: float = a.breath_lock
	await special_key(0); await ticks(5)
	var coughed: bool = a.move_name == "Cough"
	await ticks(130)
	await special_key(0); await ticks(5)
	check(lock > 1.2 and flat < tall - 0.05 and coughed and a.move_name == "Heavy Sigh", "after a full sigh he is out of breath for %.2f s and it shows (crown %.2f m, was %.2f); G then only coughs, and sighs again once it is back" % [lock, flat, tall])
	await idle(a)

	# ---------------- Rampage ----------------
	for stage in [1, 3]:
		await stand(a, b, 6.0, 1, stage); await ticks(4)
		var pct0: float = a.damage_percent
		await special_key(KEY_D); await ticks(12)
		var x1: float = a.global_position.x
		await hurt(a, b, 7.0, 4.0); await ticks(1)
		var shrug: bool = a.hitstun <= 0.0 and a.move_name == "Rampage" and near(a.damage_percent, pct0 + 7.0) and a.armour == 0
		await ticks(5)
		var kept_going: bool = a.global_position.x > x1 + 0.5
		await hurt(a, b, 7.0, 4.0); await ticks(2)
		check(shrug and kept_going and a.move_name == "" and a.hitstun > 0.0 and near(a.damage_percent, pct0 + 14.0), "Rampage at size %d takes exactly one hit without flinching (the 7 damage counts: %.0f %%), keeps charging, and the second hit stops him" % [stage, a.damage_percent])
		await ticks(50)
	# a miss: he skids, and he is open
	await stand(a, b, 6.0, -1); await ticks(4)      # facing away from the opponent: nothing to hit
	var x0: float = a.global_position.x
	await special_key(KEY_A)
	var charge := 0; var skid := 0; var open_hit := false
	for i in 120:
		await ticks(1)
		if a.move_name == "Rampage" and not a.ramp_done: charge += 1
		elif a.move_name == "Rampage" or a.attack_cooldown > 0.0: skid += 1
		elif charge > 0: break
		if skid == 6:
			await hurt(a, b, 5.0, 2.0); await ticks(1)
			open_hit = a.hitstun > 0.0
	check(charge > 25 and open_hit and absf(a.global_position.x - x0) > 3.0, "a Rampage that misses runs %.1f m, then he skids for %.2f s with no armour left: a hit in the skid lands" % [absf(a.global_position.x - x0), float(a.kit.rampage.whiff_recover)])
	await ticks(50)
	# it stops at the edge of the stage
	await place(a, b, 6.0, 1); a.global_position.x = right - 2.0; a.facing = 1.0; await ticks(4)
	await special_key(KEY_D); await ticks(80)
	check(a.is_grounded() and a.global_position.x < right + 0.1 and a.global_position.y > -0.2, "Rampage on the ground stops at the edge (x %.2f, edge %.2f)" % [a.global_position.x, right])
	# one per airtime
	await place(a, b, 6.0, 1); a.global_position = Vector3(-3, 14.0, 0); await ticks(2)
	await special_key(KEY_D); await ticks(54)
	var went: float = a.global_position.x + 3.0
	var was_free: bool = a.move_name == ""
	await special_key(KEY_D); await ticks(5)
	check(went > 2.5 and was_free and a.move_name == "" and a.rampage_spent, "one Rampage per airtime: it carried him %.2f m, the second press does nothing" % went)
	await idle(a)

	# ---------------- Big Huff ----------------
	var rises := []
	for stage in [1, 2, 3]:
		await stand(a, b, 6.0, 1, stage)
		a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
		var low: float = a.global_position.y; var top := low
		await special_key(KEY_W)
		for i in 50:
			await ticks(1); top = maxf(top, a.global_position.y)
		rises.append(top - low)
		await idle(a)
	check(rises[0] > 2.6 and rises[0] < 5.0 and absf(rises[1] - rises[0]) < 0.05 and absf(rises[2] - rises[0]) < 0.05, "Big Huff rises %.2f m small, %.2f at x1.5, %.2f at x2" % rises)
	await place(a, b, 6.0, 1); a.global_position.y = 6.0; await ticks(2)
	await special_key(KEY_W); await ticks(40)
	var free_then: bool = a.move_name == ""
	await special_key(KEY_W); await ticks(3)
	check(free_then and a.move_name == "" and a.recovery_spent, "one Big Huff per airtime")
	# speed, jump and weight do not change with size
	var moves := []
	for stage in [1, 2, 3]:
		await stand(a, b, 6.0, 1, stage); a.global_position.x = -5.0; await ticks(3)
		var top_speed := 0.0
		key(KEY_D, true)
		for i in 40:
			await ticks(1); top_speed = maxf(top_speed, absf(a.velocity.x))
		key(KEY_D, false); await ticks(10)
		var ground: float = a.global_position.y; var peak := 0.0
		key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false)
		for i in 70:
			await ticks(1); peak = maxf(peak, a.global_position.y - ground)
		await idle(a)
		# the same hit at the same percentage: how fast he is thrown
		a.damage_percent = 100.0 if stage == 3 else (60.0 if stage == 2 else 20.0)
		var before: float = a.damage_percent
		a.damage_percent = 100.0; await hurt(a, b, 10.0, 5.0); await ticks(1)
		var thrown := 0.0
		for i in 10:
			await ticks(1); thrown = maxf(thrown, a.velocity.length())
		moves.append([top_speed, peak, thrown])
		await ticks(80)
	print("INFO run speed / first jump height / speed when hit by the same blow at 100 %%:  small %.2f %.2f %.1f   x1.5 %.2f %.2f %.1f   x2 %.2f %.2f %.1f" % [moves[0][0], moves[0][1], moves[0][2], moves[1][0], moves[1][1], moves[1][2], moves[2][0], moves[2][1], moves[2][2]])
	check(absf(moves[1][0] - moves[0][0]) < 0.1 and absf(moves[2][0] - moves[0][0]) < 0.1 and absf(moves[1][1] - moves[0][1]) < 0.08 and absf(moves[2][1] - moves[0][1]) < 0.08 and absf(moves[2][2] - moves[0][2]) < 0.3, "run speed, jump height and how far a hit throws him are the same at every size")

	# ---------------- Little Brothers ----------------
	for stage in [1, 2, 3]:
		await stand(a, b, 3.0, 1, stage)
		b.set_physics_process(false)
		await special_key(KEY_S)
		var came := 0; var hits := 0; var was_pct := 0.0; var through := false
		for i in 150:
			await ticks(1)
			came = maxi(came, live(a))
			if b.damage_percent > was_pct + 0.01:
				hits += 1; was_pct = b.damage_percent
		b.set_physics_process(true)
		var solid := 0
		for br in a.brothers:
			if br is CollisionObject3D or br.is_in_group("fighters") or not br.find_children("*", "CollisionObject3D", true, false).is_empty(): solid += 1
		check(came == stage and hits == stage and near(b.damage_percent, 5.0 * stage) and live(a) == 0 and solid == 0, "size %d: %d brother(s) answer, %d bonk(s) for %.0f damage in all, then they are gone; none of them is solid or can be hit" % [stage, came, hits, b.damage_percent])
	# mashing down + G
	await stand(a, b, 6.0, -1)      # facing away: the brothers run off and nobody is hit
	var calls := []; var whistles := 0; var was_out := false
	for i in 900:
		if i % 10 == 0:
			key(KEY_S, true); key(KEY_G, true)
		if i % 10 == 4:
			key(KEY_G, false); key(KEY_S, false)
		await ticks(1)
		if a.brothers_out and not was_out: calls.append(i)
		was_out = a.brothers_out
		if a.move_name == "Whistle" and a.move_clock < 0.02: whistles += 1
	key(KEY_G, false); key(KEY_S, false)
	var soonest_call := 99999
	for i in range(1, calls.size()): soonest_call = mini(soonest_call, calls[i] - calls[i - 1])
	check(calls.size() >= 2 and calls.size() <= 3 and soonest_call * DT > 4.5 and whistles >= 8, "down + G mashed for 15 s: %d calls, the soonest second call %.2f s after the first, %d whistles in between" % [calls.size(), soonest_call * DT, whistles])
	await idle(a); await ticks(300)
	# nothing is left behind when he is hit, launched or loses a stock
	for row in [["hit", 5.0, 2.0, 0.3], ["launched", 15.0, 5.5, 1.0]]:
		await stand(a, b, 6.0, -1, 3); await ticks(3)
		await special_key(KEY_S); await ticks(24)
		var out_then: int = live(a)
		await hurt(a, b, row[1], row[2], row[3])
		var gone_in := -1
		for i in 60:
			await ticks(1)
			if live(a) == 0:
				gone_in = i + 1; break
		check(out_then == 3 and gone_in > 0 and gone_in * DT <= 0.4, "when he is %s, his %d brothers flop and are gone %.2f s later" % [row[0], out_then, gone_in * DT])
		await ticks(120)
	await stand(a, b, 6.0, -1, 3); await special_key(KEY_S); await ticks(24)
	var out_before: int = live(a)
	a.lose_stock(); await ticks(2)
	check(out_before == 3 and live(a) == 0 and not a.brothers_out and a.brother_rest == 0.0, "losing a stock clears the brothers at once: %d were out, %d left" % [out_before, live(a)])
	# called in the air they drop beside him, sitting
	for stage in [1, 3]:
		await stand(a, b, 6.0, 1, stage)
		var s: float = float(z.sizes[stage - 1])
		a.global_position = Vector3(-(0.75 * s + 0.35), 3.2, 0); b.global_position.x = 0.0; await ticks(2)
		b.set_physics_process(false)
		await special_key(KEY_S)
		var came := 0; var sitting := 0
		for i in 120:
			await ticks(1); came = maxi(came, live(a))
			for br in a.brothers:
				if br.move_name == "drop" and br.visible: sitting += 1
		b.set_physics_process(true)
		check(came == stage and sitting >= 4 and b.damage_percent > 4.9 and live(a) == 0, "called in the air at size %d: %d drop(s) sitting beside him (seen sitting for %d ticks), they land on the opponent for %.0f, %d left" % [stage, came, sitting, b.damage_percent, live(a)])
		await idle(a)
	# the bonk is not a set-up that repeats
	var stuns := []
	for pct2 in [0.0, 60.0, 120.0]:
		await stand(a, b, 2.5, 1)
		b.damage_percent = pct2
		await special_key(KEY_S)
		var stun := 0; var hit_at := -1; var free_at := -1
		for i in 140:
			await ticks(1)
			if b.damage_percent > pct2 + 0.01 and hit_at < 0: hit_at = i
			if hit_at >= 0 and (b.hitstun > 0.0 or (b.tumble and b.tumble.active)): stun += 1
			if free_at < 0 and a.move_name == "" and a.attack_cooldown <= 0.0: free_at = i
		stuns.append([stun, hit_at, free_at])
	print("INFO one brother's bonk keeps the opponent from acting for %.2f s at 0 %%, %.2f s at 60 %%, %.2f s at 120 %%; it lands %.2f s after the call and Emo is free %.2f s after the call" % [stuns[0][0] * DT, stuns[1][0] * DT, stuns[2][0] * DT, stuns[0][1] * DT, stuns[0][2] * DT])
	check(stuns[2][0] * DT < 1.0 and float(a.kit.brothers.rest) >= 4.0, "a bonk stuns for at most %.2f s and the next call is at least %.1f s away, so a call cannot be repeated into a lock" % [stuns[2][0] * DT, float(a.kit.brothers.rest)])

	# ---------------- the rest of him ----------------
	# Lean In carries him forward once per airtime
	await place(a, b, 6.0, 1); a.global_position = Vector3(-4, 8.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	var lx: float = a.global_position.x
	await hit(KEY_D); await ticks(34)
	var first: float = a.global_position.x - lx; lx = a.global_position.x
	await hit(KEY_D); await ticks(34)
	var second: float = a.global_position.x - lx
	check(a.last_move == "LEAN IN" and first > 2.4 and second < first - 0.6, "Lean In carries him %.2f m the first time in an airtime and %.2f m the second" % [first, second])
	await idle(a)
	# Dead Weight bounces off whoever he lands on
	await place(a, b, 0.12, 1, 3.0)
	await hit(KEY_S)
	var up := 0.0
	for i in 50:
		await ticks(1)
		if b.damage_percent > 0.0: up = maxf(up, a.velocity.y)
	check(near(b.damage_percent, 10.0) and up > 6.0, "Dead Weight lands on them for %.0f and he bounces off at %.1f m/s" % [b.damage_percent, up])
	await idle(a)
	# Flop: he stays down while down is held, and gets up when it is let go
	await place(a, b, 6.0, 1); await ticks(20)
	var stand_top := 0.0
	for shape in a.get_hurtbox_shapes(): stand_top = maxf(stand_top, shape.global_position.y + shape.shape.height * 0.5 - a.global_position.y)
	key(KEY_S, true); await ticks(3); key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(70)
	var down_top := 0.0
	for shape in a.get_hurtbox_shapes(): down_top = maxf(down_top, shape.to_global(Vector3.ZERO).y + shape.shape.radius - a.global_position.y)
	var still_down: bool = a.poses.squat > 0.9
	key(KEY_S, false); await ticks(40)
	check(a.last_move == "FLOP" and still_down and down_top < 1.0 and a.poses.squat < 0.1, "after a Flop he stays down while down is held (his top is %.2f m up, %.2f standing) and gets up when it is let go" % [down_top, stand_top])
	# idle: nothing of him is in the floor and his feet do not slide
	await place(a, b, 5, 1); await ticks(40)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 340:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.poses.lowest)
	check(drift < 0.012 and sink > 0.05, "idle feet planted through a whole bored cycle: drift %.4f, lowest point of the body %.3f m above the floor" % [drift, sink])
	var clear := -1
	for i in 200:      # the bored sigh of his idle leaves a puff for half a second now and then
		await ticks(1)
		if a.fx.active_count() == 0:
			clear = i; break
	check(clear >= 0 and live(a) == 0, "effects clean themselves up: %d" % a.fx.active_count())
	# hands: the arm bones never leave the rest pose, whatever he does
	var sk: Skeleton3D = a.skeleton
	var arm_bones := []
	for n in ["LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"]: arm_bones.append(sk.find_bone("mixamorig_" + n))
	var worst := 0.0; var seen := {}
	var presses := [[KEY_F, 0], [KEY_F, KEY_D], [KEY_F, KEY_W], [KEY_F, KEY_S], [KEY_G, 0], [KEY_G, KEY_D], [KEY_G, KEY_S], [KEY_SPACE, 0], [KEY_F, 0], [KEY_F, KEY_D], [KEY_F, KEY_S], [KEY_G, KEY_W], [KEY_E, 0]]
	await place(a, b, 2.0, 1)
	for i in 2400:
		var step: Array = presses[(i / 46) % presses.size()]
		if i % 46 == 0:
			if step[1]: key(step[1], true)
			key(step[0], true)
		if i % 46 == 5:
			key(step[0], false)
			if step[1]: key(step[1], false)
		if i == 1100: await hurt(a, b, 6.0, 3.0)
		if i == 1700: await hurt(a, b, 14.0, 5.5, 1.0)
		await ticks(1)
		seen[a.last_move] = true
		if a.global_position.y < -3.0 or absf(a.global_position.x) > 7.0:
			a.global_position = Vector3(-2, 0.1, 0); a.velocity = Vector3.ZERO
		for id in arm_bones: worst = maxf(worst, rad_to_deg(sk.get_bone_pose_rotation(id).angle_to(sk.get_bone_rest(id).basis.get_rotation_quaternion())))
	for dir in [0, KEY_D, KEY_W, KEY_S, KEY_A]:      # and the air moves
		await place(a, b, 2.0, 1); key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(9)
		await hit(dir, 14 if dir == KEY_A else 3)
		for i in 60:
			await ticks(1); seen[a.last_move] = true
			for id in arm_bones: worst = maxf(worst, rad_to_deg(sk.get_bone_pose_rotation(id).angle_to(sk.get_bone_rest(id).basis.get_rotation_quaternion())))
	seen.erase("")
	check(worst < 0.5 and seen.size() >= 12, "hands in his pockets: through %d different moves, a taunt, a hit and a launch the arm bones never left the rest pose (worst %.2f deg): %s" % [seen.size(), worst, seen.keys()])
	await ticks(120)
	# a stock lost with everything going
	await stand(a, b, 6.0, 1, 3)
	key(KEY_G, true); await ticks(80); key(KEY_G, false); await ticks(3)
	a.lose_stock(); await ticks(2)
	check(a.stage == 1 and a.size == 1.0 and a.breath_lock == 0.0 and a.poses.winded == 0.0 and a.poses.size == 1.0, "losing a stock clears his size and his breath")

	# ---------------- the CPU ----------------
	await launch(ME, "teknium", "bot")
	a = arena.fighters[0]; b = arena.fighters[1]
	a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
	var used := [{}, {}, {}]; var dealt := 0.0; var was := 0.0; var called := [0, 0, 0]; var out_was := false
	for i in 5400:
		await ticks(1)
		var st: int = a.stage - 1
		if a.last_move != "": used[st][a.last_move] = true
		dealt += maxf(0.0, b.damage_percent - was); was = b.damage_percent
		if a.brothers_out and not out_was: called[st] += 1
		out_was = a.brothers_out
		if b.damage_percent > 60 or i % 900 == 899:
			b.reset_fighter(Vector3(1, 0, 0), true); was = 0.0
			if a.global_position.y < -2.0 or a.stocks < 3: a.reset_fighter(Vector3(-3, 0, 0), true)
		# his own damage is set by hand so the CPU is seen at every size (Teknium does not fight back here)
		var want: float = 0.0 if i < 1800 else (60.0 if i < 3600 else 110.0)
		if a.damage_percent < want: a.damage_percent = want
	print("INFO CPU moves small: %s" % [used[0].keys()])
	print("INFO CPU moves x1.5: %s" % [used[1].keys()])
	print("INFO CPU moves x2: %s" % [used[2].keys()])
	check(dealt > 20 and called[0] + called[1] + called[2] >= 3, "CPU lands hits: %.1f damage in 90 s; it called the brothers %d / %d / %d times at the three sizes" % [dealt, called[0], called[1], called[2]])

func run() -> void:
	var only := Array(OS.get_cmdline_user_args())
	var rules_only := only.has("@rules")
	only.erase("@rules")
	if not rules_only: await foes_part(roster() if only.is_empty() else only)
	if rules_only or only.is_empty(): await rules_part()
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("EMO_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
