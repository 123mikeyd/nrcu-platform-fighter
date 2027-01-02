extends "res://tests/test_nous_girl_kit.gd"
# godot --path . --fixed-fps 60 --resolution 1920x1080 -s res://newcomers/reaction_strip.gd -- <id> <out.png> [height in metres to frame, default 2.0]
# What the body does now: row 1 a light hit, row 2 a launch, row 3 a jump then a mid-air jump. Side view, real match.
var reach := 2.0   # metres from the feet to a little above the head
var sheet: Image
const CELL := 300
func grab(a, col: int, row: int) -> void:
	await process_frame; await process_frame
	var view_cam := root.get_camera_3d()
	var img := root.get_texture().get_image()
	var k := Vector2(img.get_size()) / root.get_visible_rect().size   # the window is stretched from the project's base size
	var c := view_cam.unproject_position(a.global_position + Vector3(0, reach * 0.42, 0)) * k
	var top := view_cam.unproject_position(a.global_position + Vector3(0, reach, 0)) * k
	var half := int(maxf(60.0, absf(c.y - top.y) * 0.82))
	var box := Rect2i(int(c.x) - half, int(c.y) - half, half * 2, half * 2).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	var cut := Image.create(half * 2, half * 2, false, img.get_format())
	cut.blit_rect(img, box, Vector2i(box.position.x - (int(c.x) - half), box.position.y - (int(c.y) - half)))
	cut.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS); cut.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(cut, Rect2i(0, 0, CELL, CELL), Vector2i(col * CELL, row * CELL))
func run() -> void:
	var args := OS.get_cmdline_user_args()
	await launch(args[0], "teknium" if args[0] == "quark" else "quark")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	if args.size() > 2: reach = float(args[2])
	for c in arena.find_children("*", "Label3D", true, false): c.hide()
	sheet = Image.create(8 * CELL, 3 * CELL, false, Image.FORMAT_RGB8)
	load("res://scripts/launch_tumble.gd").REEL_CHANCE = 0.0
	var plans := [[1, 3, 5, 7, 9, 12, 16, 22], [2, 6, 11, 17, 24, 32, 41, 50], [3, 9, 16, 22, 25, 29, 34, 42]]
	for r in 3:
		a.reset_fighter(Vector3.ZERO, true); b.reset_fighter(Vector3(6, 0, 0), true)
		await ticks(50)
		a.hit_source = b
		if r == 0:
			a.damage_percent = 0.0
			a.receive_contact_hit(3.0, Vector3(-1, 0.2, 0), 1.0, a.global_position + Vector3(0, 1.0, 0), "body")
		elif r == 1:
			a.damage_percent = 65.0
			a.receive_contact_hit(15.0, Vector3(-0.25, 1, 0), 5.5, a.global_position + Vector3(0, 1.0, 0), "body")
		else:
			a.try_jump()
		var col := 0
		for t in range(1, 56):
			await ticks(1)
			if r == 2 and t == 20: print("second jump: ", a.try_jump(), " jumps_used=", a.jumps_used)
			if col < 8 and t == plans[r][col]:
				a.set_physics_process(false); await grab(a, col, r); a.set_physics_process(true); col += 1
	sheet.save_png(args[1]); print("REACTION_STRIP ok"); quit()
