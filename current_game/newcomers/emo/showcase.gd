extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/emo/showcase.gd
# Emo's whole kit with real keys in real matches, captioned. Staged parts (listed in the report): the opponent is
# put in place by the script; Emo's own damage is set by the script to show each size; the hits he takes (two that
# cross the lines at 50 and 100, two into Rampage, one light, one launch) are delivered by the script; the lost
# stock is the script dropping him below the stage.
const ME := "emo"
var tally: Label
func follow() -> void:      # the shared camera, grown with him so a 2.8 m Emo and his name tag stay in the picture
	if not is_instance_valid(cam) or arena == null or arena.fighters.size() < 2: return
	var me = arena.fighters[0]
	var a: Vector3 = me.global_position; var b: Vector3 = arena.fighters[1].global_position
	var big: float = 0.5 + 0.5 * float(me.size)
	var gap := clampf(absf(a.x - b.x), 0.0, 7.0)
	var want := Vector3(clampf((a.x + b.x) * 0.5, a.x - 2.2 * big, a.x + 2.2 * big), maxf(1.25 * big, a.y * 0.8 + 1.2 * big), 0)
	if close: gap = 0.0; want = Vector3(a.x + me.velocity.x * 0.05, maxf(1.25 * big, a.y * 0.8 + 1.2 * big), 0)
	focus = focus.lerp(want, 0.22) if focus.distance_to(want) < 4.0 else want
	cam.size = lerpf(cam.size, (3.5 if close else wide) * big + (0.0 if close else gap * 0.35), 0.10)
	cam.global_position = focus + Vector3(0, 0.0, 12); cam.current = true
	if tally: tally.text = "Emo %d %%     %s %d %%" % [int(round(me.damage_percent)), str(arena.fighters[1].character_id).capitalize(), int(round(arena.fighters[1].damage_percent))]
func grow(a, percent: float) -> void:
	a.damage_percent = percent
	for i in 90:
		await ticks(1)
		if a.stage == a.want_stage() and a.grow_clock < 0.0: return
func idle(a) -> void:
	for i in 300:
		if a.move_name == "" and a.attack_cooldown <= 0.0 and a.hitstun <= 0.0 and a.landing_lag <= 0.0 and a.is_grounded(): return
		await ticks(1)
# A shot at a given size. Only the opponent is reset: Emo is moved and his own damage is set, so he keeps his size
# from one shot to the next and is seen to swell (or shrink) only when the size really changes.
func sized(a, b, gap: float, stage: int, name: String, text: String, height := 0.0) -> void:
	await idle(a)
	for br in a.brothers: br.send_home()
	a.brothers_out = false; a.brother_rest = 0.0; a.breath_lock = 0.0
	if a.global_position.y < -1.0 or absf(a.global_position.x) > 9.0: a.reset_fighter(Vector3(-6.5 * signf(gap), 0, 0), false)
	a.global_position = Vector3(-6.5 * signf(gap), a.global_position.y, 0); a.velocity = Vector3.ZERO; a.facing = 1.0
	b.reset_fighter(Vector3.ZERO, true); b.facing = -1.0
	await ticks(10)
	var percent: float = [0.0, 50.0, 100.0][stage - 1]
	if a.stage != stage or a.damage_percent < percent or a.want_stage() != stage: await grow(a, percent)
	a.damage_percent = percent
	a.position = Vector3(-gap, height if height > 0.0 else a.position.y, 0); b.position.x = 0
	a.velocity = Vector3(0, 3.0 if height > 0.0 else 0.0, 0); b.velocity = Vector3.ZERO; a.facing = 1.0; b.facing = -1.0
	say(name, text)
	await ticks(28 if height == 0.0 else 1)
func hurt(a, b, damage: float, push: float, lift := 0.3) -> void:
	a.hit_source = b
	a.receive_contact_hit(damage, Vector3(-a.facing, lift, 0), push, a.global_position + Vector3(0, 0.7 * a.size, 0), "body")
func rematch(foe: String) -> Array:
	await launch(ME, foe)
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	return [arena.fighters[0], arena.fighters[1]]

func run() -> void:
	var pair: Array = await film(ME)
	var a = pair[0]; var b = pair[1]
	tally = label(28, 14, Color(1, 0.93, 0.62)); title.get_parent().add_child(tally)
	wide = 3.6
	await shot(a, b, 3.0, "EMO", "The Emo Zilla. Bored, and his hands never leave his pockets"); await ticks(330)
	close = true
	for row in [["RUN", "Hold a direction: belly-first bounds", false], ["SPRINT", "Double-tap and hold: longer, lower bounds", true]]:
		await place(a, b, 6.0, 1); say(row[0], row[1]); b.global_position.x = 6.6; a.global_position.x = -6.0; await ticks(25)
		for leg in [KEY_D, KEY_A]:
			if row[2]:
				key(leg, true); await ticks(3); key(leg, false); await ticks(3)
			key(leg, true)
			for i in 110:
				await ticks(1)
				if (leg == KEY_D and a.global_position.x > 3.5) or (leg == KEY_A and a.global_position.x < -4.0): break
			key(leg, false); await ticks(22)
	await place(a, b, 6.0, 1); say("CROUCH", "Hold down: he lies down on the floor"); b.global_position.x = 6.6; await ticks(25)
	key(KEY_S, true); await ticks(70); key(KEY_S, false); await ticks(35)
	say("JUMP, THEN THE MID-AIR JUMP", "Up, then up again: he folds over a puff of his own breath and it shoots him up")
	key(KEY_W, true); await ticks(4); key(KEY_W, false); await ticks(20)
	key(KEY_W, true); await ticks(4); key(KEY_W, false); await ticks(80)
	close = false
	for row in [["WHATEVER", "F: one bored shoulder bump. 6", 0, 1.12], ["GOGGLE BONK", "Side + F: the whole of him thrown forward behind the steel goggle. 11", KEY_D, 1.3], ["EYE ROLL", "Up + F: a hop with his head thrown back, crown first. Launcher. 9", KEY_W, 1.12]]:
		await shot(a, b, row[3], row[0], row[1]); await hit(row[2]); await ticks(72)
	await shot(a, b, 1.5, "FLOP", "Down + F: flat on his face. He stays down while down is held. 8")
	key(KEY_S, true); await ticks(3); key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(95); key(KEY_S, false); await ticks(45)
	await shot(a, b, 5.0, "PILL ROLL", "Running + F: down on his side and rolling like a barrel. 9"); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.1: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(60)
	for row in [["TUMBLE DRY", "Air F: end over end, hits both sides. 3 + 5", 0, 0.95, 1.5], ["LEAN IN", "Air forward + F: flat out, goggle first. It carries him forward. 10", KEY_D, 2.6, 0.9], ["DEAD WEIGHT", "Air down + F: he sits on nothing, drops, and bounces off whoever he lands on. 10", KEY_S, 0.15, 3.0]]:
		await shot(a, b, row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(78)
	await shot(a, b, -1.2, "COLD SHOULDER", "Air back + F: his backside, without turning round. 10", 0.9); await hit(KEY_A, 14); await ticks(65)
	await place(a, b, 6.0, 1); say("NOT LISTENING", "Air up + F: arched right back, headbutting the sky. 9"); b.set_physics_process(false)
	a.global_position = Vector3(0, 3.0, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.7, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 24:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 1.7, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	b.set_physics_process(true); await ticks(70)
	# specials, small
	wide = 4.2
	await shot(a, b, 2.0, "HEAVY SIGH", "Hold G, up to a second: a long bored breath that pushes. 1.5 a puff")
	key(KEY_G, true); await ticks(82); key(KEY_G, false); await ticks(22)
	say("OUT OF BREATH", "He has to breathe in again before the next one. G now is only a cough")
	await special_key(0); await ticks(40); await special_key(0); await ticks(70)
	await shot(a, b, 3.4, "RAMPAGE", "Side + G: head down, stomping. 12"); await special_key(KEY_D); await ticks(85)
	await shot(a, b, 1.12, "BIG HUFF", "Up + G: he sighs straight down and rides it up. Once per airtime. 4"); await special_key(KEY_W); await ticks(105)
	await shot(a, b, 3.0, "LITTLE BROTHERS", "Down + G: small, one brother answers. He bonks the first opponent he reaches and leaves. 5")
	await special_key(KEY_S); await ticks(85)
	say("NOBODY COMES", "Called again too soon (about 4 s), he only whistles"); await special_key(KEY_S); await ticks(70)
	# ---- Zilla ---- (his size only ever goes up here, as it does in a match)
	wide = 3.6
	await sized(a, b, 2.6, 1, "ZILLA", "He grows as he is hurt. Small (1.4 m) under 50 % of his own damage"); a.damage_percent = 44.0; await ticks(120)
	wide = 3.2
	await sized(a, b, 1.3, 1, "GOGGLE BONK, SMALL", "Remember this one: the opponent is at 60 %"); a.damage_percent = 44.0
	b.damage_percent = 60.0; await ticks(20)
	await hit(KEY_D)
	var top := 0.0
	for i in 110:
		await ticks(1); top = maxf(top, b.velocity.length())
	print("FILM Goggle Bonk small launched Teknium at %.1f m/s" % top)
	wide = 3.6
	await sized(a, b, 2.6, 1, "50 %: ONE AND A HALF TIMES", "The hit lands, the flinch ends, then he swells"); a.damage_percent = 44.0; await ticks(30)
	await hurt(a, b, 7.0, 2.5); await ticks(170)
	await sized(a, b, 2.4, 2, "HEAVY SIGH, ONE AND A HALF TIMES", "Wider and longer the bigger he is")
	key(KEY_G, true); await ticks(82); key(KEY_G, false); await ticks(75)
	await sized(a, b, 3.6, 2, "LITTLE BROTHERS, ONE AND A HALF TIMES", "Two answer"); await special_key(KEY_S); await ticks(120)
	await sized(a, b, 2.8, 2, "100 %: TWICE THE SIZE", "2.8 m: the biggest body in the game, and the biggest target"); a.damage_percent = 94.0; await ticks(30)
	await hurt(a, b, 7.0, 2.5); await ticks(200)
	wide = 3.2
	await sized(a, b, 2.0, 3, "GOGGLE BONK, TWICE THE SIZE", "The same headbutt, the same opponent at 60 %: more reach, and it launches harder")
	b.damage_percent = 60.0; await ticks(20)
	await hit(KEY_D)
	top = 0.0
	for i in 110:
		await ticks(1); top = maxf(top, b.velocity.length())
	print("FILM Goggle Bonk x2 launched Teknium at %.1f m/s" % top)
	wide = 3.6
	await sized(a, b, 3.0, 3, "HEAVY SIGH, TWICE THE SIZE", "Wider and longer again")
	key(KEY_G, true); await ticks(82); key(KEY_G, false); await ticks(75)
	await sized(a, b, 5.5, 3, "RAMPAGE TAKES ONE HIT", "The first hit bounces off him. The damage still counts")
	await special_key(KEY_D); await ticks(12); await hurt(a, b, 6.0, 4.0); await ticks(100)
	await sized(a, b, 5.5, 3, "A SECOND HIT STOPS HIM", "One, and only one")
	await special_key(KEY_D); await ticks(10); await hurt(a, b, 6.0, 4.0); await ticks(8); await hurt(a, b, 6.0, 4.0); await ticks(110)
	await sized(a, b, -3.0, 3, "A RAMPAGE THAT MISSES", "He skids to a stop, wide open"); a.facing = 1.0
	await special_key(KEY_D); await ticks(110)
	await sized(a, b, 4.4, 3, "LITTLE BROTHERS, TWICE THE SIZE", "Three answer. They stay half the size he started at"); await special_key(KEY_S); await ticks(140)
	await sized(a, b, 1.9, 3, "LITTLE BROTHERS IN THE AIR", "They drop beside him, sitting, as small Dead Weights", 3.2); await special_key(KEY_S); await ticks(130)
	await sized(a, b, 1.5, 3, "BIG HUFF, TWICE THE SIZE", "The same height at every size"); await special_key(KEY_W); await ticks(115)
	await sized(a, b, 2.4, 3, "FLOP, TWICE THE SIZE", "Every attack reaches further. Lying down he no longer ducks anything")
	key(KEY_S, true); await ticks(3); key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(95); key(KEY_S, false); await ticks(50)
	# ---- being hit, scale, the new stock ----
	pair = await rematch("turbofit"); a = pair[0]; b = pair[1]
	wide = 3.6
	await sized(a, b, 2.2, 1, "A LIGHT HIT", "Knocked back on his heels")
	await hurt(a, b, 4.0, 2.0, 0.2); await ticks(80)
	await sized(a, b, 2.2, 1, "A LAUNCH", "Over he goes, limp, and rights himself"); a.damage_percent = 30.0
	a.hit_source = b; a.receive_contact_hit(9.0, Vector3(-0.25, 1.0, 0), 8.0, a.global_position + Vector3(0, 0.8, 0), "body"); await ticks(170)
	wide = 3.4
	await sized(a, b, 2.0, 3, "BESIDE TURBOFIT", "Twice the size, next to the tallest fighter"); await ticks(170)
	wide = 3.6
	await sized(a, b, 3.0, 3, "BOTH JUMPS, TWICE THE SIZE", "He jumps exactly as high as when he is small"); await ticks(10)
	key(KEY_W, true); await ticks(4); key(KEY_W, false); await ticks(20)
	key(KEY_W, true); await ticks(4); key(KEY_W, false); await ticks(95)
	await sized(a, b, 3.0, 3, "THE LEDGE", "Hands in his pockets: he hangs by the rim of his goggle, then flops over")
	var l
	for e in a.ledge_grab.ledges():
		if e.side == 1.0 and absf(e.edge.y - a.global_position.y) < 0.4: l = e
	b.global_position.x = l.edge.x - 5.0
	var spot: Vector3 = a.ledge_grab.hang_spot(l.edge, 1.0)
	a.global_position = Vector3(spot.x + 0.5, spot.y + 0.9, 0); a.velocity = Vector3.ZERO
	await ticks(130); key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(90)
	await sized(a, b, 3.0, 3, "A NEW STOCK", "He loses the stock at twice the size..."); await ticks(60)
	var stocks_before: int = a.stocks
	a.global_position = Vector3(a.global_position.x, -60, 0)
	for i in 600:
		await ticks(1)
		if a.stocks < stocks_before and a.controls_enabled and a.global_position.y > -5.0: break
	say("A NEW STOCK", "...and comes back small"); await ticks(170)
	wide = 4.4      # room for the line over his head
	await shot(a, b, 3.0, "TAUNT", "E: the longest sigh in the world"); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(200)
	print("SHOWCASE_DONE")
	process_frame.disconnect(follow)
	arena.queue_free(); await ticks(3)
	quit()
