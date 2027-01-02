extends SceneTree
# godot --path . -s res://newcomers/don_v2/strip.gd -- don_v2 <out.png> [MOVE ...]
# The shared move_strip.gd with a taller picture: his head and his hops leave its frame.
# One row per move, eight moments each, played forward at 60 fps so cloth is really moving.
var arena
func _initialize() -> void: call_deferred("run")
func ticks(n: int) -> void:
	for i in n: await physics_frame
func run() -> void:
	var args: Array = OS.get_cmdline_user_args()
	arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
	var C = load("res://scripts/match_config.gd"); var slots = C.default_slots()
	slots[0].character = args[0]; slots[0].costume = C.default_costume(args[0]); slots[1].kind = "human"; slots[2].kind = "empty"; slots[3].kind = "empty"
	arena.start_match(slots, false); arena._cancel_ready(); await ticks(10)
	var a = arena.fighters[0]; var b = arena.fighters[1]; b.set_physics_process(false); b.hide(); b.global_position.x = 30
	a.controls_enabled = true; a.reset_fighter(Vector3.ZERO, true); await ticks(20); a.set_physics_process(false); a.velocity = Vector3.ZERO; a.facing = 1.0; a._visual_root.scale.x = 1.0
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	var cam := Camera3D.new(); arena.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 3.0
	var low := args.has("@low")   # from below and in front
	args = Array(args).filter(func(x): return x != "@low")
	var moves: Array = args.slice(2) if args.size() > 2 else a.poses.moves.keys(); var cell := 320
	if low: a.global_position.y = 60.0; await ticks(2)
	var sheet := Image.create(8 * cell, moves.size() * cell, false, Image.FORMAT_RGB8)
	for r in moves.size():
		var mv: String = moves[r]; var length := float(a.poses.moves[mv][-1][0])
		a.poses.airy = 1.0 if a.kit.normals.get(mv, {}).get("air", false) else 0.0
		a.poses.apply(0.0, mv, 0.0); var t := 0.0
		for i in 8:
			while t < length * (i + 0.6) / 8.0: t += 1.0 / 60.0; a.poses.apply(1.0 / 60.0, mv, t)
			var mid := Vector3(0.15, 1.28, 0)
			if low:
				mid = a.bone_at("Hips"); cam.size = 1.0
			cam.global_position = mid + (Vector3(3.0, -3.2, 4.0) if low else Vector3(0, 0, 6)); cam.look_at(mid); cam.current = true
			await process_frame; await process_frame
			var img := root.get_texture().get_image(); var s := img.get_height()
			img = img.get_region(Rect2i((img.get_width() - s) / 2, 0, s, s)); img.resize(cell, cell); img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i(i * cell, r * cell))
	sheet.save_png(args[1]); print("STRIP ", moves); quit()
