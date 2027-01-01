extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/sudonightwing/showcase.gd
# SudoNightwing's whole kit with real keys in real matches, captioned, with both damage figures on screen.
# Staged parts (listed in the report): the opponent is put in place by the script; the light hit and the launch he
# takes are delivered by the script; the opponent's projectile is fired with the opponent's own keys.
const ME := "sudonightwing"
var meter: Label
var a
var b
func follow() -> void:
	super()
	if is_instance_valid(meter) and is_instance_valid(arena) and arena.fighters.size() >= 2:
		meter.text = "opponent %d%%        SudoNightwing %d%%" % [int(round(arena.fighters[1].damage_percent)), int(round(arena.fighters[0].damage_percent))]
func swap(foe: String) -> void:      # a new opponent, same film
	await launch(ME, foe)
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	a = arena.fighters[0]; b = arena.fighters[1]
func free_to_act() -> void:
	for i in 200:
		if a.move_name == "" and a.hitstun <= 0.0 and a.attack_cooldown <= 0.0 and a.landing_lag <= 0.0 and a.is_grounded(): break
		await ticks(1)
# Put both in place without resetting him (a reset would put him back on the A-Side).
func stage(gap: float, name := "", text := "", height := 0.0) -> void:
	await free_to_act()
	var x: float = clampf(a.global_position.x, -4.5, 0.5)
	if absf(gap) > 4.0: x = -4.5
	a.global_position = Vector3(x, a.global_position.y + height, 0); a.velocity = Vector3(0, 3.0 if height > 0.0 else 0.0, 0); a.facing = 1.0
	a.damage_percent = 0.0
	b.set_physics_process(true)
	b.reset_fighter(Vector3(x + gap, 0, 0), true); b.facing = -1.0 if gap > 0 else 1.0
	if name != "": say(name, text)
	await ticks(2 if height > 0.0 else 34)
func flip(wait := 50) -> void:
	await special_key(KEY_S); await ticks(wait); await free_to_act()
func run_in(gap: float) -> void:      # run at the opponent and press F
	key(KEY_D, true)
	for i in 70:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < gap: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(60)
func laps(sprint: bool) -> void:      # there and back, without a reset
	a.global_position.x = -7.0; b.set_physics_process(false); b.global_position = Vector3(9.5, 0, 0); await ticks(25)
	for leg in [KEY_D, KEY_A]:
		if sprint:
			key(leg, true); await ticks(3); key(leg, false); await ticks(3)
		key(leg, true)
		for i in 110:
			await ticks(1)
			if (leg == KEY_D and a.global_position.x > 4.0) or (leg == KEY_A and a.global_position.x < -4.5): break
		key(leg, false); await ticks(22)
	b.set_physics_process(true)
func overhead(name: String, text: String) -> void:      # up air: the opponent is held above him
	await stage(6.0); say(name, text); b.set_physics_process(false)
	a.global_position = Vector3(a.global_position.x, 3.0, 0); a.velocity = Vector3.ZERO; b.global_position = a.global_position + Vector3(0.1, 1.8, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 26:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 1.8, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	b.set_physics_process(true); await ticks(70)
# The opponent fires with their own keys; he answers with side + F when the shot is close enough.
func answer_shot(span: float) -> void:
	key(KEY_PERIOD, true); await ticks(3); key(KEY_PERIOD, false)
	var last_x := 0.0; var seen := false
	for i in 200:
		await ticks(1)
		var shots: Array = []
		for p in root.get_tree().get_nodes_in_group("projectiles"):
			if is_instance_valid(p) and not p.is_queued_for_deletion() and p.get("source") == b: shots.append(p)
		if shots.is_empty():
			if seen: break
			continue
		var per_tick: float = maxf(0.0, last_x - shots[0].global_position.x) if seen else 0.0
		last_x = shots[0].global_position.x; seen = true
		if per_tick > 0.0 and shots[0].global_position.x - a.global_position.x <= per_tick * 10.0 + span:
			await hit(KEY_D); break
	await ticks(90)

func run() -> void:
	var pair: Array = await film(ME, "teknium")
	a = pair[0]; b = pair[1]
	meter = label(24, 12, Color(1.0, 0.95, 0.8)); title.get_parent().add_child(meter)
	wide = 2.9
	await shot(a, b, 3.0, "SUDONIGHTWING", "A 1970s DJ who carries a ninjato. He has two sides, and down + G flips the record."); await ticks(200)
	close = true
	await place(a, b, 6.0, 1); say("A-SIDE: RUN", "Hold a direction. Upright and loose, one hand on his headphones."); await laps(false)
	say("A-SIDE: SPRINT", "Double-tap and hold. The hand comes off the headphones."); await laps(true)
	close = false
	for row in [["1  CROSSFADE", "A-Side, F: two flat open-hand chops. 3 + 4", 0], ["2  BOOGIE SHOE", "A-Side, side + F: a stepping side kick, heel first. 8", KEY_D], ["3  FEVER POINT", "A-Side, up + F: the disco point. A launcher. 7", KEY_W], ["4  FLOOR SPLIT", "A-Side, down + F: the splits. Hits low on both sides. 6", KEY_S]]:
		await shot(a, b, 1.12, row[0], row[1]); await hit(row[2]); await ticks(75)
	await shot(a, b, 5.0, "5  KNEE SLIDE", "A-Side, running + side + F: he slides in on both knees. 8"); await run_in(2.1)
	for row in [["6  MIRROR BALL", "Air F: tucked into a spinning ball. Hits both sides. 3 + 5", 0, 0.6, 1.3], ["7  DROP THE BASS", "Air forward + F: both fists brought down like an axe. 10", KEY_D, 1.12, 0.7], ["10  NEEDLE DROP", "Air down + F: a toes-first stomp dive. He bounces off whoever he lands on. 10", KEY_S, 0.12, 3.0]]:
		await shot(a, b, row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(80)
	await shot(a, b, -1.1, "8  BACKSPIN", "Air back + F: flat and face down, both legs kicked out behind. 10", 0.8); await hit(KEY_A, 14); await ticks(65)
	await overhead("9  TREBLE", "Air up + F: one straight line, one arm driven straight up. 8")
	# the flip
	await shot(a, b, 1.25, "D  FLIP THE RECORD", "Down + G: he draws the ninjato from over his shoulder in a cut. 6"); await special_key(KEY_S); await ticks(110)
	close = true
	await stage(6.0, "B-SIDE", "Low and still, the blade forward. Nothing over his head: the sword in his hand is the sign."); await ticks(110)
	say("B-SIDE: RUN", "Low, both arms swept back, the blade trailing. Slower than the A-Side."); await laps(false)
	say("B-SIDE: SPRINT", "Double-tap and hold."); await laps(true)
	close = false
	for row in [["SCRATCH", "B-Side, F: two short cuts, out and back. 4 + 6", 0], ["LONG PLAY", "B-Side, side + F: a long lunge, arm and blade in one line. His longest reach. 12", KEY_D], ["HIGH CUT", "B-Side, up + F: a rising cut. A launcher. 10", KEY_W], ["LOW END", "B-Side, down + F: a sweep along the floor. 9", KEY_S]]:
		await stage(1.5, row[0], row[1]); await hit(row[2]); await ticks(85)
	await stage(5.5, "CUT THE TRACK", "B-Side, running + side + F: a running slash that carries him through. 11"); await run_in(2.4)
	for row in [["6  MIRROR BALL, B-SIDE", "The same air attacks, with the blade adding reach", 0, 1.5, 1.3], ["7  DROP THE BASS, B-SIDE", "The blade comes down with the fists", KEY_D, 1.7, 0.7], ["10  NEEDLE DROP, B-SIDE", "The blade points down and ahead of the stomp", KEY_S, 0.9, 3.0]]:
		await stage(row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(85)
	await stage(-1.1, "8  BACKSPIN, B-SIDE", "The blade trails up behind him", 0.8); await hit(KEY_A, 14); await ticks(65)
	await overhead("9  TREBLE, B-SIDE", "The blade goes up with the arm")
	await stage(1.2, "D  FLIP THE RECORD", "Down + G again: the blade goes home and he turns it into a spin kick. 5. Back on the A-Side."); await special_key(KEY_S); await ticks(110)
	# the same three inputs at the same distance, first one side and then the other
	for row in [["F", 0], ["side + F", KEY_D], ["down + F", KEY_S]]:
		await stage(2.4, "SAME DISTANCE: 2.4 m, A-SIDE", "%s falls short" % row[0]); await hit(row[1]); await ticks(65)
	await stage(6.0, "D  FLIP THE RECORD", "Down + G"); await flip(40)
	for row in [["F", 0], ["side + F", KEY_D], ["down + F", KEY_S]]:
		await stage(2.4, "SAME DISTANCE: 2.4 m, B-SIDE", "%s reaches" % row[0]); await hit(row[1]); await ticks(80)
	# projectiles
	await swap("nous_girl")
	await shot(a, b, 5.5, "A PROJECTILE, A-SIDE", "Nous Girl fires. His kick does not stop it, and it hits him."); await answer_shot(1.6)
	await stage(5.5, "D  FLIP THE RECORD", "Down + G"); await flip(40)
	await stage(5.5, "A PROJECTILE, B-SIDE", "A sword cut that meets a projectile destroys it."); await answer_shot(2.3)
	await stage(5.5, "A PROJECTILE, B-SIDE", "Again."); await answer_shot(2.3)
	# scale, specials, crouch, taunt, being hit
	await swap("turbofit")
	await shot(a, b, 1.3, "SIZE", "Beside Turbofit, the tallest fighter."); await ticks(150)
	await shot(a, b, 4.5, "A  SPIN A RECORD", "G: one vinyl record flung flat, backhand. 5. A second G while it is out does nothing."); await special_key(0); await ticks(20); await special_key(0); await ticks(80)
	await shot(a, b, 3.2, "B  FAST FORWARD", "Side + G: a blurred dash, then a flying kick. 9"); await special_key(KEY_D); await ticks(95)
	await shot(a, b, -3.0, "B  FAST FORWARD", "A miss leaves him open a little longer."); await special_key(KEY_D); await ticks(95)
	await shot(a, b, 1.0, "C  45 RPM", "Up + G: his recovery. He rises spinning like a top, arms out. 2 + 2 + 4. Once per airtime."); await special_key(KEY_W); await ticks(120)
	await shot(a, b, 3.0, "CROUCH, A-SIDE", "Hold down: on his haunches. Down + F drops into the splits, and he stays low while down is held.")
	key(KEY_S, true); await ticks(70); key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(90); key(KEY_S, false); await ticks(40)
	await stage(6.0, "D  FLIP THE RECORD", "Down + G"); await flip(40)
	await stage(3.0, "CROUCH, B-SIDE", "One knee down, the blade level. Down + F sweeps, and he stays low while down is held.")
	key(KEY_S, true); await ticks(70); key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(90); key(KEY_S, false); await ticks(40)
	await stage(3.0, "A LIGHT HIT, B-SIDE", "Head and chest snap back. The sword stays in his hand.")
	a.hit_source = b; a.receive_contact_hit(4.0, Vector3(-1, 0.2, 0), 2.0, a.global_position + Vector3(0, 1.2, 0), "body"); await ticks(80)
	await stage(3.0, "A LAUNCH, B-SIDE", "He is thrown open, limbs spread, and lands on the B-Side still.")
	a.damage_percent = 80.0; a.hit_source = b; a.receive_contact_hit(14.0, Vector3(0.2, 1.0, 0), 9.0, a.global_position + Vector3(0, 1.0, 0), "body"); await ticks(190)
	await stage(3.0, "JUMP AND MID-AIR JUMP, B-SIDE", "The second jump is a pirouette.")
	key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(20); key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(95)
	await stage(6.0, "D  FLIP THE RECORD", "Down + G: back to the A-Side"); await flip(40)
	await stage(3.0, "A LIGHT HIT, A-SIDE", "The same flinch, the sword on his back.")
	a.hit_source = b; a.receive_contact_hit(4.0, Vector3(-1, 0.2, 0), 2.0, a.global_position + Vector3(0, 1.2, 0), "body"); await ticks(80)
	await stage(3.0, "A LAUNCH, A-SIDE", "")
	a.damage_percent = 80.0; a.hit_source = b; a.receive_contact_hit(14.0, Vector3(0.2, 1.0, 0), 9.0, a.global_position + Vector3(0, 1.0, 0), "body"); await ticks(190)
	await stage(3.0, "JUMP AND MID-AIR JUMP, A-SIDE", "")
	key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(20); key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(95)
	close = true
	await stage(6.0, "F  TAUNT", "E: a record spun on his raised hand, scratched twice. \"Wicka-wicka.\""); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(200)
	print("SHOWCASE_DONE")
	process_frame.disconnect(follow)
	title.get_parent().queue_free(); cam.queue_free()
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	quit()
