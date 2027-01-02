extends SceneTree
# godot --path . --resolution 1600x900 -s res://newcomers/sudonightwing/strip.gd -- <out folder> [row ...]
# Close-ups of SudoNightwing's poses, one picture per row (<folder>/<row>.png): eight moments in two rows of four.
# A row is a move name, optionally with "@B" to show it on the B-Side (blade in hand), or one of
# "@A stance", "@B stance" (idle, idle, crouch, run, run, sprint, hurt, idle on that side).
# Add "view=back" or "view=front" before the rows for a three-quarter view, "size=3.4" for a wider picture.
const CELL := 270
var arena
func _initialize() -> void: call_deferred("run")
func ticks(n: int) -> void:
	for i in n: await physics_frame
func run() -> void:
	var args: Array = Array(OS.get_cmdline_user_args())
	var folder: String = args[0]; args = args.slice(1)
	var view := "side"; var size := 2.5
	while not args.is_empty() and ("=" in str(args[0])):
		var kv: PackedStringArray = str(args[0]).split("=")
		if kv[0] == "view": view = kv[1]
		if kv[0] == "size": size = float(kv[1])
		args = args.slice(1)
	arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
	var C = load("res://scripts/match_config.gd"); var slots = C.default_slots()
	slots[0].character = "sudonightwing"; slots[0].costume = C.default_costume("sudonightwing"); slots[1].kind = "human"; slots[2].kind = "empty"; slots[3].kind = "empty"
	arena.start_match(slots, false); arena._cancel_ready(); await ticks(10)
	var a = arena.fighters[0]; var b = arena.fighters[1]; b.set_physics_process(false); b.hide(); b.global_position.x = 30
	a.controls_enabled = true; a.reset_fighter(Vector3.ZERO, true); await ticks(20); a.set_physics_process(false); a.velocity = Vector3.ZERO; a.facing = 1.0; a._visual_root.scale.x = 1.0
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	for c in arena.find_children("*", "Label3D", true, false): c.hide()
	var cam := Camera3D.new(); arena.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = size
	var rows: Array = args
	if rows.is_empty():
		rows = ["@A stance", "@B stance"]
		for mv in a.poses.moves.keys():
			rows.append(mv)
			if a.poses.moves_b.has(mv): rows.append(mv + "@B")
	for row in rows:
		var sheet := Image.create(4 * CELL, 2 * CELL, false, Image.FORMAT_RGB8)
		var mv: String = str(row)
		var stance: bool = mv.ends_with(" stance")
		a.side = 1 if (mv.ends_with("@B") or mv.begins_with("@B")) else 0
		mv = mv.trim_suffix("@B")
		if a.kit.normals.get(mv, {}).get("blade", false): a.side = 1
		a.crouch_held = false; a.velocity = Vector3.ZERO; a.move_name = ""; a.poses.squat = 0.0; a.poses.airy = 0.0
		a.poses.side_mix = float(a.side); a.poses.habit_hold = 0.0 if a.side == 1 else 1.0
		var length := 1.0 if stance else float(a.poses.moves[mv][-1][0])
		if not stance: a.poses.airy = 1.0 if a.kit.normals.get(mv, {}).get("air", false) or mv in ["45 RPM"] else 0.0
		var t := 0.0
		if not stance: a.poses.apply(0.0, mv, 0.0)
		for i in 8:
			if stance:
				a.crouch_held = i == 2; a.poses.squat = 1.0 if i == 2 else 0.0
				a.hitstun = 0.3 if i == 6 else 0.0
				a.velocity = Vector3([0, 0, 0, 8.8, 8.8, 11.2, 0, 0][i], 0, 0)
				a.frame_clock += 0.17
				for k in (20 if i in [3, 5] else 9): a.poses.apply(1.0 / 60.0, "", 0.0)
			else:
				while t < length * (i + 0.6) / 8.0:
					t += 1.0 / 60.0; a.poses.apply(1.0 / 60.0, mv, t)
			var mid := Vector3(0.30, size * 0.5 - 0.22, 0)
			var from := Vector3(0, 0, 8)
			if view == "back": from = Vector3(-5, 1.5, -6)
			elif view == "front": from = Vector3(6, 1.2, 5)
			cam.global_position = mid + from; cam.look_at(mid); cam.current = true
			await process_frame; await process_frame
			var img := root.get_texture().get_image(); var s := img.get_height()
			img = img.get_region(Rect2i((img.get_width() - s) / 2, 0, s, s)); img.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS); img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i((i % 4) * CELL, (i / 4) * CELL))
		var file := "%s/%s%s.png" % [folder, str(row).to_lower().replace(" ", "_").replace("@", "-").replace(":", ""), "" if view == "side" else "_" + view]
		sheet.save_png(file); print("STRIP ", file)
	quit()
