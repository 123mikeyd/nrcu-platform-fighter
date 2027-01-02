extends SceneTree
# godot --path . -s res://newcomers/cthulhu/strip.gd -- <out.png> [MOVE ...]
# newcomers/move_strip.gd with a closer frame: he is 1.35 m. One row per move, eight moments each.
# "@run", "@sprint", "@walk" and "@idle" show the gaits; "@hurt", "@crouch", "@fall", "@rise" the held poses.
# "@wait" shows the Figurine's wait: the stone wearing off his body, from all of it to none, in eight steps.
var arena
func _initialize() -> void: call_deferred("run")
func ticks(n: int) -> void:
	for i in n: await physics_frame
func run() -> void:
	var args: Array = OS.get_cmdline_user_args()
	arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
	var C = load("res://scripts/match_config.gd"); var slots = C.default_slots()
	slots[0].character = "cthulhu"; slots[0].costume = C.default_costume("cthulhu"); slots[1].kind = "human"; slots[2].kind = "empty"; slots[3].kind = "empty"
	arena.start_match(slots, false); arena._cancel_ready(); await ticks(10)
	var a = arena.fighters[0]; var b = arena.fighters[1]; b.set_physics_process(false); b.hide(); b.global_position.x = 30
	a.controls_enabled = true; a.reset_fighter(Vector3.ZERO, true); await ticks(20); a.set_physics_process(false); a.velocity = Vector3.ZERO; a.facing = 1.0; a._visual_root.scale.x = 1.0
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	for c in arena.find_children("*", "Label3D", true, false): c.hide()
	var cam := Camera3D.new(); arena.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.0
	var moves: Array = args.slice(1) if args.size() > 1 else a.poses.moves.keys(); var cell := 360
	var sheet := Image.create(8 * cell, moves.size() * cell, false, Image.FORMAT_RGB8)
	for r in moves.size():
		var mv: String = moves[r]
		var gait: bool = mv.begins_with("@")
		var length := 1.0 if gait else float(a.poses.moves[mv][-1][0])
		var air: bool = a.kit.normals.get(mv, {}).get("air", false) or mv in ["Flap Flap Flap", "@fall", "@rise"]
		a.poses.airy = 1.0 if air else 0.0
		a.global_position = Vector3(0, 3.0 if air else 0.0, 0)
		a.velocity = Vector3.ZERO; a.hitstun = 0.0; a.crouch_held = false; a.poses.squat = 0.0; a.poses.ouch = 0.0
		if gait:
			match mv:
				"@run": a.velocity = Vector3(8.5, 0, 0)
				"@sprint": a.velocity = Vector3(11.05, 0, 0)
				"@walk": a.velocity = Vector3(1.0, 0, 0)
				"@hurt": a.hitstun = 1.0
				"@crouch": a.crouch_held = true
				"@fall": a.velocity = Vector3(0, -8, 0)
				"@rise": a.velocity = Vector3(0, 8, 0)
			for k in 60: a.frame_clock += 1.0 / 60.0; a.poses.apply(1.0 / 60.0, "", 0.0)
			length = 1.0
			if mv in ["@run", "@sprint"]: length = (2.5 if mv == "@run" else 3.3) / a.velocity.x
			if mv == "@walk": length = 0.9
		else: a.poses.apply(0.0, mv, 0.0)
		var t := 0.0
		for i in 8:
			while t < length * (i + 0.6) / 8.0:
				t += 1.0 / 60.0; a.frame_clock += 1.0 / 60.0
				a.poses.apply(1.0 / 60.0, "" if gait else mv, t)
			if mv == "@wait":      # the stone still on him at this moment of the wait (a look only)
				a.stone_look = 1.0 - i / 7.0; a._show_look()
			var mid: Vector3 = a.global_position + Vector3(0.28, 0.78, 0)
			cam.global_position = mid + Vector3(0, 0, 6); cam.look_at(mid); cam.current = true
			await process_frame; await process_frame
			var img := root.get_texture().get_image(); var s := img.get_height()
			img = img.get_region(Rect2i((img.get_width() - s) / 2, 0, s, s)); img.resize(cell, cell); img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i(i * cell, r * cell))
		if mv == "@wait":
			a.stone_look = 0.0; a._show_look()
	sheet.save_png(args[0]); print("STRIP ", moves); quit()
