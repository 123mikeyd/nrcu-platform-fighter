extends "res://tests/newcomer_kit_base.gd"
# Sahil's Multiverse kit. Real key events in real matches.
#   -- quick   only against Teknium        -- duck   what his crouch and his chibi style duck
const STYLES := ["ink", "samurai", "mecha", "chibi"]

# Staged entry into a style for the attack checks. The specials themselves are tested with real keys.
func into(a, style: String) -> void:
	a.set_form(style, false)
	a.sword_out = style == "samurai"
	await ticks(8)

func run_in(a, b, face: int) -> void:
	key(fwd(face), true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.0: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(22)

func overhead(a, b, face: int, rise := 1.7) -> void:
	b.set_physics_process(false)
	a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(face * .1, 3 + rise, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 30:
		if i == 3: key(KEY_W, false); key(KEY_F, false)
		b.global_position = a.global_position + Vector3(face * .1, rise, 0); await ticks(1)
	b.set_physics_process(true)

# Presses the given specials in turn, one every `every` ticks, and notes his state on every tick.
func mash(a, face: int, dirs: Array, frames: int, every := 45) -> Array:
	var rows := []; var n := 0; var code := 0
	for t in frames:
		var phase := t % every
		if phase == 0:
			var dir: int = dirs[n % dirs.size()]; n += 1
			code = fwd(face) if dir == 1 else dir
			if code: key(code, true)
			key(KEY_G, true)
		elif phase == 3:
			key(KEY_G, false)
			if code: key(code, false)
		await ticks(1)
		var chips := {}
		for style in STYLES: chips[style] = a.lock_chips[style].node.visible
		rows.append({"form": a.form, "left": a.form_left, "move": a.move_name, "locks": a.locks.duplicate(), "chips": chips, "sketch": a.sketching})
	key(KEY_G, false)
	if code: key(code, false)
	return rows

# Each unbroken stretch in one style: [style, first tick, last tick].
func stretches(rows: Array) -> Array:
	var out := []
	for t in rows.size():
		var f: String = rows[t].form
		if f == "": continue
		if out.is_empty() or out[-1][0] != f or out[-1][2] != t - 1: out.append([f, t, t])
		else: out[-1][2] = t
	return out

# A Mecha Boost from the floor: [height of the top, ticks from the top back to the floor].
func boost_fall(a) -> Array:
	await special_key(KEY_W)
	var apex := 0.0; var apex_tick := -1
	for i in 260:
		await ticks(1)
		if apex_tick < 0:
			apex = maxf(apex, a.global_position.y)
			if i > 6 and a.velocity.y <= 0.0: apex_tick = i
		elif a.is_grounded(): return [apex, i - apex_tick]
	return [apex, 999]

# Ticks from standing still in the air at `height` to the floor.
func drop(a, height: float) -> int:
	a.global_position.y = height; a.velocity = Vector3.ZERO; await ticks(1)
	for i in 240:
		await ticks(1)
		if a.is_grounded(): return i
	return 999

func duck_table() -> void:
	for who in preload("res://scripts/release_scope.gd").PLAYABLE:
		await launch(who, "sahil")
		var a = arena.fighters[0]; var b = arena.fighters[1]
		for action in ["G", "F", "sideF"]:
			var got := []
			for mode in ["stand", "crouch", "chibi"]:
				await place(a, b, 1.12, 1)
				if mode == "chibi": await into(b, "chibi")
				if mode == "crouch": key(KEY_DOWN, true)
				await ticks(22)
				if mode == "crouch": check(b.poses.squat > .99, "crouching vs " + who)
				if action == "G": await special_key(0, 12)
				else: await hit(KEY_D if action == "sideF" else 0)
				await ticks(65)
				got.append(b.damage_percent)
				key(KEY_DOWN, false)
			await ticks(3)
			print("DUCK ", who, " ", action, " ", got[0], " ", got[1], " ", got[2])
	print("DUCK_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("duck"):
		await duck_table(); return
	var foes: Array = ["teknium"] if args.has("quick") else preload("res://scripts/release_scope.gd").PLAYABLE
	for arg in args:
		if arg.begins_with("only="): foes = Array(arg.trim_prefix("only=").split(","))
	var ground := {"SIGHT": [0, 3.0], "CROSS OUT": [1, 10.0], "HIGHLIGHT": [KEY_W, 8.0], "HORIZON": [KEY_S, 7.0]}
	for foe in foes:
		for face in [1, -1]:
			await launch("sahil", foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			# ---------- himself ----------
			for label in ground:
				await place(a, b, 1.12, face)
				var dir: int = ground[label][0]
				await hit(fwd(face) if dir == 1 else dir); await ticks(32)
				check(a.form == "" and a.last_move == label and near(b.damage_percent, ground[label][1]), "%s vs %s face %d dmg %.1f did %s" % [label, foe, face, b.damage_percent, a.last_move])
			await place(a, b, 1.12, face)
			for i in 2:
				await hit(0, 2); await ticks(9)
			await ticks(40)
			check(a.last_move == "FRAME" and near(b.damage_percent, 9.0), "sight then frame vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(30)
			check(a.last_move == "BLIND SPOT" and b.damage_percent > 9 and a.facing == face, "BLIND SPOT vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["SPREAD", 0, 1.12, 0.8], ["VANISHING POINT", 1, 1.12, 0.6], ["DROP SHADOW", KEY_S, 0.12, 3.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(45)
				check(a.last_move == row[0] and b.damage_percent > 0, "%s vs %s face %d dmg %.1f" % [row[0], foe, face, b.damage_percent])
			await place(a, b, 5.0, face); await run_in(a, b, face)
			check(a.last_move == "SMUDGE" and b.damage_percent > 7.9, "SMUDGE slides in vs %s, dmg %.1f did %s" % [foe, b.damage_percent, a.last_move])
			await place(a, b, 6.0, face); await overhead(a, b, face)
			check(a.last_move == "ZENITH" and b.damage_percent > 7.9, "ZENITH overhead vs %s, dmg %.1f" % [foe, b.damage_percent])
			# ---------- the four changes, by real keys ----------
			await place(a, b, 6.0, face); await ticks(30)      # let the last launch finish before placing again
			await place(a, b, 3.0, face)
			await special_key(0); await ticks(50)
			check(a.last_move == "Ink Stroke" and a.form == "ink" and near(b.damage_percent, 6.0), "Ink Stroke vs %s face %d dmg %.1f form %s" % [foe, face, b.damage_percent, a.form])
			await place(a, b, 1.6, face)
			await special_key(fwd(face)); await ticks(45)
			check(a.last_move == "Samurai Draw" and a.form == "samurai" and a.sword_out and near(b.damage_percent, 9.0), "Samurai Draw vs %s face %d dmg %.1f form %s" % [foe, face, b.damage_percent, a.form])
			check((a.global_position.x - b.global_position.x) * face > 0.3 and a.passing.is_empty(), "Samurai Draw ends past %s face %d: %.2f, passing %d" % [foe, face, (a.global_position.x - b.global_position.x) * face, a.passing.size()])
			await place(a, b, 6.0, face); await ticks(30)      # the draw throws the target back toward his start
			await place(a, b, 1.12, face); await special_key(KEY_W); await ticks(45)
			check(a.form == "mecha" and near(b.damage_percent, 8), "Mecha Boost vs %s %d dmg %.1f form %s" % [foe, face, b.damage_percent, a.form])
			await place(a, b, 1.12, face); await special_key(KEY_S); await ticks(30)
			check(a.form == "chibi" and near(b.damage_percent, 3), "Chibi Pop vs %s %d dmg %.1f form %s" % [foe, face, b.damage_percent, a.form])
			# ---------- ink: the same attacks, and each leaves a stroke that hits again ----------
			await place(a, b, 1.12, face); await into(a, "ink")
			await hit(0); await ticks(60)
			check(a.last_move == "SIGHT" and near(b.damage_percent, 6.0), "ink SIGHT and its hanging stroke vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
			# ---------- samurai: sword cuts ----------
			for row in [["KESA", 0, 1.8, 12.0], ["KESA", 1, 1.8, 12.0], ["MOONRISE", KEY_W, 1.12, 10.0], ["REAP", KEY_S, 1.5, 9.0]]:
				await place(a, b, row[2], face); await into(a, "samurai")
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(44)
				check(a.last_move == row[0] and near(b.damage_percent, row[3]), "samurai %s vs %s face %d dmg %.1f did %s" % [row[0], foe, face, b.damage_percent, a.last_move])
			await place(a, b, 5.0, face); await into(a, "samurai"); await run_in(a, b, face)
			check(a.last_move == "PASSING CUT" and near(b.damage_percent, 11.0), "samurai PASSING CUT vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["CRESCENT", 0, 1.3, 0.75], ["CRESCENT", 1, 1.3, 0.75], ["PLUNGE", KEY_S, 0.12, 3.0]]:
				await place(a, b, row[2], face, row[3]); await into(a, "samurai")
				a.position = Vector3(-face * row[2], row[3], 0); a.velocity = Vector3.ZERO; await ticks(1)
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(45)
				check(a.last_move == row[0] and b.damage_percent > 8.9, "samurai %s vs %s face %d dmg %.1f did %s" % [row[0], foe, face, b.damage_percent, a.last_move])
			await place(a, b, 6.0, face); await into(a, "samurai"); await overhead(a, b, face, 2.0)
			check(a.last_move == "HIGH MOON" and near(b.damage_percent, 10.0), "samurai HIGH MOON vs %s dmg %.1f did %s" % [foe, b.damage_percent, a.last_move])
			# ---------- mecha: heavier hits ----------
			for row in [["PISTON", 0, 13.0], ["PISTON", 1, 13.0], ["QUAKE", KEY_S, 10.4], ["HIGHLIGHT", KEY_W, 10.4]]:
				await place(a, b, 1.12, face); await into(a, "mecha")
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(46)
				check(a.last_move == row[0] and near(b.damage_percent, row[2]), "mecha %s vs %s face %d dmg %.2f did %s" % [row[0], foe, face, b.damage_percent, a.last_move])
			await place(a, b, -1.12, face); await into(a, "mecha"); a.facing = face
			await hit(KEY_S); await ticks(46)
			check(a.last_move == "QUAKE" and near(b.damage_percent, 10.4), "mecha QUAKE reaches behind vs %s face %d dmg %.2f" % [foe, face, b.damage_percent])
			# ---------- chibi: quick and weak ----------
			for row in [["BONK", 0, 0.95, 0.0, 4.0], ["BONK", 1, 0.95, 0.0, 4.0], ["TANTRUM", KEY_S, 0.95, 0.0, 4.0], ["CANNONBALL", 0, 0.9, 0.5, 4.0], ["BELLY FLOP", KEY_S, 0.12, 2.6, 5.0]]:
				await place(a, b, row[2], face, row[3]); await into(a, "chibi")
				a.position = Vector3(-face * row[2], row[3] if row[3] > 0 else a.position.y, 0); a.velocity = Vector3.ZERO; await ticks(1)
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(40)
				check(a.last_move == row[0] and near(b.damage_percent, row[4]), "chibi %s vs %s face %d dmg %.1f did %s" % [row[0], foe, face, b.damage_percent, a.last_move])
			await place(a, b, 6.0, face); await into(a, "chibi"); await overhead(a, b, face, 0.55)
			check(a.last_move == "BOING" and near(b.damage_percent, 4.0), "chibi BOING overhead vs %s dmg %.1f did %s" % [foe, b.damage_percent, a.last_move])
	# ================= the rules =================
	await launch("sahil", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var kinds := {"ink": 0, "samurai": 1, "mecha": KEY_W, "chibi": KEY_S}
	for face in [1, -1]:
		# A style lasts about 4.5 s from the change, shows its readout, then he is himself again.
		for style in STYLES:
			await place(a, b, 6.0, face)
			var dir: int = kinds[style]
			await special_key(fwd(face) if dir == 1 else dir)
			var changed := -1; var ended := -1; var shown := true; var bar_first := 0.0; var bar_late := 0.0; var crossed := false
			for i in 330:
				await ticks(1)
				if changed < 0 and a.form == style: changed = i
				if changed >= 0 and ended < 0:
					if a.form == "":
						ended = i
						crossed = a.locks.has(style) and a.lock_chips[style].node.visible
					else:
						shown = shown and a.tag.visible and a.tag_name.text == a.STYLE[style].name
						if i == changed + 30: bar_first = a.tag_bar.scale.x
						if i == changed + 200: bar_late = a.tag_bar.scale.x
			check(changed >= 0 and ended - changed >= 262 and ended - changed <= 278 and shown and not a.tag.visible, "%s lasts %d ticks with its readout up, face %d" % [style, ended - changed, face])
			check(bar_first > 0.8 and bar_late < 0.35 and bar_late > 0.1, "%s readout drains: %.2f then %.2f" % [style, bar_first, bar_late])
			check(a.size > 0.99 and a.kit.slots.jab == "SIGHT" and is_equal_approx(a._body_capsule(a).shape.radius, 0.55), "back to himself after %s" % style)
			check(crossed, "%s is crossed out the moment its bar empties, and the chip shows it" % style)
		# The body really changes.
		await place(a, b, 6.0, face); await special_key(KEY_S); await ticks(40)
		var small_top: float = a.bone_at("Head").y - a.global_position.y
		check(a.size < 0.43 and small_top < 0.75 and is_equal_approx(a._body_capsule(a).shape.radius, 0.3) and a.skeleton.get_bone_pose_scale(a._head).x > 3.0, "chibi is small with a big head: size %.2f head joint at %.2f" % [a.size, small_top])
		var foot: float = minf(a.bone_at("LeftFoot").y, a.bone_at("RightFoot").y) - a.global_position.y
		check(foot > 0.03 and foot < 0.09 and a.is_grounded(), "chibi feet on the floor: ankle %.3f" % foot)
		await place(a, b, 6.0, face); await special_key(fwd(face)); await ticks(40)
		check(a.looks.sword.visible and not a.looks.hilt.visible and a.looks.body.get_surface_override_material(0) == a.looks.mats.samurai, "samurai: armour on, katana drawn")
		for i in 300:
			await ticks(1)
			if a.form == "": break
		check(not a.looks.sword.visible and not a.looks.hilt.visible and a.looks.body.get_surface_override_material(0) == a.looks.base_mat, "the katana and armour exist only in samurai style")
		# One style at a time: another special swaps it and restarts the clock.
		await place(a, b, 6.0, face); await special_key(0); await ticks(60)
		var ink_left: float = a.form_left
		await special_key(fwd(face)); await ticks(30)
		check(a.form == "samurai" and a.form_left > ink_left and a.form_left > 3.9, "ink swaps to samurai and the clock restarts: %.2f" % a.form_left)
		check(a.locks.has("ink") and a.lock_chips.ink.node.visible and not a.lock_chips.samurai.node.visible and a.lock_chips.ink.bar.scale.x > 0.75, "the style he swapped away from is crossed out: ink chip up, %.2f s left" % float(a.locks.get("ink", 0.0)))
		# The special of the style he is already in still attacks at full strength, and does not refill the bar.
		a.position.x = b.position.x - face * 9.0; await ticks(1)
		a.position.x = b.position.x - face * 1.6; a.velocity = Vector3.ZERO; b.damage_percent = 0.0; await ticks(30)
		var before_again: float = a.form_left
		await special_key(fwd(face)); await ticks(45)
		check(a.form == "samurai" and a.last_move == "Samurai Draw" and near(b.damage_percent, 9.0) and a.form_left < before_again - 0.5 and a.sword_out, "Samurai Draw as a samurai cuts for %.1f and does not refill the bar: %.2f from %.2f" % [b.damage_percent, a.form_left, before_again])
		# ---------------- the lock ----------------
		# A crossed-out style's special only sketches the move: no change, half the damage, and the chip jumps.
		await place(a, b, 6.0, face); await special_key(0); await ticks(30)
		await special_key(fwd(face)); await ticks(40)       # ink -> samurai by real keys: ink is now crossed out
		a.position.x = b.position.x - face * 3.0; a.velocity = Vector3.ZERO; b.damage_percent = 0.0; await ticks(2)
		var samurai_left: float = a.form_left
		await special_key(0); await ticks(10)
		check(a.form == "samurai" and a.sketching and a.move_name == "Ink Stroke" and a.lock_flash > 0.0 and a.lock_flash_style == "ink", "G while ink is crossed out: still a samurai, sketching the stroke")
		await ticks(45)
		check(a.form == "samurai" and near(b.damage_percent, 3.0) and a.form_left < samurai_left and a.marks.is_empty(), "the sketched Ink Stroke hits for %.1f, half of 6" % b.damage_percent)
		# After 3 s the cross-out is gone and the same key transforms him again, with a full bar.
		for i in 200:
			if not a.locks.has("ink"): break
			await ticks(1)
		check(not a.lock_chips.ink.node.visible and a.form == "samurai", "the ink chip is gone when the lock ends")
		await special_key(0); await ticks(30)
		check(a.form == "ink" and a.form_left > 4.0 and a.locks.has("samurai") and a.lock_chips.samurai.node.visible, "then G turns him to ink again with a full bar (%.2f s), and samurai is crossed out" % a.form_left)
		# The sketched version of each special, measured: half damage, no change.
		for row in [["ink", 0, 3.0, 3.0, "Ink Stroke"], ["samurai", 1, 1.6, 4.5, "Samurai Draw"], ["mecha", KEY_W, 1.12, 4.0, "Mecha Boost"], ["chibi", KEY_S, 1.12, 1.5, "Chibi Pop"]]:
			await place(a, b, row[2], face)
			a.set_form(row[0], false); a.set_form("", false)      # staged: that style has just ended
			await ticks(4)
			await special_key(fwd(face) if row[1] == 1 else row[1]); await ticks(50)
			check(a.form == "" and a.last_move == row[4] and near(b.damage_percent, row[3]) and a.locks.has(row[0]) and a.size > 0.99 and not a.looks.sword.visible and a.looks.now == "", "crossed-out %s is only sketched: %.1f damage, still himself" % [row[4], b.damage_percent])
		# One style cannot be held longer than one bar by repeating its special, and comes back only after the lock.
		for style in STYLES:
			var dir: int = kinds[style]
			await place(a, b, 6.0, face)
			b.set_physics_process(false); b.global_position = Vector3(0, 40, 0)      # out of the way of 13 specials
			var rows: Array = await mash(a, face, [dir], 700)
			b.set_physics_process(true)
			var runs := stretches(rows)
			var rose := false; var sketched := 0; var chip_up := true
			for t in range(1, rows.size()):
				if rows[t].form == style and rows[t - 1].form == style and rows[t].left > rows[t - 1].left + 0.0001: rose = true
				if rows[t].sketch and not rows[t - 1].sketch: sketched += 1
			var first_len: int = runs[0][2] - runs[0][1] + 1 if runs.size() > 0 else 999
			var wait: int = runs[1][1] - runs[0][2] - 1 if runs.size() > 1 else -1
			if runs.size() > 0:
				for t in range(runs[0][2] + 1, mini(runs[0][2] + 175, rows.size())): chip_up = chip_up and rows[t].chips[style] and rows[t].form == ""
			check(runs.size() >= 2 and runs[0][0] == style and first_len <= 315 and not rose, "mashing the %s special keeps the style %d ticks (one bar is 270) and never refills it" % [style, first_len])
			check(wait >= 178 and wait <= 300 and sketched >= 1 and chip_up, "%s stays crossed out for %d ticks of mashing (%d sketched presses), then returns" % [style, wait, sketched])
		# Two styles pressed in turn obey the lock: neither outlasts a bar, neither comes back inside 3 s.
		await place(a, b, 6.0, face)
		b.set_physics_process(false); b.global_position = Vector3(0, 40, 0)
		var turn_rows: Array = await mash(a, face, [0, 1], 1500)
		b.set_physics_process(true)
		var longest := 0; var soonest := 9999; var entries := {"ink": 0, "samurai": 0}; var last_exit := {}; var full := true; var refused := 0
		for run in stretches(turn_rows):
			longest = maxi(longest, run[2] - run[1] + 1)
			entries[run[0]] += 1
			if last_exit.has(run[0]): soonest = mini(soonest, run[1] - last_exit[run[0]] - 1)
			last_exit[run[0]] = run[2]
			full = full and turn_rows[run[1]].left > 4.4
		for t in range(1, turn_rows.size()):
			if turn_rows[t].sketch and not turn_rows[t - 1].sketch: refused += 1
		check(longest <= 315 and soonest >= 178 and entries.ink >= 3 and entries.samurai >= 3 and full and refused >= 4, "ink and samurai in turn for 25 s: longest stretch %d ticks, soonest return %d ticks, %d + %d swaps each with a full bar, %d presses refused" % [longest, soonest, entries.ink, entries.samurai, refused])
		# Mecha Boost is still the recovery while mecha is crossed out: it rises as himself, once per airtime, every airtime.
		await place(a, b, 6.0, face)
		a.global_position = Vector3(-face * 3.0, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
		a.set_form("mecha", false); a.set_form("", false)
		var from_y: float = a.global_position.y; var peak := from_y
		await special_key(KEY_W)
		for i in 40:
			await ticks(1); peak = maxf(peak, a.global_position.y)
		check(peak - from_y > 2.6 and a.form == "" and a.recovery_spent and a.locks.has("mecha") and a.looks.now == "", "crossed-out Mecha Boost still rises %.2f m, as himself" % (peak - from_y))
		await ticks(6); var idle: bool = a.move_name == ""
		await special_key(KEY_W); await ticks(3)
		check(idle and a.move_name == "", "and still only once per airtime")
		for i in 200:
			await ticks(1)
			if a.is_grounded(): break
		await ticks(8); from_y = a.global_position.y; peak = from_y
		var still_locked: bool = a.locks.has("mecha")
		await special_key(KEY_W)
		for i in 40:
			await ticks(1); peak = maxf(peak, a.global_position.y)
		check(still_locked and peak - from_y > 2.6 and a.form == "", "after landing it rises again (%.2f m) with mecha still crossed out" % (peak - from_y))
		# Recovery: after a Mecha Boost the armour's heavy fall waits until he has landed.
		await place(a, b, 6.0, face); await ticks(20)
		var armoured: Array = await boost_fall(a)
		var held_after: bool = a.form == "mecha" and not a.boost_air
		await ticks(10)
		var heavy: int = await drop(a, armoured[0])        # the same height again, now that he has landed
		await place(a, b, 6.0, face); await ticks(20)
		a.set_form("mecha", false); a.set_form("", false)
		var plain: Array = await boost_fall(a)              # the same boost as himself (mecha crossed out)
		var himself: bool = a.form == ""
		await place(a, b, 6.0, face)
		var light: int = await drop(a, armoured[0])
		check(held_after and himself and absi(armoured[1] - plain[1]) <= 1 and absf(armoured[0] - plain[0]) < 0.1 and armoured[1] >= light and heavy < light - 3,
			"after Mecha Boost the armour comes down from %.1f m in %d ticks, the same as himself (%d); dropped from there once landed it takes %d (himself %d)" % [armoured[0], armoured[1], plain[1], heavy, light])
		# Commit points: hit just before the change and nothing changes; just after and it holds, minus the hit's cost.
		for style in STYLES:
			var dir: int = kinds[style]
			await place(a, b, 6.0, face)
			await special_key(fwd(face) if dir == 1 else dir, 2)
			var early: bool = a.move_name != "" and a.move_clock < float(a.CHANGE[a.move_name][1]) - 0.02
			a.receive_hit(5, Vector3.RIGHT * -face, 3); await ticks(40)
			check(early and a.form == "" and a.move_name == "" and not a.tag.visible, "hit before the %s change: stays himself" % style)
			await place(a, b, 6.0, face)
			await special_key(fwd(face) if dir == 1 else dir)
			for i in 20:
				if a.form == style: break
				await ticks(1)
			var left: float = a.form_left
			a.receive_hit(9, Vector3.RIGHT * -face, 3); await ticks(2)
			check(a.form == style and a.move_name == "" and absf((left - a.form_left) - a.HIT_COST) < 0.08 and a.tag.visible, "hit after the %s change: style holds, loses %.2f s" % [style, left - a.form_left])
		# A swap that is interrupted before its commit keeps the old style.
		await place(a, b, 6.0, face); await special_key(0); await ticks(50)
		await special_key(KEY_S, 2); a.receive_hit(5, Vector3.RIGHT * -face, 3); await ticks(20)
		check(a.form == "ink", "interrupted swap keeps the old style: %s" % a.form)
		# A hit shortens the style; enough of them end it.
		await place(a, b, 6.0, face); await special_key(0); await ticks(40)
		for i in 4:
			a.receive_hit(3, Vector3.RIGHT * -face, 1); await ticks(30)
		check(a.form == "" and a.locks.has("ink"), "four hits knock him out of a style, and it is crossed out")
		# The timer running out during an attack: the attack finishes in the style, the next one is his own.
		await place(a, b, 1.8, face); await into(a, "samurai"); a.form_left = 0.12
		await hit(0); await ticks(16)
		var mid_form: String = a.form; var mid_move: String = a.move_name
		await ticks(22)
		check(mid_form == "samurai" and mid_move == "KESA" and near(b.damage_percent, 12.0) and a.looks.sword.visible, "timer ends mid-cut: the cut still lands with the sword, dmg %.1f" % b.damage_percent)
		for i in 30:
			await hit(0, 1); await ticks(1)
			if a.move_name != "" and a.move_name != "KESA": break
		check(a.form == "" and a.move_name == "SIGHT" and not a.looks.sword.visible, "then he is himself: next attack is %s in form '%s'" % [a.move_name, a.form])
		await ticks(40)
		# Stock loss.
		for style in STYLES:
			await place(a, b, 6.0, face); await into(a, style)
			if style == "ink":
				await hit(0); await ticks(20)
			var had: int = a.marks.size()
			a.lose_stock(); await ticks(3)
			check(a.form == "" and not a.tag.visible and a.marks.is_empty() and (style != "ink" or had > 0) and is_equal_approx(a._body_capsule(a).shape.radius, 0.55) and a.locks.is_empty(), "a lost stock ends %s and clears the locks" % style)
		a.reset_fighter(Vector3.ZERO, true)
		# Ledge: he falls onto it as a chibi and hangs as himself, full size, hands on the lip.
		await place(a, b, 6.0, face)
		var grab = a.ledge_grab; var lip = null
		for l in grab.ledges():
			if l.side == face: lip = l
		var spot: Vector3 = grab.hang_spot(lip.edge, lip.side)
		a.reset_fighter(Vector3(lip.side * 0.5 + spot.x, spot.y + 0.9, 0), true); a.velocity = Vector3.ZERO
		await into(a, "chibi")
		for i in 160:
			if grab.phase == "hang": break
			await ticks(1)
		await ticks(14)
		var off := 0.0
		for h in ["LeftHand", "RightHand"]:
			var p: Vector3 = grab.world(h)
			off = maxf(off, Vector2(p.x - lip.edge.x, p.y - lip.edge.y).length())
		check(grab.phase == "hang" and a.form == "" and not a.tag.visible and absf(a.model.scale.y - 1.0) < 0.01 and off < 0.1 and a.locks.has("chibi"), "a chibi grabs the ledge and hangs as himself: scale %.2f, hands %.3f m from the lip, chibi crossed out" % [a.model.scale.y, off])
		a.reset_fighter(Vector3.ZERO, true); await ticks(10)
		# In the air.
		for style in STYLES:
			var dir: int = kinds[style]
			await place(a, b, 6.0, face); a.global_position.y = 4.0; a.velocity = Vector3.ZERO; await ticks(2)
			await special_key(fwd(face) if dir == 1 else dir); await ticks(14)
			check(a.form == style and not a.is_grounded(), "%s works in the air" % style)
		await place(a, b, 6.0, face); a.global_position = Vector3(-face * 3.0, 9.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
		var x0: float = a.global_position.x
		await special_key(fwd(face)); await ticks(40)
		var first_dash: float = (a.global_position.x - x0) * face
		var x1: float = a.global_position.x
		await special_key(fwd(face)); await ticks(10)
		check(first_dash > 1.6 and a.move_name == "" and absf(a.global_position.x - x1) < 0.6 and not a.is_grounded(), "one air Samurai Draw per airtime: first %.2f m, then %.2f" % [first_dash, absf(a.global_position.x - x1)])
		for i in 200:
			await ticks(1)
			if a.is_grounded(): break
		await ticks(20); x1 = a.global_position.x
		await special_key(fwd(face)); await ticks(40)
		check((a.global_position.x - x1) * face > 1.6, "and again after landing: %.2f m" % ((a.global_position.x - x1) * face))
		# Ink: a stroke left in the air is a trap. It hits once, later, with nobody attacking.
		await place(a, b, 6.0, face); await into(a, "ink")
		await hit(0); await ticks(24)
		var mark_at: Vector3 = a.marks[0].at if a.marks.size() == 1 else Vector3.ZERO
		check(a.marks.size() == 1 and b.damage_percent == 0, "an ink strike leaves one stroke hanging")
		a.position.x += -face * 3.0; b.position.x = mark_at.x + face * 0.1; await ticks(8)
		check(near(b.damage_percent, 3.0) and a.marks.is_empty() and a.move_name == "", "the hanging stroke hits whoever walks into it: %.1f" % b.damage_percent)
		await place(a, b, 6.0, face); await into(a, "ink")
		await hit(0); await ticks(24); mark_at = a.marks[0].at if a.marks.size() == 1 else Vector3.ZERO
		await ticks(100)
		b.position.x = mark_at.x + face * 0.1; await ticks(8)
		check(b.damage_percent == 0 and a.marks.is_empty(), "the stroke dries up after 1.5 s")
		await place(a, b, 6.0, face); await into(a, "ink")
		for i in 5:
			await hit(fwd(face) if i % 2 == 0 else 0); await ticks(28)
		check(a.marks.size() <= 3, "at most three strokes hang at once: %d" % a.marks.size())
		# Samurai: longer and slower than his own side attack.
		await place(a, b, 2.5, face); await hit(fwd(face)); await ticks(40)
		check(a.last_move == "CROSS OUT" and b.damage_percent == 0, "his own side attack misses at 2.5 m")
		await place(a, b, 2.5, face); await into(a, "samurai"); await hit(fwd(face)); await ticks(40)
		check(a.last_move == "KESA" and near(b.damage_percent, 12.0), "the sword reaches at 2.5 m: %.1f" % b.damage_percent)
		var first := {}
		for style in ["", "samurai"]:
			await place(a, b, 1.3, face); await into(a, style)
			await hit(fwd(face))
			for i in 40:
				await ticks(1)
				if b.damage_percent > 0: first[style] = i; break
		check(first.has("") and first.has("samurai") and first["samurai"] > first[""] + 3, "the sword is slower: hits on tick %s against %s" % [first.get("samurai"), first.get("")])
		# Mecha: plating, weight, pace.
		await place(a, b, 6.0, face); await special_key(KEY_W); await ticks(70)
		var t0: float = a.form_left
		check(a.form == "mecha" and a.plating and a.tag_pip.visible, "mecha plating is up and shown")
		a.receive_hit(5, Vector3.RIGHT * -face, 3); await ticks(1)
		check(near(a.damage_percent, 5.0) and a.hitstun <= 0.0 and not a.plating and not a.tag_pip.visible and a.form_left > t0 - 0.1, "plating shrugs off one light hit: dmg %.1f hitstun %.2f" % [a.damage_percent, a.hitstun])
		a.receive_hit(5, Vector3.RIGHT * -face, 3); await ticks(1)
		check(near(a.damage_percent, 10.0) and a.hitstun > 0.0 and a.form_left < t0 - 0.9, "the second light hit staggers him and costs style time")
		await place(a, b, 6.0, face); await into(a, "mecha")
		a.receive_hit(10, Vector3.RIGHT * -face, 3); await ticks(1)
		check(a.hitstun > 0.0 and a.plating, "a heavy hit goes straight through the plating")
		await place(a, b, 1.12, face); await into(a, "mecha")
		await hit(0); await ticks(8)
		a.receive_hit(4, Vector3.RIGHT * -face, 3); await ticks(36)
		check(a.last_move == "PISTON" and near(b.damage_percent, 13.0), "plating carries PISTON through a light hit: dmg %.1f" % b.damage_percent)
		var fall := {}; var pace := {}
		for style in ["", "mecha", "chibi"]:
			await place(a, b, 6.0, face); await into(a, style)
			a.global_position.y = 5.0; a.velocity = Vector3.ZERO; await ticks(1)
			for i in 200:
				await ticks(1)
				if a.is_grounded(): fall[style] = i; break
			await place(a, b, 6.0, face); await into(a, style)
			var from_x: float = a.global_position.x
			key(fwd(face), true); await ticks(30); key(fwd(face), false)
			pace[style] = absf(a.global_position.x - from_x); await ticks(20)
		check(fall["mecha"] < fall[""] - 3, "mecha falls faster: %d ticks against %d" % [fall["mecha"], fall[""]])
		check(pace["mecha"] < pace[""] * 0.85 and pace["chibi"] > pace[""] * 1.05, "mecha walks slower, chibi runs faster: %.2f / %.2f / %.2f m" % [pace["mecha"], pace[""], pace["chibi"]])
		# Chibi bounces off what he lands on.
		await place(a, b, 0.12, face, 2.6); await into(a, "chibi")
		await hit(KEY_S); var bounced := false
		for i in 40:
			await ticks(1)
			if b.damage_percent > 0 and a.velocity.y > 3.0: bounced = true
		check(bounced, "BELLY FLOP bounces him back up")
	# recovery
	await place(a, b, 6.0, 1)
	a.global_position = Vector3(-3, 2.0, 0); a.velocity = Vector3.ZERO; await ticks(2)
	var low: float = a.global_position.y; var top := low
	await special_key(KEY_W)
	for i in 40:
		await ticks(1); top = maxf(top, a.global_position.y)
	check(top - low > 2.6 and top - low < 5.0, "Mecha Boost rises %.2f m" % (top - low))
	await place(a, b, 6.0, 1); a.global_position.y = 6.0; await ticks(2)
	await special_key(KEY_W); await ticks(44)
	var clock_move: String = a.move_name
	await special_key(KEY_W); await ticks(3)
	check(clock_move == "" and a.move_name == "" and a.recovery_spent, "one Mecha Boost per airtime")
	# The taunt shows every universe without changing what he is.
	await place(a, b, 5, 1); await ticks(30)
	key(KEY_E, true); await ticks(2); key(KEY_E, false)
	var seen := {}; var stayed := true
	for i in 150:
		await ticks(1); seen[a.looks.now] = true; stayed = stayed and a.form == "" and not a.tag.visible
	check(a.accepted_taunt != null and seen.size() == 5 and stayed and a.looks.now == "" and a.size > 0.99, "the taunt flips through the looks %s and ends as himself" % [seen.keys()])
	await place(a, b, 5, 1); await ticks(30)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
	check(drift < 0.012 and sink > 0.07, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	await place(a, b, 3.0, 1); await special_key(0); await ticks(20); await hit(KEY_D); await ticks(40)
	await ticks(300)
	check(a.fx.active_count() == 0 and a.strokes.is_empty() and a.marks.is_empty() and a.form == "", "effects clean themselves up: %d fx, %d strokes, %d marks" % [a.fx.active_count(), a.strokes.size(), a.marks.size()])
	await launch("sahil", "teknium", "bot")
	a = arena.fighters[0]; b = arena.fighters[1]
	a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
	var used := {}; var worn := {}; var dealt := 0.0; var was := 0.0
	for i in 5400:
		await ticks(1); used[a.last_move] = true; worn[a.form] = true
		dealt += maxf(0.0, b.damage_percent - was); was = b.damage_percent
		if b.damage_percent > 60 or i % 900 == 899:
			a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true); was = 0.0
	used.erase(""); worn.erase("")
	check(dealt > 10, "CPU lands hits: %.1f with %s" % [dealt, used.keys()])
	check(worn.size() >= 1, "CPU changes style: %s" % [worn.keys()])
	print("SAHIL_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
