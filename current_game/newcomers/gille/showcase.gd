extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/gille/showcase.gd
# Gille's whole kit through real keys in real matches, captioned, with both damage counts and his status on screen.
# Staged (not key presses): where the fighters stand at the start of each shot, the opponent held overhead for
# Escalate, the opponent's own attack key during Works On My Machine (it is a second player's real key), and the
# two hits he takes at the end (the same two the reaction strip uses; for the launch he is first set to 65%
# damage and the random stagger is switched off so the tumble is what plays).
var tally: Label
var me
var foe
var seen := Vector2.ZERO
var tall := 3.6          # picture height in metres
var rise := 0.75         # how much of his height above the floor the camera follows
var fresh := 0
var shown
func stamp() -> float: return Engine.get_process_frames() / 60.0
func count() -> void:
	if not (is_instance_valid(me) and is_instance_valid(foe)): return
	tally.text = "Gille %d%%      Opponent %d%%      STATUS: %s" % [int(round(me.damage_percent)), int(round(foe.damage_percent)), "GREEN" if me.is_green() else "grey"]
	tally.add_theme_color_override("font_color", Color(0.45, 1.0, 0.6) if me.is_green() else Color.WHITE)
	var now := Vector2(me.damage_percent, foe.damage_percent)
	if now.x > seen.x or now.y > seen.y: print("HIT %.2f | %s | Gille %.1f | opponent %.1f | green specials %d" % [stamp(), title.text, now.x, now.y, me.full_specials])
	seen = now
func say(a: String, b := "") -> void:
	super(a, b); print("CUE %.2f | %s | %s" % [stamp(), a, b])
func hide_hud() -> void:
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	for tag in arena.find_children("*", "Label3D", true, false):
		if tag.text.begins_with("P") or tag.text.begins_with("CPU"): tag.hide()      # the name tags; his own words stay
# The floor stays four fifths of the way down the picture, so the captions sit under his shoes.
func follow() -> void:
	if not is_instance_valid(cam) or not is_instance_valid(arena): return
	if arena != shown: shown = arena; fresh = 45
	if fresh > 0:      # a new match draws its HUD and name tags for a moment before anything can hide them
		fresh -= 1
		hide_hud()
	if arena.fighters.size() < 2: return
	var a: Vector3 = arena.fighters[0].global_position; var b: Vector3 = arena.fighters[1].global_position
	var gap := clampf(absf(a.x - b.x), 0.0, 6.0)
	cam.size = lerpf(cam.size, tall + (0.0 if close else gap * 0.35), 0.10)
	var x: float = a.x + arena.fighters[0].velocity.x * 0.05 if close else clampf((a.x + b.x) * 0.5, a.x - 2.2, a.x + 2.2)
	var want := Vector3(x, cam.size * 0.30 + a.y * rise, 0)
	focus = focus.lerp(want, 0.22) if focus.distance_to(want) < 4.0 else want
	cam.global_position = focus + Vector3(0, 0, 12); cam.current = true
func tidy() -> void:
	hide_hud()
	me = arena.fighters[0]; foe = arena.fighters[1]; seen = Vector2.ZERO
func against(id: String) -> void:      # a fresh match against someone else
	me = null; foe = null
	await launch("gille", id)
	tidy()
func green() -> void:      # stand still until the dot is green, and a moment more so it is seen
	for i in 200:
		if me.is_green(): break
		await ticks(1)
	await ticks(35)
func toss(text: String, face := 1) -> void:
	await shot(me, foe, 1.12, "PLEASE OPEN YOUR OWN THREAD", text, 0.0, face); await hit(fwd(face)); await ticks(140)
func shrug_under_attack(after: int) -> void:      # down + G, and the opponent's own attack key a moment later
	key(KEY_S, true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(KEY_S, false)
	await ticks(after)
	key(KEY_COMMA, true); await ticks(3); key(KEY_COMMA, false)
func run() -> void:
	var pair = await film("gille")
	var a = pair[0]; var b = pair[1]
	title.add_theme_color_override("font_color", Color("ffc46b"))
	title.position.y = 600; note.position.y = 656
	tally = label(22, 18, Color.WHITE); title.get_parent().add_child(tally); process_frame.connect(count)
	tidy()
	close = true
	await shot(a, b, 3.0, "GILLE", "The night-shift delivery man who answers the support threads. One hand stays on his hoodie string"); await ticks(120)
	await place(a, b, 6.0, 1); b.global_position.x = 7.6
	say("STATUS", "The dot over his head is grey. Stand still on the ground for one second and it turns green"); await ticks(130)
	say("STATUS", "Walking turns it grey again"); key(KEY_D, true); await ticks(22); key(KEY_D, false); await ticks(100)
	say("STATUS", "So does jumping"); key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(150)
	say("STATUS", "So does any attack. A special started on green is its full version, and spends the green"); await hit(0, 2); await ticks(130)
	for row in [["RUN", "Hold a direction", false], ["SPRINT", "Double-tap and hold", true]]:
		await place(a, b, 6.0, 1); say(row[0], row[1]); b.global_position.x = 7.6; a.global_position.x = -7.0; await ticks(25)
		for leg in [KEY_D, KEY_A]:
			if row[2]: key(leg, true); await ticks(3); key(leg, false); await ticks(3)
			key(leg, true)
			for i in 120:
				await ticks(1)
				if (leg == KEY_D and a.global_position.x > 4.5) or (leg == KEY_A and a.global_position.x < -5.0): break
			key(leg, false); await ticks(24)
	close = false
	# ---- ground ----
	await shot(a, b, 1.12, "KNOCK KNOCK", "F: two raps, like knocking on a door. The second knocks them back   2 + 5"); await hit(0, 2); await ticks(80)
	await shot(a, b, 1.12, "THERMOS POP", "Up + F: the red flask comes up in both hands, the lid pops and the steam launches them   9"); await hit(KEY_W); await ticks(95)
	close = true
	await shot(a, b, 5.0, "CROUCH", "Hold down. Crouching counts as standing still"); key(KEY_S, true); await ticks(110); key(KEY_S, false); await ticks(30)
	close = false
	await shot(a, b, 1.12, "LEFT AT THE DOOR", "Down + F: one knee down, he shoves a parcel along the floor, and stays down   7")
	key(KEY_S, true); await ticks(26)
	for i in 2:
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(44)
	await ticks(16); key(KEY_S, false); await ticks(30)
	await shot(a, b, 5.0, "LAST MILE", "Running + F: shoulder first, the parcel clamped under his other arm   10"); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.0: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(65)
	await toss("Side + F, standing: his grab. Two hands in the collar, and they go across the stage   10")
	await shot(a, b, 4.0, "PLEASE OPEN YOUR OWN THREAD", "A miss: he is open for half a second"); await hit(KEY_D); await ticks(80)
	# ---- air ----
	for row in [["OFF AND ON AGAIN", "Air F: curls up, then snaps open into a star. Hits both sides   8", 0, 1.12, 1.0], ["BUMP", "Air forward + F: flat out, beanie first   10", KEY_D, 1.12, 0.8], ["MARKED AS RESOLVED", "Air down + F: a sitting drop, both shoes first   11", KEY_S, 0.2, 3.2]]:
		await shot(a, b, row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(85)
	await shot(a, b, -1.12, "OUT OF OFFICE", "Air back + F: chest down, both shoes out behind him like a mule   11", 0.7); await hit(KEY_A, 14); await ticks(70)
	await place(a, b, 6.0, 1); say("ESCALATE", "Air up + F: a straight line, both palms shoved overhead   9"); b.set_physics_process(false)
	a.global_position = Vector3(0, 3.0, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.5, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 26:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 1.5, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	b.set_physics_process(true); await ticks(70)
	# ---- his own specials, grey and then green ----
	tall = 3.9
	await shot(a, b, 3.0, "SEND LOGS", "G, dot grey: a clipboard. They stop to find logs for 0.7 seconds   4"); await special_key(0); await ticks(120)
	await shot(a, b, 3.0, "SEND LOGS", "G, dot green: the same clipboard, and they look for 1.6 seconds. The dot is grey again   4"); await green(); await special_key(0); await ticks(165)
	await shot(a, b, 3.0, "SEND LOGS, THEN THE THREAD", "Green clipboard, walk in, side + F: someone finding logs can be taken by the collar   4 + 10"); await green(); await special_key(0); await ticks(24)
	key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 1.35: break
	key(KEY_D, false); await ticks(8); await hit(KEY_D); await ticks(140)
	tall = 3.6
	await shot(a, b, 3.0, "WHAT VERSION ARE YOU ON?", "Side + G, dot grey: he slides in feet first and trips them   7"); await special_key(KEY_D); await ticks(90)
	await shot(a, b, 4.6, "WHAT VERSION ARE YOU ON?", "Side + G, dot green: the slide goes half as far again   7"); await green(); await special_key(KEY_D); await ticks(100)
	tall = 6.4
	await shot(a, b, 1.12, "PINGED ON MY DAY OFF", "Up + G, dot grey: a notification hauls him up by the scruff. His recovery, once per airtime   6"); await special_key(KEY_W); await ticks(125)
	await shot(a, b, 4.0, "PINGED ON MY DAY OFF", "Up + G, dot green, from the ground: half as high again"); await green(); await special_key(KEY_W); await ticks(140)
	tall = 3.6
	await shot(a, b, 2.6, "WORKS ON MY MACHINE", "Down + G while moving: only a shrug. No window, and the punch lands on him")
	key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 1.5: break
	await shrug_under_attack(0); key(KEY_D, false); await ticks(95)
	await shot(a, b, 1.12, "WORKS ON MY MACHINE", "Down + G standing still, dot grey: the same punch is stopped and handed back   6 at least"); await shrug_under_attack(2); await ticks(100)
	await shot(a, b, 1.12, "WORKS ON MY MACHINE", "Down + G standing still, dot green: handed back 1.6 times as hard   10 at least"); await green(); await shrug_under_attack(2); await ticks(110)
	# ---- the toss on other bodies ----
	await against("ggb"); await toss("The same grab on GGB   10")
	await against("bobo"); await toss("The same grab on Hermes Crab   10")
	await toss("And from the other side   10", -1)
	await against("teknium")
	# ---- the rest ----
	close = true; tall = 6.4; tally.hide()      # his line is drawn well above his head
	await shot(me, foe, 3.0, "TAUNT", "E"); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(185)
	tall = 3.6; tally.show()
	await shot(me, foe, 4.0, "A LIGHT HIT", "Staged hit, 3 damage: head and chest rock back, hands thrown up. The dot goes grey")
	await green()
	me.hit_source = foe; me.receive_contact_hit(3.0, Vector3(-1, 0.2, 0), 1.0, me.global_position + Vector3(0, 1.0, 0), "body"); await ticks(80)
	tall = 6.0
	await shot(me, foe, 4.0, "LAUNCHED", "Staged: set to 65%, then a 15-damage hit. He goes over backwards with everything waving")
	load("res://scripts/launch_tumble.gd").REEL_CHANCE = 0.0      # the tumble, not the stagger that sometimes replaces it
	me.damage_percent = 65.0
	me.hit_source = foe; me.receive_contact_hit(15.0, Vector3(-0.25, 1, 0), 5.5, me.global_position + Vector3(0, 1.0, 0), "body"); await ticks(170)
	tall = 5.2
	await shot(me, foe, 4.0, "JUMP, THEN THE MID-AIR JUMP", "W, W: the second is a hop up a step, knees up and arms thrown forward")
	key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(22)
	key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(110)
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("SHOWCASE_DONE"); quit()
