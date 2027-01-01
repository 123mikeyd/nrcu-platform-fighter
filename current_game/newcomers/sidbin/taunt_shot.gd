extends "res://tests/newcomer_kit_base.gd"
# godot --path . --fixed-fps 60 -s res://newcomers/sidbin/taunt_shot.gd -- <out.png>
# Six moments of his taunt (key E), upper body, match lighting.
func run() -> void:
	var args := OS.get_cmdline_user_args()
	await launch("sidbin", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var sheet := Image.create(6 * 480, 600, false, Image.FORMAT_RGB8)
	await place(a, b, 5.0, 1); await ticks(40)
	key(KEY_E, true); await ticks(2); key(KEY_E, false)
	print("TAUNT active ", a.accepted_taunt.active)
	var at := [0.30, 0.62, 0.90, 1.30, 1.75, 2.25]
	var t := 0.0
	for i in 6:
		while t < at[i]: await ticks(1); t += 1.0 / 60.0
		cam.size = 1.25
		var m: Vector3 = a.global_position + Vector3(0.05, 1.35, 0)
		cam.global_position = m + Vector3(0, 0, 8); cam.look_at(m); cam.current = true
		await process_frame
		var img := root.get_texture().get_image(); var h := img.get_height(); var w := int(h * 0.8)
		img = img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, h)); img.resize(480, 600, Image.INTERPOLATE_LANCZOS); img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(0, 0, 480, 600), Vector2i(i * 480, 0))
	sheet.save_png(args[0])
	arena.queue_free(); await ticks(3); OS.delay_msec(300); await ticks(2)
	quit()
