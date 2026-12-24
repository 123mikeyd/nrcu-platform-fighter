extends SceneTree
# Fleety and Quark ledge grab, through real keys in a normal match.
var checks := 0
var failures := 0
var arena
var a
var b
var g
func _initialize(): call_deferred("run")
func check(ok, text):
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", text)
func ticks(n):
	for i in n: await physics_frame
func key(k, down):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events()
func tap(k):
	key(k, true); await ticks(2); key(k, false); await ticks(1)
func ledge(sd):
	for l in g.ledges():
		if l.side == sd: return l
func phase(want, most := 120) -> bool:
	for i in most:
		if g.phase == want: return true
		await ticks(1)
	return false
func fall_to(l, below := -0.9):
	a.reset_fighter(Vector3(l.side * 0.5 + g.hang_spot(l.edge, l.side).x, g.hang_spot(l.edge, l.side).y - below, 0), true)
	a.velocity = Vector3.ZERO
func hang(l):
	fall_to(l); await phase("hang"); await ticks(12)
func grip_error(l) -> float:
	var worst := 0.0
	for h in ["LeftHand", "RightHand"]:
		var p: Vector3 = g.world(h)
		worst = maxf(worst, Vector2(p.x - l.edge.x, p.y - l.edge.y).length())
	return worst
func run():
	for id in ["fleety", "quark"]:
		arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
		var s = load("res://scripts/match_config.gd").default_slots()
		s[0].character = id; s[1].character = "teknium"; s[1].kind = "human"; s[2].kind = "empty"; s[3].kind = "empty"
		check(arena.start_match(s, false), id + " match starts"); arena._cancel_ready(); await ticks(10)
		a = arena.fighters[0]; b = arena.fighters[1]; a.controls_enabled = true; b.controls_enabled = true; g = a.ledge_grab
		check(g != null, id + " has a ledge grab")
		b.reset_fighter(Vector3(0, 0.1, 0), true)
		for sd in [1.0, -1.0]:
			var n: String = id + (" right " if sd > 0 else " left ")
			var toward = KEY_A if sd > 0 else KEY_D
			var l = ledge(sd)
			fall_to(l)
			check(await phase("catch", 90), n + "falling grabs")
			check(a.facing == -sd and a.is_ledge_intangible(), n + "faces the stage, protected on the grab")
			check(await phase("hang", 40), n + "settles into a hang"); await ticks(12)
			var at: Vector3 = a.global_position; var worst := 0.0
			for i in 60: await ticks(1); worst = maxf(worst, grip_error(l))
			check(worst < 0.1, n + "both hands stay on the corner (%.3f)" % worst)
			check(a.global_position.distance_to(at) < 0.001 and (at.x - l.edge.x) * sd > 0, n + "holds still outside the stage")
			await tap(KEY_W); check(g.phase == "climb", n + "up climbs")
			var jump := 0.0; var last: Vector3 = g.world("Hips"); var low := 9.0
			for i in 110:
				await ticks(1)
				var hips: Vector3 = g.world("Hips"); jump = maxf(jump, hips.distance_to(last)); last = hips
				if g.phase == "climb" and g.climb_time() > 0.82:
					for f in ["LeftFoot", "RightFoot"]: low = minf(low, g.world(f).y - l.edge.y)
			check(g.last_event == "climbed" and a.is_grounded() and (l.edge.x - a.global_position.x) * sd > 0.3, n + "climb ends standing on the stage")
			check(jump < 0.12, n + "no pop through the climb (largest hip step %.3f m)" % jump)
			check(low > 0.02, n + "feet stay above the floor (ankle %.3f)" % low)
			await tap(KEY_F); check(a.last_move in ["Business Casual", "PALM STRIKE"], n + "can attack after climbing"); await ticks(40)
			await hang(l); await tap(toward); check(g.phase == "climb", n + "toward the stage climbs"); g.cancel()
			await hang(l); await tap(KEY_S); check(g.last_event == "drop" and not g.active(), n + "down drops")
			await ticks(15); check(not g.active(), n + "no instant regrab")
			await hang(l); await tap(KEY_SPACE); check(a.jumps_used == 1, n + " still has the air jump after a ledge jump"); check(g.last_event == "ledge_jump" and a.velocity.y > 0, n + "jump leaves the ledge")
			var landed := false
			for i in 150:
				await ticks(1)
				if a.is_grounded(): landed = true; break
			check(landed and absf(a.global_position.y - l.edge.y) < 0.2 and (l.edge.x - a.global_position.x) * sd > 0, n + "ledge jump lands on the stage")
			fall_to(l); key(KEY_S, true); var caught := false
			for i in 60: await ticks(1); caught = caught or g.active()
			key(KEY_S, false); check(not caught, n + "holding down skips the ledge"); g.cancel()
			# Recover from below with up + special, steering at the stage.
			fall_to(l, 2.3); await ticks(2)
			var early: bool = g.active(); a.last_move = ""
			key(KEY_W, true); key(KEY_G, true); await ticks(1)
			var move: String = a.last_move; var home := false
			await ticks(2); key(KEY_G, false); key(KEY_W, false)
			for i in 120:
				await ticks(1)
				if i == 18: key(toward, true)   # rise first: steering in early goes under the deck
				if g.active() or (a.is_grounded() and a.global_position.y > l.edge.y - 0.1): home = true; break
			key(toward, false); check(home and not early and move in ["Corporate Ladder", "Quantum Leap"], n + "%s gets back from below (%s)" % [move, "ledge" if g.active() else "floor"])
			g.cancel(); await ticks(5)
		var l = ledge(1.0)
		fall_to(l); await phase("catch"); var before: float = a.damage_percent
		a.receive_hit_from(10, Vector3(1, .3, 0), 5, b); check(a.damage_percent == before and g.active(), id + " protected during the grab")
		await phase("hang"); await ticks(45)
		a.receive_hit_from(10, Vector3(1, .3, 0), 5, b); await ticks(14)
		check(a.damage_percent > before and not g.active(), id + " can be hit off the ledge")
		await hang(l); var waited := 0
		while g.phase == "hang" and waited < 400: await ticks(1); waited += 1
		check(g.last_event == "timeout", id + " lets go after four seconds")
		await hang(l); a.lose_stock(); check(not g.active() and not g.occupied.has(l.key), id + " losing a stock frees the ledge"); await ticks(5)
		# The up special must come back after landing.
		for round in 2:
			a.reset_fighter(Vector3(0, 0, 0), round == 0); a.controls_enabled = true; b.reset_fighter(Vector3(6, 0, 0), true)
		await ticks(40)
		for round in 2:
			key(KEY_SPACE, true); await ticks(6); key(KEY_SPACE, false)
			a.last_move = ""; key(KEY_W, true); await tap(KEY_G); key(KEY_W, false)
			check(a.last_move in ["Corporate Ladder", "Quantum Leap"], id + " air up special, use %d" % (round + 1))
			await ticks(150)
		for k in [KEY_A, KEY_D, KEY_W, KEY_S, KEY_F, KEY_G, KEY_SPACE]: key(k, false)
		arena.queue_free(); await ticks(4)
	print("LEDGE_PROCEDURAL checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
