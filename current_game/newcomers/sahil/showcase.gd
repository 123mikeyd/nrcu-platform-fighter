extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/sahil/showcase.gd
# v3: adds the lock passage, the same-special passage and a close look at the mecha armour.
var damage: Label
var keys_shown: Label
const TINT := {"": "dfbaff", "ink": "ffffff", "samurai": "ffbe3d", "mecha": "6fe8ff", "chibi": "ff8fd0"}
func say(a:String, b:="") -> void:
	super(a, b)
	print("SHOT ", Engine.get_physics_frames(), " ", a)
func tint(style:String) -> void:
	title.add_theme_color_override("font_color", Color(TINT[style]))
func follow() -> void:
	super()
	if is_instance_valid(cam) and arena.fighters.size() == 2:
		var a = arena.fighters[0]; var b = arena.fighters[1]
		for fighter in [a, b]:
			var marker = fighter.get_node_or_null("PlayerLabel")
			if marker: marker.hide()
		# The caption bar covers the bottom 18% of the picture; keep the floor above it.
		if high > 0.0:        # a fixed tall frame standing on the floor
			cam.size = high
			cam.global_position = Vector3((a.global_position.x + b.global_position.x) * 0.5, high * 0.32 - 0.15, 12)
		elif high < 0.0:      # a tall frame that travels with him
			cam.size = -high
			cam.global_position = Vector3(a.global_position.x, a.global_position.y - 0.15 - high * 0.32, 12)
		elif close: cam.global_position.y = 0.82
		elif a.global_position.y < 0.6: cam.global_position.y = minf(cam.global_position.y, cam.size * 0.32 - 0.12)
	if is_instance_valid(damage) and arena.fighters.size() > 1:
		var amount: float = arena.fighters[1].damage_percent
		damage.text = ("%.2f%%" % amount).replace(".00%", "%") if amount > 0 else ""
var high := 0.0      # a fixed tall frame for air moves
func landed(b, least := 0.01) -> void:
	print("CONTACT ", title.text, " ", b.damage_percent)
	check(b.damage_percent >= least, title.text + " dmg %.1f" % b.damage_percent)
func into(a, style:String) -> void:
	a.set_form(style, false); a.sword_out = style == "samurai"
	tint(style)
func ground(a, b, style:String, gap:float, name:String, text:String, dir:int, wait:=64, least:=0.01) -> void:
	say(name, text); tint(style)
	await place(a, b, gap, 1); into(a, style); await ticks(30)
	await hit(dir); await ticks(wait); landed(b, least)
# Air attacks start from a held height, so the picture can be read before he swings.
func hover(a, at:Vector3, count:=26) -> void:
	for i in count:
		a.position = at; a.velocity = Vector3.ZERO
		await ticks(1)
func air(a, b, style:String, gap:float, height:float, name:String, text:String, dir:int, least:=0.01, frame:=0.0, hold:=3) -> void:
	say(name, text); tint(style)
	high = frame
	await place(a, b, gap, 1, height); into(a, style)
	await hover(a, Vector3(-gap, height, 0))
	await hit(dir, hold); await ticks(70); landed(b, least)
	high = 0.0
func running(a, b, style:String, name:String, text:String, least:=0.01) -> void:
	say(name, text); tint(style)
	await place(a, b, 5.0, 1); into(a, style); await ticks(20); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.0: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(50); landed(b, least)
func overhead(a, b, style:String, rise:float, name:String, text:String, base:=3.0) -> void:
	say(name, text); tint(style)
	high = -(rise + 2.1) / 0.82
	await place(a, b, 6.0, 1); into(a, style); b.set_physics_process(false)
	b.global_position = Vector3(0.1, base + rise, 0)
	await hover(a, Vector3(0, base, 0))
	key(KEY_W, true); key(KEY_F, true)
	for i in 24:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, rise, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	b.set_physics_process(true); await ticks(60); landed(b)
	high = 0.0

func run() -> void:
	var pair := await film("sahil")
	var a = pair[0]; var b = pair[1]
	var bar := ColorRect.new(); bar.color = Color(.035, .026, .07, .84)
	bar.position = Vector2(0, 592); bar.size = Vector2(1280, 128)
	title.get_parent().add_child(bar); title.get_parent().move_child(bar, 0)
	title.position.y = 598; note.position.y = 654
	damage = label(32, 28, Color("fff4b3")); title.get_parent().add_child(damage)
	wide = 2.9
	# ============ the four changes ============
	tint("")
	say("SAHIL  /  MULTIVERSE", "Each special redraws his whole body in one of his art styles for 4.5 seconds"); await place(a, b, 2.8, 1); await ticks(110)
	# --- ink ---
	tint("ink")
	say("G    INK STROKE", "He becomes an ink sketch and slashes a brush stroke that travels"); await place(a, b, 2.8, 1); await ticks(40)
	await special_key(0); await ticks(80); landed(b)
	say("INK  /  STROKES HANG IN THE AIR", "While ink, each F strike leaves its stroke behind. It hits whoever walks in."); await place(a, b, 2.9, 1); into(a, "ink"); await ticks(30)
	await hit(KEY_D); await ticks(34)
	key(KEY_LEFT, true); await ticks(22); key(KEY_LEFT, false); await ticks(50); landed(b)
	say("INK  /  THE COST", "Paper thin: he takes 15% more knockback. A hit also knocks 1 s off any style."); await ticks(110)
	# --- samurai ---
	tint("samurai")
	say("SIDE + G    SAMURAI DRAW", "Armour on, katana drawn from the hip, and a dash cut straight through"); await place(a, b, 2.3, 1); await ticks(50)
	await special_key(KEY_D); await ticks(95); landed(b)
	say("SIDE + G AGAIN", "Already a samurai: it still cuts, but the bar is not refilled")
	var bar_before: float = a.form_left; var hurt_before: float = b.damage_percent
	await ticks(30); await special_key(KEY_A); await ticks(90)
	check(a.form == "samurai" and a.form_left < bar_before - 1.0 and b.damage_percent > hurt_before + 8.9, "second draw cut for %.1f and the bar kept draining: %.2f from %.2f" % [b.damage_percent - hurt_before, a.form_left, bar_before])
	await ground(a, b, "samurai", 2.4, "SAMURAI  /  KESA", "F is now a sword cut: reaches 3.0 m instead of 2.0, with three times the wind-up. 10% slower on foot.", 0, 80, 11.9)
	# --- mecha ---
	tint("mecha")
	wide = 3.7
	say("UP + G    MECHA BOOST", "Hard armour locks on and the jet pods fire: the recovery, once per airtime"); await place(a, b, 1.12, 1); await ticks(50)
	await special_key(KEY_W); await ticks(110); landed(b)
	wide = 2.9
	close = true
	say("MECHA  /  ARMOUR", "Chest, collar, shoulders, gauntlets, shins and boots. Jet pods on his back: flame only in the boost."); await place(a, b, 6.0, 1); into(a, "mecha"); b.global_position.x = 7.6; a.global_position.x = -1.5; await ticks(50)
	key(KEY_D, true); await ticks(50); key(KEY_D, false); await ticks(30)
	key(KEY_A, true); await ticks(50); key(KEY_A, false); await ticks(40)
	close = false
	say("MECHA  /  PLATING", "One light hit bounces off (the diamond). F hits 30% harder."); await place(a, b, 1.3, 1); into(a, "mecha"); await ticks(40)
	b.facing = -1.0
	key(KEY_COMMA, true); await ticks(3); key(KEY_COMMA, false); await ticks(8)
	await hit(0); await ticks(70); landed(b, 12.9)
	check(a.damage_percent > 0 and not a.plating, "Teknium's jab landed on the plating: %.1f" % a.damage_percent)
	say("MECHA  /  THE COST", "Heavy: 28% slower on foot, and he drops like armour once he has landed from the boost"); key(KEY_A, true); await ticks(60); key(KEY_A, false); await ticks(40)
	# --- chibi ---
	tint("chibi")
	wide = 2.5
	say("DOWN + G    CHIBI POP", "He pops into a chibi: about half height, big head, quick"); await place(a, b, 1.12, 1); await ticks(50)
	await special_key(KEY_S); await ticks(70); landed(b)
	say("CHIBI  /  SMALL TARGET", "Teknium's punch goes over his head"); await place(a, b, 1.25, 1); into(a, "chibi"); await ticks(40)
	b.facing = -1.0
	key(KEY_COMMA, true); await ticks(3); key(KEY_COMMA, false); await ticks(50)
	check(a.damage_percent == 0, "Teknium's jab missed the chibi: %.1f" % a.damage_percent)
	say("CHIBI  /  THE COST", "His hits do 4 to 5, and he takes 25% more knockback"); await hit(0); await ticks(60); landed(b)
	say("THE STYLE RUNS OUT", "The bar empties, he pops back to himself")
	wide = 3.5
	for i in 300:
		await ticks(1)
		if a.form == "": break
	# ============ the lock ============
	tint("")
	say("CROSSED OUT FOR 3 SECONDS", "The style that just ended is struck through over his head. Its red bar is the wait."); await ticks(50)
	check(a.locks.has("chibi") and a.lock_chips.chibi.node.visible, "chibi chip is up")
	var before_sketch: float = b.damage_percent
	say("DOWN + G WHILE CROSSED OUT", "He can only sketch the move: half damage, and he stays himself")
	await special_key(KEY_S); await ticks(70)
	check(a.form == "" and b.damage_percent > before_sketch + 1.4 and b.damage_percent < before_sketch + 1.6, "sketched pop did %.1f" % (b.damage_percent - before_sketch))
	tint("ink")
	say("ANOTHER STYLE STILL WORKS", "G: ink, with a full bar"); await special_key(0); await ticks(80)
	check(a.form == "ink" and a.form_left > 3.0, "swapped to ink")
	tint("chibi")
	for i in 200:
		if not a.locks.has("chibi"): break
		await ticks(1)
	say("AFTER 3 SECONDS", "The cross-out is gone. Down + G pops him small again, and now ink is crossed out."); await ticks(20)
	await special_key(KEY_S); await ticks(110)
	check(a.form == "chibi" and a.locks.has("ink"), "chibi again, ink locked")
	tint("")
	wide = 3.05
	# ============ himself ============
	close = true
	for row in [["SAHIL   /   RUN", "Hold a direction", false], ["SPRINT", "Double-tap and hold", true]]:
		say(row[0], row[1]); await place(a, b, 6.0, 1); b.global_position.x = 7.6; a.global_position.x = -7.0; await ticks(25)
		for leg in [KEY_D, KEY_A]:
			if row[2]: key(leg, true); await ticks(3); key(leg, false); await ticks(3)
			key(leg, true)
			for i in 110:
				await ticks(1)
				if (leg == KEY_D and a.global_position.x > 4.5) or (leg == KEY_A and a.global_position.x < -5.0): break
			key(leg, false); await ticks(22)
	close = false
	say("SIGHT  /  FRAME", "F, F    •    sights along his thumb, then frames the shot"); await place(a, b, 1.12, 1); await ticks(30)
	for i in 2:
		await hit(0, 2); await ticks(9)
	await ticks(60); landed(b, 8.9)
	await ground(a, b, "", 1.12, "CROSS OUT", "Side + F    •    two strokes through a bad drawing", KEY_D, 70, 9.9)
	await ground(a, b, "", 1.12, "HIGHLIGHT", "Up + F    •    one upstroke", KEY_W)
	say("HORIZON", "Hold down, then F    •    rules a line along the floor"); await place(a, b, 1.12, 1); into(a, ""); await ticks(20)
	key(KEY_S, true); await ticks(42); await hit(0); await ticks(46); landed(b); key(KEY_S, false); await ticks(20)
	await running(a, b, "", "SMUDGE", "Running + F")
	await air(a, b, "", 1.12, 0.9, "SPREAD", "Air F", 0)
	await air(a, b, "", 1.12, 0.7, "VANISHING POINT", "Air side + F", KEY_D)
	await air(a, b, "", -1.12, 0.7, "BLIND SPOT", "Air back + F", KEY_A, 0.01, 0.0, 14)
	await overhead(a, b, "", 1.7, "ZENITH", "Air up + F")
	await air(a, b, "", 0.12, 2.3, "DROP SHADOW", "Air down + F", KEY_S, 0.01, 5.2)
	# ============ what each style changes ============
	tint("ink"); say("INK  /  SIGHT", "His own attacks, and each one leaves its stroke behind to hit again: 3, then 3"); await place(a, b, 1.12, 1); into(a, "ink"); await ticks(30)
	await hit(0); await ticks(90); landed(b, 5.9)
	await ground(a, b, "samurai", 1.12, "SAMURAI  /  MOONRISE", "Up + F    •    rising cut", KEY_W, 64, 9.9)
	await ground(a, b, "samurai", 1.5, "SAMURAI  /  REAP", "Down + F    •    low sweep of the blade", KEY_S, 64, 8.9)
	await running(a, b, "samurai", "SAMURAI  /  PASSING CUT", "Running + F", 10.9)
	await air(a, b, "samurai", 1.3, 0.75, "SAMURAI  /  CRESCENT", "Air F    •    a full turn with the blade out", 0, 8.9)
	await overhead(a, b, "samurai", 2.0, "SAMURAI  /  HIGH MOON", "Air up + F")
	await air(a, b, "samurai", 0.12, 2.3, "SAMURAI  /  PLUNGE", "Air down + F    •    point first", KEY_S, 12.9, 5.2)
	await ground(a, b, "mecha", 1.12, "MECHA  /  PISTON", "F    •    one rocket-driven punch", 0, 70, 12.9)
	await ground(a, b, "mecha", 1.12, "MECHA  /  QUAKE", "Down + F    •    both fists into the floor, hits both sides", KEY_S, 70, 10.3)
	wide = 2.5
	await ground(a, b, "chibi", 0.95, "CHIBI  /  BONK", "F    •    lunging headbutt", 0, 50, 3.9)
	await ground(a, b, "chibi", 0.95, "CHIBI  /  TANTRUM", "Down + F    •    stamps both feet", KEY_S, 50, 3.9)
	await air(a, b, "chibi", 0.9, 0.5, "CHIBI  /  CANNONBALL", "Air F", 0, 3.9)
	await overhead(a, b, "chibi", 0.55, "CHIBI  /  BOING", "Up + F    •    a hop, head first")
	await air(a, b, "chibi", 0.12, 2.2, "CHIBI  /  BELLY FLOP", "Air down + F    •    bounces off whoever he lands on", KEY_S, 4.9, 4.2)
	wide = 3.05
	# ============ taunt ============
	close = true; tint("")
	await place(a, b, 5, 1); into(a, "")
	say("TAUNT", "E    •    “Pick a universe.”"); await ticks(20); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(170)
	process_frame.disconnect(follow)
	arena.queue_free(); await process_frame; await process_frame
	print("SHOWCASE_DONE checks=%d failures=%d" % [checks, failures]); quit(1 if failures else 0)
