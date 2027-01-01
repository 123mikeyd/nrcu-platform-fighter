extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/doge_v2/showcase.gd
# New Doge Man's whole kit through real keys in a real match, captioned, with both damage counts on screen.
var tally: Label
var me
var foe
var seen := Vector2.ZERO
var lift := 0.0
var wow_part := false
var chase := false      # follow him all the way up (the jumps)
func stamp() -> float: return Engine.get_process_frames() / 60.0
func count() -> void:
	if not (is_instance_valid(me) and is_instance_valid(foe)): return
	tally.text = "New Doge Man %d%%      Opponent %d%%" % [int(round(me.damage_percent)), int(round(foe.damage_percent))]
	if wow_part: tally.text += "      WOW pips %d%s" % [me.pips, "  (BIG SPECIAL READY)" if me.armed else ""]
	var now := Vector2(me.damage_percent, foe.damage_percent)
	if now.x > seen.x or now.y > seen.y: print("HIT %.2f | %s | Doge %.1f | opponent %.1f | pips %d" % [stamp(), title.text, now.x, now.y, me.pips])
	seen = now
	if is_instance_valid(cam):
		# he is tall and his words pop over his head: a taller picture than the shared one, and wider for the taunt line
		cam.size = 5.4 if lift > 0.0 else maxf(cam.size, 4.3)
		cam.global_position.y += lift + 0.85 + (0.25 * maxf(0.0, me.global_position.y) if chase else 0.0)
func say(a: String, b := "") -> void:
	super(a, b); print("CUE %.2f | %s | %s" % [stamp(), a, b])
func counter() -> void:
	key(KEY_S, true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(KEY_S, false)
# Like place(), but nothing is reset, so the pips stay.
func spot(a, b, gap: float, name: String, text: String, height := 0.0) -> void:
	for i in 90:
		if a.move_name == "" and a.hitstun <= 0 and b.hitstun <= 0 and a.attack_cooldown <= 0 and a.landing_lag <= 0 and a.is_grounded() and not (b.tumble and b.tumble.active): break
		await ticks(1)
	b.position = Vector3(0, 0, 0); b.velocity = Vector3.ZERO; b.damage_percent = 0.0
	a.position = Vector3(-7.0 * signf(gap), 0, 0); a.velocity = Vector3.ZERO
	await ticks(12)
	a.position = Vector3(-gap, height if height > 0 else a.position.y, 0); b.position = Vector3(0, b.position.y if b.is_grounded() else 0.0, 0)
	a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO; b.hitstun = 0.0
	a.facing = 1; b.facing = -1
	await ticks(1)
	say(name, text)
	if height == 0.0: await ticks(26)
func fill(a) -> void:      # staged: the five pips are given, not earned
	a.wow_seen = {"A": true, "B": true, "C": true, "D": true, "E": true}; a.pips = 5; a.armed = true
func run() -> void:
	var pair = await film("doge_v2")
	var a = pair[0]; var b = pair[1]; me = a; foe = b
	title.add_theme_color_override("font_color", Color("ffd23a"))
	tally = label(22, 18, Color.WHITE); title.get_parent().add_child(tally); process_frame.connect(count)
	for tag in arena.find_children("*", "Label3D", true, false):
		if tag.get_parent() != a: tag.hide()      # the P1 / P2 name tags; his own words stay
	for tag in a.get_children():
		if tag is Label3D and tag.name not in ["WowArmed"] and tag.text.begins_with("P"): tag.hide()
	await shot(a, b, 3.0, "NEW DOGE MAN", "A boxer who is also a very good dog. Gloves up, never quite still"); close = true; await ticks(140)
	for row in [["RUN", "Hold a direction: the near glove stays up by his cheek", false], ["SPRINT", "Double-tap and hold: he drops to all fours and bounds", true]]:
		await place(a, b, 6.0, 1); say(row[0], row[1]); b.global_position.x = 7.6; a.global_position.x = -7.0; await ticks(25)
		for leg in [KEY_D, KEY_A]:
			if row[2]: key(leg, true); await ticks(3); key(leg, false); await ticks(3)
			key(leg, true)
			for i in 120:
				await ticks(1)
				if (leg == KEY_D and a.global_position.x > 4.5) or (leg == KEY_A and a.global_position.x < -5.0): break
			key(leg, false); await ticks(24)
	close = false
	await shot(a, b, 1.12, "SIX PIECE", "F x6, one punch per press: jab, cross, hook, body shot, uppercut, lights out   3 + 3 + 4 + 4 + 5 + 8")
	for i in 6:
		await hit(0, 2); await ticks(10)
	await ticks(80)
	await shot(a, b, 1.12, "SIX PIECE", "Stop when you like: two presses, two punches, and he is free again")
	for i in 2:
		await hit(0, 2); await ticks(10)
	await ticks(50)
	await shot(a, b, 1.12, "SHAKE", "Side + F: he offers a paw, hard, with a little bow   9"); await hit(KEY_D); await ticks(70)
	await shot(a, b, 1.12, "BEG", "Up + F: up on his toes, both paws swat straight up. Launcher   8"); await hit(KEY_W); await ticks(85)
	close = true
	await shot(a, b, 5.0, "ALL FOURS", "Hold down: fists and toes on the floor, head up"); key(KEY_S, true); await ticks(100); key(KEY_S, false); await ticks(30)
	close = false
	await shot(a, b, 1.12, "BARK", "Down + F: from all fours, and he stays down   6")
	key(KEY_S, true); await ticks(26)
	for i in 2:
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(46)
	await ticks(10); key(KEY_S, false); await ticks(30)
	await shot(a, b, 5.0, "SHOULDER CHECK", "Running + F: in behind one raised shoulder   10"); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.1: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(55)
	await shot(a, b, -1.12, "DIG", "Air back + F: head down, both heels kicked out behind him   10", 0.7); await hit(KEY_A, 14); await ticks(65)
	await shot(a, b, 0.9, "ROLL OVER", "Air F: flat out, paws tucked, one turn about his own length. Hits both sides   3 + 6", 2.2)
	b.set_physics_process(false); b.position.y = 1.3
	await hit(0); await ticks(34); b.set_physics_process(true); await ticks(70)
	for row in [["CATCH", "Air forward + F: a full-stretch leap, jaws open, and it carries him   9", KEY_D, 1.7, 0.8], ["SIT", "Air down + F: bottom first. He bounces off whoever he sits on   10", KEY_S, 0.12, 3.0]]:
		await shot(a, b, row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(90)
	await place(a, b, 6.0, 1); say("SNAP", "Air up + F: head thrown back, the jaws snap shut above him   8"); b.set_physics_process(false)
	a.global_position = Vector3(0, 3.0, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 5.1, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 24:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 2.1, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	print("SNAP ", a.last_move, " dmg ", b.damage_percent)
	b.set_physics_process(true); await ticks(70)
	await shot(a, b, 1.7, "SUPER DOGE PUNCH", "G: one press, one huge punch. No hold, no cancel, 0.9 s   20"); await special_key(0); await ticks(95)
	await shot(a, b, 1.9, "SUPER DOGE PUNCH", "It works in the air now: he hangs while he winds up   20", 2.2)
	b.set_physics_process(false); b.position.y = 2.2
	await special_key(0)
	for i in 34: await ticks(1)
	b.set_physics_process(true); await ticks(90)
	await shot(a, b, 3.2, "FLYING TACKLE", "Side + G: he is the projectile. One per airtime   12"); await special_key(KEY_D); await ticks(85)
	await shot(a, b, 1.12, "FLAME UPPERCUT", "Up + G, his recovery: one arm straight up, burning all the way   3 + 3 + 7"); await special_key(KEY_W); await ticks(120)
	await shot(a, b, 1.12, "TYSON COUNTER", "Down + G: a flash. Hit him during it and he slips under and hooks   incoming x1.5, at least 9")
	b.basic_attack(Vector2.ZERO, false); await ticks(2)
	await counter(); await ticks(90)
	await shot(a, b, 4.0, "TYSON COUNTER", "Nobody hits him: it is over in 0.6 s"); await counter(); await ticks(60)
	# ---- WOW ----
	await place(a, b, 1.12, 1); wow_part = true
	await spot(a, b, 1.12, "WOW", "Every DIFFERENT move that lands pops a word and lights one of five pips"); await ticks(50)
	await spot(a, b, 1.12, "WOW  1 of 5", "Bark lands: such bark"); await hit(KEY_S); await ticks(70)
	await spot(a, b, 1.12, "WOW  still 1", "Bark again: the same move adds nothing"); await hit(KEY_S); await ticks(70)
	await spot(a, b, 1.12, "WOW  2 of 5", "The Six Piece is one move, however many punches land")
	for i in 3:
		await hit(0, 2); await ticks(10)
	await ticks(60)
	await spot(a, b, 1.12, "WOW  3 of 5", "Shake"); await hit(KEY_D); await ticks(70)
	await spot(a, b, 1.12, "WOW  4 of 5", "Beg"); await hit(KEY_W); await ticks(85)
	await spot(a, b, 1.12, "WOW  5 of 5", "Roll Over: five pips, gold lit, the next special is the big one", 1.0); await hit(0); await ticks(120)
	print("ARMED ", a.armed, " pips ", a.pips)
	await spot(a, b, 1.7, "MUCH PUNCH", "G with five pips: the big Super Doge Punch. The pips are spent as it starts   32"); await ticks(20); await special_key(0); await ticks(130)
	fill(a)
	await spot(a, b, 3.2, "SUCH TACKLE", "Side + G with five pips: faster, further   20"); await ticks(20); await special_key(KEY_D); await ticks(100)
	fill(a)
	await spot(a, b, 1.12, "VERY FLAME", "Up + G with five pips: higher, a pillar of fire   4 + 4 + 12"); await ticks(20); await special_key(KEY_W); await ticks(140)
	fill(a)
	await spot(a, b, 1.12, "SO COUNTER", "Down + G with five pips: a longer flash and a much bigger hook   incoming x2.2, at least 16"); await ticks(20)
	b.basic_attack(Vector2.ZERO, false); await ticks(2)
	await counter(); await ticks(110)
	# ---- taunt ----
	wow_part = false
	close = true; lift = 0.6; tally.hide(); title.position.x = -400; note.position.x = -400
	await shot(a, b, 3.0, "TAUNT", "E"); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(180)
	lift = 0.0; tally.show(); title.position.x = 0; note.position.x = 0
	# ---- taking hits, and the second jump ----
	load("res://scripts/launch_tumble.gd").REEL_CHANCE = 0.0
	await shot(a, b, 3.0, "A LIGHT HIT", "His head snaps back with a yelp"); a.hit_source = b
	a.receive_contact_hit(3.0, Vector3(-1, 0.2, 0), 1.0, a.global_position + Vector3(0, 1.0, 0), "body"); await ticks(70)
	close = false
	await shot(a, b, 3.0, "LAUNCHED", "He goes over spread out and paddling, then opens out before he lands"); a.hit_source = b; a.damage_percent = 65.0
	a.receive_contact_hit(15.0, Vector3(-0.25, 1, 0), 5.5, a.global_position + Vector3(0, 1.0, 0), "body"); await ticks(150)
	chase = true
	await shot(a, b, 3.0, "JUMP, THEN THE MID-AIR JUMP", "Paws tuck under his chin, then he springs like a dog clearing a fence")
	key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(20)
	key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(90)
	print("SHOWCASE_DONE"); quit()
