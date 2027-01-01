extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/gottz/showcase.gd
# GottZ, version 2 (the Street Rider body). Three parts, all through real keys:
#   1. the costume picker on the select screen (V and C)
#   2. his whole kit on the Street Rider, captioned, with both damage counts on screen
#   3. three moves on both costumes back to back: the Street Rider is player 1, the earlier outfit is player 2
const AMBER := Color("ffb028")
const PINK := Color("ff4f9d")
var tally: Label
var me
var foe
var seen := Vector2.ZERO
var lift := 0.0          # the taunt is framed higher, so his line is in the picture
var names := ["GottZ", "Opponent"]
var looks := ["01", ""]   # costume of each side in the next match ("" = that fighter's default)
var duo := false          # part 3: keep both fighters in the picture
func stamp() -> float: return Engine.get_process_frames() / 60.0
func count() -> void:
	if not (is_instance_valid(me) and is_instance_valid(foe)): return
	tally.text = "%s %d%%      %s %d%%" % [names[0], int(round(me.damage_percent)), names[1], int(round(foe.damage_percent))]
	var now := Vector2(me.damage_percent, foe.damage_percent)
	if now.x > seen.x or now.y > seen.y: print("HIT %.2f | %s | %s %.1f | %s %.1f" % [stamp(), title.text, names[0], now.x, names[1], now.y])
	seen = now
	if lift > 0.0 and is_instance_valid(cam):
		cam.size = 3.9; cam.global_position.y += lift
	if duo and is_instance_valid(cam):
		var mid: Vector3 = (me.global_position + foe.global_position) * 0.5
		cam.size = 3.0; cam.global_position = Vector3(mid.x, 1.15, 12)
func say(a: String, b := "") -> void:
	super(a, b); print("CUE %.2f | %s | %s" % [stamp(), a, b])
# The shared launch(), with a costume for each side.
func launch(who: String, rival: String, kind := "human") -> void:
	var config = load("res://scripts/match_config.gd")
	if arena: arena.free()
	arena = load("res://scenes/main.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	var slots = config.default_slots()
	slots[0].character = who; slots[0].kind = kind
	slots[1].character = rival; slots[1].kind = "human"
	slots[2].kind = "empty"; slots[3].kind = "empty"
	for i in 2: slots[i].costume = looks[i] if looks[i] != "" else config.default_costume(slots[i].character)
	if not arena.start_match(slots, false): push_error("no match"); quit(1); return
	arena._cancel_ready()
	await ticks(8)
	for f in arena.fighters: f.controls_enabled = true
func clear_screen() -> void:
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	for tag in arena.find_children("*", "Label3D", true, false): tag.hide()      # the P1 / P2 name tags
func brace() -> void:
	key(KEY_S, true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(KEY_S, false)
# Player 2's keys (arrows, comma = attack, full stop = special).
func brace2() -> void:
	key(KEY_DOWN, true); key(KEY_PERIOD, true); await ticks(3); key(KEY_PERIOD, false); key(KEY_DOWN, false)
# The opponent's own F, timed so it lands inside the Brace.
func soak(times: int) -> void:
	for i in times:
		foe.basic_attack(Vector2.ZERO, false); await ticks(2)
		await brace(); await ticks(52)

# ---------------- 1. the select screen ----------------
func select_screen() -> void:
	arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
	var layer := CanvasLayer.new(); layer.layer = 90; root.add_child(layer)
	# one caption line on a dark strip, in the gap between the fighter cards and the player panels
	var strip := ColorRect.new(); strip.color = Color(0, 0, 0, 0.8); strip.position = Vector2(190, 286); strip.size = Vector2(900, 36); layer.add_child(strip)
	var head := label(22, 287, AMBER); layer.add_child(head)
	arena.show_setup(); arena.setup.return_to_fighters(); arena.setup.activate_slot(0)
	await ticks(20)
	arena.setup.tiles["gottz"].pressed.emit()       # staged: his card is picked by the script
	head.text = "GottZ has two costumes.   01 Street Rider is the default"; print("CUE %.2f | select | 01" % stamp())
	await ticks(150)
	for step in [[KEY_V, "V: next costume", "02 Padded Jacket, the earlier design"], [KEY_C, "C: previous costume", "01 Street Rider"], [KEY_V, "V: next costume", "02 Padded Jacket"], [KEY_C, "C: previous costume", "01 Street Rider"]]:
		key(step[0], true); await ticks(3); key(step[0], false)
		head.text = "%s   >   %s" % [step[1], step[2]]
		print("CUE %.2f | select | %s | picker shows %s" % [stamp(), step[2], arena.setup.rows[0].costume.get_item_text(arena.setup.rows[0].costume.selected)])
		await ticks(110)
	layer.queue_free()

func run() -> void:
	await select_screen()
	# ---------------- 2. the kit on the Street Rider ----------------
	var pair = await film("gottz")
	var a = pair[0]; var b = pair[1]; me = a; foe = b
	title.add_theme_color_override("font_color", AMBER)
	tally = label(22, 18, Color.WHITE); title.get_parent().add_child(tally); process_frame.connect(count)
	clear_screen()
	await shot(a, b, 3.0, "GOTTZ: STREET RIDER", "His new default body. Same kit: one hand stays at his jacket pocket until a move needs it"); close = true; await ticks(150)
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
	await shot(a, b, 1.12, "SWAT / FOREARM / DOME", "F, F, F: a backhand, a forearm, then his helmet   5 + 5 + 9")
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
	await place(a, b, 6.0, 1); say("HEADER", "Air up + F: the helmet again   9"); b.set_physics_process(false)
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
	close = true
	await shot(a, b, 1.2, "HAYMAKER", "G, held: the visor flashes when it is full   18"); await special_key(0, 62); await ticks(85)
	close = false
	await shot(a, b, 2.4, "SHOULDER CHECK", "Side + G: the jacket takes one hit on the way in   9"); await special_key(KEY_D); await ticks(75)
	await shot(a, b, 1.12, "RISING KNEE", "Up + G, his recovery   3 + 3 + 7"); await special_key(KEY_W); await ticks(95)
	close = true
	await shot(a, b, 1.12, "BRACE", "Down + G: the visor pulses, the jacket takes the hit. Half damage, he does not move, one X lights")
	await soak(1); await ticks(50)
	await shot(a, b, 1.12, "BRACE", "Three hits taken, three X stored: the visor burns brighter for each")
	await soak(3); print("MARKS ", a.marks)
	close = false
	say("HAYMAKER", "G, tapped, with three X: every X adds 4   10 + 12 = 22"); await ticks(40)
	await special_key(0); await ticks(95)
	close = true
	await shot(a, b, 1.12, "BRACE", "Three more")
	await soak(3); print("MARKS ", a.marks)
	say("HAYMAKER", "G, held, with three X   18 + 12 = 30"); await ticks(30)
	await special_key(0, 62); await ticks(120)
	# taking a light hit, being launched, two jumps
	close = false
	await shot(a, b, 1.12, "TAKING A HIT", "The opponent's F"); key(KEY_COMMA, true); await ticks(3); key(KEY_COMMA, false); await ticks(70)
	await shot(a, b, 1.12, "LAUNCHED", "At 90%: he sprawls, he does not tuck (staged hit)"); a.damage_percent = 90.0; a.hit_source = b
	a.receive_contact_hit(15.0, Vector3(-0.35, 1, 0), 5.5, a.global_position + Vector3(0, 1.0, 0), "body"); await ticks(150)
	await shot(a, b, 5.0, "JUMP, THEN JUMP AGAIN", "Space, Space"); key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(22)
	key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(100)
	close = true
	lift = 0.95; tally.hide(); title.position.x = -400; note.position.x = -400     # caption beside him, not over his legs
	await shot(a, b, 3.0, "TAUNT", "E"); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(185)
	# ---------------- 3. both costumes, back to back ----------------
	lift = 0.0; close = false; title.position.x = 0; note.position.x = 0; tally.show(); seen = Vector2.ZERO
	looks = ["01", "02"]; names = ["Street Rider (P1)", "Padded Jacket (P2)"]
	me = null; foe = null
	await launch("gottz", "gottz")
	a = arena.fighters[0]; b = arena.fighters[1]; me = a; foe = b; duo = true
	clear_screen()
	await shot(a, b, 1.3, "TWO COSTUMES, ONE KIT", "Costume 01 Street Rider (left) and costume 02 Padded Jacket (right): same reach, timing and damage"); await ticks(170)
	await shot(a, b, 1.12, "STIFF ARM: STREET RIDER", "Side + F   11"); await hit(KEY_D); await ticks(75)
	title.add_theme_color_override("font_color", PINK)
	await shot(a, b, 1.12, "STIFF ARM: PADDED JACKET", "Side + F   11"); key(KEY_LEFT, true); key(KEY_COMMA, true); await ticks(3); key(KEY_COMMA, false); key(KEY_LEFT, false); await ticks(75)
	title.add_theme_color_override("font_color", AMBER)
	await shot(a, b, 1.12, "BRACE: STREET RIDER", "Three hits taken: the visor pulses, three amber X")
	for i in 3:
		key(KEY_COMMA, true); await ticks(2); key(KEY_COMMA, false)
		await brace(); await ticks(52)
	print("MARKS P1 ", a.marks); await ticks(20)
	say("HAYMAKER: STREET RIDER", "G, held, with three X: the visor flashes   18 + 12 = 30"); await ticks(28)
	await special_key(0, 62); await ticks(130)
	title.add_theme_color_override("font_color", PINK)
	await shot(a, b, 1.12, "BRACE: PADDED JACKET", "Three hits taken: the magenta piping pulses, three magenta X")
	for i in 3:
		key(KEY_F, true); await ticks(2); key(KEY_F, false)
		await brace2(); await ticks(52)
	print("MARKS P2 ", b.marks); await ticks(20)
	say("HAYMAKER: PADDED JACKET", "G, held, with three X: the piping flashes   18 + 12 = 30"); await ticks(28)
	key(KEY_PERIOD, true); await ticks(62); key(KEY_PERIOD, false); await ticks(150)
	print("SHOWCASE_DONE"); quit()
