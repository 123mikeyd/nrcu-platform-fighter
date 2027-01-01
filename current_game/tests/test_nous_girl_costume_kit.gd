extends "res://tests/test_nous_girl_kit.gd"
# Nous Girl's whole kit test (test_nous_girl_kit.gd, unchanged) with her in a chosen costume:
#   -s res://tests/test_nous_girl_costume_kit.gd -- 05
# With no costume id it is the same as test_nous_girl_kit.gd.
func launch(who: String, foe: String, kind := "human") -> void:
	var config = load("res://scripts/match_config.gd"); var args := OS.get_cmdline_user_args()
	if arena: arena.free()
	arena = load("res://scenes/main.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	var slots = config.default_slots()
	slots[0].character = who; slots[0].kind = kind
	slots[1].character = foe; slots[1].kind = "human"
	slots[2].kind = "empty"; slots[3].kind = "empty"
	for s in [slots[0], slots[1]]: s.costume = config.default_costume(s.character)
	if args.size() > 0 and who == "nous_girl": slots[0].costume = args[0]
	if not arena.start_match(slots, false):
		check(false, "match starts: %s vs %s" % [who, foe]); quit(1); return
	arena._cancel_ready()
	await ticks(8)
	for f in arena.fighters: f.controls_enabled = true
	if arena.fighters[0].character_id == "nous_girl" and not has_meta("said"): set_meta("said", true); print("costume ", arena.fighters[0].costume_id)
