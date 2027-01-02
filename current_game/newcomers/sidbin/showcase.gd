extends "res://newcomers/film_base.gd"
# godot --path . --write-movie <out.avi> --fixed-fps 60 --resolution 1280x720 -s res://newcomers/sidbin/showcase.gd
# Real keys in real matches. Staged parts are named in the captions: an opponent set to face away,
# a set damage percent, a hit given by hand for the launch.
var high := false
var overhead := false
var tight := false        # on his head and shoulders
func follow() -> void:
	if not is_instance_valid(cam) or not is_instance_valid(arena) or arena.fighters.size() < 2: return
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var gap: float = b.position.x - a.position.x
	var x: float = a.position.x + (a.velocity.x * 0.045 if close or tight else clampf(gap * 0.46, -2.0, 2.0))
	var y: float = a.position.y + (1.30 if tight else (1.65 if overhead else (1.08 if high else (0.74 if close else 0.62))))
	var target := Vector3(x, y, 0)
	focus = target if focus.distance_to(target) > 2.6 else focus.lerp(target, 0.30)
	cam.size = lerpf(cam.size, 1.15 if tight else (2.95 if close else (5.5 if overhead else (4.6 if high else 3.2 + minf(absf(gap), 4.5) * 0.24))), 0.22)
	cam.global_position = focus + Vector3(0, 0, 12); cam.current = true

func damage(b, hold := 55) -> void:
	print("FILM ", title.text, " damage=", b.damage_percent)
	note.text += "    /    %.1f damage" % b.damage_percent
	await ticks(hold)

func clear_screen() -> void:
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	for f in arena.fighters:
		var marker = f.get_node_or_null("PlayerLabel")
		if marker: marker.layers = 0

func run_in(a, b, move_name: String) -> void:
	key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.position.x - b.position.x) < 2.1: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false)

func run() -> void:
	var pair := await film("sidbin")
	var a = pair[0]; var b = pair[1]
	clear_screen()
	var bar := ColorRect.new(); bar.color = Color(0.03, 0.03, 0.07, 0.78); bar.position = Vector2(0, 568); bar.size = Vector2(1280, 152)
	title.get_parent().add_child(bar); title.get_parent().move_child(bar, 0)
	title.position.y = 580; note.position.y = 636
	title.add_theme_color_override("font_color", Color("c9c2ff"))
	# ---------------- how he stands and moves ----------------
	close = true
	await place(a, b, 6.0, 1); b.global_position.x = 7.6; a.global_position.x = -2.0
	say("SIDBIN   /   MIRROR SHADE", "One hand in his coat pocket. After a few seconds he glances over his shoulder"); await ticks(330)
	for row in [["RUN", "Hold a direction", false], ["SPRINT", "Double-tap and hold: the coat trails", true]]:
		await place(a, b, 6.0, 1); say(row[0], row[1]); b.global_position.x = 7.6; a.global_position.x = -7.0; await ticks(20)
		for leg in [KEY_D, KEY_A]:
			if row[2]:
				key(leg, true); await ticks(3); key(leg, false); await ticks(3)
			key(leg, true)
			for i in 110:
				await ticks(1)
				if (leg == KEY_D and a.position.x > 4.5) or (leg == KEY_A and a.position.x < -5.0): break
			key(leg, false); await ticks(18)
	await place(a, b, 6.0, 1); b.global_position.x = 7.6; a.global_position.x = 0.0
	say("CROUCH", "Hold down"); await ticks(20); key(KEY_S, true); await ticks(70); key(KEY_S, false); await ticks(25)
	close = false
	# ---------------- normals ----------------
	await shot(a, b, 1.12, "1   BRUSH OFF, COAT SNAP", "F, F     3 + 6: a backhand, then the coat hem cracks out")
	for i in 2:
		await hit(0, 2); await ticks(9)
	await ticks(34); await damage(b)
	await shot(a, b, 1.5, "2   ALLEY BOOT", "Side + F     9: his long poke"); await hit(KEY_D); await ticks(30); await damage(b)
	high = true
	await shot(a, b, 1.12, "3   COLLAR UP", "Up + F     8: the hem whips up over his head. Launcher"); await hit(KEY_W); await ticks(36); await damage(b)
	high = false
	await shot(a, b, 1.6, "4   LOOSE CHAIN", "Down + F     6: the belt chain along the floor"); key(KEY_S, true); await ticks(30); await hit(0); await ticks(30); key(KEY_S, false); await damage(b)
	await shot(a, b, 5.0, "5   SLIP PAST", "Running + F     7: slides through them and ends behind them"); await run_in(a, b, "SLIP PAST"); await ticks(30); await damage(b, 70)
	for row in [["6   SWIRL", "Air F     7: the coat spread flat, hits both sides", 0, 1.12, 0.8], ["7   HEEL DOWN", "Air forward + F     10: knocks them down", KEY_D, 1.15, 0.7], ["8   OVER THE SHOULDER", "Air back + F     10: hits behind him", KEY_A, -1.15, 0.7], ["10   LOOKING DOWN", "Air down + F     9: bounces off whoever he lands on", KEY_S, 0.12, 3.0]]:
		high = row[4] > 1.5
		await shot(a, b, row[3], row[0], row[1], row[4]); b.facing = -signf(row[3]); await hit(row[2], 14 if row[2] == KEY_A else 3); await ticks(40); await damage(b, 60); high = false
	overhead = true; await place(a, b, 6.0, 1); say("9   LOOKING UP", "Air up + F     8: hits straight above only (opponent held above him)"); b.set_physics_process(false)
	a.global_position = Vector3(0, 2.6, 0); a.velocity = Vector3(0, 2, 0); b.global_position = Vector3(0.1, 4.5, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 26:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 1.9, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false); b.set_physics_process(true); await ticks(24); overhead = false; await damage(b, 60)
	# ---------------- specials ----------------
	await shot(a, b, 3.0, "A   GLINT", "G     3: light off the shard. The opponent is FACING him: dazzled, cannot act"); await special_key(0); await ticks(50); await damage(b, 50)
	await place(a, b, 3.0, 1); say("A   GLINT", "G     Staged: the opponent has their back to him. No dazzle, but a Blind Side hit"); b.facing = 1.0; await ticks(30)
	await special_key(0); await ticks(50); await damage(b, 50)
	await shot(a, b, 1.6, "B   SMOKE DRIFT", "Side + G     6, here 8.4 on their back: smoke for 0.28 s, cannot be hit, reforms behind them"); await special_key(KEY_D); await ticks(50); await damage(b, 70)
	high = true
	await shot(a, b, 1.12, "C   UPDRAFT", "Up + G     3 + 3 + 5: his recovery, once per airtime"); await special_key(KEY_W); await ticks(40); await damage(b, 80); high = false
	await shot(a, b, 1.12, "D   ABOUT FACE", "Down + G     1: the lenses flash and a close opponent is turned round. 3 s wait, shown over his head")
	await special_key(KEY_S); await ticks(40); await damage(b, 40)
	say("D   ABOUT FACE", "Used again too soon: the lenses only dim"); await special_key(KEY_S); await ticks(60)
	await shot(a, b, 2.6, "D   ABOUT FACE", "Out of reach (1.3 m): nobody is turned and he is open"); await ticks(150); await special_key(KEY_S); await ticks(80)
	# ---------------- Blind Side ----------------
	await shot(a, b, 1.5, "BLIND SIDE", "Alley Boot on their FRONT"); await hit(KEY_D); await ticks(34); await damage(b, 60)
	await place(a, b, 1.5, 1); say("BLIND SIDE", "Alley Boot on their BACK (staged: opponent set facing away)"); b.facing = 1.0; await ticks(30)
	await hit(KEY_D); await ticks(34); await damage(b, 80)
	tight = true
	await place(a, b, 1.3, 1); say("THE CUE", "Staged: opponent facing away. Behind them and in reach, his lenses turn prismatic"); await ticks(60); b.facing = 1.0; await ticks(150)
	say("THE CUE", "They turn to face him: the lenses go plain again"); b.facing = -1.0; await ticks(90)
	tight = false
	# ---------------- About Face into a Blind Side hit, three opponents ----------------
	for foe in ["teknium", "bobo", "ggb"]:
		if foe != "teknium":
			await launch("sidbin", foe)
			a = arena.fighters[0]; b = arena.fighters[1]; clear_screen()
		await shot(a, b, 1.12, "ABOUT FACE, THEN THE BOOT", "Down + G, then Side + F on their back     vs %s" % foe.to_upper())
		if foe == "teknium": await ticks(150)
		await special_key(KEY_S); await ticks(25)
		await hit(KEY_D); await ticks(40); await damage(b, 70)
	await launch("sidbin", "teknium")
	a = arena.fighters[0]; b = arena.fighters[1]; clear_screen()
	# ---------------- being hit, jumps, taunt ----------------
	await shot(a, b, 1.12, "TAKING A HIT", "The opponent's F"); key(KEY_COMMA, true); await ticks(3); key(KEY_COMMA, false); await ticks(70)
	high = true
	await shot(a, b, 1.12, "LAUNCHED", "Staged hit at 90%"); a.damage_percent = 90.0; a.hit_source = b
	a.receive_contact_hit(15.0, Vector3(-0.35, 1, 0), 5.5, a.global_position + Vector3(0, 1.0, 0), "body"); await ticks(150)
	await shot(a, b, 5.0, "JUMP, THEN JUMP AGAIN", "Space, Space"); key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(22)
	key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(100)
	high = false; close = true
	await shot(a, b, 5.0, "TAUNT", "E     He says nothing"); key(KEY_E, true); await ticks(2); key(KEY_E, false); print("TAUNT ", a.accepted_taunt.active); await ticks(170)
	process_frame.disconnect(follow); arena.queue_free(); await process_frame; await process_frame
	print("SHOWCASE_DONE"); quit()
