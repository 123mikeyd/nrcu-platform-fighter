extends "res://newcomers/film_base.gd"
# Flownium's moves film: real keys in a real match, close camera, HUD hidden, damage shown.
#   godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://flownium/showcase.gd
# Staged (said in the report): the opponent is held above him for upward moves, he is set in the air for
# air attacks, and the hits he TAKES (plating, flinch, tumble, hit out of Suit Up) are delivered by code.
const STAGE := {1: "STAGE 1  JACKET + GAUNTLET", 2: "STAGE 2  TWIN GAUNTLETS", 3: "STAGE 3  ARMOURED SUIT"}
var damage: Label
var high := 0.0
var look_y := -99.0      # when set: the picture is centred this far above his feet (he hangs below the stage)
var a; var b
func say(t: String, n := "") -> void:
	super(t, n)
	print("SHOT ", Engine.get_physics_frames(), " ", t)
func follow() -> void:
	super()
	if is_instance_valid(cam) and arena.fighters.size() == 2:
		for fighter in arena.fighters:
			var marker = fighter.get_node_or_null("PlayerLabel")
			if marker: marker.hide()
		if high > 0.0:
			cam.size = high
			cam.global_position = Vector3(a.global_position.x, maxf(high * 0.32 - 0.15, a.global_position.y + 0.6 - high * 0.1), 12)
		elif a.global_position.y < 0.6: cam.global_position.y = minf(cam.global_position.y, cam.size * 0.32 - 0.12)
		if look_y > -90.0: cam.global_position.y = a.global_position.y + look_y
	if is_instance_valid(damage) and arena.fighters.size() > 1:
		var amount: float = arena.fighters[1].damage_percent
		var mine: float = arena.fighters[0].damage_percent
		damage.text = (("HIT FOR %.1f%%" % amount) if amount > 0 else "") + (("     HE HAS TAKEN %.1f%%" % mine) if mine > 0 else "")
func stand(st: int, gap: float, height := 0.0) -> void:
	await place(a, b, gap, 1, height)
	a.set_stage(st, false)
func away(st: int) -> void:
	await place(a, b, 6.0, 1); b.global_position.x = 7.2; a.global_position.x = -3.0      # the opponent waits on the stage, out of the picture
	a.set_stage(st, false); await ticks(20)
func strike(amount: float, lift := 0.2, push := 1.5, way := -1.0) -> void:
	a.hit_source = b
	a.receive_contact_hit(amount, Vector3(way, lift, 0), push, a.global_position + Vector3(0, 1.0, 0), "body")
func ground(st: int, gap: float, name: String, text: String, dir: int, wait := 62) -> void:
	say(name, text)
	await stand(st, gap); await ticks(24)
	await hit(dir); await ticks(wait)
	print("CONTACT ", name, " ", b.damage_percent)
func twice(st: int, name: String, text: String, between: int) -> void:
	say(name, text)
	await stand(st, 1.12); await ticks(24)
	await hit(0, 2); await ticks(between); await hit(0, 2); await ticks(66)
	print("CONTACT ", name, " ", b.damage_percent)
func running(st: int, name: String, text: String) -> void:
	say(name, text)
	await stand(st, 5.0); await ticks(10)
	key(KEY_D, true)
	for i in 90:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.5: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); key(KEY_D, false); await ticks(66)
	print("CONTACT ", name, " ", b.damage_percent)
	await place(a, b, 4.0, 1); await ticks(12)
func air(st: int, gap: float, height: float, name: String, text: String, dir: int) -> void:
	say(name, text)
	await stand(st, gap, height)
	for i in 22:
		a.position = Vector3(-gap, height, 0); a.velocity = Vector3.ZERO
		await ticks(1)
	await hit(dir, 14 if dir == KEY_A else 3); await ticks(72)
	print("CONTACT ", name, " ", b.damage_percent)
func under(st: int, button: Key, height: float, name: String, text: String, wait := 60) -> void:
	say(name, text)
	await stand(st, 0.25, height)
	for i in 20:
		if height > 0.0: a.position.y = height; a.velocity = Vector3.ZERO
		b.position = Vector3(a.position.x, a.position.y + 1.7, 0); b.velocity = Vector3.ZERO
		await ticks(1)
	key(KEY_W, true); key(button, true)
	for i in 26:
		if b.damage_percent <= 0.0:
			b.position = Vector3(a.position.x, a.position.y + 1.7, 0); b.velocity = Vector3.ZERO
		if i == 3: key(button, false); key(KEY_W, false)
		await ticks(1)
	await ticks(wait)
	print("CONTACT ", name, " ", b.damage_percent)
func spec(st: int, gap: float, name: String, text: String, dir: int, hold := 3, wait := 76) -> void:
	say(name, text)
	await stand(st, gap); await ticks(24)
	await special_key(dir, hold); await ticks(wait)
	print("CONTACT ", name, " ", b.damage_percent)
func special_key(dir: int, hold := 3) -> void:
	if dir: key(dir, true)
	key(KEY_G, true); await ticks(hold); key(KEY_G, false)
	if dir: key(dir, false)

func run() -> void:
	var pair := await film("flownium")
	a = pair[0]; b = pair[1]
	load("res://scripts/launch_tumble.gd").REEL_CHANCE = 0.0
	var bar := ColorRect.new(); bar.color = Color(.035, .026, .07, .84)
	bar.position = Vector2(0, 592); bar.size = Vector2(1280, 128)
	title.get_parent().add_child(bar); title.get_parent().move_child(bar, 0)
	title.position.y = 598; note.position.y = 654
	damage = label(28, 548, Color("fff4b3")); title.get_parent().add_child(damage)
	# ---------------- Suit Up ----------------
	wide = 3.6; close = false; high = 3.9
	say("FLOWNIUM  /  SUIT UP", "Every stock starts in stage 1: the jacket and one rocket gauntlet"); await away(1); await ticks(110)
	say("DOWN + G  =  SUIT UP", "The next stage's pieces fly in and lock on. 1 to 2: locks at 0.42 s"); await special_key(KEY_S); await ticks(110)
	say("DOWN + G AGAIN", "2 to 3 is the whole suit and takes longer: locks at 0.60 s"); await special_key(KEY_S); await ticks(130)
	say("THE READ-OUT", "Diamonds = stage. Five cells = plating, 25 damage. It follows him at match distance"); await ticks(130)
	say("PLATING BREAKS", "Each hit he takes wears the stage's plating (hits delivered by the film)"); await ticks(30)
	for i in 3:
		strike(7.0); await ticks(44)
	say("PLATING BREAKS", "At zero the pieces burst off and he drops one stage. Three seconds before he can call them again"); strike(7.0); await ticks(130)
	say("DOWN + G TOO SOON", "The red bar: the pieces are still scattered, nothing answers"); await special_key(KEY_S); await ticks(100)
	say("HIT OUT OF A SUIT UP", "Before the lock point a hit cancels it: the pieces fall away, nothing changes"); await away(1); await ticks(40)
	await special_key(KEY_S); await ticks(19); strike(4.0); await ticks(120)
	high = 0.0
	say("SUITING UP NEXT TO SOMEONE", "It is not free: he stands open for the whole of it (here it locks, and he is in range)"); await stand(1, 1.6); await ticks(30)
	await special_key(KEY_S); await ticks(110)
	say("STAGE 3: DOWN + G  =  PURGE", "He blows the suit off as a blast around him, 12 damage, and is back in the jacket"); await stand(3, 1.25); await ticks(50)
	await special_key(KEY_S); await ticks(120)
	print("CONTACT Purge ", b.damage_percent)
	# ---------------- three bearings ----------------
	high = 3.9
	for st in [1, 2, 3]:
		var bearing: String = ["", "light and bouncing; he revs the rocket fist", "ready; he knocks the gauntlets together", "planted and heavy; he rolls his head, the plates settle"][st]
		say(STAGE[st] + "  /  STANCE", "Idle and its habit: " + bearing); await away(st); a.poses.idle_time = [0, 1.6, 2.0, 2.4][st]; await ticks(230)
		say(STAGE[st] + "  /  RUN, THEN SPRINT", "Hold a direction; double-tap to sprint"); await away(st); a.global_position.x = -7.0; await ticks(16)
		key(KEY_D, true)
		for i in 120:
			await ticks(1)
			if a.global_position.x > 2.6: break
		key(KEY_D, false); await ticks(24)
		key(KEY_A, true); await ticks(3); key(KEY_A, false); await ticks(3); key(KEY_A, true)
		for i in 110:
			await ticks(1)
			if a.global_position.x < -4.5: break
		key(KEY_A, false); await ticks(30)
		high = 5.4
		say(STAGE[st] + "  /  JUMP, MID-AIR JUMP, LAND", ["", "The gauntlet fires downward", "Both gauntlets fire downward", "The boots fire"][st]); await away(st); await ticks(16)
		key(KEY_SPACE, true); await ticks(10); key(KEY_SPACE, false); await ticks(16)
		key(KEY_SPACE, true); await ticks(10); key(KEY_SPACE, false); await ticks(110)
		high = 3.9
		say(STAGE[st] + "  /  CROUCH", "Hold down"); key(KEY_S, true); await ticks(70); key(KEY_S, false); await ticks(30)
	high = 0.0
	# ---------------- stage 1 ----------------
	var s := STAGE[1] + "  /  "
	await twice(1, s + "F, F   JAB, GAUNTLET CROSS", "Two hits, 3 + 7. The left hand jabs, the gauntlet finishes", 6)
	await ground(1, 1.12, s + "SIDE + F   GAUNTLET HOOK", "9", KEY_D)
	await ground(1, 1.12, s + "UP + F   PISTON UPPERCUT", "8, sends them up", KEY_W)
	say(s + "DOWN + F   SHIN KICK", "5, low and quick"); await stand(1, 1.2); key(KEY_S, true); await ticks(30); await hit(KEY_S); await ticks(40); key(KEY_S, false); await ticks(20)
	await running(1, s + "RUNNING F   SHOULDER BARGE", "8")
	await air(1, 1.0, 0.8, s + "AIR F   FLARE SPIN", "6, all round him", 0)
	await air(1, 1.25, 0.8, s + "AIR FORWARD + F   DRIVE", "8, the gauntlet carries him forward", KEY_D)
	await air(1, -1.2, 0.7, s + "AIR BACK + F   BACK BURNER", "7, behind him", KEY_A)
	high = 5.0
	await under(1, KEY_F, 1.2, s + "AIR UP + F   SKYHOOK", "7 (opponent held above him)")
	await air(1, 0.12, 3.0, s + "AIR DOWN + F   HAMMER DROP", "10, a dive", KEY_S)
	high = 0.0
	await spec(1, 3.0, s + "G   ROCKET PUNCH", "12. The gauntlet drags him forward", 0)
	await spec(1, -1.0, s + "SIDE + G   BURST STEP", "A blast behind him (3) and a short quick dash", KEY_D, 3, 60)
	high = 6.5
	await under(1, KEY_G, 0.0, s + "UP + G   GAUNTLET HAUL", "Recovery: hauled up by one arm, 3.3 m. Once per airtime", 90)
	high = 0.0
	# ---------------- stage 2 ----------------
	s = STAGE[2] + "  /  "
	await twice(2, s + "F, F   TWIN JAB, BACKHAND", "Two hits, 4 + 6", 8)
	await ground(2, 1.12, s + "SIDE + F   OVERHEAD CHOP", "10, both fists", KEY_D)
	await ground(2, 1.12, s + "UP + F   TWIN RISER", "8", KEY_W)
	say(s + "DOWN + F   HYDRAULIC SWEEP", "7, low"); await stand(2, 1.2); key(KEY_S, true); await ticks(30); await hit(KEY_S); await ticks(50); key(KEY_S, false); await ticks(20)
	await running(2, s + "RUNNING F   THRUSTER SHOULDER", "10")
	await air(2, 0.9, 0.7, s + "AIR F   GYRO", "7, arms out, all round", 0)
	await air(2, 1.2, 1.2, s + "AIR FORWARD + F   DOUBLE HAMMER", "10, knocks them down", KEY_D)
	await air(2, -1.2, 0.7, s + "AIR BACK + F   BACK FIST", "9", KEY_A)
	high = 5.0
	await under(2, KEY_F, 1.2, s + "AIR UP + F   UPLINK", "8 (opponent held above him)")
	await air(2, 0.12, 3.0, s + "AIR DOWN + F   PILE DRIVER", "12, a dive", KEY_S)
	high = 0.0
	await spec(2, 3.0, s + "G   CHARGE SHOT, TAPPED", "5", 0)
	wide = 4.4
	await spec(2, 4.5, s + "G HELD   CHARGE SHOT, FULL", "14 after 0.9 s", 0, 62, 80)
	wide = 3.6
	await spec(2, 3.0, s + "SIDE + G   THRUSTER DASH", "9", KEY_D)
	high = 7.5
	await under(2, KEY_G, 0.0, s + "UP + G   THRUSTER LIFT", "Recovery: 4.3 m. Once per airtime", 100)
	high = 0.0
	# ---------------- stage 3 ----------------
	s = STAGE[3] + "  /  "
	await ground(3, 1.12, s + "F   HAYMAKER", "13. One heavy punch, slow to start", 0, 70)
	await ground(3, 1.6, s + "SIDE + F   SHOULDER CHARGE", "12", KEY_D, 70)
	await ground(3, 1.12, s + "UP + F   RISING TWO-FIST", "11", KEY_W, 70)
	say(s + "DOWN + F   GROUND SLAM", "10, a shockwave both sides"); await stand(3, 1.9); key(KEY_S, true); await ticks(30); await hit(KEY_S); await ticks(70); key(KEY_S, false); await ticks(20)
	await air(3, 1.25, 1.0, s + "AIR F   METEOR FIST", "12. The boots hold him up while it winds up", KEY_D)
	high = 5.0
	await under(3, KEY_F, 1.2, s + "AIR UP + F   SKYBREAKER", "11 (opponent held above him)")
	await air(3, 0.12, 3.0, s + "AIR DOWN + F   DROPSHIP", "13, feet first, a shockwave on landing", KEY_S)
	say(s + "HOLD JUMP   HOVER", "Up to 1.2 s, once per airtime"); await away(3); await ticks(10)
	key(KEY_SPACE, true); await ticks(110); key(KEY_SPACE, false); await ticks(70)
	high = 0.0
	await spec(3, 2.0, s + "G   PALM BEAM", "5 hits of 2.4. Short range, roots him", 0, 3, 90)
	wide = 4.4
	await spec(3, 4.2, s + "SIDE + G   RAM JET", "14, a long flying tackle", KEY_D, 3, 90)
	wide = 3.6; high = 8.5
	await under(3, KEY_G, 0.0, s + "UP + G   FULL BURN", "Recovery: 5.5 m, the best of the three", 110)
	high = 0.0
	# ---------------- being hit ----------------
	high = 3.9
	for st in [1, 2]:
		say(STAGE[st] + "  /  A LIGHT HIT", "He flinches: head back, arms thrown open"); await away(st); await ticks(40); strike(4.0); await ticks(70)
	say(STAGE[3] + "  /  A LIGHT HIT", "Under 8 damage the suit shrugs it off: no flinch, but the plating still pays"); await away(3); await ticks(40)
	strike(5.0); await ticks(50); strike(5.0); await ticks(60)
	say(STAGE[3] + "  /  A HEAVY HIT", "8 or more: he flinches like anyone"); strike(9.0); await ticks(80)
	high = 6.0
	for st in [1, 3]:
		say(STAGE[st] + "  /  LAUNCHED", "A backward roll; stage 1 flies furthest, the suit sprawls"); await away(st); await ticks(30)
		a.damage_percent = 60.0; strike(15.0, 1.0, 5.0, -0.3); await ticks(150)
	# ---------------- ledge ----------------
	high = 4.6
	say(STAGE[2] + "  /  LEDGE", "He hangs by both hands with the suit on, then climbs (up)"); await away(2)
	var g = a.ledge_grab
	if g:
		var l
		for each in g.ledges():
			if each.side == -1.0: l = each
		a.global_position = Vector3(l.side * 0.5 + g.hang_spot(l.edge, l.side).x, g.hang_spot(l.edge, l.side).y + 0.9, 0); a.velocity = Vector3.ZERO
		look_y = 1.3
		await ticks(110)
		key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(110)
		look_y = -99.0
	high = 3.9
	say("TAUNT   E", "He flexes the gauntlet twice, then points"); await away(2); await ticks(20)
	key(KEY_E, true); await ticks(3); key(KEY_E, false); await ticks(175)
	say("FLOWNIUM", "Earn the suit with down + G. Lose it when the plating breaks."); await ticks(90)
	print("SHOWCASE_DONE"); quit()
