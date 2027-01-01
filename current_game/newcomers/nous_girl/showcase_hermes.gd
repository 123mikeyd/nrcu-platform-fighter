extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/nous_girl/showcase_hermes.gd
# Nous Girl's costume 05, the Hermes armour. Three parts, all through real keys:
#   1. the costume picker on the select screen (V and C)
#   2. her whole kit on the armour body, captioned, with both damage counts on screen
#   3. three moves on both costumes back to back: the armour is player 1, costume 01 is player 2
# Staged by the script and said so in the captions: her card is picked, the opponent is put in place for each move,
# the two hits she takes, the Groove for Drop the Beat, and the opponent held over her head for High Note.
const MINT := Color("7df3ff")
const GOLD := Color("ffd65c")
var tally: Label
var me
var foe
var seen := Vector2.ZERO
var names := ["Hermes Armour", "Opponent"]
var looks := ["05", ""]   # costume of each side in the next match ("" = that fighter's default)
var duo := false          # part 3: keep both fighters in the picture
func stamp() -> float: return Engine.get_process_frames() / 60.0
func count() -> void:
	if not (is_instance_valid(me) and is_instance_valid(foe)): return
	tally.text = "%s %d%%      %s %d%%" % [names[0], int(round(me.damage_percent)), names[1], int(round(foe.damage_percent))]
	var now := Vector2(me.damage_percent, foe.damage_percent)
	if now.x > seen.x or now.y > seen.y: print("HIT %.2f | %s | %s %.1f | %s %.1f" % [stamp(), title.text, names[0], now.x, names[1], now.y])
	seen = now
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
func on_beat(a) -> void:   # wait until a press will be read right on the beat
	for i in 90:
		if fposmod(a.frame_clock + 1.0 / 60.0, float(a.kit.beat.period)) < 0.017: return
		await ticks(1)
func off_beat(a) -> void:
	for i in 90:
		var p := fposmod(a.frame_clock, float(a.kit.beat.period))
		if p > 0.18 and p < 0.24: return
		await ticks(1)
# Put the opponent in place, caption, and let her stand long enough for the staff to be back in her hand.
func stand(a, b, gap: float, name: String, text: String) -> void:
	await shot(a, b, gap, name, text); await ticks(34); await off_beat(a)
# Player 2's keys: arrows, comma = attack, full stop = special.
func hit2(dir: int) -> void:
	if dir: key(dir, true)
	key(KEY_COMMA, true); await ticks(3); key(KEY_COMMA, false)
	if dir: key(dir, false)
func special2(dir: int) -> void:
	if dir: key(dir, true)
	key(KEY_PERIOD, true); await ticks(3); key(KEY_PERIOD, false)
	if dir: key(dir, false)

# ---------------- 1. the select screen ----------------
func select_screen() -> void:
	arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
	var layer := CanvasLayer.new(); layer.layer = 90; root.add_child(layer)
	var strip := ColorRect.new(); strip.color = Color(0, 0, 0, 0.8); strip.position = Vector2(190, 286); strip.size = Vector2(900, 36); layer.add_child(strip)
	var head := label(22, 287, GOLD); layer.add_child(head)
	arena.show_setup(); arena.setup.return_to_fighters(); arena.setup.activate_slot(0)
	await ticks(20)
	arena.setup.tiles["nous_girl"].pressed.emit()       # staged: her card is picked by the script
	head.text = "Nous Girl has five costumes.   01 Midnight Navy is the default"; print("CUE %.2f | select | 01" % stamp())
	await ticks(130)
	for step in [[KEY_V, "V: next costume"], [KEY_V, "V: next costume"], [KEY_V, "V: next costume"], [KEY_V, "V: next costume"], [KEY_C, "C: previous costume"], [KEY_V, "V: next costume"]]:
		key(step[0], true); await ticks(3); key(step[0], false); await ticks(4)
		var box: OptionButton = arena.setup.rows[0].costume
		head.text = "%s   >   %s %s" % [step[1], box.get_selected_metadata(), box.get_item_text(box.selected)]
		print("CUE %.2f | select | picker shows %s %s" % [stamp(), box.get_selected_metadata(), box.get_item_text(box.selected)])
		await ticks(150 if box.get_selected_metadata() == "05" else 62)
	layer.queue_free()

func run() -> void:
	await select_screen()
	# ---------------- 2. the kit on the armour ----------------
	var pair = await film("nous_girl")
	var a = pair[0]; var b = pair[1]; me = a; foe = b
	title.add_theme_color_override("font_color", GOLD)
	tally = label(22, 18, Color.WHITE); title.get_parent().add_child(tally); process_frame.connect(count)
	clear_screen()
	await shot(a, b, 3.0, "NOUS GIRL: HERMES ARMOUR", "Costume 05. The same skeleton and the same kit. The caduceus is in her hand while she stands"); close = true; await ticks(200)
	say("ON THE BEAT", "The light that crossed her headband now crosses the wings of her cap; boot wings and caduceus pulse"); await ticks(170)
	for row in [["RUN", "Hold a direction: the staff is put away the moment she moves", false], ["SPRINT", "Double-tap and hold", true]]:
		await place(a, b, 6.0, 1); say(row[0], row[1]); b.global_position.x = 7.6; a.global_position.x = -7.0; await ticks(60)
		for leg in [KEY_D, KEY_A]:
			if row[2]: key(leg, true); await ticks(3); key(leg, false); await ticks(3)
			key(leg, true)
			for i in 110:
				await ticks(1)
				if (leg == KEY_D and a.global_position.x > 4.5) or (leg == KEY_A and a.global_position.x < -5.0): break
			key(leg, false); await ticks(22)
	say("STOP", "Standing still again: the staff is back in her right hand"); await ticks(100)
	close = false
	await stand(a, b, 1.12, "SNARE / HI-HAT / KICK DRUM", "F, F, F   4 + 4 + 9. Her fist rests at her temple where the headphone was")
	for i in 3:
		await hit(0, 2); await ticks(9)
	await ticks(70)
	for row in [["TURNTABLE", "Side + F   9", KEY_D], ["TREBLE KICK", "Up + F   8", KEY_W], ["BREAKBEAT", "Down + F   6", KEY_S]]:
		await stand(a, b, 1.12, row[0], row[1]); await hit(row[2]); await ticks(70)
	await shot(a, b, 5.0, "CROWD SURF", "Running + F   8"); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.0: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(60)
	for row in [["FEEDBACK", "Air F   3, or 4 on the beat", 0, 1.12, 0.9], ["SIDE B", "Air side + F   8, or 10 on the beat", KEY_D, 1.12, 0.7], ["BASS STOMP", "Air down + F   10, or 13 on the beat", KEY_S, 0.12, 3.0]]:
		await shot(a, b, row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(70)
	await shot(a, b, -1.12, "REWIND", "Air back + F   10, or 13 on the beat", 0.7); await hit(KEY_A, 14); await ticks(65)
	await place(a, b, 6.0, 1); say("HIGH NOTE", "Air up + F   8, or 10 on the beat   (staged: the opponent is held over her head)"); b.set_physics_process(false)
	a.global_position = Vector3(0, 3.0, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.7, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 24:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 1.7, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	b.set_physics_process(true); await ticks(70)
	await stand(a, b, 3.5, "BASS NOTE", "G, off the beat   5"); await special_key(0); await ticks(80)
	await shot(a, b, 3.5, "BASS NOTE", "G, on the beat   8 and a Groove"); await ticks(34); await on_beat(a); await special_key(0); await ticks(90)
	await shot(a, b, 6.0, "BEAT STEP", "Side + G, press G again on the beat to chain")
	for i in 60:
		if fposmod(a.frame_clock, 0.5) > 0.27 and fposmod(a.frame_clock, 0.5) < 0.30: break
		await ticks(1)
	await special_key(KEY_D, 2); await on_beat(a); await special_key(KEY_D, 2); await ticks(80)
	await stand(a, b, 1.12, "VOLUME UP", "Up + G, her recovery   13"); await special_key(KEY_W); await ticks(95)
	await stand(a, b, 1.3, "DROP THE BEAT", "Down + G, no Groove   5"); await special_key(KEY_S); await ticks(80)
	await shot(a, b, 1.3, "DROP THE BEAT", "Down + G, three Groove   20   (staged: the Groove is given by the script)"); a.groove = 3; await ticks(45); await off_beat(a); await special_key(KEY_S); await ticks(115)
	close = true
	await shot(a, b, 5.0, "CROUCH", "Hold down"); await ticks(30); key(KEY_S, true); await ticks(90); key(KEY_S, false); await ticks(70)
	await shot(a, b, 5.0, "JUMP, MID-AIR JUMP", "Space, Space"); await ticks(30)
	key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(22); key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(110)
	await shot(a, b, 5.0, "HIT", "A light hit (staged): she flinches, the staff is gone"); await ticks(34); a.hit_source = b
	a.receive_contact_hit(3.0, Vector3(-1, 0.2, 0), 1.0, a.global_position + Vector3(0, 1.0, 0), "body"); await ticks(100)
	close = false
	await shot(a, b, 5.0, "LAUNCHED", "At 65% (staged hit): she tumbles as on every costume"); await ticks(34); a.hit_source = b; a.damage_percent = 65.0
	a.receive_contact_hit(15.0, Vector3(-0.25, 1, 0), 5.5, a.global_position + Vector3(0, 1.0, 0), "body"); await ticks(170)
	close = true; a.damage_percent = 0.0
	await shot(a, b, 3.0, "TAUNT", "E: she turns to you, staff in hand"); await ticks(34); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(185)
	# ---------------- 3. both costumes, back to back ----------------
	close = false; seen = Vector2.ZERO
	looks = ["05", "01"]; names = ["Hermes Armour (P1)", "Midnight Navy (P2)"]
	me = null; foe = null
	await launch("nous_girl", "nous_girl")
	a = arena.fighters[0]; b = arena.fighters[1]; me = a; foe = b; duo = true
	clear_screen()
	await shot(a, b, 1.3, "TWO COSTUMES, ONE KIT", "Costume 05 Hermes Armour (left) and costume 01 Midnight Navy (right): same reach, timing and damage"); await ticks(170)
	for row in [["TURNTABLE", "Side + F   9", KEY_D, KEY_LEFT], ["TREBLE KICK", "Up + F   8", KEY_W, KEY_UP]]:
		title.add_theme_color_override("font_color", GOLD)
		await stand(a, b, 1.12, row[0] + ": HERMES ARMOUR", row[1]); await hit(row[2]); await ticks(80)
		title.add_theme_color_override("font_color", MINT)
		await shot(a, b, 1.12, row[0] + ": MIDNIGHT NAVY", row[1]); await ticks(34); await off_beat(b); await hit2(row[3]); await ticks(80)
	title.add_theme_color_override("font_color", GOLD)
	await shot(a, b, 1.3, "DROP THE BEAT: HERMES ARMOUR", "Down + G, three Groove   20   (staged: the Groove is given by the script)"); a.groove = 3; await ticks(45); await off_beat(a); await special_key(KEY_S); await ticks(120)
	title.add_theme_color_override("font_color", MINT)
	await shot(a, b, 1.3, "DROP THE BEAT: MIDNIGHT NAVY", "Down + G, three Groove   20   (staged: the Groove is given by the script)"); b.groove = 3; await ticks(45); await off_beat(b); await special2(KEY_DOWN); await ticks(130)
	print("SHOWCASE_DONE"); quit()
