extends "res://newcomers/film_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 --resolution 1280x720 -s res://newcomers/glitchwave/showcase.gd
# Glitchwave's whole kit through real keys in a real match, one caption per move.
func walk(dir: Key, n: int) -> void:
	key(dir, true); await ticks(n); key(dir, false)
# Adds the damage the opponent has really taken to the caption.
func tally(b, wait := 36, after := 44) -> void:
	await ticks(wait)
	note.text += "     %s damage" % str(snappedf(b.damage_percent, 0.1)).trim_suffix(".0")
	print("FILM ", title.text, " | ", note.text)
	await ticks(after)
func run() -> void:
	var f: Array = await film("glitchwave"); var a = f[0]; var b = f[1]
	wide = 2.7
	await shot(a, b, 3.0, "GLITCHWAVE", "His Echo does everything he did 1.2 seconds ago"); await ticks(50)
	await walk(KEY_A, 20); await ticks(40); await walk(KEY_D, 20); await ticks(80)
	close = true
	for row in [["RUN", "Hold a direction", false], ["SPRINT", "Double-tap and hold", true]]:
		await place(a, b, 6.0, 1); say(row[0], row[1]); b.global_position.x = 7.6; a.global_position.x = -7.0; await ticks(25)
		for leg in [KEY_D, KEY_A]:
			if row[2]: key(leg, true); await ticks(3); key(leg, false); await ticks(3)
			key(leg, true)
			for i in 110:
				await ticks(1)
				if (leg == KEY_D and a.global_position.x > 4.5) or (leg == KEY_A and a.global_position.x < -5.0): break
			key(leg, false); await ticks(22)
	close = false
	await shot(a, b, 1.12, "TEAR / BIT FLIP / CRASH", "F, F, F")
	for i in 3:
		await hit(0, 2); await ticks(9)
	await tally(b, 30)
	for row in [["LAG SPIKE", "Side + F", KEY_D], ["OVERFLOW", "Up + F", KEY_W], ["Z-FIGHT", "Down + F", KEY_S]]:
		await shot(a, b, 1.12, row[0], row[1]); await hit(row[2]); await tally(b)
	await shot(a, b, 5.0, "OVERRUN", "Running + F"); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.0: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await tally(b, 20)
	for row in [["INFINITE LOOP", "Air F", 0, 1.12, 1.5], ["SCANLINE", "Air side + F", KEY_D, 1.12, 0.7], ["DROPPED FRAME", "Air down + F", KEY_S, 0.12, 3.0]]:
		await shot(a, b, row[3], row[0], row[1], row[4]); await hit(row[2]); await tally(b)
	await shot(a, b, -1.12, "ROLLBACK", "Air back + F", 0.7); await hit(KEY_A, 14); await tally(b, 30)
	await place(a, b, 6.0, 1); say("SKYBOX", "Air up + F"); b.set_physics_process(false)
	a.global_position = Vector3(0, 3.0, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.7, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 24:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 1.7, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	b.set_physics_process(true); await tally(b, 10, 50)
	# ---------------- specials ----------------
	await shot(a, b, 3.5, "GLITCH KNIFE", "G"); await special_key(0); await tally(b, 40)
	await shot(a, b, 1.8, "FRAME SKIP", "Side + G: gone, and through them"); await special_key(KEY_D, 2); await tally(b, 30, 50)
	await shot(a, b, 4.5, "CAPE WARP", "Up + G, his recovery"); await special_key(KEY_W); await ticks(100)
	await place(a, b, 6.0, 1); say("CAPE WARP", "The cloak opens where he arrives"); b.set_physics_process(false); b.global_position = Vector3(a.global_position.x + 0.3, 3.3, 0); await ticks(30)
	await special_key(KEY_W)
	for i in 40:
		if b.damage_percent == 0: b.global_position = Vector3(a.global_position.x + 0.3, 3.3, 0)
		await ticks(1)
	b.set_physics_process(true); await tally(b, 0, 70)
	# ---------------- the Echo ----------------
	await shot(a, b, 1.2, "THE ECHO", "Standing inside him, it adds nothing"); await ticks(90); await hit(0); await tally(b, 100, 20)
	await shot(a, b, 1.2, "THE ECHO", "Apart from him it lights up, and its strike is real"); await ticks(90)
	await hit(0); await ticks(18); await walk(KEY_A, 28); await tally(b, 60, 50)
	await shot(a, b, 3.5, "THE ECHO", "It throws its own knife too"); await ticks(90)
	await special_key(0); await ticks(30); await walk(KEY_A, 24); await tally(b, 60, 40)
	await shot(a, b, 1.0, "REWIND", "Down + G, Echo apart: he is back where it stands"); await ticks(90)
	await walk(KEY_A, 22); await ticks(3); await special_key(KEY_S); await tally(b, 30, 60)
	await shot(a, b, 1.0, "DESYNC", "Down + G with no Echo apart: only a pulse"); await ticks(30); await special_key(KEY_S); await tally(b, 30, 40)
	await shot(a, b, 5.0, "THE ECHO", "A hit on him breaks it"); await ticks(90)
	await walk(KEY_D, 22); await ticks(14); a.receive_hit(6, Vector3(-1, 0.4, 0), 4.0); await ticks(110)
	# ---------------- crouch ----------------
	close = true
	await shot(a, b, 5.0, "CROUCH", "Hold down")
	key(KEY_S, true); await ticks(110); key(KEY_S, false); await ticks(35)
	await shot(a, b, 5.0, "Z-FIGHT", "Stay down and keep cutting"); key(KEY_S, true); await ticks(30)
	for i in 3:
		key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(30)
	await ticks(20); key(KEY_S, false); await ticks(30)
	await shot(a, b, 5.0, "TAUNT", "E, close"); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(165)
	close = false; wide = 5.0
	await shot(a, b, 3.0, "TAUNT", "E, with his line"); key(KEY_E, true); await ticks(2); key(KEY_E, false); await ticks(165)
	print("SHOWCASE_DONE"); quit()
