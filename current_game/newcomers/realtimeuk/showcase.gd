extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/realtimeuk/showcase.gd
# RealtimeUK through the kit he shares with Fleety: real key presses in real matches, close camera, HUD hidden.
# Staged: a passive Teknium, positions and damage reset behind the navy cuts, air moves started from a set
# height with Teknium held in the air where the move reaches, and Teknium's one attack (for the counter) pressed
# by this script on his own key.
var curtain: ColorRect
var cut := false
var both := false       # frame the two men side by side
var lift := 0.0         # raise the picture (taunt line, recovery)

func place(a, b, gap: float, face: int, height := 0.0) -> void:
	curtain.show()
	await super(a, b, gap, face, height)
	cut = true
	curtain.hide()

func follow() -> void:
	if not is_instance_valid(cam) or arena == null or arena.fighters.size() < 2: return
	var a: Vector3 = arena.fighters[0].global_position
	var b: Vector3 = arena.fighters[1].global_position
	var gap := minf(absf(a.x - b.x), 5.0)
	var height := maxf(wide + gap * 0.29, absf(a.y - b.y) + 2.65)
	var center := Vector3(lerpf(a.x, b.x, 0.43), maxf(0.77, (a.y + b.y) * 0.5 + 0.78) + lift, 0)
	if close:
		height = wide
		center = Vector3(a.x + arena.fighters[0].velocity.x * 0.055, 0.79 + lift + maxf(0.0, a.y - 0.6) * 0.8, 0)
	if both:
		height = wide
		center = Vector3((a.x + b.x) * 0.5, 0.95 + maxf(0.0, maxf(a.y, b.y) - 0.5) * 0.6, 0)
	focus = center if cut or focus.distance_to(center) > 2.8 else focus.lerp(center, 0.28)
	cam.size = height if cut or height > cam.size else lerpf(cam.size, height, 0.15)
	cam.global_position = focus + Vector3.BACK * 12
	cam.current = true
	cut = false

var stills := 0
func still() -> void:        # FILM_SHOTS=<folder>: keep a frame of each shot, to check the framing without filming
	var dir := OS.get_environment("FILM_SHOTS")
	if dir == "": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/film_%02d.png" % [dir, stills]); stills += 1

func score(b) -> void:
	print("HIT ", title.text, " ", b.damage_percent)
	note.text += "     /     %d damage" % roundi(b.damage_percent)
	await still()
	await ticks(50)

func tidy() -> void:
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	for fighter in arena.fighters:
		var tag = fighter.get_node_or_null("PlayerLabel")
		if tag: tag.text = ""; tag.hide()

# One input on one or both men at once: P1 on W A S D + F G, P2 on the arrows + comma and full stop.
func press(dir: String, button: String, two := false) -> void:
	var p1 := {"": 0, "D": KEY_D, "A": KEY_A, "W": KEY_W, "S": KEY_S, "F": KEY_F, "G": KEY_G}
	var p2 := {"": 0, "D": KEY_RIGHT, "A": KEY_LEFT, "W": KEY_UP, "S": KEY_DOWN, "F": KEY_COMMA, "G": KEY_PERIOD}
	var sets := [p1, p2] if two else [p1]
	for s in sets:
		if s[dir]: key(s[dir], true)
	for s in sets: key(s[button], true)
	await ticks(3)
	for s in sets:
		key(s[button], false)
		if s[dir]: key(s[dir], false)

# The Last Cent, earned the real way: he runs. Then, behind a cut, the opponent is brought to him.
func earn_cent(a, b, gap: float) -> void:
	await place(a, b, 7.0, 1); b.global_position.x = 9.0
	say("THE LAST CENT", "Run for half a second and the gold coin appears by his shoulder"); await ticks(20)
	key(KEY_D, true)
	for i in 80:
		await ticks(1)
		if a.last_cent: break
	key(KEY_D, false); await ticks(45)
	curtain.show()
	b.reset_fighter(Vector3(a.global_position.x + 5.0 * signf(gap), 0, 0), true); await ticks(10)
	b.position.x = a.position.x + gap; a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO; a.facing = 1; b.facing = -1 if gap > 0 else 1
	await ticks(2); cut = true; curtain.hide()

func run() -> void:
	var pair := await film("realtimeuk")
	var a = pair[0]; var b = pair[1]
	tidy()
	var band := ColorRect.new()
	band.position = Vector2(0, 585); band.size = Vector2(1280, 135)
	band.color = Color("0a142bf5")
	title.get_parent().add_child(band); band.move_to_front(); title.move_to_front(); note.move_to_front()
	title.position.y = 595; note.position.y = 653
	curtain = ColorRect.new(); curtain.size = Vector2(1280, 720); curtain.color = Color("0a142b")
	title.get_parent().add_child(curtain)
	title.add_theme_color_override("font_color", Color("9fc4ff"))
	close = true; wide = 2.77
	await place(a, b, 6.0, 1); b.global_position.x = 9.0
	say("REALTIMEUK", "A British man in a blazer. He plays Fleety's kit, on his own body, with his hands behind his back.")
	await ticks(100); await still(); await ticks(50)
	for row in [["RUN", "Hold a direction    •    Half a second at full speed earns the Last Cent, the gold coin"], ["RUN BACK", "The camera-side hand never leaves the small of his back"]]:
		var leg: Key = KEY_D if row[0] == "RUN" else KEY_A
		if row[0] == "RUN":
			await place(a, b, 6.0, 1); b.global_position.x = 9.0; a.global_position.x = -6.5
		say(row[0], row[1]); await ticks(25)
		key(leg, true)
		for i in 110:
			await ticks(1)
			if (leg == KEY_D and a.global_position.x > 4.0) or (leg == KEY_A and a.global_position.x < -4.5): break
		await still(); key(leg, false); await ticks(40)
	close = false; wide = 2.95
	await shot(a, b, 1.05, "BUSINESS CASUAL", "F    •    Elbow")
	await press("", "F"); await ticks(40); await score(b)
	await shot(a, b, 1.05, "BUSINESS CASUAL  >  DOUBLE KICK", "F, F    •    Body, then head, off the same leg")
	await press("", "F"); await ticks(6); await press("", "F"); await ticks(52); await score(b)
	await shot(a, b, 1.05, "BUSINESS CASUAL  >  LOW KICK", "F, then down + F")
	await press("", "F"); await ticks(6); await press("S", "F"); await ticks(44); await score(b)
	await earn_cent(a, b, 1.05)
	say("…  >  SPINNING BACK KICK", "F, F, F    •    The third F spends the Last Cent"); await ticks(28)
	await press("", "F"); await ticks(6); await press("", "F"); await ticks(21); await press("", "F"); await ticks(58); await score(b)
	for row in [["EXECUTIVE DECISION", "Side + F    •    Spinning heel", "D"], ["PROMOTION", "Up + F    •    Rising front kick", "W"], ["BUDGET CUTS", "Down + F    •    Low shin kick", "S"]]:
		await shot(a, b, 1.05, row[0], row[1]); await press(row[2], "F"); await ticks(44); await score(b)
	await shot(a, b, 7.0, "LATE FOR WORK", "Running + F    •    Dropkick")
	key(KEY_D, true)
	for i in 90:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) <= 2.4: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); key(KEY_D, false); await ticks(48); await score(b)
	wide = 3.3
	# His own five air attacks. Both men are set in the air and Teknium is held where the move reaches until it
	# lands; for Queue Jump Teknium stands and he drops on him. (The air-attack film is separate and fuller.)
	for row in [["PARDON ME", "Air F    •    Knees tucked, both elbows wide", "", 0.85, 0.0], ["MIND THE GAP", "Air forward + F    •    One huge stride", "D", 1.5, 0.0], ["AFTER YOU", "Air back + F    •    Sends him past to the other side", "A", -1.1, 0.0],
			["CHANGING OF THE GUARD", "Air up + F    •    A guardsman's high kick", "W", 0.35, 1.4], ["QUEUE JUMP", "Air down + F    •    Lands on his head and hops off", "S", 0.12, -2.25]]:
		var down: bool = row[4] < -1.0
		await shot(a, b, row[3], row[0], row[1], 2.25 if down else 2.4)
		a.velocity = Vector3.ZERO
		var offset := Vector3(row[3], row[4], 0)
		if not down: b.global_position = a.global_position + offset; b.velocity = Vector3.ZERO
		await ticks(1)
		await press(row[2], "F")
		for t in 50:
			if b.damage_percent == 0 and not down: b.global_position = a.global_position + offset; b.velocity = Vector3.ZERO
			await ticks(1)
		await score(b)
	wide = 2.95
	await shot(a, b, 1.0, "LOOSE CHANGE", "G    •    Pats his pockets, then a push kick")
	await press("", "G"); await ticks(40); await score(b)
	await shot(a, b, 3.0, "OVERDRAFT", "Side + G    •    Flying knee")
	await press("D", "G"); await ticks(46); await score(b)
	await earn_cent(a, b, -2.6)
	say("OVERDRAFT, TURNED ROUND", "Side + G, then back + G    •    Spends the Last Cent to reverse the dash"); await ticks(34)
	await press("D", "G"); await ticks(3); await press("A", "G"); await ticks(50); await score(b)
	wide = 4.4
	await shot(a, b, 1.0, "CORPORATE LADDER", "Up + G    •    Recovery, once per airtime. A Last Cent buys a higher climb")
	await press("W", "G"); await ticks(75); await score(b)
	wide = 2.95
	await shot(a, b, 1.1, "INSUFFICIENT FUNDS", "Down + G    •    A shin check. Nothing to check: nothing happens")
	await press("S", "G"); await ticks(8); await still(); await ticks(47)
	await shot(a, b, 1.1, "INSUFFICIENT FUNDS, TIMED", "Down + G as the hit arrives    •    Blocks it, kicks back, earns the Last Cent")
	key(KEY_S, true); key(KEY_G, true); await ticks(2); key(KEY_G, false); key(KEY_S, false)
	key(KEY_COMMA, true); await ticks(2); key(KEY_COMMA, false); await ticks(60); await score(b)
	close = true; wide = 4.8; lift = 0.61      # room for his line above him and his feet above the caption band
	await shot(a, b, 5.0, "TAUNT", "E    •    Checks the time"); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(60); await still(); await ticks(55); await still(); await ticks(60)
	lift = 0.0
	# One kit, two men: the same inputs on the same frame.
	curtain.show(); say("", "")
	await launch("realtimeuk", "fleety")
	a = arena.fighters[0]; b = arena.fighters[1]; tidy()
	close = false; both = true; wide = 3.9
	for row in [["ONE KIT, TWO MEN", "RealtimeUK left, Fleety right    •    The same input on the same frame: F, F", "", "F", 2], ["PROMOTION", "Up + F on both", "W", "F", 1],
			["EXECUTIVE DECISION", "Side + F on both", "D", "F", 1], ["LOOSE CHANGE", "G on both", "", "G", 1], ["CORPORATE LADDER", "Up + G on both", "W", "G", 1]]:
		await place(a, b, 3.6, 1); a.global_position.x = -2.3; b.global_position.x = 1.3; b.facing = 1; await ticks(4)
		say(row[0], row[1]); await ticks(60)
		for i in row[4]:
			await press(row[2], row[3], true); await ticks(6)
		await ticks(14); await still()
		await ticks(81 if row[3] == "G" and row[2] == "W" else 48)
	curtain.show(); say("", "")
	process_frame.disconnect(follow)
	arena.queue_free(); await ticks(4)
	print("SHOWCASE_DONE"); quit()
