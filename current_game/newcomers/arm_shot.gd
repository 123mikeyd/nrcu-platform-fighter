extends SceneTree
# godot --path . -s res://newcomers/arm_shot.gd -- <id> <out.png> [MOVE:time ...]   Upper-body close-ups, side and three-quarter.
var arena
func _initialize() -> void: call_deferred("run")
func ticks(n: int) -> void:
	for i in n: await physics_frame
func run() -> void:
	var args := OS.get_cmdline_user_args()
	arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
	var C = load("res://scripts/match_config.gd"); var slots = C.default_slots()
	slots[0].character = args[0]; slots[0].costume = C.default_costume(args[0]); slots[1].kind = "human"; slots[2].kind = "empty"; slots[3].kind = "empty"
	arena.start_match(slots, false); arena._cancel_ready(); await ticks(10)
	var a = arena.fighters[0]; var b = arena.fighters[1]; b.set_physics_process(false); b.hide(); b.global_position.x = 30
	a.controls_enabled = true; a.reset_fighter(Vector3.ZERO, true); await ticks(20); a.set_physics_process(false); a.velocity = Vector3.ZERO; a.facing = 1.0; a._visual_root.scale.x = 1.0
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	var cam := Camera3D.new(); arena.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 1.15
	var shots := args.slice(2); var cell := 400
	var sheet := Image.create(shots.size() * cell, 2 * cell, false, Image.FORMAT_RGB8)
	for i in shots.size():
		var p := shots[i].split(":")
		a.poses.airy = 0.0
		for k in 30: a.poses.apply(1.0 / 60.0, p[0], float(p[1]))
		for v in 2:
			var m: Vector3 = a.bone_at("Spine2") + Vector3(0.05, 0.08, 0)
			cam.global_position = m + (Vector3(0, 0, 6) if v == 0 else Vector3(4.5, 1.0, 4)); cam.look_at(m); cam.current = true
			await process_frame; await process_frame
			var img := root.get_texture().get_image(); var s := img.get_height()
			img = img.get_region(Rect2i((img.get_width() - s) / 2, 0, s, s)); img.resize(cell, cell); img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i(i * cell, v * cell))
	sheet.save_png(args[1]); quit()
