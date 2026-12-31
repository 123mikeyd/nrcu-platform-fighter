extends "res://tests/test_nous_girl_kit.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 -s res://newcomers/showcase_nous_girl.gd
# Real keys in a real match, captioned.
var title: Label
var note: Label
var cam: Camera3D
var wide := 3.9         # picture height for a two-shot
var close := false      # stay on her alone
var focus := Vector3(0, 1.1, 0)
func follow() -> void:
	if not is_instance_valid(cam) or arena.fighters.size() < 2: return
	var a: Vector3 = arena.fighters[0].global_position; var b: Vector3 = arena.fighters[1].global_position
	var gap := clampf(absf(a.x - b.x), 0.0, 6.0)
	var want := Vector3(clampf((a.x + b.x) * 0.5, a.x - 2.2, a.x + 2.2), maxf(1.0, a.y * 0.75 + 0.95), 0)
	if close: gap = 0.0; want = Vector3(a.x + arena.fighters[0].velocity.x * 0.05, 1.0, 0)
	focus = focus.lerp(want, 0.22) if focus.distance_to(want) < 4.0 else want
	cam.size = lerpf(cam.size, 2.7 if close else wide + gap * 0.35, 0.10)
	cam.global_position = focus + Vector3(0, 0.0, 12); cam.current = true
func say(a: String, b := "") -> void: title.text = a; note.text = b
func label(size: int, y: float, color: Color) -> Label:
	var l := Label.new(); l.position = Vector2(0, y); l.size = Vector2(1280, size + 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 10)
	return l
func shot(a, b, gap: float, name: String, text: String, height := 0.0, face := 1) -> void:
	await place(a, b, gap, face, height)
	say(name, text)
	if height == 0.0: await ticks(28)
func run() -> void:
	await launch("nous_girl", "teknium")
	var layer := CanvasLayer.new(); layer.layer = 90; root.add_child(layer)
	title = label(40, 560, Color("7df3ff")); note = label(22, 612, Color.WHITE); layer.add_child(title); layer.add_child(note)
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 4.6; root.add_child(cam)
	process_frame.connect(follow)
	var a = arena.fighters[0]; var b = arena.fighters[1]
	await shot(a, b, 3.0, "NOUS GIRL", "The ring at her feet closes on every beat"); await ticks(110)
	close = true
	for row in [["RUN", "Hold a direction", false], ["SPRINT", "Double-tap and hold", true]]:
		await place(a, b, 6.0, 1); say(row[0], row[1]); b.global_position.x = 7.6; a.global_position.x = -7.0; await ticks(25)
		for leg in [KEY_D, KEY_A]:
			if row[2]: key(leg, true); await ticks(3); key(leg, false); await ticks(3)
			key(leg, true)
			for i in 110:
				await ticks(1)
				if (leg == KEY_D and a.global_position.x > 4.5) or (leg == KEY_A and a.global_position.x < -5.0): break
			key(leg, false); await ticks(22)
	close = false
	await shot(a, b, 1.12, "SNARE / HI-HAT / KICK DRUM", "F, F, F"); await off_beat(a)
	for i in 3:
		await hit(0, 2); await ticks(9)
	await ticks(60)
	for row in [["TURNTABLE", "Side + F", KEY_D], ["TREBLE KICK", "Up + F", KEY_W], ["BREAKBEAT", "Down + F", KEY_S]]:
		await shot(a, b, 1.12, row[0], row[1]); await off_beat(a); await hit(row[2]); await ticks(65)
	await shot(a, b, 5.0, "CROWD SURF", "Running + F"); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.0: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(50)
	for row in [["FEEDBACK", "Air F", 0, 1.12, 0.9], ["SIDE B", "Air side + F", KEY_D, 1.12, 0.7], ["BASS STOMP", "Air down + F", KEY_S, 0.12, 3.0]]:
		await shot(a, b, row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(65)
	await shot(a, b, -1.12, "REWIND", "Air back + F", 0.7); await hit(KEY_A, 14); await ticks(60)
	await place(a, b, 6.0, 1); say("HIGH NOTE", "Air up + F"); b.set_physics_process(false)
	a.global_position = Vector3(0, 3.0, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.7, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 24:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 1.7, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	print("HIGHNOTE ", a.last_move, " dmg ", b.damage_percent)
	b.set_physics_process(true); await ticks(60)
	await shot(a, b, 3.5, "BASS NOTE", "G, off the beat: 5 damage"); await off_beat(a); await special_key(0); await ticks(75)
	await shot(a, b, 3.5, "BASS NOTE", "G, on the beat: 8 damage and a Groove"); await on_beat(a); await special_key(0); await ticks(85)
	await shot(a, b, 6.0, "BEAT STEP", "Side + G, press G again on the beat to chain")
	for i in 60:
		if fposmod(a.frame_clock, 0.5) > 0.27 and fposmod(a.frame_clock, 0.5) < 0.30: break
		await ticks(1)
	await special_key(KEY_D, 2); await on_beat(a); await special_key(KEY_D, 2); await ticks(75)
	await shot(a, b, 1.12, "VOLUME UP", "Up + G, her recovery"); await off_beat(a); await special_key(KEY_W); await ticks(90)
	await shot(a, b, 1.3, "DROP THE BEAT", "Down + G, no Groove: 5 damage"); await off_beat(a); await special_key(KEY_S); await ticks(75)
	await shot(a, b, 1.3, "DROP THE BEAT", "Down + G, three Groove: 20 damage"); a.groove = 3; await ticks(45); await off_beat(a); await special_key(KEY_S); await ticks(110)
	await shot(a, b, 3.0, "TAUNT", "E"); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(165)
	print("SHOWCASE_DONE"); quit()
