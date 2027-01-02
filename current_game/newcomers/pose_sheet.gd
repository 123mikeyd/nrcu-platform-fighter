extends SceneTree
# godot --path . -s res://newcomers/pose_sheet.gd -- <id> <out.png>
# Every normal and special at its contact time, both facings checked, on one picture.
var arena
func _initialize() -> void: call_deferred("run")
func ticks(n: int) -> void:
	for i in n: await physics_frame
func run() -> void:
	var args := OS.get_cmdline_user_args()
	arena = load("res://scenes/main.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	var C = load("res://scripts/match_config.gd")
	var slots = C.default_slots()
	slots[0].character = args[0]; slots[0].costume = C.default_costume(args[0])
	slots[1].kind = "human"
	slots[2].kind = "empty"; slots[3].kind = "empty"
	if not arena.start_match(slots, false): print("NO START ", C.validate(slots, false)); quit(1); return
	arena._cancel_ready()
	await ticks(10)
	var a = arena.fighters[0]; var b = arena.fighters[1]
	a.controls_enabled = true
	b.global_position = Vector3(30, 0, 0); b.set_physics_process(false); b.hide()
	a.reset_fighter(Vector3.ZERO, true); await ticks(20)
	a.set_physics_process(false)
	var cam := Camera3D.new(); arena.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.7
	var shots := [["", 0.0]]
	for n in a.kit.normals: shots.append([n, (float(a.kit.normals[n].hits[0][0]) + float(a.kit.normals[n].hits[0][1])) * 0.5])
	for n in a.poses.moves:
		if not a.kit.normals.has(n): shots.append([n, float(a.poses.moves[n][2][0]) + 0.02])
	var cols := 6; var cell := 300
	var sheet := Image.create(cols * cell, ceili(shots.size() / float(cols)) * cell, false, Image.FORMAT_RGB8)
	for i in shots.size():
		a.global_position = Vector3(0, 0, 0)
		a.facing = 1.0; a._visual_root.scale.x = 1.0
		a.poses.airy = 0.0; a.poses.squat = 0.0; a.poses.pace = 0.0; a.poses.ouch = 0.0
		a.poses.apply(0.0, shots[i][0], shots[i][1])
		cam.global_position = Vector3(0, 0.95, 6); cam.look_at(Vector3(0, 0.95, 0)); cam.current = true
		await process_frame; await process_frame
		RenderingServer.force_draw()
		var img := root.get_texture().get_image()
		var s := img.get_height()
		img = img.get_region(Rect2i((img.get_width() - s) / 2, 0, s, s)); img.resize(cell, cell); img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i((i % cols) * cell, (i / cols) * cell))
	sheet.save_png(args[1])
	print("POSE_SHEET ", shots.map(func(s): return s[0]))
	quit()
