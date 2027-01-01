extends "res://tests/test_emo_kit.gd"
# godot --path . --fixed-fps 60 --resolution 1600x900 -s res://newcomers/emo/strip.gd -- <out folder> <sheet name> [row name ...]
# Close-ups from real matches with real keys: eight moments per move, the opponent, the breath and the brothers in the
# picture, at the size named in the row. Several rows go on one sheet (<folder>/<sheet name>.png).
const CELL := 320
var cam: Camera3D
var sheet: Image
# name, size (1-3), gap, height, button, direction (1 toward the opponent, -1 away, or a key), ticks held, capture ticks, staging, picture height in metres (0 = by size)
const ROWS := [
	["IDLE", 1, 2.4, 0.0, "", 0, 0, [10, 60, 80, 100, 200, 215, 235, 290], "", 0.0],
	["WHATEVER", 1, 1.12, 0.0, "F", 0, 3, [2, 5, 7, 9, 12, 15, 18, 24], "", 0.0],
	["GOGGLE BONK", 1, 1.3, 0.0, "F", 1, 3, [3, 7, 10, 12, 14, 18, 24, 32], "", 0.0],
	["EYE ROLL", 1, 1.12, 0.0, "F", KEY_W, 3, [2, 5, 8, 10, 13, 17, 23, 30], "", 0.0],
	["FLOP", 1, 1.5, 0.0, "F", KEY_S, 3, [3, 6, 9, 11, 14, 20, 30, 50], "stay", 0.0],
	["PILL ROLL", 1, 5.0, 0.0, "F", 1, 3, [2, 6, 9, 12, 15, 19, 26, 34], "run", 0.0],
	["TUMBLE DRY", 1, 0.95, 1.6, "F", 0, 3, [2, 5, 8, 11, 14, 17, 21, 26], "float", 0.0],
	["LEAN IN", 1, 2.6, 1.0, "F", 1, 3, [2, 5, 8, 11, 14, 18, 22, 28], "float", 4.2],
	["COLD SHOULDER", 1, -1.2, 1.0, "F", -1, 14, [2, 5, 8, 10, 13, 16, 21, 27], "float", 0.0],
	["NOT LISTENING", 1, 0.1, 1.4, "F", KEY_W, 3, [2, 5, 8, 10, 12, 16, 22, 28], "over", 4.4],
	["DEAD WEIGHT", 1, 0.15, 3.1, "F", KEY_S, 3, [2, 6, 9, 12, 15, 18, 22, 30], "high", 5.0],
	["HEAVY SIGH", 1, 2.0, 0.0, "G", 0, 70, [3, 8, 12, 20, 35, 55, 74, 90], "", 4.6],
	["COUGH", 1, 2.4, 0.0, "G", 0, 3, [2, 5, 8, 11, 14, 17, 20, 24], "winded", 0.0],
	["RAMPAGE", 1, 3.4, 0.0, "G", 1, 3, [2, 6, 10, 14, 18, 22, 28, 36], "", 4.6],
	["RAMPAGE MISS", 1, -3.0, 0.0, "G", 1, 3, [6, 14, 22, 30, 36, 42, 48, 54], "", 6.0],
	["BIG HUFF", 1, 1.12, 0.0, "G", KEY_W, 3, [2, 5, 9, 14, 20, 28, 40, 56], "", 6.0],
	["LITTLE BROTHERS", 1, 3.0, 0.0, "G", KEY_S, 3, [4, 10, 16, 21, 25, 29, 34, 42], "", 4.6],
	["WHISTLE", 1, 2.4, 0.0, "G", KEY_S, 3, [3, 8, 13, 18, 23, 28, 33, 38], "resting", 0.0],
	["TAUNT", 1, 2.4, 0.0, "E", 0, 2, [6, 24, 45, 70, 95, 125, 150, 172], "", 0.0],
	["CROUCH", 1, 1.6, 0.0, "S", 0, 40, [2, 5, 8, 12, 20, 38, 44, 52], "", 0.0],
	["JUMPS", 1, 2.4, 0.0, "J", 0, 0, [3, 9, 16, 22, 25, 29, 34, 42], "", 5.5],
	["RUN", 1, 6.0, 0.0, "D", 0, 60, [12, 15, 18, 21, 24, 27, 30, 33], "far", 0.0],
	["SPRINT", 1, 6.0, 0.0, "DD", 0, 60, [14, 17, 20, 23, 26, 29, 32, 35], "far", 0.0],
	["GROW TO 1.5", 1, 2.6, 0.0, "", 0, 0, [1, 5, 9, 13, 17, 21, 25, 40], "grow", 4.6],
	["GROW TO 2", 2, 2.8, 0.0, "", 0, 0, [1, 5, 9, 13, 17, 21, 25, 40], "grow", 5.6],
	["IDLE x1.5", 2, 2.4, 0.0, "", 0, 0, [10, 60, 80, 100, 200, 215, 235, 290], "", 0.0],
	["IDLE x2", 3, 2.8, 0.0, "", 0, 0, [10, 60, 80, 100, 200, 215, 235, 290], "", 0.0],
	["WHATEVER x2", 3, 1.5, 0.0, "F", 0, 3, [2, 5, 7, 9, 12, 15, 18, 24], "", 0.0],
	["GOGGLE BONK x2", 3, 2.0, 0.0, "F", 1, 3, [3, 7, 10, 12, 14, 18, 24, 32], "", 0.0],
	["EYE ROLL x2", 3, 1.5, 0.0, "F", KEY_W, 3, [2, 5, 8, 10, 13, 17, 23, 30], "", 7.5],
	["FLOP x2", 3, 2.4, 0.0, "F", KEY_S, 3, [3, 6, 9, 11, 14, 20, 30, 50], "stay", 0.0],
	["PILL ROLL x2", 3, 6.0, 0.0, "F", 1, 3, [2, 6, 9, 12, 15, 19, 26, 34], "run", 0.0],
	["TUMBLE DRY x2", 3, 1.6, 1.6, "F", 0, 3, [2, 5, 8, 11, 14, 17, 21, 26], "float", 0.0],
	["DEAD WEIGHT x2", 3, 0.15, 3.4, "F", KEY_S, 3, [2, 6, 9, 12, 15, 18, 22, 30], "high", 8.0],
	["HEAVY SIGH x1.5", 2, 2.4, 0.0, "G", 0, 70, [3, 8, 12, 20, 35, 55, 74, 90], "", 6.5],
	["HEAVY SIGH x2", 3, 3.0, 0.0, "G", 0, 70, [3, 8, 12, 20, 35, 55, 74, 90], "", 8.5],
	["RAMPAGE x2", 3, 4.4, 0.0, "G", 1, 3, [2, 6, 10, 14, 18, 22, 28, 36], "", 7.5],
	["BIG HUFF x2", 3, 1.5, 0.0, "G", KEY_W, 3, [2, 5, 9, 14, 20, 28, 40, 56], "", 9.0],
	["LITTLE BROTHERS x1.5", 2, 3.6, 0.0, "G", KEY_S, 3, [4, 14, 22, 30, 36, 42, 48, 56], "", 6.0],
	["LITTLE BROTHERS x2", 3, 4.4, 0.0, "G", KEY_S, 3, [4, 16, 26, 36, 44, 52, 60, 70], "", 7.5],
	["BROTHERS IN THE AIR x2", 3, 1.9, 3.2, "G", KEY_S, 3, [4, 12, 16, 20, 24, 28, 34, 44], "high", 8.0],
	["CROUCH x2", 3, 2.4, 0.0, "S", 0, 40, [2, 5, 8, 12, 20, 38, 44, 52], "", 0.0],
	["RUN x2", 3, 6.0, 0.0, "D", 0, 60, [12, 15, 18, 21, 24, 27, 30, 33], "far", 0.0],
	["JUMPS x2", 3, 2.8, 0.0, "J", 0, 0, [3, 9, 16, 22, 25, 29, 34, 42], "", 8.5],
	["TAUNT x2", 3, 2.8, 0.0, "E", 0, 2, [6, 24, 45, 70, 95, 125, 150, 172], "", 0.0],
	["LEDGE", 1, 0.0, 0.0, "", 0, 0, [8, 14, 30, 60, 75, 90, 100, 112], "ledge", 0.0],
	["LEDGE x2", 3, 0.0, 0.0, "", 0, 0, [8, 14, 30, 60, 75, 90, 100, 112], "ledge", 0.0],
]
func grab(a, b, col: int, row: int, face: int, tall: float, on: Vector3) -> void:
	a.set_physics_process(false); b.set_physics_process(false)
	for br in a.brothers: br.set_physics_process(false)
	var mid := Vector3(on.x + 0.14 * tall * face, maxf(tall * 0.5 - 0.35, on.y + 0.28 * tall), 0)
	if on.y < -0.2: mid.y = on.y + 0.28 * tall      # hanging off the ledge: look below the floor
	cam.size = tall
	cam.global_position = mid + Vector3(0, 0, 12); cam.current = true
	await process_frame; await process_frame
	var img := root.get_texture().get_image(); var s := img.get_height()
	img = img.get_region(Rect2i((img.get_width() - s) / 2, 0, s, s)); img.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS); img.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i(col * CELL, row * CELL))
	a.set_physics_process(true)
	for br in a.brothers: br.set_physics_process(true)
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var want: Array = Array(args).slice(2)
	var rows := ROWS.filter(func(r): return want.is_empty() or r[0] in want)
	await launch(ME, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	arena.apply_level("debug"); await ticks(5)
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	cam = Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	sheet = Image.create(8 * CELL, rows.size() * CELL, false, Image.FORMAT_RGB8)
	for r in rows.size():
		var row: Array = rows[r]; var face := 1
		var stage: int = row[1]; var gap: float = row[2]; var staging: String = row[8]
		var tall: float = row[9] if row[9] > 0.0 else [3.3, 4.6, 5.8][stage - 1]
		await stand(a, b, 6.0 if staging in ["over", "high", "float", "run", "far", "ledge"] else gap, face, stage)
		var anchor: Vector3 = a.global_position
		if staging in ["over", "high", "float"]:
			b.set_physics_process(false)
			a.global_position = Vector3(-gap, row[3] + (1.4 if staging == "over" else 0.0), 0); a.velocity = Vector3(0, 3.0 if staging == "float" else 0.0, 0); a.facing = face
			b.global_position = Vector3(0, 0.0 if staging != "over" else a.global_position.y + 1.7 * a.size, 0); await ticks(1)
			if staging != "over": b.set_physics_process(true)
			anchor = Vector3(a.global_position.x, 0.0, 0)
		elif staging == "far":
			b.global_position.x = 9.0; a.global_position.x = -5.0
		elif staging == "winded": a.breath_lock = 1.2
		elif staging == "resting": a.brother_rest = 3.0
		elif staging == "ledge":
			var l
			for e in a.ledge_grab.ledges():
				if e.side == 1.0 and absf(e.edge.y) < 0.3: l = e
			var spot: Vector3 = a.ledge_grab.hang_spot(l.edge, 1.0)
			a.global_position = Vector3(spot.x + 0.5, spot.y + 0.9, 0); a.velocity = Vector3.ZERO
			anchor = Vector3(l.edge.x - 0.1 * tall, l.edge.y - 0.38 * tall, 0)
		await ticks(6 if staging != "" else 30)
		if staging == "run":
			key(KEY_D, true)
			for i in 70:
				await ticks(1)
				if absf(a.global_position.x - b.global_position.x) < (3.0 if stage == 3 else 2.1): break
		if staging == "grow": a.damage_percent = 50.0 if stage == 1 else 100.0
		var button: String = row[4]; var dir = row[5]
		var dir_key: int = 0 if dir is int and dir == 0 else (KEY_D if dir is int and dir == 1 else (KEY_A if dir is int and dir == -1 else dir))
		var press: int = {"F": KEY_F, "G": KEY_G, "E": KEY_E, "S": KEY_S, "D": KEY_D, "DD": KEY_D, "J": KEY_SPACE, "": 0}[button]
		if button == "DD":
			key(KEY_D, true); await ticks(3); key(KEY_D, false); await ticks(3)
		if dir_key: key(dir_key, true)
		if button == "J": a.try_jump()
		elif press: key(press, true)
		var col := 0
		for t in range(1, 320):
			if staging == "over": b.global_position = a.global_position + Vector3(0.1, 1.7 * a.size, 0)
			await ticks(1)
			if t == row[6]:
				if press and button != "J": key(press, false)
				if dir_key and staging != "stay": key(dir_key, false)
				if staging == "run": key(KEY_D, false)
			if staging == "ledge" and t == 64:
				key(KEY_W, true)
			if staging == "ledge" and t == 67: key(KEY_W, false)
			if button == "J" and t == 20: a.try_jump()
			if col < 8 and t == row[7][col]:
				var on: Vector3 = anchor
				if staging in ["run", "far"] or row[0].begins_with("RAMPAGE") or row[0].begins_with("LEAN"): on = Vector3(a.global_position.x, anchor.y, 0)
				await grab(a, b, col, r, face, tall, on); col += 1
				if staging != "over": b.set_physics_process(true)
			if col >= 8 and t > row[6]: break
		for k in [KEY_F, KEY_G, KEY_S, KEY_D, KEY_W, KEY_A, KEY_E]: key(k, false)
		b.set_physics_process(true)
		print("ROW ", row[0], " did ", a.last_move, " dmg ", b.damage_percent, " size ", a.size)
		await ticks(30)
	sheet.save_png("%s/%s.png" % [args[0], args[1]])
	print("EMO_STRIP ok ", rows.size()); quit()
