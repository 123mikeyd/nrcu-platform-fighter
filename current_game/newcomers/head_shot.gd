extends "res://tests/test_quark_kit.gd"
# godot --path . -s res://newcomers/head_shot.gd -- <id> <out.png>   Close-ups in real match lighting.
func run() -> void:
	var args := OS.get_cmdline_user_args()
	await launch(args[0], "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var sheet := Image.create(2560, 640, false, Image.FORMAT_RGB8); var i := 0
	for v in [[1, Vector3(0, 0, 5), 0.7], [1, Vector3(3, 0.6, 4), 0.7], [-1, Vector3(0, 0, 5), 0.7], [1, Vector3(0, 0, 9), 3.6]]:
		await place(a, b, 1.3, v[0]); await ticks(50)
		for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
		for c in arena.find_children("*", "Control", true, false): c.hide()
		cam.size = v[2]; var m: Vector3 = a.bone_at("Head") + Vector3(0, 0.05 if v[2] < 1.0 else -0.4, 0)
		cam.global_position = m + v[1]; cam.look_at(m); cam.current = true
		await process_frame; await process_frame
		var img := root.get_texture().get_image(); var s := img.get_height()
		img = img.get_region(Rect2i((img.get_width() - s) / 2, 0, s, s)); img.resize(640, 640); img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(0, 0, 640, 640), Vector2i(i * 640, 0)); i += 1
	sheet.save_png(args[1]); quit()
