extends "res://tests/newcomer_kit_base.gd"
# godot --path . --fixed-fps 60 --resolution 1280x720 -s res://newcomers/gille/strip.gd -- <out folder>/<prefix> [vs=<id>] <shot> [<shot> ...]
# Gille's moves as they really play: real keys in a real match, so the props, the effects, the status light
# on his beanie and the opponent are in the picture. One picture per shot (<prefix>_<shot>.png), eight moments in two rows of four. Shots are named below.
const CELL := 340
var cam: Camera3D
var me
var foe
var view := 2.3          # picture height in metres
var lift := 0.0
var sheet: Image
# name: [direction (0 none, 1 forward, -1 back, or a key), button, gap to the opponent, start height, ticks filmed, picture height, options]
const SHOTS := {
	"knock": [0, KEY_F, 1.12, 0.0, 34, 2.3, {}],
	"thermos": [KEY_W, KEY_F, 1.12, 0.0, 38, 2.9, {}],
	"door": [KEY_S, KEY_F, 1.12, 0.0, 32, 2.3, {}],
	"lastmile": [1, KEY_F, 4.2, 0.0, 40, 2.3, {"run": true}],
	"thread": [1, KEY_F, 1.12, 0.0, 56, 2.6, {}],
	"thread_miss": [1, KEY_F, 4.0, 0.0, 40, 2.3, {}],
	"offon": [0, KEY_F, 1.12, 1.2, 32, 2.6, {}],
	"bump": [1, KEY_F, 1.6, 1.0, 30, 2.6, {}],
	"office": [-1, KEY_F, -1.12, 0.7, 32, 2.6, {"hold": 14}],
	"escalate": [KEY_W, KEY_F, 0.3, 1.0, 30, 3.2, {"over": 1.5}],
	"resolved": [KEY_S, KEY_F, 0.2, 2.6, 34, 3.6, {}],
	"logs": [0, KEY_G, 2.6, 0.0, 64, 4.0, {"wide": true}],
	"logs_green": [0, KEY_G, 2.6, 0.0, 120, 4.0, {"green": true, "wide": true}],
	"version": [1, KEY_G, 3.0, 0.0, 40, 2.3, {}],
	"version_green": [1, KEY_G, 4.4, 0.0, 50, 2.3, {"green": true}],
	"pinged": [KEY_W, KEY_G, 4.0, 0.0, 44, 3.4, {}],
	"pinged_green": [KEY_W, KEY_G, 4.0, 0.0, 50, 3.4, {"green": true}],
	"machine": [KEY_S, KEY_G, 1.12, 0.0, 44, 2.6, {"attacked": 5}],
	"machine_green": [KEY_S, KEY_G, 1.12, 0.0, 44, 2.6, {"green": true, "attacked": 5}],
	"machine_moving": [KEY_S, KEY_G, 3.4, 0.0, 44, 2.6, {"moving": true, "attacked": 8}],
	"green": [0, 0, 4.0, 0.0, 84, 2.3, {}],
	"taunt": [0, KEY_E, 4.0, 0.0, 168, 2.3, {}],
}
func follow() -> void:
	if not is_instance_valid(cam) or not is_instance_valid(me): return
	var x: float = me.global_position.x
	if lift > 0.0: x = (me.global_position.x + foe.global_position.x) * 0.5
	cam.size = view
	cam.global_position = Vector3(x, me.global_position.y * 0.6 + view * 0.42, 12)
	cam.current = true
func grab(col: int, row: int) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image(); var s := img.get_height()
	img = img.get_region(Rect2i((img.get_width() - s) / 2, 0, s, s)); img.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS); img.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i((col % 4) * CELL, (col / 4) * CELL))
func run() -> void:
	var args: Array = OS.get_cmdline_user_args()
	var names: Array = args.slice(1)
	var rival := "teknium"
	if names.size() > 0 and str(names[0]).begins_with("vs="): rival = str(names[0]).substr(3); names = names.slice(1)
	await launch("gille", rival)
	me = arena.fighters[0]; foe = arena.fighters[1]
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	for c in arena.find_children("*", "Label3D", true, false):
		if c.text.begins_with("P") or c.text.begins_with("CPU"): c.hide()      # the name tags
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; root.add_child(cam)
	process_frame.connect(follow)
	for r in names.size():
		var s: Array = SHOTS[names[r]]; var opt: Dictionary = s[6]
		view = s[5]; lift = 1.0 if opt.get("wide", false) else 0.0
		sheet = Image.create(4 * CELL, 2 * CELL, false, Image.FORMAT_RGB8)
		await place(me, foe, s[2], 1, s[3])
		if opt.has("over"): foe.set_physics_process(false)
		if opt.get("green", false) or names[r] == "green":
			if names[r] != "green": await ticks(70)
		else: await ticks(6 if s[3] == 0.0 else 0)
		if opt.get("run", false):
			key(KEY_D, true)
			for i in 60:
				await ticks(1)
				if absf(me.global_position.x - foe.global_position.x) < 2.4: break
		if opt.get("moving", false):
			key(KEY_D, true); await ticks(14); key(KEY_D, false)
		var dir: int = s[0]
		var code: int = KEY_D if dir == 1 else KEY_A if dir == -1 else dir
		if s[1] == KEY_E: key(KEY_E, true)
		elif s[1] != 0:
			if code: key(code, true)
			key(s[1], true)
		var total: int = s[4]; var col := 0
		for t in range(1, total + 1):
			await ticks(1)
			if t == int(opt.get("hold", 3)) and s[1] != 0:
				key(s[1], false)
				if code: key(code, false)
				key(KEY_D, false)
			if opt.has("over"): foe.global_position = me.global_position + Vector3(0.1, float(opt.over), 0)
			if opt.has("attacked") and t == int(opt.attacked): key(KEY_COMMA, true)
			if opt.has("attacked") and t == int(opt.attacked) + 3: key(KEY_COMMA, false)
			if col < 8 and t >= int(round(total * (col + 0.7) / 8.0)):
				await grab(col, r); col += 1
		if opt.has("over"): foe.set_physics_process(true)
		key(KEY_D, false)
		print("SHOT %s: did %s, opponent %.1f%%, Gille %.1f%%" % [names[r], me.last_move, foe.damage_percent, me.damage_percent])
		sheet.save_png("%s_%s.png" % [args[0], names[r]])
		await ticks(50)
	print("GILLE_STRIP ok ", names)
	arena.queue_free(); await ticks(3); OS.delay_msec(300); await ticks(2)
	quit()
