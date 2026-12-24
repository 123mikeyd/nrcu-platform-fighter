extends "res://tests/test_quark_kit.gd"
# Double-tap and hold to run, for every fighter and both players, by real key events.
func top(a, code: int, taps: int, gap: int) -> float:
	for i in taps - 1:
		key(code, true); await ticks(3); key(code, false); await ticks(gap)
	key(code, true)
	var best := 0.0
	for i in 24:
		await ticks(1); best = maxf(best, absf(a.velocity.x))
	return best

func rest(a, b, code: int, face := 1) -> void:
	key(code, false); await ticks(20)
	await place(a, b, 7.0, face)

func run():
	for who in load("res://scripts/roster.gd").ids():
		await launch(who, "teknium" if who != "teknium" else "doge_man")
		var a = arena.fighters[0]; var b = arena.fighters[1]
		await place(a, b, 7.0, 1)
		var walk: float = await top(a, KEY_D, 1, 0); await rest(a, b, KEY_D)
		var dash: float = await top(a, KEY_D, 2, 5)
		check(a.run_dash.direction == 1.0, who + " runs on a double tap")
		key(KEY_D, false); await ticks(12)
		check(a.run_dash.direction == 0.0 and absf(a.velocity.x) < 0.5, who + " stops when released (%.2f)" % a.velocity.x)
		await rest(a, b, KEY_D, -1) # start on the right, so running left stays on the stage
		var want: float = maxf(walk, minf(walk * 1.3, 12.0))
		check(dash > walk + 0.5 and absf(dash - want) < 0.3, "%s run %.1f, hold %.1f" % [who, dash, walk])
		var left: float = await top(a, KEY_A, 2, 5); await rest(a, b, KEY_A)
		check(absf(left - dash) < 0.1, "%s runs the same to the left (%.1f)" % [who, left])
		var slow: float = await top(a, KEY_D, 2, 24); await rest(a, b, KEY_D, -1)
		check(absf(slow - walk) < 0.1, "%s two slow taps do not run (%.1f)" % [who, slow])
		key(KEY_D, true); await ticks(3); key(KEY_D, false); await ticks(3)
		var turn: float = await top(a, KEY_A, 1, 0); await rest(a, b, KEY_A)
		check(absf(turn - walk) < 0.1, "%s right then left does not run (%.1f)" % [who, turn])
	await launch("fleety", "quark")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	await place(a, b, 7.0, 1)
	var second: float = await top(b, KEY_LEFT, 2, 5); await rest(a, b, KEY_LEFT)
	check(b.run_dash.direction == 0.0 and second > 9.0, "player two runs with the arrows (%.1f)" % second)
	await place(a, b, 7.0, 1)
	await top(a, KEY_D, 2, 5); key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(2)
	check(a.move_name == "Late for Work", "Fleety's running dropkick comes out of the run (%s)" % a.move_name)
	key(KEY_D, false)
	print("RUN_DASH_COMPLETE failures=%d" % failures)
	quit(1 if failures else 0)
