extends SceneTree
# Fleety's F combo: elbow, then double kick (F) or low kick (down + F), then spinning back kick with a Last Cent.
var checks := 0
var failures := 0
var a
var b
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
func tap(k): key(k, true); await ticks(2); key(k, false)
func combo(face, gap, foe, follow, cent) -> Array:
	a.reset_fighter(Vector3(-face * 5.0, 0, 0), true); b.reset_fighter(Vector3(face * 5.0, 0, 0), true); await ticks(6)
	a.reset_fighter(Vector3(-face * gap, 0, 0), true); b.reset_fighter(Vector3.ZERO, true)
	a.facing = face; b.facing = -face; await ticks(12); a.last_cent = cent
	var hits := []; var last := 0.0; var used := []
	key(KEY_F, true)
	for i in 95:
		await ticks(1)
		if i == 1: key(KEY_F, false)
		if i == 6 and follow != "":   # pressed early on purpose: the elbow must still land first
			if follow == "low": key(KEY_S, true)
			key(KEY_F, true)
		if i == 9: key(KEY_F, false); key(KEY_S, false)
		if i == 32 and cent: key(KEY_F, true)
		if i == 35: key(KEY_F, false)
		if b.damage_percent > last: hits.append([a.combo_step, snappedf(b.damage_percent - last, .1)]); last = b.damage_percent
		if a.move_name != "" and (used.is_empty() or used[-1] != a.combo_step): used.append(a.combo_step)
	return [hits, used, a.move_name]
func run():
	for foe in ["teknium", "doge_man", "ggb", "turbofit"]:
		var m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame
		var s = load("res://scripts/match_config.gd").default_slots()
		s[0].character = "fleety"; s[1].character = foe; s[1].kind = "human"; s[2].kind = "empty"; s[3].kind = "empty"
		m.start_match(s, false); m._cancel_ready(); a = m.fighters[0]; b = m.fighters[1]; a.controls_enabled = true; b.controls_enabled = true
		await ticks(10)
		for face in [1, -1]:
			for row in [["", false, [[1, 6.0]], "elbow"], ["double", false, [[1, 6.0], [2, 6.0], [2, 6.0]], "double"], ["low", false, [[1, 6.0], [2, 8.0]], "low"], ["double", true, [[1, 6.0], [2, 6.0], [2, 6.0], [3, 8.0]], "spin"]]:
				var r = await combo(face, 1.05, foe, row[0], row[1])
				check(r[0] == row[2] and r[2] == "", "%s face=%d %s hits=%s steps=%s" % [foe, face, row[3], r[0], r[1]])
			var miss = await combo(face, 3.4, foe, "double", true)
			check(miss[0].is_empty(), "%s face=%d misses from out of reach" % [foe, face])
		m.queue_free(); await ticks(4)
	print("FLEETY_COMBO checks=%d failures=%d" % [checks, failures]); quit(1 if failures else 0)
