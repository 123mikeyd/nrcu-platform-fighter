extends "res://tests/test_quark_kit.gd"
# godot --path . --resolution 1280x720 -s res://tools/stage_shot.gd -- <out folder> [p1] [p2] [level ...]
# One picture of every arena through the real match camera, for judging lighting and textures.
# Set STAGE_GRADE=saturation,contrast,brightness to preview a colour grade without changing the game.
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var who: String = args[1] if args.size() > 1 else "teknium"
	var foe: String = args[2] if args.size() > 2 else "mephisto"
	var config = load("res://scripts/match_config.gd")
	var levels: Array = args.slice(3) if args.size() > 3 else ["debug", "toy_room", "weaver", "street", "hall", "meadow"]
	for level in levels:
		if arena: arena.free()
		arena = load("res://scenes/main.tscn").instantiate()
		root.add_child(arena)
		await process_frame
		var slots = config.default_slots()
		slots[0].character = who; slots[0].kind = "human"
		slots[1].character = foe; slots[1].kind = "human"
		slots[2].kind = "empty"; slots[3].kind = "empty"
		for s in [slots[0], slots[1]]: s.costume = config.default_costume(s.character)
		arena.setup.level.select(arena.SetupScript.LEVEL_IDS.find(level))
		if not arena.start_match(slots, false): print("STAGE_SHOT_FAIL ", level); continue
		arena._cancel_ready()
		var grade := OS.get_environment("STAGE_GRADE")
		if grade != "":
			var g := grade.split_floats(",")
			for w in root.find_children("*", "WorldEnvironment", true, false):
				if w.environment == null: continue
				w.environment.adjustment_enabled = true
				w.environment.adjustment_saturation = g[0]; w.environment.adjustment_contrast = g[1]; w.environment.adjustment_brightness = g[2]
		await ticks(200)
		await process_frame; await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [out, level])
		print("STAGE_SHOT ", level)
	quit()
