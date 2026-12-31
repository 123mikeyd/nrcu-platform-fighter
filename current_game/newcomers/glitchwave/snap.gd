extends "res://newcomers/film_base.gd"
# godot --path . --fixed-fps 60 -s res://newcomers/glitchwave/snap.gd -- <out.png>
# Stills from a real match: the Echo, the skip, the thrown knife, the warp, Rewind. Real keys.
var sheet: Image
var n := 0
const CELL := Vector2i(640, 360)
func grab() -> void:
	await process_frame; await process_frame
	var img := root.get_texture().get_image(); img.resize(CELL.x, CELL.y); img.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i((n % 4) * CELL.x, (n / 4) * CELL.y)); n += 1
func walk(dir: Key, t: int) -> void:
	key(dir, true); await ticks(t); key(dir, false)
func run() -> void:
	var f: Array = await film("glitchwave"); var a = f[0]; var b = f[1]
	sheet = Image.create(CELL.x * 4, CELL.y * 4, false, Image.FORMAT_RGB8)
	wide = 3.4
	await shot(a, b, 5.0, "ECHO", "walks off: the Echo lights up behind him"); await ticks(80)
	await walk(KEY_D, 22); await ticks(4); await grab()
	await ticks(30); await grab()
	await shot(a, b, 1.3, "ECHO STRIKE", "he jabs, walks away, the Echo jabs"); await ticks(80)
	await hit(0); await ticks(18); await walk(KEY_A, 30); await ticks(22)
	for i in 8:
		await ticks(1)
		if a.echo.key >= 0 and a.echo.struck.size() > 0: break
	await grab(); await ticks(4); await grab()
	await shot(a, b, 1.8, "FRAME SKIP", ""); await ticks(80)
	await special_key(KEY_D, 2); await ticks(4); await grab(); await ticks(4); await grab(); await ticks(8); await grab(); await ticks(52); await grab()
	await shot(a, b, 3.5, "GLITCH KNIFE", ""); await ticks(30)
	await special_key(0); await ticks(10); await grab()
	await shot(a, b, 1.2, "CAPE WARP", ""); await ticks(30)
	await special_key(KEY_W); await ticks(7); await grab(); await ticks(10); await grab(); await ticks(6); await grab()
	await shot(a, b, 4.0, "REWIND", ""); await ticks(80)
	await walk(KEY_D, 20); await ticks(2); await special_key(KEY_S); await ticks(2); await grab(); await ticks(6); await grab()
	close = true
	await shot(a, b, 5.0, "CROUCH", ""); key(KEY_S, true); await ticks(50); await grab(); key(KEY_S, false)
	sheet.save_png(OS.get_cmdline_user_args()[0]); print("SNAP ok"); quit()
