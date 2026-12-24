extends SceneTree
# Taunts for Fleety, Quark, GGB and Mephisto: button, READY, captions, and everything that should cancel them.
var checks := 0
var failures := 0
var m
var a
var b
func _initialize(): call_deferred("run")
func check(ok, text):
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", text)
func ticks(n):
	for i in n: await physics_frame
func key(k, d):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d; Input.parse_input_event(e); Input.flush_buffered_events()
func tap(k): key(k, true); await ticks(2); key(k, false)
func line(): return a.get_node_or_null("TauntLine")
func rest() -> String:   # what his standing pose looks like, ignoring the idle bob
	if a.get("model"): return "%.1f" % a.model.rotation.y
	if a.character_id == "ggb":
		var v = a._visual_root.get_node("GGBVisual"); return "%.1f %.1f %s" % [v.rotation.y, v.model.rotation.length(), a.get_node("TauntPollen").emitting if a.has_node("TauntPollen") else false]
	var w = a._visual_root.get_node("MephistoVisual"); return "%.1f %.1f %s" % [w.native_model.rotation.y, w.taunt_loom, w.current_clip]
func fresh(face := 1, gap := 4.0):
	# Clear of each other first: swapping sides in one step stacks them.
	a.reset_fighter(Vector3(-face * 5.0, 0, 0), true); b.reset_fighter(Vector3(face * 5.0, 6, 0), true); await ticks(6)
	a.reset_fighter(Vector3(-face * gap * .5, 0, 0), true); b.reset_fighter(Vector3(face * gap * .5, 0, 0), true)
	a.facing = face; b.facing = -face; await ticks(30)
	if not a.is_grounded(): print("NOT GROUNDED y=", a.position.y)
func run():
	for id in ["fleety", "quark", "ggb", "mephisto"]:
		m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame
		var s = load("res://scripts/match_config.gd").default_slots()
		s[0].character = id; s[1].character = "teknium"; s[1].kind = "human"; s[2].kind = "empty"; s[3].kind = "empty"
		m.start_match(s, false); a = m.fighters[0]; b = m.fighters[1]; await ticks(6)
		check(a.summon_warmup.active and line() and line().visible, id + " taunts at READY with his line")
		var i := 0
		while m.ready_remaining > 0 and i < 200: await ticks(1); i += 1
		await ticks(3)
		check(a.controls_enabled and not a.summon_warmup.active and not line().visible, id + " is clear and in control on GO")
		for face in [1, -1]:
			await fresh(face)
			var before := rest()
			await tap(KEY_E); await ticks(20)
			check(a.accepted_taunt.active and line().visible and a.facing == face, "%s taunt button face=%d (active=%s line=%s facing=%s)" % [id, face, a.accepted_taunt.active, line().visible, a.facing])
			await ticks(200)
			check(a.accepted_taunt.last_end == "complete" and not line().visible, "%s taunt finishes face=%d" % [id, face])
			check(rest() == before, "%s returns to his stance face=%d" % [id, face])
		for row in [[KEY_F, "attack"], [KEY_G, "special"], [KEY_D, "walk"], [KEY_SPACE, "jump"]]:
			await fresh(); await tap(KEY_E); await ticks(15)
			var was: bool = a.accepted_taunt.active
			a.last_move = ""; var x: float = a.position.x
			key(row[0], true); await ticks(4); key(row[0], false); await ticks(3)
			var acted: bool = a.last_move != "" if row[1] in ["attack", "special"] else (a.position.x > x + .05 if row[1] == "walk" else not a.is_grounded())
			check(was and not a.accepted_taunt.active and acted and not line().visible, "%s: %s cancels and still happens" % [id, row[1]])
			await ticks(40)
		await fresh(1, 1.2); await tap(KEY_E); await ticks(15)
		key(KEY_DOWN, true); await tap(KEY_COMMA); key(KEY_DOWN, false); await ticks(30)   # low: his jab passes over GGB
		check(a.damage_percent > 0 and not a.accepted_taunt.active and not line().visible, id + " can be hit out of it")
		await fresh(); await tap(KEY_SPACE); await ticks(4); await tap(KEY_E); await ticks(3)
		check(not a.accepted_taunt.active, id + " cannot taunt in the air")
		m.queue_free(); await process_frame; await process_frame
	print("POSED_TAUNTS checks=%d failures=%d" % [checks, failures]); quit(1 if failures else 0)
