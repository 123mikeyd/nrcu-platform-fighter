extends "res://tests/test_quark_kit.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://tools/guardian_film.gd
# Mephisto's Shadow Guardian (rev003) using his moves on a standing Teknium, close camera, HUD hidden, captioned.
# Real key events in a real match on the default stage. The opponent is a second human slot with no input.
var title: Label
var note: Label
var cam: Camera3D
var side := 1
func label(size: int, y: float, color: Color) -> Label:
	var l := Label.new(); l.position = Vector2(0, y); l.size = Vector2(1280, size + 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 10)
	return l
func follow() -> void:
	if not is_instance_valid(cam) or arena.fighters.size() < 2: return
	var a: Vector3 = arena.fighters[0].global_position
	var want := Vector3(a.x + side * 0.8, 1.55, 0)
	cam.global_position = cam.global_position.lerp(want + Vector3(0, 0, 12), 0.2); cam.current = true
func stage(a, b, gap: float, face: int, name: String, text: String) -> void:
	await place(a, b, gap, face); await ticks(30)
	a.position = Vector3(-face * gap * 0.5, a.position.y, 0); b.position.x = face * gap * 0.5
	a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO; a.facing = face; b.facing = -face
	side = face; title.text = name; note.text = text
	for f in arena.fighters:
		var tag = f.get_node_or_null("PlayerLabel")
		if tag: tag.hide()
	await ticks(35)
func press(keys: Array, hold := 3) -> void:
	for k in keys: key(k, true)
	await ticks(hold)
	for k in keys: key(k, false)
func run() -> void:
	await launch("mephisto", "teknium")
	var layer := CanvasLayer.new(); layer.layer = 90; root.add_child(layer)
	title = label(40, 600, Color("ffd24a")); note = label(22, 652, Color.WHITE); layer.add_child(title); layer.add_child(note)
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for f in arena.fighters:
		var tag0 = f.get_node_or_null("PlayerLabel")
		if tag0: tag0.hide()
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 4.0; root.add_child(cam)
	cam.global_position = Vector3(0, 1.55, 12)
	process_frame.connect(follow)
	var a = arena.fighters[0]; var b = arena.fighters[1]
	await stage(a, b, 2.6, 1, "SHADOW GUARDIAN", "New mesh (rev003), idle behind Mephisto"); await ticks(120)
	for face in [1, -1]:
		await stage(a, b, 1.3, face, "GUARDIAN'S BACKHAND", "Side + F")
		await press([fwd(face), KEY_F]); await ticks(70)
		print("FILM backhand face ", face, " ", a.last_move, " dmg ", b.damage_percent)
	await stage(a, b, 1.2, 1, "NIGHTMARE WALTZ", "F, F, F")
	for i in 3:
		await press([KEY_F], 2); await ticks(7)
	await ticks(60); print("FILM waltz ", a.last_move, " dmg ", b.damage_percent)
	await stage(a, b, 1.2, 1, "MIDNIGHT UPPERCUT", "Up + F")
	await press([KEY_W, KEY_F]); await ticks(75); print("FILM uppercut ", a.last_move, " dmg ", b.damage_percent)
	await stage(a, b, 1.3, -1, "SHADOW SWEEP", "Down + F")
	await press([KEY_S, KEY_F]); await ticks(70); print("FILM sweep ", a.last_move, " dmg ", b.damage_percent)
	for face in [1, -1]:
		await stage(a, b, 1.9, face, "DREAM GRASP", "Down + G: reach, close, hoist")
		await press([KEY_S, KEY_G]); await ticks(130)
		print("FILM grasp face ", face, " ", a.last_move, " dmg ", b.damage_percent)
	await stage(a, b, 3.0, 1, "TAUNT", "E: the guardian looms")
	await press([KEY_E]); await ticks(130)
	await stage(a, b, 6.0, 1, "WALK AND JUMP", "He follows her")
	key(KEY_D, true); await ticks(45); await press([KEY_SPACE]); await ticks(50); key(KEY_D, false); await ticks(30)
	key(KEY_A, true); await ticks(45); key(KEY_A, false); await ticks(40)
	quit()
