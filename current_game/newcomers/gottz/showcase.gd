extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/gottz/showcase.gd
# Gottz's whole kit through real keys in a real match, captioned, with both damage counts on screen.
var tally: Label
var me
var foe
var seen := Vector2.ZERO
var lift := 0.0          # the taunt is framed higher, so his line is in the picture
func stamp() -> float: return Engine.get_process_frames() / 60.0
func count() -> void:
	if not (is_instance_valid(me) and is_instance_valid(foe)): return
	tally.text = "Gottz %d%%      Opponent %d%%" % [int(round(me.damage_percent)), int(round(foe.damage_percent))]
	var now := Vector2(me.damage_percent, foe.damage_percent)
	if now.x > seen.x or now.y > seen.y: print("HIT %.2f | %s | Gottz %.1f | opponent %.1f" % [stamp(), title.text, now.x, now.y])
	seen = now
	if lift > 0.0 and is_instance_valid(cam):
		cam.size = 3.9; cam.global_position.y += lift
func say(a: String, b := "") -> void:
	super(a, b); print("CUE %.2f | %s | %s" % [stamp(), a, b])
func brace() -> void:
	key(KEY_S, true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(KEY_S, false)
# The opponent's own F, timed so it lands inside the Brace.
func soak(times: int) -> void:
	for i in times:
		foe.basic_attack(Vector2.ZERO, false); await ticks(2)
		await brace(); await ticks(52)
func run() -> void:
	var pair = await film("gottz")
	var a = pair[0]; var b = pair[1]; me = a; foe = b
	title.add_theme_color_override("font_color", Color("ff4f9d"))
	tally = label(22, 18, Color.WHITE); title.get_parent().add_child(tally); process_frame.connect(count)
	for tag in arena.find_children("*", "Label3D", true, false): tag.hide()      # the P1 / P2 name tags
	await shot(a, b, 3.0, "GOTTZ", "One hand stays in his jacket pocket until a move needs it"); close = true; await ticks(130)
	for row in [["RUN", "Hold a direction", false], ["SPRINT", "Double-tap and hold: the hand comes out", true]]:
		await place(a, b, 6.0, 1); say(row[0], row[1]); b.global_position.x = 7.6; a.global_position.x = -7.0; await ticks(25)
		for leg in [KEY_D, KEY_A]:
			if row[2]: key(leg, true); await ticks(3); key(leg, false); await ticks(3)
			key(leg, true)
			for i in 120:
				await ticks(1)
				if (leg == KEY_D and a.global_position.x > 4.5) or (leg == KEY_A and a.global_position.x < -5.0): break
			key(leg, false); await ticks(24)
	close = false
	await shot(a, b, 1.12, "SWAT / FOREARM / DOME", "F, F, F: a backhand, a forearm, then his head   5 + 5 + 9")
	for i in 3:
		await hit(0, 2); await ticks(9)
	await ticks(70)
	await shot(a, b, 1.12, "STIFF ARM", "Side + F: a palm in the face at arm's length   11"); await hit(KEY_D); await ticks(70)
	await shot(a, b, 1.12, "TIME CHECK", "Up + F: the elbow goes up, then he reads his watch   9"); await hit(KEY_W); await ticks(80)
	close = true
	await shot(a, b, 5.0, "CROUCH", "Hold down: a flat-footed squat"); key(KEY_S, true); await ticks(100); key(KEY_S, false); await ticks(30)
	close = false
	await shot(a, b, 1.12, "DOORSTOP", "Down + F: a heel along the floor, and he stays down   8")
	key(KEY_S, true); await ticks(26)
	for i in 2:
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(44)
	await ticks(16); key(KEY_S, false); await ticks(30)
	await shot(a, b, 5.0, "BIG BOOT", "Running + F   10"); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.1: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(55)
	for row in [["CANNONBALL", "Air F: he tucks and rolls through them   4 + 7", 0, 0.9, 2.3], ["BOTH BOOTS", "Air side + F   10", KEY_D, 1.12, 1.0], ["DEAD WEIGHT", "Air down + F: he sits on them, then has to get up   12", KEY_S, 0.45, 3.0]]:
		await shot(a, b, row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(80)
	await shot(a, b, -1.12, "TRUST FALL", "Air back + F: he falls on them backwards   12", 0.7); await hit(KEY_A, 14); await ticks(65)
	await place(a, b, 6.0, 1); say("HEADER", "Air up + F   9"); b.set_physics_process(false)
	a.global_position = Vector3(0, 3.0, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.9, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 24:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 1.9, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	print("HEADER ", a.last_move, " dmg ", b.damage_percent)
	b.set_physics_process(true); await ticks(65)
	await shot(a, b, 1.2, "HAYMAKER", "G, tapped: the hand finally comes out   10"); await special_key(0); await ticks(80)
	await shot(a, b, 1.2, "HAYMAKER", "G, held until it flashes   18"); await special_key(0, 62); await ticks(85)
	await shot(a, b, 2.4, "SHOULDER CHECK", "Side + G: the jacket takes one hit on the way in   9"); await special_key(KEY_D); await ticks(75)
	await shot(a, b, 1.12, "RISING KNEE", "Up + G, his recovery   3 + 3 + 7"); await special_key(KEY_W); await ticks(95)
	await shot(a, b, 1.12, "BRACE", "Down + G: the jacket takes the hit. Half damage, he does not move, one X lights")
	await soak(1); await ticks(50)
	await shot(a, b, 1.12, "BRACE", "Three hits taken, three X stored")
	await soak(3); print("MARKS ", a.marks)
	say("HAYMAKER", "G, tapped, with three X: every X adds 4   10 + 12 = 22"); await ticks(40)
	await special_key(0); await ticks(95)
	await shot(a, b, 1.12, "BRACE", "Three more")
	await soak(3); print("MARKS ", a.marks)
	say("HAYMAKER", "G, held, with three X   18 + 12 = 30"); await ticks(30)
	await special_key(0, 62); await ticks(120)
	close = true; lift = 0.95; tally.hide(); title.position.x = -400; note.position.x = -400     # caption beside him, not over his legs
	await shot(a, b, 3.0, "TAUNT", "E"); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(185)
	print("SHOWCASE_DONE"); quit()
