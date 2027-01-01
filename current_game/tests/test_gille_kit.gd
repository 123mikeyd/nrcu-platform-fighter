extends "res://tests/newcomer_kit_base.gd"
# Gille through real keys in real matches: every normal on both sides against every fighter, the toss and Send Logs
# on every fighter, the STATUS rules, both sizes of each special, recovery limits, cleanup and the CPU.
# Optional: -- <foe id> ...   to run the per-fighter part against a few fighters only.
const ME := "gille"
const LOGS := "Send Logs"
const VERSION := "What Version Are You On?"
const PINGED := "Pinged On My Day Off"
const MACHINE := "Works On My Machine"
const THREAD := "Please Open Your Own Thread"
func roster() -> Array:
	var ids: Array = FOES.duplicate()
	for id in ["bobo"] + load("res://newcomers/index.gd").ready_ids():
		if not id in ids: ids.append(id)
	return ids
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
func go_green(a) -> int:      # stand still until the dot is green; returns the ticks it took
	var n := 0
	for i in 200:
		if a.is_green(): break
		await ticks(1); n += 1
	return n
func settle(b) -> void:      # let a victim land, recover and lose its grab immunity
	for i in 300:
		if b.hitstun <= 0.0 and b.is_grounded() and b.grab_immunity <= 0.0 and not is_instance_valid(b.caught_by) and i >= 30: break
		await ticks(1)
	await ticks(12)
func stunned(b) -> bool:
	return is_instance_valid(b.caught_by) and b.caught_by.get("phase") == "logs"
func dot_green(a) -> bool:
	return (a._dot.get_node("Fill").material_override as StandardMaterial3D).albedo_color.is_equal_approx(a.GREEN) and not a._dot.get_node("Hole").visible
func poke(a, b, face: int, amount := 5.0) -> void:      # a light contact hit on Gille from the opponent
	a.hit_source = b
	a.receive_contact_hit(amount, Vector3(-face, 0.3, 0), 2.0, a.global_position + Vector3(0, 0.9, 0), "body")
func run() -> void:
	var only := OS.get_cmdline_user_args()
	var foes: Array = roster() if only.is_empty() else Array(only)
	var ground := {"KNOCK KNOCK": [0, 7.0], "THERMOS POP": [KEY_W, 9.0], "LEFT AT THE DOOR": [KEY_S, 7.0]}
	for foe in foes:
		if foe == "none": break
		for face in [1, -1]:
			await launch(ME, foe)
			var a = arena.fighters[0]; var b = arena.fighters[1]
			for label in ground:
				await place(a, b, 1.12, face)
				var dir: int = ground[label][0]
				await hit(dir); await ticks(40)
				check(a.last_move == label and near(b.damage_percent, ground[label][1]), "%s vs %s face %d dmg %.1f did %s" % [label, foe, face, b.damage_percent, a.last_move])
			await place(a, b, -1.12, face, 0.7)
			await hit(back(face), 14); await ticks(34)
			check(a.last_move == "OUT OF OFFICE" and near(b.damage_percent, 11.0) and a.facing == face, "OUT OF OFFICE vs %s face %d dmg %.1f did %s" % [foe, face, b.damage_percent, a.last_move])
			for row in [["OFF AND ON AGAIN", 0, 1.12, 0.8, 8.0], ["BUMP", 1, 1.12, 0.7, 10.0], ["MARKED AS RESOLVED", KEY_S, 0.12, 3.0, 11.0]]:
				await place(a, b, row[2], face, row[3])
				await hit(fwd(face) if row[1] == 1 else row[1]); await ticks(50)
				check(a.last_move == row[0] and near(b.damage_percent, row[4]), "%s vs %s face %d dmg %.1f did %s" % [row[0], foe, face, b.damage_percent, a.last_move])
			# the toss: one version, every fighter, both sides
			await place(a, b, 1.12, face)
			var stood := absf(drawn_at(b)); var from_x: float = b.global_position.x
			await hit(fwd(face))
			var caught := false; var tipped := 0.0; var far := 0.0; var most := 0.0
			for i in 110:
				await ticks(1)
				if is_instance_valid(b.caught_by): caught = true; tipped = maxf(tipped, b._visual_root.global_transform.basis.y.normalized().angle_to(Vector3.UP))
				far = maxf(far, (b.global_position.x - from_x) * face); most = maxf(most, b.damage_percent)
			await settle(b)
			var moved := absf(absf(drawn_at(b)) - stood)
			check(a.last_move == THREAD and caught and near(most, 10.0) and tipped > 0.3 and far > 2.5 and a.move_name == "" and a.hold == null and not is_instance_valid(b.caught_by) and upright(b) and moved < 0.35,
				"toss vs %s face %d: held %s, tipped %.2f rad, dmg %.1f, thrown %.1f m, victim free and upright %s, its body left %.2f m from where it stands" % [foe, face, caught, tipped, most, far, upright(b), moved])
			# the toss at a ledge, facing out: the victim goes over it, Gille does not, and nobody is dragged off before the throw
			var edge := 0.0
			while floor_at(a, face * (edge + 0.25)) and edge < 30.0: edge += 0.25
			await place(a, b, 1.12, face)
			a.global_position.x = face * (edge - 1.75); b.global_position.x = face * (edge - 0.60); await ticks(3)
			await hit(fwd(face))
			var out := -9.0; var dragged := -9.0; most = 0.0; caught = false
			for i in 100:
				await ticks(1)
				out = maxf(out, a.global_position.x * face - edge)
				if is_instance_valid(b.caught_by): caught = true; dragged = maxf(dragged, b.global_position.x * face - edge)
				most = maxf(most, b.damage_percent)
			check(caught and near(most, 10.0) and out < 0.05 and dragged < 0.05 and a.is_grounded(), "toss at the ledge vs %s face %d: dmg %.1f, Gille %.2f m and the held victim %.2f m past the edge" % [foe, face, most, out, dragged])
			# Send Logs and the slide
			await place(a, b, 3.0, face)
			for i in 400:      # a victim thrown off the ledge may have come back protected: wait until it can be hit again
				if a.can_hit(b): break
				await ticks(1)
			await place(a, b, 3.0, face)
			await special_key(0)
			var held := 0; most = 0.0
			for i in 130:
				await ticks(1)
				if stunned(b): held += 1
				most = maxf(most, b.damage_percent)
			check(a.last_move == LOGS and near(most, 4.0) and absf(held / 60.0 - float(a.kit.send_logs.stun)) < 0.06 and not is_instance_valid(b.caught_by) and upright(b),
				"Send Logs vs %s face %d dmg %.1f, finding logs for %.2f s, free and upright after %s" % [foe, face, most, held / 60.0, upright(b)])
			await settle(b)
			await place(a, b, 1.12, face); await ticks(6)
			await special_key(0)
			held = 0; most = 0.0
			for i in 90:
				await ticks(1)
				if stunned(b): held += 1
				most = maxf(most, b.damage_percent)
			check(near(most, 4.0) and absf(held / 60.0 - float(a.kit.send_logs.stun)) < 0.06 and shots(a) == 0, "Send Logs point blank vs %s face %d dmg %.1f, finding logs for %.2f s" % [foe, face, most, held / 60.0])
			await place(a, b, 2.0, face)
			await special_key(fwd(face)); await ticks(50)
			check(a.last_move == VERSION and near(b.damage_percent, 7.0), "What Version vs %s face %d dmg %.1f did %s, he is %.2f m from them" % [foe, face, b.damage_percent, a.last_move, absf(a.global_position.x - b.global_position.x)])
	await launch(ME, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var v: Dictionary = a.kit
	for face in [1, -1]:
		# ---- STATUS: the time to go green, and what clears it ----
		await place(a, b, 6.0, face); await ticks(2)
		key(fwd(face), true); await ticks(12); key(fwd(face), false)      # a few real steps, then let go
		var stopping := 0
		for i in 60:
			if absf(a.velocity.x) <= float(v.status.still_speed): break
			await ticks(1); stopping += 1
		var grey_at_start: bool = not a.is_green() and not dot_green(a)
		var took: int = await go_green(a); await ticks(2)
		check(grey_at_start and took >= 58 and took <= 62 and dot_green(a), "after walking he stops in %d ticks; the dot is grey, then green after %.2f s of standing still (drawn green %s)" % [stopping, took / 60.0, dot_green(a)])
		key(fwd(face), true); await ticks(4); key(fwd(face), false); await ticks(3)
		check(not a.is_green() and not dot_green(a), "walking turns the dot grey (still %.2f)" % a.still)
		await ticks(20); await go_green(a)
		key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(4)
		check(not a.is_green() and not dot_green(a) and not a.is_grounded(), "jumping turns the dot grey")
		await ticks(70); await go_green(a)
		await hit(0, 2); await ticks(2)
		check(a.last_move == "KNOCK KNOCK" and not a.is_green() and not dot_green(a), "attacking turns the dot grey")
		await ticks(60); await go_green(a)
		poke(a, b, face, 3.0); await ticks(2)
		check(a.damage_percent > 0 and not a.is_green() and not dot_green(a), "being hit turns the dot grey")
		await ticks(60)
		key(KEY_S, true); await ticks(80)
		var low_green: bool = a.is_green() and a.poses.squat > 0.9
		key(KEY_S, false); await ticks(10)
		check(low_green, "crouching is standing still: the dot goes green down there too")
		# ---- Send Logs: grey and green ----
		var stuns := []
		for green in [false, true]:
			await place(a, b, 3.0, face)
			if green: await go_green(a)
			var was_green: bool = a.is_green()
			await special_key(0); await ticks(1)
			var spent: bool = not a.is_green() and not dot_green(a) and a.full == green
			var held := 0
			for i in 170:
				await ticks(1)
				if stunned(b): held += 1
			stuns.append(held / 60.0)
			check(was_green == green and spent and near(b.damage_percent, 4.0), "Send Logs %s: the dot is grey the moment it starts, dmg %.1f, opponent finds logs for %.2f s" % ["on green" if green else "on grey", b.damage_percent, held / 60.0])
		check(absf(stuns[0] - float(v.send_logs.stun)) < 0.06 and absf(stuns[1] - float(v.send_logs.green_stun)) < 0.06, "Send Logs stuns %.2f s on grey and %.2f s on green" % stuns)
		# a second clipboard straight after a stun hurts but does not stun again; a hit ends the stun
		await place(a, b, 3.0, face)
		await special_key(0); await ticks(70)
		await special_key(0)
		var again := 0
		for i in 60:
			await ticks(1)
			if stunned(b): again += 1
		check(near(b.damage_percent, 8.0) and again == 0, "a clipboard right after a stun does not stun again (%d ticks), dmg %.1f" % [again, b.damage_percent])
		await place(a, b, 3.0, face); await go_green(a)
		await special_key(0)
		for i in 60:
			await ticks(1)
			if stunned(b): break
		var was_stunned: bool = stunned(b)
		await ticks(6)
		b.receive_hit(3.0, Vector3(face, 0.3, 0), 2.0); await ticks(3)
		check(was_stunned and not is_instance_valid(b.caught_by) and near(b.damage_percent, 7.0), "any hit ends the stun at once")
		await ticks(60)
		# hitting Gille before the clipboard leaves his hand keeps it in his hand
		await place(a, b, 6.0, face)
		await special_key(0, 2); await ticks(3)
		poke(a, b, face); await ticks(3)
		check(shots(a) == 0 and not a._clip.visible and a.move_name == "", "hit before the throw: no clipboard leaves (%d in flight)" % shots(a))
		await ticks(40)
		# ---- What Version Are You On?: grey and green ----
		var slides := []
		for green in [false, true]:
			await place(a, b, 7.5, face)
			a.global_position.x = -face * 3.0; b.global_position.x = face * 7.0; await ticks(3)
			if green: await go_green(a)
			var from: float = a.global_position.x
			await special_key(fwd(face)); await ticks(1)
			var spent: bool = not a.is_green() and a.full == green
			var lowest := 9.0
			for i in 70:
				await ticks(1)
				if a.move_name == VERSION and a.move_clock > 0.1 and a.move_clock < 0.28: lowest = minf(lowest, a.bone_at("Head").y - a.global_position.y)
			slides.append(absf(a.global_position.x - from))
			check(spent and a.move_name == "" and lowest < 0.85, "What Version %s: slid %.2f m with his head down at %.2f m, dot grey at once" % ["on green" if green else "on grey", slides[-1], lowest])
		check(slides[0] > 2.2 and slides[0] < 3.4 and slides[1] > slides[0] + 1.2, "the slide goes %.2f m on grey and %.2f m on green" % slides)
		var edge := 0.0
		while floor_at(a, face * (edge + 0.25)) and edge < 30.0: edge += 0.25
		await place(a, b, 6.0, face)
		a.global_position.x = face * (edge - 1.0); b.global_position.x = -face * 3.0; await ticks(3)
		await go_green(a)
		await special_key(fwd(face)); await ticks(70)
		check(a.is_grounded() and a.global_position.x * face < edge + 0.05, "a green slide at the ledge stops on the stage, %.2f m from the edge" % (edge - a.global_position.x * face))
		await place(a, b, 6.0, face); a.global_position = Vector3(face * (edge + 6.0), 13.0, 0); await ticks(2)      # out over the pit: room to fall
		await special_key(fwd(face)); await ticks(50)
		var first_slide: String = a.last_move; a.last_move = ""
		await special_key(fwd(face)); await ticks(4)
		check(first_slide == VERSION and a.move_name == "" and a.last_move == "" and not a.is_grounded(), "one slide per airtime")
		# ---- Pinged On My Day Off: grey, green, and from the air ----
		var rises := []
		for row in [["grey", false, 0.0], ["green", true, 0.0], ["air", false, 2.0]]:
			await place(a, b, 6.0, face)
			if row[2] > 0.0:
				a.global_position = Vector3(-3 * face, row[2], 0); a.velocity = Vector3.ZERO; await ticks(2)
			if row[1]: await go_green(a)
			var from_y: float = a.global_position.y; var top := from_y; var x0: float = a.global_position.x; var drift := 0.0
			await special_key(KEY_W); await ticks(1)
			var spent: bool = not a.is_green() and a.full == row[1]
			for i in 60:
				await ticks(1); top = maxf(top, a.global_position.y)
				if i < 14: drift = maxf(drift, absf(a.global_position.x - x0))
				if i == 14: spent = spent and a.recovery_spent and not a.is_grounded()
			rises.append(top - from_y)
			check(a.last_move == PINGED and spent and drift < 0.12, "Pinged from %s: rises %.2f m straight up (drift %.2f m), dot grey at once" % [row[0], top - from_y, drift])
		check(rises[0] > 2.6 and rises[0] < 3.6 and rises[1] > rises[0] + 1.0 and absf(rises[2] - rises[0]) < 0.45, "Pinged rises %.2f m on grey, %.2f m on green from the ground, %.2f m from the air" % rises)
		await place(a, b, 6.0, face); a.global_position.y = 6.0; await ticks(2)
		await special_key(KEY_W); await ticks(44)
		var mid: String = a.move_name
		await special_key(KEY_W); await ticks(3)
		check(mid == "" and a.move_name == "" and a.recovery_spent, "one Pinged per airtime")
		await place(a, b, 1.12, face); await special_key(KEY_W); await ticks(45)
		check(near(b.damage_percent, 6.0), "Pinged takes a close opponent up with it, dmg %.1f" % b.damage_percent)
		# ---- Works On My Machine ----
		# standing still: it answers the opponent's real attack; harder on green
		var answers := []
		for green in [false, true]:
			await place(a, b, 1.12, face)
			if green: await go_green(a)
			else: await ticks(8)
			var c0: int = a.counters
			await special_key(KEY_S, 2); await ticks(3)
			var live: bool = a.machine_live and a._aura.visible and a.full == green
			key(KEY_COMMA, true); await ticks(3); key(KEY_COMMA, false)
			await ticks(50)
			answers.append(b.damage_percent)
			check(a.last_move == MACHINE and live and a.counters == c0 + 1 and a.damage_percent == 0 and b.damage_percent > 0, "the shrug %s meets the opponent's attack: Gille %.1f%%, opponent %.1f%%" % ["on green" if green else "standing still, dot grey", a.damage_percent, b.damage_percent])
		check(answers[0] >= float(v.machine.least) - 0.05 and answers[1] > answers[0] * 1.45, "the answer does %.1f on grey and %.1f on green" % answers)
		# the two sizes measured with the same 8-damage blow
		var sized := []
		for green in [false, true]:
			await place(a, b, 1.3, face)
			if green: await go_green(a)
			else: await ticks(8)
			await special_key(KEY_S, 2); await ticks(4)
			poke(a, b, face, 8.0); await ticks(40)
			sized.append(b.damage_percent)
		check(near(sized[0], 8.0 * float(v.machine.scale)) and near(sized[1], 8.0 * float(v.machine.green_scale)) and a.damage_percent == 0, "an 8-damage blow is answered with %.1f on grey and %.1f on green" % sized)
		# pressed while moving: a plain shrug, no window, and the blow lands
		await place(a, b, 6.0, face)
		key(fwd(face), true); await ticks(16)
		var speed: float = absf(a.velocity.x); var c1: int = a.counters
		key(KEY_S, true); key(KEY_G, true); await ticks(2); key(KEY_G, false); key(KEY_S, false); key(fwd(face), false)
		await ticks(3)
		var plain: bool = a.move_name == MACHINE and not a.machine_live and not a._aura.visible and not a.countering()
		poke(a, b, face, 6.0); await ticks(30)
		check(speed > 3.0 and plain and near(a.damage_percent, 6.0) and b.damage_percent == 0 and a.counters == c1, "pressed while moving (%.1f m/s) it is a plain shrug: no window, Gille takes %.1f, opponent %.1f" % [speed, a.damage_percent, b.damage_percent])
		# pressed in the air: the same
		await place(a, b, 6.0, face)
		key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(10)
		key(KEY_S, true); key(KEY_G, true); await ticks(2); key(KEY_G, false); key(KEY_S, false); await ticks(3)
		plain = a.move_name == MACHINE and not a.machine_live and not a._aura.visible and not a.is_grounded()
		poke(a, b, face, 6.0); await ticks(40)
		check(plain and near(a.damage_percent, 6.0) and b.damage_percent == 0, "pressed in the air it is a plain shrug: Gille takes %.1f" % a.damage_percent)
		# the window has edges: too early and too late both land
		for row in [[1, "before the window opens"], [30, "after it has closed"]]:
			await place(a, b, 1.3, face); await ticks(8)
			await special_key(KEY_S, 1); await ticks(row[0] - 1)
			poke(a, b, face, 6.0); await ticks(30)
			check(near(a.damage_percent, 6.0) and b.damage_percent == 0, "a blow %s (tick %d) lands: Gille %.1f" % [row[1], row[0], a.damage_percent])
		# an attacker too far away is not answered, but the blow is still stopped
		await place(a, b, 4.5, face); await ticks(8)
		c1 = a.counters
		await special_key(KEY_S, 2); await ticks(4)
		poke(a, b, face, 6.0); await ticks(40)
		check(a.damage_percent == 0 and b.damage_percent == 0 and a.counters == c1 + 1, "a blow from 4.5 m away is stopped and not answered")
		# ---- mashing one special while standing still never earns a second green ----
		await place(a, b, 6.0, face)
		b.global_position.x = face * 9.0; await ticks(2)
		await go_green(a)
		var before_full: int = a.full_specials; var starts := 0; var was_name := ""
		var since_end := 0; var closest := 9999
		for i in 600:
			if i % 6 == 0: key(KEY_G, true)
			if i % 6 == 2: key(KEY_G, false)
			await ticks(1)
			if a.move_name == "": since_end += 1
			if a.move_name != "" and was_name == "":
				starts += 1
				if a.full and starts > 1: closest = mini(closest, since_end)
				since_end = 0
			was_name = a.move_name
		key(KEY_G, false); await ticks(40)
		check(starts >= 15 and a.full_specials - before_full == 1 and closest == 9999, "mashing G for 10 s standing still: %d clipboards, %d of them green (the first)" % [starts, a.full_specials - before_full])
		# one press a second: every one is green, and never sooner than a second of stillness after the last
		await place(a, b, 6.0, face)
		b.global_position.x = face * 9.0; await ticks(2)
		before_full = a.full_specials; starts = 0; was_name = ""; since_end = 0; closest = 9999
		for i in 900:
			if a.move_name == "" and a.is_green() and i % 2 == 0: key(KEY_G, true)
			else: key(KEY_G, false)
			await ticks(1)
			if a.move_name == "": since_end += 1
			if a.move_name != "" and was_name == "":
				starts += 1
				if a.full and starts > 1: closest = mini(closest, since_end)      # the first follows the walk on, not a special
				since_end = 0
			was_name = a.move_name
		key(KEY_G, false); await ticks(40)
		check(starts >= 8 and a.full_specials - before_full == starts and closest >= 58, "pressing only on green for 15 s: %d green clipboards, the soonest after %.2f s of standing still" % [starts, closest / 60.0])
		# ---- the toss ----
		await place(a, b, 6.0, face); await ticks(8)
		await hit(fwd(face))
		var busy := 0
		for i in 80:
			await ticks(1)
			if a.move_name != "": busy = i + 1
		check(a.last_move == THREAD and busy >= 30 and busy <= 38 and b.damage_percent == 0 and a.facing == face, "a toss that misses leaves him open for %.2f s" % (busy / 60.0))
		await place(a, b, 2.1, face); await ticks(8)
		await hit(fwd(face)); await ticks(80)
		check(b.damage_percent == 0, "the grab does not reach 2.1 m")
		await place(a, b, -1.2, face); await ticks(8)
		await hit(fwd(face)); await ticks(80)
		check(b.damage_percent == 0 and not is_instance_valid(b.caught_by), "the grab does not catch someone behind him")
		for row in [[0.0, "0%"], [60.0, "60%"]]:
			await place(a, b, 1.12, face); await ticks(6)
			b.damage_percent = row[0]
			var from_x: float = b.global_position.x
			await hit(fwd(face))
			var far := 0.0
			for i in 170:
				await ticks(1); far = maxf(far, (b.global_position.x - from_x) * face)
			check(far > (3.0 if row[0] == 0.0 else 6.0), "the toss throws a victim at %s %.1f m along the stage" % [row[1], far])
			await settle(b)
		# Gille is hit while he has the collar: the victim is let go, unhurt and upright
		await place(a, b, 1.12, face); await ticks(6)
		await hit(fwd(face))
		var had := false
		for i in 40:
			await ticks(1)
			if a.hold != null:
				had = true
				a.receive_hit(5.0, Vector3(-face, 0.4, 0), 3.0)
				break
		await ticks(30)
		check(had and a.hold == null and not is_instance_valid(b.caught_by) and b.damage_percent == 0 and upright(b) and b.grab_immunity > 0, "hitting Gille out of the toss frees the victim unhurt")
		await settle(b)
		# the victim is hit by someone else while held: the hold lets go
		await place(a, b, 1.12, face); await ticks(6)
		await hit(fwd(face))
		had = false
		for i in 40:
			await ticks(1)
			if a.hold != null:
				had = true
				b.receive_hit(4.0, Vector3(face, 0.4, 0), 3.0)
				break
		await ticks(50)
		check(had and a.hold == null and not is_instance_valid(b.caught_by) and near(b.damage_percent, 4.0) and upright(b), "a hit on the held victim ends the hold: dmg %.1f" % b.damage_percent)
		await settle(b)
		# someone finding logs can be taken by the collar as they stand
		await place(a, b, 1.6, face); await go_green(a)
		await special_key(0)
		for i in 60:
			await ticks(1)
			if stunned(b): break
		var finding: bool = stunned(b)
		for i in 40:
			await ticks(1)
			if a.move_name == "": break
		await hit(fwd(face))
		var took_them := false
		for i in 30:
			await ticks(1)
			if a.hold != null: took_them = true
		await ticks(80)
		check(finding and took_them and near(b.damage_percent, 14.0) and a.stuns.is_empty(), "Send Logs on green, then the toss: taken while finding logs, dmg %.1f" % b.damage_percent)
		await settle(b)
		# ---- Last Mile: running ----
		await place(a, b, 5.0, face); key(fwd(face), true)
		for i in 60:
			await ticks(1)
			if absf(a.global_position.x - b.global_position.x) < 2.0: break
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(24)
		check(a.last_move == "LAST MILE" and near(b.damage_percent, 10.0), "running attack is Last Mile, dmg %.1f did %s" % [b.damage_percent, a.last_move])
		# ---- Escalate: someone overhead ----
		for row in [[1.5, 9.0], [3.2, 0.0]]:
			await place(a, b, 6.0, face); b.set_physics_process(false)
			a.global_position = Vector3(0, 3, 0); a.velocity = Vector3.ZERO; b.global_position = a.global_position + Vector3(0.1, row[0], 0); await ticks(2)
			key(KEY_W, true); key(KEY_F, true)
			for i in 30:
				if i == 3: key(KEY_W, false); key(KEY_F, false)
				b.global_position = a.global_position + Vector3(0.1, row[0], 0); await ticks(1)
			b.set_physics_process(true)
			check(a.last_move == "ESCALATE" and near(b.damage_percent, row[1]), "ESCALATE, feet %.1f m above his: dmg %.1f" % [row[0], b.damage_percent])
		# ---- Off and On Again hits behind him too; Knock Knock has a limit ----
		await place(a, b, -1.12, face, 1.0)
		await hit(0); await ticks(45)
		check(a.last_move == "OFF AND ON AGAIN" and near(b.damage_percent, 8.0), "Off and On Again hits someone behind him, dmg %.1f did %s" % [b.damage_percent, a.last_move])
		await place(a, b, 2.3, face); await ticks(6)
		await hit(0); await ticks(40)
		check(b.damage_percent == 0, "Knock Knock misses at 2.3 m")
		await place(a, b, 1.12, face); await ticks(6)
		await hit(0, 2)
		var beats := {}
		for i in 40:
			await ticks(1)
			if a.move_name == "KNOCK KNOCK" and a.move_beat >= 0: beats[a.move_beat] = b.damage_percent
		check(beats.size() == 2 and near(b.damage_percent, 7.0), "one press is two knocks: %s" % [beats])
		# ---- being hit ends his move ----
		await place(a, b, 1.12, face); await ticks(6)
		key(KEY_F, true); await ticks(2); key(KEY_F, false)
		a.receive_hit(9, Vector3(-face, 0.4, 0), 6.0); await ticks(14)
		check(a.move_name == "" and b.damage_percent == 0 and not a.is_green(), "a hit interrupts Knock Knock")
	# ---- planted feet, props, cleanup, stock loss ----
	await place(a, b, 5, 1); await ticks(40)
	var drift := 0.0; var start: Vector3 = a.bone_at("LeftFoot"); var sink := 9.0
	for i in 120:
		await ticks(1); drift = maxf(drift, start.distance_to(a.bone_at("LeftFoot"))); sink = minf(sink, a.bone_at("LeftFoot").y - a.global_position.y)
	check(drift < 0.012 and sink > 0.04, "idle feet planted: drift %.4f ankle %.3f" % [drift, sink])
	var habit_gap: float = a.bone_at("RightHand").distance_to(a.bone_at("Spine2"))
	check(habit_gap < 0.30 and a.bone_at("RightHand").y > a.bone_at("Spine1").y, "his near hand rests at the hoodie drawstring (%.2f m from his chest)" % habit_gap)
	var shown := []
	for row in [[KEY_W, KEY_F, "THERMOS POP", "_thermos"], [KEY_S, KEY_F, "LEFT AT THE DOOR", "_parcel"], [0, KEY_G, LOGS, "_clip"], [KEY_W, KEY_G, PINGED, "_badge"]]:
		await place(a, b, 6.0, 1); await ticks(6)
		if row[0]: key(row[0], true)
		key(row[1], true); await ticks(3); key(row[1], false)
		if row[0]: key(row[0], false)
		var seen := false
		for i in 90:
			await ticks(1)
			if a.get(row[3]).visible and a.move_name == row[2]: seen = true
		shown.append("%s %s, gone after %s" % [row[3], seen, not a.get(row[3]).visible])
		check(seen and not a.get(row[3]).visible, "prop shows only during its move: %s" % shown[-1])
	await ticks(90)
	var live_props := 0
	for n in [a._clip, a._thermos, a._parcel, a._badge, a._aura, a._note]:
		if n.visible: live_props += 1
	check(a.fx.active_count() == 0 and shots(a) == 0 and live_props == 0 and a.stuns.is_empty(), "effects and props clean themselves up: %d effects, %d props" % [a.fx.active_count(), live_props])
	await place(a, b, 3.0, 1); await go_green(a)
	await special_key(0)
	for i in 60:
		await ticks(1)
		if stunned(b): break
	var finding_logs: bool = stunned(b)
	await ticks(70); await go_green(a)
	var green_before: bool = a.is_green()
	a.lose_stock(); await ticks(3)
	check(finding_logs and green_before and not a.is_green() and a.still < 0.1 and a.stuns.is_empty() and not is_instance_valid(b.caught_by), "losing a stock clears the dot and anyone finding logs")
	# ---- the CPU can use him ----
	await launch(ME, "teknium", "bot")
	a = arena.fighters[0]; b = arena.fighters[1]
	a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
	var used := {}; var dealt := 0.0; var was := 0.0; var green_ticks := 0
	for i in 3600:
		await ticks(1); used[a.last_move] = true
		if a.is_green(): green_ticks += 1
		dealt += maxf(0.0, b.damage_percent - was); was = b.damage_percent
		if b.damage_percent > 60 or i % 900 == 899:
			a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true); was = 0.0
	used.erase("")
	check(dealt > 10, "CPU lands hits: %.1f with %s" % [dealt, used.keys()])
	print("INFO CPU and the dot, 60 s against a passive Teknium: went green %d times, %d green specials, green for %.1f s" % [a.greens, a.full_specials, green_ticks / 60.0])
	# against an opponent who keeps away the CPU has room to stop
	a.reset_fighter(Vector3(-5, 0, 0), true); b.reset_fighter(Vector3(5, 0, 0), true)
	var g0: int = a.greens; var f0: int = a.full_specials
	for i in 1200:
		await ticks(1)
		b.global_position.x = a.global_position.x + (5.5 if a.global_position.x < 0 else -5.5)
	print("INFO CPU and the dot, 20 s with the opponent kept 5.5 m away: went green %d times, %d green specials" % [a.greens - g0, a.full_specials - f0])
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("GILLE_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
