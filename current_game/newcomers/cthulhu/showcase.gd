extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/cthulhu/showcase.gd
# Cthulhu's whole kit through real keys in real matches, captioned, with both damage counts on screen.
# Staged (not key presses): where the fighters stand at the start of each shot, the opponent held in the air for Whirl and Dome,
# the opponent's own run keys in the ink shot, the opponent's attack on the statue, and the test hits he takes.
var tally: Label
var me
var foe
var seen := Vector2.ZERO
var tall := 3.6
var fresh := 0
var shown
var both := false        # keep both fighters in the picture however far apart
func stamp() -> float: return Engine.get_process_frames() / 60.0
func count() -> void:
	if not (is_instance_valid(me) and is_instance_valid(foe)): return
	var state := "STONE" if me.stone else ("wait %.1f s" % me.stone_wait if me.stone_wait > 0.0 else "ready")
	tally.text = "Cthulhu %d%%      Opponent %d%%      Figurine: %s" % [int(round(me.damage_percent)), int(round(foe.damage_percent)), state]
	var now := Vector2(me.damage_percent, foe.damage_percent)
	if now.x > seen.x or now.y > seen.y: print("HIT %.2f | %s | Cthulhu %.1f | opponent %.1f" % [stamp(), title.text, now.x, now.y])
	seen = now
func say(a: String, b := "") -> void:
	super(a, b); print("CUE %.2f | %s | %s" % [stamp(), a, b])
func follow() -> void:
	if not is_instance_valid(cam) or not is_instance_valid(arena): return
	if arena != shown: shown = arena; fresh = 45
	if fresh > 0:
		fresh -= 1
		for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
		for c in arena.find_children("*", "Control", true, false): c.hide()
		for tag in arena.find_children("*", "Label3D", true, false): tag.hide()
	if arena.fighters.size() < 2: return
	var a: Vector3 = arena.fighters[0].global_position; var b: Vector3 = arena.fighters[1].global_position
	var gap := clampf(absf(a.x - b.x), 0.0, 6.0)
	cam.size = lerpf(cam.size, tall + (0.0 if close else gap * 0.35), 0.10)
	var x: float = a.x + arena.fighters[0].velocity.x * 0.05 if close else clampf((a.x + b.x) * 0.5, a.x - 2.2, a.x + 2.2)
	if both: x = (a.x + b.x) * 0.5; cam.size = lerpf(cam.size, maxf(tall, absf(a.x - b.x) * 0.5625 + 1.6), 0.25)
	var want := Vector3(x, cam.size * 0.30 + maxf(a.y, 0.0) * 0.7, 0)
	focus = focus.lerp(want, 0.22) if focus.distance_to(want) < 4.0 else want
	cam.global_position = focus + Vector3(0, 0, 12); cam.current = true
func tidy() -> void:
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	for tag in arena.find_children("*", "Label3D", true, false): tag.hide()
	me = arena.fighters[0]; foe = arena.fighters[1]; seen = Vector2.ZERO
func against(id: String) -> void:
	me = null; foe = null
	await launch("cthulhu", id)
	tidy()
func stone(held: int) -> void:
	key(KEY_S, true); key(KEY_G, true); await ticks(held); key(KEY_G, false); key(KEY_S, false)
func heavy() -> void:
	me.hit_source = foe; me.receive_contact_hit(15.0, Vector3(-0.25, 1, 0), 5.5, me.global_position + Vector3(0, 0.7, 0), "body")
func run() -> void:
	var pair = await film("cthulhu", "bobo")
	title.add_theme_color_override("font_color", Color("b6e36a"))
	title.position.y = 600; note.position.y = 656
	tally = label(22, 18, Color.WHITE); title.get_parent().add_child(tally); process_frame.connect(count)
	tidy()
	tall = 4.6
	await shot(me, foe, 1.6, "CTHULHU", "1.35 m, the smallest fighter, beside Hermes Crab, the tallest. One hand keeps hold of a face tentacle"); await ticks(170)
	await against("teknium")
	tall = 3.6; close = true
	for row in [["RUN", "Hold a direction: wing-assisted bounds", false], ["SPRINT", "Double-tap and hold: flatter and longer", true]]:
		await place(me, foe, 6.0, 1); say(row[0], row[1]); foe.global_position.x = 7.6; me.global_position.x = -7.0; await ticks(25)
		for leg in [KEY_D, KEY_A]:
			if row[2]: key(leg, true); await ticks(3); key(leg, false); await ticks(3)
			key(leg, true)
			for i in 120:
				await ticks(1)
				if (leg == KEY_D and me.global_position.x > 4.5) or (leg == KEY_A and me.global_position.x < -5.0): break
			key(leg, false); await ticks(24)
	close = false
	await shot(me, foe, 1.12, "FEELER FLICK", "F: the face tentacles lash forward twice. One press, two hits, no string   3 + 4"); await hit(0); await ticks(70)
	await shot(me, foe, 1.12, "BIG HEAD", "Side + F: the whole head as a battering ram, feet off the floor. His knock-away   12"); await hit(KEY_D); await ticks(90)
	await shot(me, foe, 1.12, "WING CLAP", "Up + F: on tiptoe, both wings clap over his head. It launches   8"); await hit(KEY_W); await ticks(90)
	close = true
	await shot(me, foe, 5.0, "CROUCH", "Hold down: flat on his belly"); key(KEY_S, true); await ticks(90); key(KEY_S, false); await ticks(30)
	close = false
	await shot(me, foe, 1.12, "TAIL SPIN", "Down + F: spins on his belly like a top, sweeping both sides, and stays down   3 + 5")
	key(KEY_S, true); await ticks(26); key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(60); key(KEY_S, false); await ticks(40)
	await shot(me, foe, 5.0, "BELLY SLIDE", "Running + F: dives and slides like a penguin. It travels   9"); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(me.global_position.x - foe.global_position.x) < 2.2: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(70)
	tall = 4.2
	await place(me, foe, 0.9, 1, 2.2); say("WHIRL", "Air F: upright like a top, wings spread. Hits both sides   3 + 5"); foe.set_physics_process(false); foe.position.y = 1.3
	await hit(0); await ticks(40); foe.set_physics_process(true); await ticks(60)
	for row in [["REACH", "Air forward + F: flying flat, tentacles wide open. It carries him forward   9", KEY_D, 1.7, 0.6], ["PLOP", "Air down + F: bottom first, and he bounces off whoever he lands on   10", KEY_S, 0.12, 3.0]]:
		await shot(me, foe, row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(90)
	await shot(me, foe, -1.12, "WING SLAP", "Air back + F: back arched, both wings slap out behind him   10", 0.7); await hit(KEY_A, 14); await ticks(75)
	await place(me, foe, 6.0, 1); say("DOME", "Air up + F: stretched tall, crown of the head first   8"); foe.set_physics_process(false)
	me.global_position = Vector3(0, 3.0, 0); me.velocity = Vector3.ZERO; foe.global_position = Vector3(0.1, 4.6, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 26:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if foe.damage_percent > 0: break
		foe.global_position = me.global_position + Vector3(0.1, 1.2, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	foe.set_physics_process(true); await ticks(80)
	# ---- specials ----
	tall = 3.8
	await shot(me, foe, 2.6, "INK SPIT", "G: a glossy ink blob in an arc   5"); await special_key(0); await ticks(100)
	both = true
	await place(me, foe, 2.6, 1); say("INK SPIT", "The opponent runs away clean (staged: its own run key) ...")
	foe.global_position.x = -2.0; me.global_position.x = -4.6; await ticks(30)
	key(KEY_RIGHT, true); await ticks(55); key(KEY_RIGHT, false); await ticks(25)
	await place(me, foe, 2.6, 1); foe.global_position.x = -2.0; me.global_position.x = -4.6; await ticks(20)
	say("INK SPIT", "... and inked: stained and at half speed for 1.5 s, on the ground and in the air. Attacks are not slowed")
	await special_key(0)
	for i in 50:
		await ticks(1)
		if foe.damage_percent > 0: break
	for i in 40:
		if foe.hitstun <= 0: break
		await ticks(1)
	key(KEY_RIGHT, true); await ticks(55); key(KEY_RIGHT, false); await ticks(70)
	both = false
	await shot(me, foe, 2.3, "TENTACLE TUG", "Side + G: the tentacles stretch 2.5 m and pull the first opponent in, off balance. Not a grab   4"); await special_key(KEY_D); await ticks(100)
	await shot(me, foe, 3.8, "TENTACLE TUG", "A miss leaves him open"); await special_key(KEY_D); await ticks(90)
	await against("ggb"); await shot(me, foe, 2.3, "TENTACLE TUG", "The same pull on GGB   4"); await special_key(KEY_D); await ticks(100)
	await against("bobo"); tall = 4.6
	await shot(me, foe, 2.3, "TENTACLE TUG", "And on Hermes Crab, from the other side   4", 0.0, -1); await special_key(KEY_A); await ticks(110)
	await against("teknium"); tall = 5.4
	await place(me, foe, 4.0, 1); say("FLAP FLAP FLAP", "Up + G: three wing beats, each a step up; he can drift between them. Once per airtime")
	me.global_position = Vector3(-3, 1.2, 0); me.velocity = Vector3.ZERO; await ticks(2)
	key(KEY_D, true); await special_key(KEY_W); await ticks(60); key(KEY_D, false); await ticks(90)
	# ---- the Figurine ----
	tall = 3.6
	await shot(me, foe, 2.6, "FIGURINE", "Hold down + G: he is the stone figurine from the workshop cupboard, for 1.5 s at most")
	await stone(120); await ticks(30)
	say("FIGURINE", "Then a 3 s wait, shown on his body: the stone wears off him, feet first. Down + G does nothing until the last of it has gone"); await ticks(50)
	await stone(4); await ticks(40); await stone(4); await ticks(150)
	say("FIGURINE", "A tap gives the shortest one, 0.4 s"); await stone(3); await ticks(240)
	tall = 5.6
	await shot(me, foe, 3.0, "WITHOUT THE FIGURINE", "Staged hit, a 15 damage launcher at 60%: he flies"); me.damage_percent = 60.0; await ticks(30)
	heavy(); await ticks(170)
	await shot(me, foe, 3.0, "FIGURINE", "The same hit on the statue at 60%: half the damage, no flinch, and he does not move"); me.damage_percent = 60.0
	key(KEY_S, true); key(KEY_G, true); await ticks(30)
	heavy(); await ticks(50); key(KEY_G, false); key(KEY_S, false); await ticks(240)
	tall = 3.6
	await shot(me, foe, 1.3, "FIGURINE", "Teknium's own attack on the statue (staged: the opponent's press): half damage, no flinch")
	key(KEY_S, true); key(KEY_G, true); await ticks(12)
	foe.basic_attack(Vector2(-1, 0), false); await ticks(70); key(KEY_G, false); key(KEY_S, false); await ticks(220)
	tall = 5.2
	await shot(me, foe, 0.15, "FIGURINE, IN THE AIR", "Down + G in the air: the statue drops like a rock and hits whoever it lands on   12", 3.4)
	await stone(3); await ticks(140)
	await ticks(120)
	await shot(me, foe, 1.6, "FIGURINE, IN THE AIR", "Beside them, the landing sends a small shockwave along the floor   4", 3.4)
	await stone(3); await ticks(150)
	# ---- the rest ----
	tall = 3.6; close = true
	await shot(me, foe, 3.0, "TAUNT", "E: arms up, wings wide, a tiny proud roar"); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(190)
	close = false
	await shot(me, foe, 4.0, "A LIGHT HIT", "Staged hit, 3 damage: he rocks back on his heels")
	me.hit_source = foe; me.receive_contact_hit(3.0, Vector3(-1, 0.2, 0), 1.0, me.global_position + Vector3(0, 0.7, 0), "body"); await ticks(80)
	tall = 5.6
	await shot(me, foe, 4.0, "LAUNCHED", "Staged hit, 15 damage: he tumbles head over tail")
	heavy(); await ticks(160)
	await shot(me, foe, 4.0, "JUMP, THEN THE MID-AIR JUMP", "W, W: the second is a wing beat")
	key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(22)
	key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(110)
	print("SHOWCASE_DONE")
	process_frame.disconnect(count); process_frame.disconnect(follow); me = null; foe = null
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	quit()
