extends "res://tests/newcomer_kit_base.gd"
# godot --path . --fixed-fps 60 --resolution 1920x1080 -s res://newcomers/sidbin/strip.gd -- <out folder> [@back] [MOVE ...]
# One picture per move: six moments of the real move against a real opponent, real keys, effects on.
# @left plays every move facing left, so the camera sees the other side of his body.
const CW := 640
const CH := 420
var cam: Camera3D
var from_back := false
var ROWS := {
	"BRUSH OFF": {"kind": "ground", "dir": 0, "gap": 1.15, "at": [0.02, 0.08, 0.12, 0.16, 0.22, 0.28]},
	"COAT SNAP": {"kind": "string", "gap": 1.15, "at": [0.03, 0.09, 0.13, 0.17, 0.24, 0.36]},
	"ALLEY BOOT": {"kind": "ground", "dir": 1, "gap": 1.5, "at": [0.04, 0.10, 0.15, 0.21, 0.32, 0.44]},
	"COLLAR UP": {"kind": "ground", "dir": KEY_W, "gap": 1.15, "at": [0.04, 0.11, 0.16, 0.22, 0.30, 0.40]},
	"LOOSE CHAIN": {"kind": "ground", "dir": KEY_S, "gap": 1.6, "at": [0.06, 0.13, 0.19, 0.24, 0.32, 0.44]},
	"SLIP PAST": {"kind": "run", "gap": 5.0, "at": [0.03, 0.10, 0.18, 0.26, 0.36, 0.50], "view": 3.6},
	"SWIRL": {"kind": "air", "dir": 0, "gap": 1.1, "height": 0.9, "at": [0.03, 0.10, 0.17, 0.24, 0.32, 0.42]},
	"HEEL DOWN": {"kind": "air", "dir": 1, "gap": 1.15, "height": 0.8, "at": [0.04, 0.10, 0.15, 0.20, 0.26, 0.36]},
	"OVER THE SHOULDER": {"kind": "air", "dir": -1, "gap": -1.15, "height": 0.8, "at": [0.03, 0.08, 0.13, 0.18, 0.24, 0.36]},
	"LOOKING UP": {"kind": "uair", "at": [0.03, 0.09, 0.14, 0.20, 0.27, 0.40], "view": 3.6},
	"LOOKING DOWN": {"kind": "air", "dir": KEY_S, "gap": 0.12, "height": 3.2, "at": [0.04, 0.12, 0.17, 0.21, 0.26, 0.40], "view": 4.8},
	"Glint": {"kind": "special", "dir": 0, "gap": 3.0, "at": [0.05, 0.13, 0.18, 0.24, 0.34, 0.46], "view": 3.4},
	"Smoke Drift": {"kind": "special", "dir": 1, "gap": 1.6, "at": [0.04, 0.12, 0.24, 0.37, 0.43, 0.56], "view": 3.6},
	"Updraft": {"kind": "special", "dir": KEY_W, "gap": 1.15, "at": [0.03, 0.10, 0.18, 0.28, 0.40, 0.58], "view": 5.4},
	"About Face": {"kind": "special", "dir": KEY_S, "gap": 1.15, "at": [0.05, 0.12, 0.17, 0.24, 0.36, 0.48]},
	"Lenses Dim": {"kind": "dim", "dir": KEY_S, "gap": 1.15, "at": [0.03, 0.08, 0.13, 0.18, 0.24, 0.32]},
}

func until(a, move: String, t: float) -> void:
	for i in 120:
		if a.last_move == move and (a.move_name != move or a.move_clock >= t): return
		await ticks(1)

func snap(sheet: Image, i: int, a, b, view: float) -> void:
	var mid := Vector3((a.global_position.x + b.global_position.x) * 0.5, maxf(view * 0.44, (a.global_position.y + b.global_position.y) * 0.5 + 0.95), 0)
	if absf(a.global_position.x - b.global_position.x) > view * 1.2: mid.x = a.global_position.x
	cam.size = view
	cam.global_position = mid + Vector3(0, 0, 12); cam.look_at(mid); cam.current = true
	RenderingServer.force_draw()
	var img := root.get_texture().get_image()
	var h := img.get_height(); var w := int(h * CW / float(CH))
	img = img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, h)); img.resize(CW, CH, Image.INTERPOLATE_LANCZOS); img.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(img, Rect2i(0, 0, CW, CH), Vector2i((i % 3) * CW, (i / 3) * CH))

func run() -> void:
	var args: Array = Array(OS.get_cmdline_user_args())
	from_back = args.has("@left"); args.erase("@left")
	var folder: String = args[0]
	var foe := "teknium"
	for x in args:
		if str(x).begins_with("vs="): foe = str(x).substr(3)
	args = args.filter(func(x): return not str(x).begins_with("vs="))
	var moves: Array = args.slice(1) if args.size() > 1 else ROWS.keys()
	await launch("sidbin", foe)
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	for c in arena.find_children("*", "Label3D", true, false): c.hide()
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; root.add_child(cam)
	for mv in moves:
		var r: Dictionary = ROWS[mv]
		var sheet := Image.create(3 * CW, 2 * CH, false, Image.FORMAT_RGB8)
		var view := float(r.get("view", 2.9))
		var face := -1 if from_back else 1
		match r.kind:
			"ground":
				await place(a, b, r.gap, face); await ticks(20)
				var dir: int = r.dir
				if dir: key(fwd(face) if dir == 1 else dir, true)
				key(KEY_F, true)
			"string":
				await place(a, b, r.gap, face); await ticks(20)
				await hit(0, 2); await ticks(9); key(KEY_F, true)
			"run":
				await place(a, b, r.gap, face); key(fwd(face), true)
				for i in 60:
					await ticks(1)
					if absf(a.global_position.x - b.global_position.x) < 2.1: break
				key(KEY_F, true)
			"air":
				await place(a, b, r.gap, face, r.height)
				var dir: int = r.dir
				if dir == -1:
					key(back(face), true); await ticks(1)
				elif dir: key(fwd(face) if dir == 1 else dir, true)
				key(KEY_F, true)
			"uair":
				await place(a, b, 6.0, face); b.set_physics_process(false)
				a.global_position = Vector3(0, 2.4, 0); a.velocity = Vector3(0, 2.0, 0); a.facing = face; b.global_position = a.global_position + Vector3(0.1, 1.95, 0); await ticks(2)
				key(KEY_W, true); key(KEY_F, true)
			"special", "dim":
				await place(a, b, r.gap, face); await ticks(20)
				if r.kind == "dim":
					await special_key(KEY_S); await ticks(50)
				var dir: int = r.dir
				if dir: key(fwd(face) if dir == 1 else dir, true)
				key(KEY_G, true)
		await ticks(3)
		for code in [KEY_F, KEY_G, KEY_W, KEY_S, KEY_A, KEY_D]: key(code, false)
		for i in 6:
			if r.kind == "uair" and i < 4: b.global_position = a.global_position + Vector3(0.1, 1.95, 0)
			await until(a, mv, float(r.at[i]))
			await snap(sheet, i, a, b, view)
		b.set_physics_process(true)
		sheet.save_png("%s/%s%s.png" % [folder, ("left_" if from_back else "") + mv.to_lower().replace(" ", "_"), "" if foe == "teknium" else "_" + foe])
		print("STRIP ", mv, " last ", a.last_move, " dmg ", b.damage_percent)
		await ticks(50)
	arena.queue_free(); await ticks(3); OS.delay_msec(300); await ticks(2)
	quit()
