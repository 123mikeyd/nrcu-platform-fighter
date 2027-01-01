extends "res://tests/newcomer_kit_base.gd"
# CoffeeBlender through real keys in real matches: every normal on both sides against every fighter, each
# special, the Caffeine rules (fill, Buzzed, Crash, no chaining), recovery limits, cleanup and the CPU.
# Optional: -- <foe id> ...   to run the per-fighter part against a few fighters only.
const ME := "coffeeblender"
const DT := 1.0 / 60.0
func roster() -> Array:
	var ids: Array = FOES.duplicate()
	for id in ["bobo"] + load("res://newcomers/index.gd").ready_ids():
		if not id in ids: ids.append(id)
	return ids
# Stand the opponent still at `gap` in front of them without resetting anybody (a reset empties the bar).
func pin(a, b, gap: float, height := 0.0) -> void:
	b.set_physics_process(false)
	b.velocity = Vector3.ZERO; b.hitstun = 0.0; b.damage_percent = 0.0
	b.global_position = Vector3(a.global_position.x + gap * a.facing, a.global_position.y + height, 0)
	await ticks(2)
func unpin(b) -> void:
	b.set_physics_process(true)
func idle(a) -> void:      # wait until they can act again
	for i in 240:
		if a.move_name == "" and a.attack_cooldown <= 0.0 and a.hitstun <= 0.0 and a.landing_lag <= 0.0 and a.is_grounded(): return
		await ticks(1)
# Hold down + G until the bar fills. Returns the ticks it took from the press, or -1.
func top_up(a, limit := 260) -> int:
	key(KEY_S, true); key(KEY_G, true)
	var took := -1
	for i in limit:
		await ticks(1)
		if a.state == "buzzed": took = i + 1; break
	key(KEY_G, false); key(KEY_S, false)
	return took
func wait_state(a, state: String, limit := 700) -> int:
	for i in limit:
		if a.state == state: return i
		await ticks(1)
	return -1
# Press one attack and count the separate hits and the damage it does to a pinned opponent.
func count_hits(a, b, dir: int, special := false, wait := 70, follow = null) -> Array:
	var was: float = b.damage_percent; var hits := 0; var first := -1
	if special: key(KEY_G, true)
	else: key(KEY_F, true)
	if dir: key(dir, true)
	for i in wait:
		if follow != null: b.global_position = a.global_position + (follow as Vector3)
		await ticks(1)
		if i == 2:
			key(KEY_F, false); key(KEY_G, false)
			if dir: key(dir, false)
		if b.damage_percent > was + 0.01:
			hits += 1; was = b.damage_percent
			if first < 0: first = i + 1
	return [hits, b.damage_percent, first]
func move_ticks(a, dir: int) -> int:      # how long one attack keeps them busy
	key(KEY_F, true)
	if dir: key(dir, true)
	var n := 0
	for i in 90:
		await ticks(1)
		if i == 2:
			key(KEY_F, false)
			if dir: key(dir, false)
		if a.move_name != "": n = i + 1
		elif n > 0: break
	return n
func run_speed(a) -> float:      # top speed holding forward
	var top := 0.0
	key(KEY_D, true)
	for i in 40:
		await ticks(1); top = maxf(top, absf(a.velocity.x))
	key(KEY_D, false); await ticks(8)
	return top
func froth_height(a) -> float:
	var low: float = a.global_position.y; var top := low
	await special_key(KEY_W)
	for i in 50:
		await ticks(1); top = maxf(top, a.global_position.y)
	return top - low

func run() -> void:
	var only := OS.get_cmdline_user_args()
	var foes: Array = roster() if only.is_empty() else Array(only)
	var ground := {"PULSE": [0, 7.0], "HANDLE HOOK": [1, 10.0], "WHIPPED PEAK": [KEY_W, 9.0], "SPILL": [KEY_S, 7.0]}
	for foe in foes:
		for face in [1, -1]:
			await launch(ME, foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			for label in ground:
				await place(a, b, 1.12, face)
				var dir: int = ground[label][0]
				await hit(fwd(face) if dir == 1 else dir); await ticks(40)
				check(a.last_move == label and near(b.damage_percent, ground[label][1]), "%s vs %s face %d dmg %.1f did %s" % [label, foe, face, b.damage_percent, a.last_move])
			await place(a, b, -1.12, face)
			await hit(0); await ticks(36)
			check(a.last_move == "PULSE" and near(b.damage_percent, 7.0), "PULSE behind vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "BACKWASH" and near(b.damage_percent, 10.0) and a.facing == face, "BACKWASH vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["BLEND", 0, 1.12, 0.8, 0.0], ["CREAM TOP", 1, 1.12, 0.6, 9.0], ["GRIND", KEY_S, 0.12, 3.0, 10.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(50)
				check(a.last_move == row[0] and b.damage_percent > 0 and (row[4] == 0.0 or near(b.damage_percent, row[4])), "%s vs %s face %d dmg %.1f did %s" % [row[0], foe, face, b.damage_percent, a.last_move])
			# up air, the opponent held overhead
			await place(a, b, 6.0, face); b.set_physics_process(false)
			a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1 * face, 4.7, 0); await ticks(2)
			key(KEY_W, true); key(KEY_F, true)
			for i in 30:
				if i == 3: key(KEY_W, false); key(KEY_F, false)
				b.global_position = a.global_position + Vector3(0.1 * face, 1.7, 0); await ticks(1)
			b.set_physics_process(true)
			check(a.last_move == "SHAKEN" and near(b.damage_percent, 9.0), "SHAKEN overhead vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			await place(a, b, 5.0, face); await ticks(40)      # the opponent was overhead: let them land first
			await place(a, b, 3.0, face); await ticks(6)
			await special_key(0); await ticks(50)
			check(a.last_move == "Espresso Shot" and near(b.damage_percent, 5.0) and near(a.caffeine, 0.1), "Espresso Shot vs %s face %d dmg %.1f bar %.2f" % [foe, face, b.damage_percent, a.caffeine])
			await place(a, b, 1.6, face)
			await special_key(fwd(face)); await ticks(70)
			check(a.last_move == "Frappe Dash" and near(b.damage_percent, 8.0) and (a.global_position.x - b.global_position.x) * face > 0.3 and a.passing.is_empty(), "Frappe Dash vs %s face %d dmg %.1f, comes out %.2f m past them" % [foe, face, b.damage_percent, (a.global_position.x - b.global_position.x) * face])
			await place(a, b, 5.0, face); await ticks(20)
			await place(a, b, 1.12, face)
			await special_key(KEY_W); await ticks(50)
			check(a.last_move == "Froth Up" and b.damage_percent > 5.9 and b.damage_percent < 10.1, "Froth Up catches %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, 5.0, face); await ticks(20); await place(a, b, 5.0, face); key(fwd(face), true)
			for i in 70:
				await ticks(1)
				if absf(a.global_position.x - b.global_position.x) < 2.1: break
			key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(24)
			check(a.last_move == "ROLLING BOIL" and near(b.damage_percent, 9.0), "ROLLING BOIL vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
	await launch(ME, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var per: float = float(a.kit.caffeine.per_damage)
	for face in [1, -1]:
		# reach and misses
		for row in [[0, 3.4], [1, 3.4], [KEY_W, 3.4], [KEY_S, 3.4]]:
			await place(a, b, row[1], face)
			await hit(fwd(face) if row[0] == 1 else row[0]); await ticks(40)
			check(b.damage_percent == 0, "%s misses at %.1f" % [a.last_move, row[1]])
		await place(a, b, 1.9, face); await hit(KEY_S); await ticks(40)
		check(near(b.damage_percent, 7.0), "the Spill puddle reaches 1.9 m along the floor, dmg %.1f" % b.damage_percent)
		await place(a, b, 1.12, face); b.set_physics_process(false); b.global_position.y = 1.6; await ticks(2)
		await hit(KEY_S); await ticks(40); b.set_physics_process(true)
		check(b.damage_percent == 0, "the Spill is a low hit: it passes under someone 1.6 m up, dmg %.1f" % b.damage_percent)
		await place(a, b, -1.12, face); await hit(fwd(face)); await ticks(40)
		check(b.damage_percent == 0, "Handle Hook does not hit behind them")
		await place(a, b, 2.6, face); await hit(0); await ticks(40)
		check(b.damage_percent == 0 and a.caffeine == 0.0, "a Pulse that misses stores nothing")
		# one press is one move, and a landed hit feeds the bar by its damage
		await place(a, b, 1.12, face)
		for i in 3: await hit(0, 2)
		await ticks(50)
		check(near(b.damage_percent, 7.0) and near(a.caffeine, 7.0 * per), "mashing F during one Pulse is still one Pulse: dmg %.1f bar %.2f" % [b.damage_percent, a.caffeine])
		# the whole of each air move that hits more than once, from a real height
		await place(a, b, 6.0, face); a.global_position = Vector3(0, 2.4, 0); a.velocity = Vector3.ZERO; a.facing = face
		await pin(a, b, 1.0, -0.2)
		var got: Array = await count_hits(a, b, 0, false, 70, Vector3(face, -0.2, 0))
		check(a.last_move == "BLEND" and got[0] == 3 and near(got[1], 8.0), "Blend from 2.4 m: %d hits, %.1f damage" % [got[0], got[1]])
		unpin(b)
		# a hit ends their move
		await place(a, b, 1.12, face)
		key(KEY_F, true); key(fwd(face), true); await ticks(2); key(KEY_F, false); key(fwd(face), false)
		a.hit_source = b; a.receive_contact_hit(6.0, Vector3(-face, 0.3, 0), 3.0, a.global_position + Vector3(0, 0.8, 0), "body"); await ticks(14)
		check(a.move_name == "" and b.damage_percent == 0, "a hit interrupts their attack")

	# ---------------- Caffeine ----------------
	# hits needed to fill the bar
	await place(a, b, 1.12, 1); await pin(a, b, 1.12)
	var presses := 0
	for i in 20:
		if a.state != "": break
		await hit(0); presses += 1
		await idle(a); b.damage_percent = 0.0
	check(presses == 8 and a.state == "buzzed", "the bar fills on the %dth Pulse that lands (7 damage each, %.0f damage in all)" % [presses, 1.0 / per])
	unpin(b)
	# seconds of Top Up to fill it
	await place(a, b, 6.0, 1)
	var took: int = await top_up(a)
	var thermos_mid: bool = a._thermos.visible
	check(took > 0 and absf(took * DT - 2.45) < 0.12 and thermos_mid, "Top Up fills an empty bar in %.2f s of holding down + G (thermos out: %s)" % [took * DT, thermos_mid])
	await ticks(40)
	check(not a._thermos.visible and a.move_name == "" and a.state == "buzzed", "the thermos is put away and they are Buzzed: %s" % a.state)
	# Buzzed lasts about six seconds, then the Crash about three, then the bar is empty
	var buzzed_for := 0
	var t0 := 0
	for i in 800:
		await ticks(1); t0 += 1
		if a.state != "buzzed": break
	buzzed_for = t0 + 40
	var crash_for := 0; var gained := 0.0
	for i in 800:
		if a.state != "crash": break
		await ticks(1); crash_for += 1; gained = maxf(gained, a.caffeine)
	check(absf(buzzed_for * DT - 6.0) < 0.1 and absf(crash_for * DT - 3.0) < 0.1 and a.state == "" and a.caffeine == 0.0 and gained == 0.0, "Buzzed %.2f s, then Crash %.2f s, then an empty bar (%.2f)" % [buzzed_for * DT, crash_for * DT, a.caffeine])

	# speed, attack speed and hit counts in the three states
	var rows := {}
	for state in ["normal", "buzzed", "crash"]:
		await place(a, b, 6.0, 1)
		if state != "normal":
			await top_up(a); await idle(a)
			if state == "crash": await wait_state(a, "crash")
		b.set_physics_process(false); b.global_position = Vector3(7.4, 0, 0)
		a.global_position = Vector3(-6.0, a.global_position.y, 0); await ticks(3)
		var left: float = a.state_left
		var speed: float = await run_speed(a)
		a.global_position = Vector3(-2.0, a.global_position.y, 0); a.velocity = Vector3.ZERO; a.facing = 1.0; await ticks(3)
		var hook: int = await move_ticks(a, KEY_D)
		await idle(a)
		a.global_position = Vector3(-2.0, a.global_position.y, 0); a.velocity = Vector3.ZERO; a.facing = 1.0; await ticks(2)
		await pin(a, b, 1.12)
		var pulse: Array = await count_hits(a, b, 0, false, 42)
		unpin(b)
		rows[state] = [speed, hook, pulse[0], pulse[1], pulse[2]]
		check(a.state == ("" if state == "normal" else state), "still %s after the measurements (%.1f s left)" % [state, a.state_left])
		print("INFO %s: run %.2f m/s, Handle Hook busy %d ticks, Pulse %d hit(s) %.0f damage, first hit on tick %d" % [state, speed, hook, pulse[0], pulse[1], pulse[2]])
	check(rows.buzzed[0] > rows.normal[0] * 1.25 and rows.crash[0] < rows.normal[0] * 0.65, "run speed: normal %.2f, Buzzed %.2f, Crash %.2f m/s" % [rows.normal[0], rows.buzzed[0], rows.crash[0]])
	check(rows.buzzed[1] < rows.normal[1] - 4 and rows.crash[1] > rows.normal[1] + 7, "Handle Hook keeps them busy %d ticks normally, %d Buzzed, %d in the Crash" % [rows.normal[1], rows.buzzed[1], rows.crash[1]])
	check(rows.normal[2] == 1 and near(rows.normal[3], 7.0) and rows.buzzed[2] == 3 and near(rows.buzzed[3], 13.0) and rows.crash[2] == 1 and near(rows.crash[3], 7.0), "Pulse: %d hit normally, %d Buzzed (%.0f damage), %d in the Crash" % [rows.normal[2], rows.buzzed[2], rows.buzzed[3], rows.crash[2]])
	# the other three spins, Buzzed
	for row in [["BLEND", 0, false, 4.0, 5, 12.0, 3, 8.0, Vector3(1.0, -0.2, 0)], ["GRIND", KEY_S, false, 7.0, 4, 15.0, 1, 10.0, Vector3(0.1, -1.0, 0)], ["Frappe Dash", KEY_D, true, 0.0, 4, 14.0, 2, 8.0, null]]:
		for hot in [false, true]:
			await place(a, b, 6.0, 1)
			if hot:
				await top_up(a); await idle(a)
			a.global_position = Vector3(-2.0, a.global_position.y + row[3], 0); a.velocity = Vector3.ZERO; a.facing = 1.0
			await pin(a, b, 1.5)
			var got: Array = await count_hits(a, b, row[1], row[2], 70, row[8])
			unpin(b)
			var want_hits: int = row[4] if hot else row[6]; var want_damage: float = row[5] if hot else row[7]
			check(a.last_move == row[0] and got[0] == want_hits and near(got[1], want_damage), "%s %s: %d hits, %.0f damage" % [row[0], "Buzzed" if hot else "normal", got[0], got[1]])

	# nothing fills the bar while Buzzed or in the Crash, by hits or by Top Up
	await place(a, b, 6.0, 1); await top_up(a); await idle(a)
	a.global_position.x = -2.0; await pin(a, b, 1.12)
	var left_before: float = a.state_left
	await hit(0); await ticks(40)
	check(b.damage_percent > 12.0 and a.state == "buzzed" and a.state_left < left_before, "hits landed while Buzzed do not extend it: %.2f s left, was %.2f" % [a.state_left, left_before])
	unpin(b); b.global_position.x = 7.0
	await idle(a)
	left_before = a.state_left
	key(KEY_S, true); key(KEY_G, true); await ticks(50); key(KEY_G, false); key(KEY_S, false)
	check(a.last_move == "Top Up" and a.state == "buzzed" and absf((left_before - a.state_left) - 50 * DT) < 0.05, "Top Up while Buzzed pours nothing and adds no time (%.2f s passed of %.2f)" % [left_before - a.state_left, 50 * DT])
	await wait_state(a, "crash"); await idle(a)
	key(KEY_S, true); key(KEY_G, true); await ticks(60); key(KEY_G, false); key(KEY_S, false)
	check(a.state == "crash" and a.caffeine == 0.0, "Top Up in the Crash gains nothing: bar %.2f" % a.caffeine)
	# being hit does not end Buzzed
	await place(a, b, 6.0, 1); await top_up(a); await idle(a)
	a.hit_source = b; a.receive_contact_hit(8.0, Vector3(-1, 0.3, 0), 3.0, a.global_position + Vector3(0, 0.8, 0), "body"); await ticks(30)
	check(a.state == "buzzed" and a.damage_percent > 0, "a hit does not end Buzzed")
	# Top Up is stopped by a hit
	await place(a, b, 6.0, 1)
	key(KEY_S, true); key(KEY_G, true); await ticks(60)
	var bar_at_hit: float = a.caffeine
	a.hit_source = b; a.receive_contact_hit(5.0, Vector3(-1, 0.3, 0), 2.0, a.global_position + Vector3(0, 0.8, 0), "body"); await ticks(3)
	var stopped: bool = a.move_name == ""
	await ticks(50)
	check(stopped and bar_at_hit > 0.1 and near(a.caffeine, bar_at_hit) and not a._thermos.visible and a.state == "", "a hit stops Top Up: bar stays at %.2f with G still held, thermos gone" % a.caffeine)
	key(KEY_G, false); key(KEY_S, false); await idle(a)
	await hit(0); await ticks(4)
	check(a.move_name == "PULSE", "and they can act again straight after the hitstun")
	# letting go early keeps what was poured
	await place(a, b, 6.0, 1)
	key(KEY_S, true); key(KEY_G, true); await ticks(70); key(KEY_G, false); key(KEY_S, false); await ticks(40)
	check(a.caffeine > 0.3 and a.caffeine < 0.45 and a.move_name == "" and a.state == "", "70 ticks of Top Up leaves the bar at %.2f" % a.caffeine)

	# mashing everything for 40 s: Buzzed never lasts longer than one stretch and never comes back before a whole Crash
	await place(a, b, 1.3, 1)
	b.set_physics_process(false)
	var longest := 0; var run_now := 0; var returns := []; var since_end := -1; var crash_seen := 0; var grew := 0.0; var bar_was := 0.0; var times := 0
	var plan := [[KEY_F, 0], [KEY_G, KEY_S], [KEY_F, KEY_D], [KEY_G, KEY_S], [KEY_G, 0], [KEY_G, KEY_S], [KEY_F, KEY_W], [KEY_G, KEY_D], [KEY_G, KEY_S], [KEY_F, KEY_S], [KEY_G, KEY_A]]
	for i in 2400:
		var step: Array = plan[(i / 9) % plan.size()]
		if i % 9 == 0:
			if step[1]: key(step[1], true)
			key(step[0], true)
		if i % 9 == 7:
			key(step[0], false)
			if step[1]: key(step[1], false)
		await ticks(1)
		b.global_position = Vector3(a.global_position.x + 1.15 * a.facing, a.global_position.y, 0); b.damage_percent = 0.0; b.hitstun = 0.0
		if a.global_position.y < -3.0 or absf(a.global_position.x) > 6.5:
			a.global_position = Vector3(0, 0.1, 0); a.velocity = Vector3.ZERO
		if a.state == "buzzed":
			if run_now == 0:
				times += 1
				if since_end >= 0: returns.append([since_end, crash_seen])
			run_now += 1; longest = maxi(longest, run_now)
		else:
			if run_now > 0: since_end = 0; crash_seen = 0
			run_now = 0
			if since_end >= 0: since_end += 1
			if a.state == "crash": crash_seen += 1
		if a.state != "": grew = maxf(grew, a.caffeine - bar_was) if a.state == "crash" else grew
		bar_was = a.caffeine
	for k in [KEY_F, KEY_G, KEY_S, KEY_D, KEY_W, KEY_A]: key(k, false)
	b.set_physics_process(true)
	var soonest := 99999; var least_crash := 99999
	for r in returns: soonest = mini(soonest, r[0]); least_crash = mini(least_crash, r[1])
	check(times >= 3 and longest <= 362 and longest >= 355, "mashing every input for 40 s: Buzzed %d times, longest unbroken stretch %.2f s" % [times, longest * DT])
	check(not returns.is_empty() and least_crash >= 178 and soonest >= 178 + 100, "the soonest return to Buzzed was %.2f s after it ended, and it always included a whole Crash (shortest %.2f s); the bar gained %.2f in a Crash" % [soonest * DT, least_crash * DT, grew])

	# Froth Up: the same rise in every state, and the Crash does not slow them until they land
	var rises := {}
	for state in ["normal", "buzzed", "crash"]:
		await place(a, b, 6.0, 1)
		if state != "normal":
			await top_up(a); await idle(a)
			if state == "crash": await wait_state(a, "crash")
		rises[state] = await froth_height(a)
		if state == "crash":
			# again from high up, so there is air left after the rise: drift and attack at the ordinary speed until they land
			await idle(a)
			b.set_physics_process(false); b.global_position = Vector3(7.4, 0, 0)
			a.global_position = Vector3(-5.0, 6.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
			await special_key(KEY_W); await ticks(38)
			var ok_state: bool = a.state == "crash" and not a.is_grounded() and a.move_name == ""
			key(KEY_D, true); var drift := 0.0
			for i in 22:
				await ticks(1); drift = maxf(drift, absf(a.velocity.x))
			key(KEY_D, false)
			key(KEY_F, true); await ticks(3); key(KEY_F, false)
			var air_move: String = a.move_name; var air_rate: float = a.rate
			await idle(a)
			var ground_crash: bool = a.state == "crash"
			var ground_busy: int = await move_ticks(a, 0) if ground_crash else -1
			unpin(b)
			check(ok_state and drift > rows.normal[0] * 0.95, "in the Crash, after Froth Up and before landing: drift %.2f m/s (Crash ground speed %.2f, normal %.2f)" % [drift, rows.crash[0], rows.normal[0]])
			print("INFO Crash: %s after Froth Up plays at x%.2f in the air; the next ground Pulse is busy %d ticks (still in the Crash: %s)" % [air_move, air_rate, ground_busy, ground_crash])
			check(air_move == "BLEND" and air_rate == 1.0 and ground_crash and ground_busy >= 31, "the Crash slows attacks again only after they land: Blend at x%.2f in the air, Pulse %d ticks on the ground (24 normally)" % [air_rate, ground_busy])
	check(rises.normal > 2.6 and rises.normal < 5.0 and absf(rises.buzzed - rises.normal) < 0.05 and absf(rises.crash - rises.normal) < 0.05, "Froth Up rises %.2f m normally, %.2f Buzzed, %.2f in the Crash" % [rises.normal, rises.buzzed, rises.crash])
	# one Froth Up and one Frappe Dash per airtime
	await place(a, b, 6.0, 1); a.global_position.y = 6.0; await ticks(2)
	await special_key(KEY_W); await ticks(40)
	var was_move: String = a.move_name
	await special_key(KEY_W); await ticks(3)
	check(was_move == "" and a.move_name == "" and a.recovery_spent, "one Froth Up per airtime")
	await place(a, b, 6.0, 1); a.global_position.y = 7.0; await ticks(2)
	await special_key(KEY_D); await ticks(40)
	var x_then: float = a.global_position.x
	await special_key(KEY_D); await ticks(6)
	check(a.move_name == "" and a.frappe_spent and x_then > a.global_position.x - 1.0, "one Frappe Dash per airtime")
	await idle(a)
	await special_key(KEY_D); await ticks(4)
	check(a.move_name == "Frappe Dash", "and it is back after landing")

	# the body: the crouch, planted skids, cleanup
	await place(a, b, 6.0, 1); await ticks(30)
	var stand_head: float = a.bone_at("Head").y - a.global_position.y
	key(KEY_S, true); await ticks(40)
	var duck_head: float = a.bone_at("Head").y - a.global_position.y
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(45)
	var after_head: float = a.bone_at("Head").y - a.global_position.y
	key(KEY_S, false); await ticks(30)
	check(duck_head < stand_head - 0.45 and after_head < stand_head - 0.45 and a.last_move == "SPILL", "the crouch lowers the cream from %.2f to %.2f m, and they stay down (%.2f) after a Spill with down held" % [stand_head, duck_head, after_head])
	await place(a, b, 5, 1); await ticks(40)
	var drift2 := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift2 = maxf(drift2, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.poses.lowest)
	check(drift2 < 0.004 and sink > -0.002 and sink < 0.01, "idle skids planted: drift %.4f, lowest point of the body %.3f m above the floor" % [drift2, sink])
	await ticks(60)
	check(a.fx.active_count() == 0 and not a._thermos.visible and not a._face.visible, "effects clean themselves up: %d" % a.fx.active_count())
	await top_up(a); await ticks(20)
	var face_on: bool = a._face.visible
	a.lose_stock(); await ticks(2)
	check(face_on and a.state == "" and a.caffeine == 0.0 and a.buzz == 0.0, "losing a stock clears the bar and Buzzed (the Buzzed face was showing: %s)" % face_on)
	await place(a, b, 6.0, 1); await top_up(a); await wait_state(a, "crash"); a.lose_stock(); await ticks(2)
	check(a.state == "" and a.caffeine == 0.0 and a.sag == 0.0, "losing a stock clears the Crash")

	await launch(ME, "teknium", "bot")
	a = arena.fighters[0]; b = arena.fighters[1]
	a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
	var used := {}; var dealt := 0.0; var was := 0.0; var buzzes := 0; var last_state := ""
	for i in 3600:
		await ticks(1); used[a.last_move] = true
		dealt += maxf(0.0, b.damage_percent - was); was = b.damage_percent
		if a.state == "buzzed" and last_state != "buzzed": buzzes += 1
		last_state = a.state
		if b.damage_percent > 60 or i % 900 == 899:
			b.reset_fighter(Vector3(1, 0, 0), true); was = 0.0
			if a.global_position.y < -2.0 or a.stocks < 3: a.reset_fighter(Vector3(-3, 0, 0), true)
	used.erase("")
	check(dealt > 10, "CPU lands hits: %.1f, Buzzed %d time(s), with %s" % [dealt, buzzes, used.keys()])
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("COFFEEBLENDER_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
