extends "res://tests/newcomer_kit_base.gd"
# godot --path . --fixed-fps 60 -s res://newcomers/sidbin/lens_shot.gd -- <out.png>
# His lenses close up and at match distance: plain, prismatic (behind an opponent), the About Face flash, the wait mark.
func run() -> void:
	var args := OS.get_cmdline_user_args()
	await launch("sidbin", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var sheet := Image.create(3200, 640, false, Image.FORMAT_RGB8)
	for i in 5:
		await place(a, b, 1.3, 1)
		if i in [1, 2]: b.facing = 1.0
		await ticks(40)
		if i >= 3:
			await special_key(KEY_S); await ticks(9 if i == 3 else 30)
		var close: bool = i in [0, 1, 3]
		cam.size = 0.6 if close else 3.4
		var m: Vector3 = a.bone_at("Head") + Vector3(0.05, 0.06, 0) if close else Vector3(0.0, 1.3, 0)
		cam.global_position = m + (Vector3(2.5, 0.3, 5) if close else Vector3(0, 0, 9)); cam.look_at(m); cam.current = true
		await process_frame; await process_frame
		var img := root.get_texture().get_image(); var s := img.get_height()
		img = img.get_region(Rect2i((img.get_width() - s) / 2, 0, s, s)); img.resize(640, 640); img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(0, 0, 640, 640), Vector2i(i * 640, 0))
		await ticks(200)
	sheet.save_png(args[0])
	arena.queue_free(); await ticks(3); OS.delay_msec(300); await ticks(2)
	quit()
