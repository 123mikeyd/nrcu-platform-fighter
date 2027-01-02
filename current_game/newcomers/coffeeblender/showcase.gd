extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/coffeeblender/showcase.gd
# CoffeeBlender's whole kit with real keys in a real match, captioned. Staged parts are listed in the report:
# the opponent is put in place by the script, and the hits they take (one light, one launch, one during
# Top Up) are delivered by the script.
const ME := "coffeeblender"
func follow() -> void:      # the shared camera, a little taller so the bar and its label stay in the picture
	if not is_instance_valid(cam) or arena.fighters.size() < 2: return
	var a: Vector3 = arena.fighters[0].global_position; var b: Vector3 = arena.fighters[1].global_position
	var gap := clampf(absf(a.x - b.x), 0.0, 6.0)
	var want := Vector3(clampf((a.x + b.x) * 0.5, a.x - 2.2, a.x + 2.2), maxf(1.25, a.y * 0.8 + 1.2), 0)
	if close: gap = 0.0; want = Vector3(a.x + arena.fighters[0].velocity.x * 0.05, maxf(1.25, a.y * 0.8 + 1.2), 0)
	focus = focus.lerp(want, 0.22) if focus.distance_to(want) < 4.0 else want
	cam.size = lerpf(cam.size, 3.5 if close else wide + gap * 0.35, 0.10)
	cam.global_position = focus + Vector3(0, 0.0, 12); cam.current = true
# Put both in place without resetting CoffeeBlender (a reset empties the bar).
func stage(a, b, gap: float, height := 0.0) -> void:
	for i in 120:
		if a.move_name == "" and a.hitstun <= 0.0 and a.is_grounded(): break
		await ticks(1)
	var x: float = clampf(a.global_position.x, -4.5, 2.0)
	a.global_position = Vector3(x, a.global_position.y + height, 0); a.velocity = Vector3(0, 3.0 if height > 0.0 else 0.0, 0); a.facing = 1.0
	b.reset_fighter(Vector3(x + gap, 0, 0), true); b.facing = -1.0
	await ticks(2)
func hold_top_up(a, limit := 200) -> void:
	key(KEY_S, true); key(KEY_G, true)
	for i in limit:
		await ticks(1)
		if a.state == "buzzed": break
	key(KEY_G, false); key(KEY_S, false)
func run() -> void:
	var pair: Array = await film(ME)
	var a = pair[0]; var b = pair[1]
	wide = 3.6
	await shot(a, b, 3.0, "COFFEEBLENDER", "They like coffee. The bar over them is Caffeine."); await ticks(230)
	close = true
	for row in [["WADDLE", "Hold a direction: quick two-footed hops", false], ["SPRINT", "Double-tap and hold: tipped forward, longer hops", true]]:
		await place(a, b, 6.0, 1); say(row[0], row[1]); b.global_position.x = 7.6; a.global_position.x = -7.0; await ticks(25)
		for leg in [KEY_D, KEY_A]:
			if row[2]:
				key(leg, true); await ticks(3); key(leg, false); await ticks(3)
			key(leg, true)
			for i in 110:
				await ticks(1)
				if (leg == KEY_D and a.global_position.x > 4.0) or (leg == KEY_A and a.global_position.x < -4.5): break
			key(leg, false); await ticks(22)
	await place(a, b, 6.0, 1); say("CROUCH", "Hold down: a deep bow"); b.global_position.x = 7.6; await ticks(25)
	key(KEY_S, true); await ticks(55); key(KEY_S, false); await ticks(30)
	say("JUMP, THEN THE MID-AIR JUMP", "Up, then up again: the jar spins once on a puff of foam")
	key(KEY_W, true); await ticks(4); key(KEY_W, false); await ticks(20)
	key(KEY_W, true); await ticks(4); key(KEY_W, false); await ticks(75)
	close = false
	# the bar from hits
	await shot(a, b, 1.12, "PULSE", "F: one whirl, hits both sides. Every hit that lands fills the bar")
	for i in 3:
		await hit(0); await ticks(48)
		await stage(a, b, 1.12); await ticks(14)
	await ticks(20)
	for row in [["HANDLE HOOK", "Side + F: the handle swings round to the front", KEY_D], ["WHIPPED PEAK", "Up + F: the cream shoots up into a spike. Launcher", KEY_W], ["SPILL", "Down + F: coffee poured along the floor. A low hit", KEY_S]]:
		await shot(a, b, 1.5 if row[2] == KEY_S else 1.12, row[0], row[1]); await hit(row[2]); await ticks(70)
	await shot(a, b, 5.0, "ROLLING BOIL", "Running + F: down on their side and rolling"); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.1: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(55)
	for row in [["BLEND", "Air F: whirling upright, several small hits", 0, 1.0, 1.6], ["CREAM TOP", "Air forward + F: flat out, cream first", KEY_D, 1.25, 0.9], ["GRIND", "Air down + F: base first, like a drill", KEY_S, 0.15, 3.0]]:
		await shot(a, b, row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(70)
	await shot(a, b, -1.25, "BACKWASH", "Air back + F: coffee thrown out behind", 0.9); await hit(KEY_A, 14); await ticks(65)
	await place(a, b, 6.0, 1); say("SHAKEN", "Air up + F: upside down, the steel base kicks straight up"); b.set_physics_process(false)
	a.global_position = Vector3(0, 3.0, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.7, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 24:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 1.7, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	print("SHAKEN ", a.last_move, " dmg ", b.damage_percent)
	b.set_physics_process(true); await ticks(65)
	await shot(a, b, 3.5, "ESPRESSO SHOT", "G: one small fast bead from the spout"); await special_key(0); await ticks(75)
	await shot(a, b, 1.8, "FRAPPE DASH", "Side + G: whirls across the floor and carries through"); await special_key(KEY_D); await ticks(85)
	await shot(a, b, 1.12, "FROTH UP", "Up + G: the recovery, once per airtime"); await special_key(KEY_W); await ticks(100)
	# Top Up, Buzzed, Crash
	await shot(a, b, 3.2, "TOP UP", "Hold down + G: Gille's thermos fills the bar. Wide open the whole time")
	await hold_top_up(a); await ticks(20)
	say("BUZZED", "About six seconds: they move and attack faster, and the four spins hit more times"); await ticks(45)
	await stage(a, b, 1.12); say("PULSE, BUZZED", "F: the same whirl goes round twice and hits three times"); await ticks(12); await hit(0); await ticks(62)
	await stage(a, b, 1.8); say("FRAPPE DASH, BUZZED", "Side + G: four hits"); await ticks(10); await special_key(KEY_D); await ticks(80)
	say("BUZZED", "They cannot top up or gain bar now. Then comes the Crash")
	key(KEY_A, true)
	for i in 200:
		await ticks(1)
		if a.global_position.x < -4.0: key(KEY_A, false); key(KEY_D, true)
		if a.global_position.x > 2.0: key(KEY_D, false); key(KEY_A, true)
		if a.state != "buzzed": break
	key(KEY_A, false); key(KEY_D, false)
	say("CRASH", "About three seconds: slow to move, slower to attack, and the bar stays empty")
	key(KEY_D, true); await ticks(50); key(KEY_D, false)
	await hit(0); await ticks(50)
	say("FROTH UP IN THE CRASH", "Up + G keeps its full rise, and they are not slowed again until they land")
	await special_key(KEY_W); await ticks(110)
	# hits taken
	await shot(a, b, 3.2, "TOP UP, INTERRUPTED", "Any hit stops the pour. The bar keeps what was poured")
	key(KEY_S, true); key(KEY_G, true); await ticks(75)
	a.hit_source = b; a.receive_contact_hit(5.0, Vector3(-1, 0.3, 0), 2.0, a.global_position + Vector3(0, 0.8, 0), "body")
	await ticks(20); key(KEY_G, false); key(KEY_S, false); await ticks(60)
	await shot(a, b, 1.6, "A LIGHT HIT", "Rocked back onto the edge of the base, cream slopping")
	a.hit_source = b; a.receive_contact_hit(4.0, Vector3(-1, 0.2, 0), 2.0, a.global_position + Vector3(0, 0.8, 0), "body"); await ticks(70)
	await shot(a, b, 1.6, "A LAUNCH", "Thrown end over end like a bottle, then upright again")
	a.damage_percent = 70.0; a.hit_source = b; a.receive_contact_hit(13.0, Vector3(-0.25, 1.0, 0), 8.0, a.global_position + Vector3(0, 0.8, 0), "body"); await ticks(150)
	wide = 4.6      # room for the line over their head
	await shot(a, b, 3.0, "TAUNT", "E"); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(185)
	print("SHOWCASE_DONE")
	process_frame.disconnect(follow)
	arena.queue_free(); await ticks(3)
	quit()
