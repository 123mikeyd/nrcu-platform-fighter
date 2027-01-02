extends "res://tests/test_nous_girl_kit.gd"
# godot --path . --fixed-fps 60 -s res://newcomers/crouch_strip.gd -- <id> <out.png>
# Real keys: crouch down / hold / rise, down+F held, down+F then release, down+G. Side view, then three-quarter.
var cam: Camera3D
var sheet: Image
const CELL := 300
func grab(a, col: int, row: int) -> void:
	await process_frame
	for v in 2:
		var m := Vector3(a.global_position.x + 0.15, a.global_position.y + 0.80, 0)
		cam.global_position = m + (Vector3(0, 0, 8) if v == 0 else Vector3(5, 1.2, 5)); cam.look_at(m); cam.current = true
		await process_frame; await process_frame
		var img := root.get_texture().get_image(); var s := img.get_height()
		img = img.get_region(Rect2i((img.get_width() - s) / 2, 0, s, s)); img.resize(CELL, CELL); img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i(col * CELL, (row * 2 + v) * CELL))
func run() -> void:
	var args := OS.get_cmdline_user_args()
	await launch(args[0], "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	cam = Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 1.9
	sheet = Image.create(9 * CELL, 8 * CELL, false, Image.FORMAT_RGB8)
	var plans := [["crouch", [1, 3, 5, 8, 14, 30, 41, 44, 48]], ["crouch attack", [2, 4, 6, 8, 11, 15, 19, 24, 34]], ["attack, release", [2, 4, 6, 8, 11, 15, 19, 24, 34]], ["down special", [2, 6, 9, 13, 15, 18, 24, 30, 38]]]
	for r in plans.size():
		await place(a, b, 5.0, 1); await ticks(40)
		key(KEY_S, true)
		if r in [1]: await ticks(20)
		if r == 1 or r == 2: key(KEY_F, true)
		if r == 3: key(KEY_G, true)
		var col := 0
		for t in range(1, 52):
			await ticks(1)
			if t == 3: key(KEY_F, false); key(KEY_G, false)
			if (r == 0 and t == 40) or (r in [2, 3] and t == 3): key(KEY_S, false)
			if col < 9 and t == plans[r][1][col]:
				if col == 4 or r == 1: print(plans[r][0], " t", t, " move=", a.move_name, " crouch=", a.crouch_held, " squat=%.2f" % a.poses.squat, " head=%.2f" % (a.bone_at("Head").y - a.global_position.y), " hips=%.2f" % (a.bone_at("Hips").y - a.global_position.y), " ground=", a.is_grounded())
				a.set_physics_process(false); await grab(a, col, r); a.set_physics_process(true); col += 1
		key(KEY_S, false); await ticks(20)
	sheet.save_png(args[1]); print("CROUCH ok"); quit()
