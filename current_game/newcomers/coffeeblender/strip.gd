extends "res://tests/test_coffeeblender_kit.gd"
# godot --path . --fixed-fps 60 --resolution 1600x900 -s res://newcomers/coffeeblender/strip.gd -- <out folder> [row name ...]
# Close-ups from real matches, real keys: one picture per move (<folder>/<name>.png), eight moments each in two rows
# of four, the opponent and every effect
# in the picture. move_strip.gd poses the body without running the fighter, so it shows no coffee, no thermos,
# no bar and no LED face; this does.
const CELL := 360
var cam: Camera3D
var sheet: Image
var tall := 3.3
# name, gap, height, button, direction (1 = toward the opponent, -1 = away), ticks held, capture ticks, state, staging
const ROWS := [
	["IDLE", 2.2, 0.0, "", 0, 0, [2, 22, 26, 30, 34, 60, 80, 100], "", ""],
	["PULSE", 1.12, 0.0, "F", 0, 3, [2, 5, 7, 10, 13, 16, 20, 26], "", ""],
	["PULSE buzzed", 1.12, 0.0, "F", 0, 3, [2, 5, 8, 11, 14, 18, 22, 28], "buzzed", ""],
	["HANDLE HOOK", 1.12, 0.0, "F", 1, 3, [2, 5, 8, 10, 12, 16, 22, 28], "", ""],
	["WHIPPED PEAK", 1.12, 0.0, "F", KEY_W, 3, [2, 5, 8, 10, 13, 17, 24, 32], "", ""],
	["SPILL", 1.5, 0.0, "F", KEY_S, 3, [3, 7, 11, 14, 17, 21, 27, 36], "", ""],
	["ROLLING BOIL", 5.0, 0.0, "F", 1, 3, [2, 5, 8, 11, 14, 18, 24, 32], "", "run"],
	["BLEND", 1.0, 1.7, "F", 0, 3, [2, 5, 8, 11, 14, 18, 22, 27], "", "float"],
	["BLEND buzzed", 1.0, 1.7, "F", 0, 3, [2, 5, 8, 11, 14, 18, 22, 27], "buzzed", "float"],
	["CREAM TOP", 1.25, 1.1, "F", 1, 3, [2, 5, 7, 9, 12, 16, 20, 26], "", "float"],
	["BACKWASH", -1.25, 1.1, "F", -1, 14, [2, 6, 9, 11, 13, 16, 21, 27], "", "float"],
	["SHAKEN", 0.1, 1.6, "F", KEY_W, 3, [2, 5, 8, 10, 12, 16, 22, 28], "", "over"],
	["GRIND", 0.15, 3.1, "F", KEY_S, 3, [2, 6, 9, 12, 15, 18, 22, 30], "", "high"],
	["ESPRESSO SHOT", 3.0, 0.0, "G", 0, 3, [3, 7, 10, 12, 14, 17, 21, 28], "", ""],
	["FRAPPE DASH", 1.8, 0.0, "G", 1, 3, [2, 5, 8, 12, 16, 22, 28, 36], "", ""],
	["FRAPPE DASH buzzed", 1.8, 0.0, "G", 1, 3, [2, 5, 9, 13, 17, 22, 28, 36], "buzzed", ""],
	["FROTH UP", 1.12, 0.0, "G", KEY_W, 3, [2, 5, 9, 14, 20, 28, 40, 60], "", ""],
	["TOP UP", 3.0, 0.0, "G", KEY_S, 170, [4, 10, 16, 40, 100, 145, 152, 175], "", ""],
	["BUZZED", 2.2, 0.0, "", 0, 0, [2, 8, 14, 20, 26, 32, 38, 44], "buzzed", ""],
	["CRASH", 2.2, 0.0, "", 0, 0, [2, 12, 22, 40, 60, 80, 100, 120], "crash", ""],
	["CRASH walking", 2.2, 0.0, "D", 0, 50, [4, 10, 16, 22, 28, 34, 40, 46], "crash", ""],
	["TAUNT", 2.4, 0.0, "E", 0, 2, [6, 18, 28, 40, 60, 80, 110, 145], "", ""],
	["CROUCH", 1.6, 0.0, "S", 0, 40, [2, 5, 8, 12, 20, 38, 44, 52], "", ""],
	["JUMPS", 2.4, 0.0, "J", 0, 0, [3, 9, 16, 22, 25, 29, 34, 42], "", ""],
	["RUN", 6.0, 0.0, "D", 0, 60, [12, 15, 18, 21, 24, 27, 30, 33], "", "far"],
	["SPRINT", 6.0, 0.0, "DD", 0, 60, [14, 17, 20, 23, 26, 29, 32, 35], "", "far"],
	["WALK START", 6.0, 0.0, "D", 0, 60, [1, 2, 3, 4, 5, 6, 8, 10], "", "far"],
]
func grab(a, b, col: int, row: int, face: int) -> void:
	a.set_physics_process(false); b.set_physics_process(false)
	var mid := Vector3(a.global_position.x + 0.45 * face, maxf(tall * 0.5 - 0.35, a.global_position.y + 0.9), 0)
	cam.size = tall
	cam.global_position = mid + Vector3(0, 0, 12); cam.current = true
	await process_frame; await process_frame
	var img := root.get_texture().get_image(); var s := img.get_height()
	img = img.get_region(Rect2i((img.get_width() - s) / 2, 0, s, s)); img.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS); img.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i((col % 4) * CELL, (col / 4) * CELL))
	a.set_physics_process(true)
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var want: Array = Array(args).slice(1)
	if want.size() > 0 and want[0].begins_with("tall="):
		tall = float(want[0].trim_prefix("tall=")); want = want.slice(1)
	var rows := ROWS.filter(func(r): return want.is_empty() or r[0] in want)
	await launch(ME, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	cam = Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	for r in rows.size():
		sheet = Image.create(4 * CELL, 2 * CELL, false, Image.FORMAT_RGB8)
		var row: Array = rows[r]; var face := 1
		var gap: float = row[1]; var staging: String = row[8]
		await place(a, b, 6.0 if row[7] != "" or staging in ["over", "high", "float"] else gap, face, 0.0)
		if row[7] != "":
			await top_up(a); await idle(a)
			if row[7] == "crash": await wait_state(a, "crash")
			a.global_position = Vector3(-absf(gap) if gap > 0 else absf(gap), a.global_position.y, 0); a.facing = face
			b.set_physics_process(false); b.global_position = Vector3(0, 0, 0); b.velocity = Vector3.ZERO; await ticks(2)
			b.set_physics_process(true); await ticks(8)
		if staging in ["over", "high", "float"]:
			b.set_physics_process(false)
			a.global_position = Vector3(-gap, row[2] + (1.4 if staging == "over" else 0.0), 0); a.velocity = Vector3(0, 3.0 if staging == "float" else 0.0, 0); a.facing = face
			b.global_position = Vector3(0, 0.0 if staging != "over" else a.global_position.y + 1.7, 0); await ticks(1)
			if staging != "over": b.set_physics_process(true)
		elif staging == "far":
			b.global_position.x = 9.0; a.global_position.x = -5.0
		await ticks(6 if staging != "" else 30)
		if staging == "run":
			key(KEY_D, true)
			for i in 70:
				await ticks(1)
				if absf(a.global_position.x - b.global_position.x) < 2.1: break
		var button: String = row[3]; var dir = row[4]
		var dir_key: int = 0 if dir is int and dir == 0 else (KEY_D if dir is int and dir == 1 else (KEY_A if dir is int and dir == -1 else dir))
		var press: int = {"F": KEY_F, "G": KEY_G, "E": KEY_E, "S": KEY_S, "D": KEY_D, "DD": KEY_D, "J": KEY_SPACE, "": 0}[button]
		if button == "DD":
			key(KEY_D, true); await ticks(3); key(KEY_D, false); await ticks(3)
		if dir_key: key(dir_key, true)
		if button == "J": a.try_jump()
		elif press: key(press, true)
		var col := 0
		for t in range(1, 200):
			if staging == "over": b.global_position = a.global_position + Vector3(0.1, 1.7, 0)
			await ticks(1)
			if t == row[5]:
				if press and button != "J": key(press, false)
				if dir_key: key(dir_key, false)
				if staging == "run": key(KEY_D, false)
			if button == "J" and t == 20: a.try_jump()
			if col < 8 and t == row[6][col]:
				await grab(a, b, col, r, face); col += 1
				if staging != "over": b.set_physics_process(true)
			if col >= 8 and t > row[5]: break
		for k in [KEY_F, KEY_G, KEY_S, KEY_D, KEY_W, KEY_A, KEY_E]: key(k, false)
		b.set_physics_process(true)
		print("ROW ", row[0], " did ", a.last_move, " dmg ", b.damage_percent, " state ", a.state)
		sheet.save_png("%s/%s.png" % [args[0], str(row[0]).to_lower().replace(" ", "_")])
		await ticks(30)
	print("CB_STRIP ok ", rows.size()); quit()
