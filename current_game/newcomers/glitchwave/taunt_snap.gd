extends "res://newcomers/film_base.gd"
# godot --path . --fixed-fps 60 -s res://newcomers/glitchwave/taunt_snap.gd -- <out.png>   (six stills of the taunt)
func run() -> void:
	var f: Array = await film("glitchwave"); var a = f[0]; var b = f[1]
	var sheet := Image.create(640 * 3, 360 * 3, false, Image.FORMAT_RGB8); var n := 0
	for pass_ in 2:
		close = pass_ == 0; wide = 5.0
		await shot(a, b, 5.0 if close else 3.0, "TAUNT", "E"); key(KEY_E, true); await ticks(2); key(KEY_E, false)
		var last := 0
		for at in ([30, 58, 80, 96, 118, 138] if close else [58, 100, 150]):
			await ticks(at - last); last = at
			await process_frame; await process_frame
			var img := root.get_texture().get_image(); img.resize(640, 360); img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, 640, 360), Vector2i((n % 3) * 640, (n / 3) * 360)); n += 1
		await ticks(40)
	sheet.save_png(OS.get_cmdline_user_args()[0]); print("TAUNT_SNAP ok"); quit()
