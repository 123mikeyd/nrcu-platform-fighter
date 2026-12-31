extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/arts_bro/showcase.gd
# Arts Bro's whole kit through real keys in a real match, captioned, with the damage dealt on screen.
var meter: Label
var foe
var _was := ""
var _grab := OS.get_environment("ARTS_STILLS")
var _inst := 0
var _count := 8
var _from := 0
var _label := ""
var _span := 0.5
var me
func tally() -> void:
	if is_instance_valid(foe) and is_instance_valid(meter): meter.text = "Damage dealt  %d%%" % roundi(foe.damage_percent)
	if is_instance_valid(me) and me.move_name != _was:
		_was = me.move_name
		if _was != "":
			print("MOVE %.2f %s" % [(Engine.get_physics_frames() - _t0) / 60.0, _was])
			_inst += 1; _count = 0; _from = Engine.get_physics_frames(); _label = _was; _span = me.move_length + 0.30
	# ARTS_STILLS=<folder>: eight stills of every move as it is really played, for judging by eye.
	if _grab != "" and _label != "" and _count < 8:
		var since := (Engine.get_physics_frames() - _from) / 60.0
		if since >= 0.03 + _count * _span / 8.0:
			var img := root.get_texture().get_image()
			img = img.get_region(Rect2i(280, 40, 720, 680)); img.resize(320, 302)
			img.save_png("%s/%02d_%s_%d.png" % [_grab, _inst, _label.replace(" ", "_"), _count]); _count += 1
var _t0 := -1
func say(x: String, y := "") -> void:
	if _t0 < 0: _t0 = Engine.get_physics_frames()
	print("CUE %.2f %s | %s" % [(Engine.get_physics_frames() - _t0) / 60.0, x, y])
	super(x, y)
var tall := false   # the taunt: room above his head for the line he says
func follow() -> void:
	super()
	if tall and is_instance_valid(cam):
		cam.size = 5.2
		cam.global_position.y = focus.y + 0.5
func tap(code: Key, hold := 2) -> void:
	key(code, true); await ticks(hold); key(code, false)
func run() -> void:
	var pair: Array = await film("arts_bro")
	var a = pair[0]; var b = pair[1]; foe = b; me = a
	meter = label(24, 26, Color("ffd24a")); title.get_parent().add_child(meter)
	title.add_theme_color_override("font_color", Color("ff7ad0"))
	process_frame.connect(tally)
	close = true
	await shot(a, b, 6.0, "ARTS BRO", "He paints with his hands. The three drops over his open palm are his paint."); await ticks(150)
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
	await shot(a, b, 1.12, "PENCIL / INK / COLOUR", "F, F, F: 3 + 4 + 7")
	for i in 3:
		await hit(0, 2); await ticks(9)
	await ticks(70)
	for row in [["BROAD STROKE", "Side + F: 9", KEY_D], ["HIGHLIGHT", "Up + F: 8", KEY_W]]:
		await shot(a, b, 1.12, row[0], row[1]); await hit(row[2]); await ticks(70)
	await shot(a, b, 5.0, "SMEAR", "Running + F: 8"); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.0: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(55)
	# the crouch and the crouch attack: he stays down between attacks while down is held
	close = true
	await shot(a, b, 6.0, "CROUCH", "Hold down"); key(KEY_S, true); await ticks(80); key(KEY_S, false); await ticks(35)
	close = false
	await shot(a, b, 1.12, "DROP SHADOW", "Down + F, down held: 6 each, and he stays low between them"); key(KEY_S, true); await ticks(24)
	for i in 2:
		await tap(KEY_F, 3); await ticks(52)
	key(KEY_S, false); await ticks(40)
	await shot(a, b, -1.12, "DROP SHADOW", "His shadow runs out both ways: it reaches behind him too"); key(KEY_S, true); await ticks(20)
	await tap(KEY_F, 3); await ticks(50); key(KEY_S, false); await ticks(35)
	for row in [["SPLATTER", "Air F: 3 + 6", 0, 1.12, 0.9], ["CROP", "Air side + F: 8", KEY_D, 1.12, 0.7], ["DRIP", "Air down + F: 10", KEY_S, 0.12, 3.0]]:
		await shot(a, b, row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(70)
	await shot(a, b, -1.12, "BACKGROUND", "Air back + F: 10", 0.7); await hit(KEY_A, 14); await ticks(60)
	await place(a, b, 6.0, 1); say("SKYLINE", "Air up + F: 8"); b.set_physics_process(false)
	a.global_position = Vector3(0, 3.0, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.9, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 24:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 1.9, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	print("SKYLINE ", a.last_move, " dmg ", b.damage_percent)
	b.set_physics_process(true); await ticks(65)
	await shot(a, b, 3.5, "INK BOLT", "G: the paint in his palm, flicked off his fingers: 5"); await special_key(0); await ticks(80)
	await shot(a, b, 1.9, "BRUSH DASH", "Side + G: one long stroke with his whole body behind it: 6"); await special_key(KEY_D); await ticks(75)
	await shot(a, b, 1.12, "FLOURISH", "Up + G, his recovery: a pirouette up a spiral of paint: 3 + 3 + 6"); await special_key(KEY_W); await ticks(100)
	# ---- the Living Sketch ----
	await shot(a, b, 5.5, "LIVING SKETCH", "Down + G: he draws himself, life size. It takes all the paint in his palm."); await ticks(20)
	await special_key(KEY_S); await ticks(150)
	say("LIVING SKETCH", "While it stands, every Ink Bolt is thrown by the drawing too: 5 + 4"); await ticks(30)
	await special_key(0); await ticks(110)
	say("LIVING SKETCH", "The ring at its feet closes as its 8 seconds run out. Then his palm refills, colour by colour."); await ticks(250)
	close = true; await ticks(260); close = false
	await shot(a, b, 3.4, "LIVING SKETCH", "An opponent who touches it is splattered: 8"); await special_key(KEY_S); await ticks(70)
	if a.sketch_alive():
		var goal: float = a.sketch.global_position.x + 0.45
		for i in 90:
			if not a.sketch_alive(): break
			b.global_position.x = move_toward(b.global_position.x, goal, 0.045); await ticks(1)
	print("TOUCH dmg ", b.damage_percent); await ticks(90)
	await shot(a, b, 2.2, "LIVING SKETCH", "Down + G again bursts it on the spot: 8"); await special_key(KEY_S); await ticks(80)
	await special_key(KEY_S); await ticks(100)
	print("BURST dmg ", b.damage_percent)
	close = true
	await shot(a, b, 6.0, "TAUNT", "E: \"Hold that pose.\""); tall = true; key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(185)
	print("SHOWCASE_DONE"); quit()
