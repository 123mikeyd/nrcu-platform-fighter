extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/don_v2/showcase.gd
# New Don Piedro's whole kit through real keys in real matches, captioned, with both damage counts on screen.
# Staged (not key presses): where the fighters stand at the start of each shot, the opponent held overhead for
# Press, and the two hits he takes at the end (the same two the reaction strip uses).
var tally: Label
var me
var foe
var seen := Vector2.ZERO
var tall := 4.2          # picture height in metres: his bar sits 2.6 m up and a full Spirit Bomb reaches 4 m
var rise := 0.75         # how much of his height above the floor the camera follows
var fresh := 0           # frames left in which a new match's HUD is still being hidden
var shown                # the match the camera last saw
func stamp() -> float: return Engine.get_process_frames() / 60.0
func count() -> void:
	if not (is_instance_valid(me) and is_instance_valid(foe)): return
	tally.text = "Don %d%%      Opponent %d%%      POWER LEVEL %d%%" % [int(round(me.damage_percent)), int(round(foe.damage_percent)), int(round(me.ki * 100.0))]
	var now := Vector2(me.damage_percent, foe.damage_percent)
	if now.x > seen.x or now.y > seen.y: print("HIT %.2f | %s | Don %.1f | opponent %.1f | bar %.2f" % [stamp(), title.text, now.x, now.y, me.ki])
	seen = now
func say(a: String, b := "") -> void:
	super(a, b); print("CUE %.2f | %s | %s" % [stamp(), a, b])
# The floor stays four fifths of the way down the picture, so the captions sit under his boots.
func follow() -> void:
	if not is_instance_valid(cam) or not is_instance_valid(arena): return
	if arena != shown: shown = arena; fresh = 45
	if fresh > 0:      # a new match draws its HUD and name tags for a moment before anything can hide them
		fresh -= 1
		for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
		for c in arena.find_children("*", "Control", true, false): c.hide()
		for tag in arena.find_children("*", "Label3D", true, false): tag.hide()
	if arena.fighters.size() < 2: return
	var a: Vector3 = arena.fighters[0].global_position; var b: Vector3 = arena.fighters[1].global_position
	var gap := clampf(absf(a.x - b.x), 0.0, 6.0)
	cam.size = lerpf(cam.size, tall + (0.0 if close else gap * 0.35), 0.10)
	var x: float = a.x + arena.fighters[0].velocity.x * 0.05 if close else clampf((a.x + b.x) * 0.5, a.x - 2.2, a.x + 2.2)
	var want := Vector3(x, cam.size * 0.30 + a.y * rise, 0)
	focus = focus.lerp(want, 0.22) if focus.distance_to(want) < 4.0 else want
	cam.global_position = focus + Vector3(0, 0, 12); cam.current = true
func tidy() -> void:
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	for tag in arena.find_children("*", "Label3D", true, false): tag.hide()      # the P1 / P2 name tags
	me = arena.fighters[0]; foe = arena.fighters[1]; seen = Vector2.ZERO
func against(id: String) -> void:      # a fresh match against someone else
	me = null; foe = null
	await launch("don_v2", id)
	tidy()
func power_up(held: int) -> void:      # hold down + G
	key(KEY_S, true); key(KEY_G, true); await ticks(held); key(KEY_G, false); key(KEY_S, false)
func jump_then(press: Callable) -> void:      # a real jump, and the press near the top of it
	key(KEY_W, true); await ticks(3); key(KEY_W, false)
	for i in 40:
		await ticks(1)
		if me.velocity.y < 2.5: break
	await press.call()
func rko(gap: float, text: String, face := 1) -> void:
	await shot(me, foe, gap, "RKO", text, 0.0, face); await special_key(fwd(face)); await ticks(125)
func run() -> void:
	var pair = await film("don_v2")
	var a = pair[0]; var b = pair[1]
	title.add_theme_color_override("font_color", Color("6fdcff"))
	title.position.y = 600; note.position.y = 656
	tally = label(22, 18, Color.WHITE); title.get_parent().add_child(tally); process_frame.connect(count)
	tidy()
	await shot(a, b, 3.0, "NEW DON PIEDRO", "A wrestler with one ki bar. His chop hand stays cocked at his chest"); close = true; await ticks(140)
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
	await shot(a, b, 1.12, "CHEST CHOPS", "F, held: the chops keep coming and the fifth is the big one   3 + 3 + 3 + 3 + 6. Each one that lands feeds the bar")
	key(KEY_F, true); await ticks(96); key(KEY_F, false); await ticks(70)
	await shot(a, b, 1.12, "CHEST CHOPS", "F, tapped: one chop, and he is free again at once   3"); await hit(0, 2); await ticks(60)
	await shot(a, b, 1.9, "KI PALM", "Side + F: his long poke. A pop of ki at the palm shoves them away   9"); await hit(KEY_D); await ticks(75)
	await shot(a, b, 1.12, "HEADBUTT", "Up + F: a short hop, the top of his head first. It launches   10"); await hit(KEY_W); await ticks(85)
	close = true
	await shot(a, b, 5.0, "CROUCH", "Hold down: a sumo squat"); key(KEY_S, true); await ticks(100); key(KEY_S, false); await ticks(30)
	close = false
	await shot(a, b, 1.12, "BEAR TRAP", "Down + F: both paws clap shut at the ankles, and he stays down   7")
	key(KEY_S, true); await ticks(26)
	for i in 2:
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(44)
	await ticks(16); key(KEY_S, false); await ticks(30)
	await shot(a, b, 5.0, "LARIAT", "Running + F: arms out, the whole bear goes round once and hits both sides   10"); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.0: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(60)
	for row in [["BURST", "Air F: curled up, then thrown open with ki all round him   8", 0, 1.12, 1.0], ["DOUBLE AXE HANDLE", "Air side + F: both fists down like an axe. It spikes   11", KEY_D, 1.12, 0.8], ["DIVING ELBOW", "Air down + F: he drops on them elbow first, then has to get up   11", KEY_S, 0.2, 3.2]]:
		await shot(a, b, row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(85)
	await shot(a, b, -1.12, "HIP ATTACK", "Air back + F: he throws himself backward, seat first   11", 0.7); await hit(KEY_A, 14); await ticks(70)
	await place(a, b, 6.0, 1); say("PRESS", "Air up + F: both palms shoved overhead   9"); b.set_physics_process(false)
	a.global_position = Vector3(0, 3.0, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 5.2, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 26:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 2.2, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	print("PRESS ", a.last_move, " dmg ", b.damage_percent)
	b.set_physics_process(true); await ticks(70)
	# ---- POWER LEVEL ----
	await shot(a, b, 2.8, "SPIRIT BOMB", "G on the ground, empty bar: small and quick   6"); await special_key(0); await ticks(95)
	await shot(a, b, 2.8, "POWER UP", "Hold down + G: the bar and his eyepiece fill in 2.2 seconds. He is wide open, and any hit stops it")
	await power_up(150); await ticks(45)
	tall = 5.2
	say("SPIRIT BOMB", "G on the ground, full bar: the big one. Firing empties the bar, hit or miss   20")
	await ticks(45); await special_key(0); await ticks(120)
	tall = 7.0; rise = 0.35      # far enough back to see the beam land
	await shot(a, b, 5.4, "FINAL FLASH", "G in the air, empty bar: thin, but it still reaches the floor from a jump   7")
	await jump_then(func(): await special_key(0)); await ticks(100)
	await shot(a, b, 5.4, "POWER UP", "Half a bar this time"); await power_up(75); await ticks(40)
	say("FINAL FLASH", "G in the air, half a bar   13.5"); await ticks(30)
	await jump_then(func(): await special_key(0)); await ticks(100)
	await shot(a, b, 5.4, "POWER UP", "And all of it"); await power_up(150); await ticks(40)
	say("FINAL FLASH", "G in the air, full bar   20"); await ticks(30)
	await jump_then(func(): await special_key(0)); await ticks(120)
	tall = 5.2; rise = 0.75
	await shot(a, b, 1.12, "BLAST OFF", "Up + G: his recovery, once per airtime. It takes a close opponent up with him   6"); await special_key(KEY_W); await ticks(120)
	tall = 4.2
	# ---- the RKO ----
	await rko(1.6, "Side + G: he leaps, hooks the head and drops them on the mat. One version, for everyone   14")
	await shot(a, b, 2.3, "RKO", "Started in the air: he comes down on them   14")
	await jump_then(func(): await special_key(KEY_D)); await ticks(125)
	await shot(a, b, 6.0, "RKO", "A miss: he lands on his back and is up again a second after the press"); await special_key(KEY_D); await ticks(110)
	await against("ggb"); await rko(1.6, "The same move on GGB   14")
	await against("bobo"); await rko(1.6, "The same move on Hermes Crab   14")
	await rko(1.6, "And from the other side   14", -1)
	await against("teknium")
	# ---- the rest ----
	close = true; tall = 5.8; tally.hide()      # his line is drawn 3.4 m up
	await shot(me, foe, 3.0, "TAUNT", "E"); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(185)
	tall = 4.2; tally.show()
	await shot(me, foe, 4.0, "A LIGHT HIT", "Staged hit, 3 damage: head and chest snap back")
	me.hit_source = foe; me.receive_contact_hit(3.0, Vector3(-1, 0.2, 0), 1.0, me.global_position + Vector3(0, 1.0, 0), "body"); await ticks(80)
	tall = 5.6
	await shot(me, foe, 4.0, "LAUNCHED", "Staged hit, 15 damage: he goes over in the air, spread out")
	me.hit_source = foe; me.receive_contact_hit(15.0, Vector3(-0.25, 1, 0), 5.5, me.global_position + Vector3(0, 1.0, 0), "body"); await ticks(150)
	await shot(me, foe, 4.0, "JUMP, THEN THE MID-AIR JUMP", "W, W: the second is a small Blast Off, both boots driven down")
	key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(22)
	key(KEY_W, true); await ticks(3); key(KEY_W, false); await ticks(110)
	print("SHOWCASE_DONE"); quit()
