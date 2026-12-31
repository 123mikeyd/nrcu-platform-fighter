extends "res://newcomers/film_base.gd"
# Passive Teknium; reset the pair between demonstrations, not between hits.
func score(b, rest := 42) -> void:
	print("DEMO ", title.text, " damage=", b.damage_percent)
	note.text += "    /    %.1f damage" % b.damage_percent
	await ticks(rest)

func run() -> void:
	var pair = await film("adolan")
	var a = pair[0]; var b = pair[1]
	close = true
	for sprint in [false,true]:
		await place(a,b,6.0,1); b.global_position.x = 7.6; a.global_position.x = -7.0
		say("ADOLAN   /   SPRINT" if sprint else "ADOLAN   /   RUN", "Double-tap and hold" if sprint else "Hold a direction")
		await ticks(24)
		if sprint: key(KEY_D,true); await ticks(3); key(KEY_D,false); await ticks(3)
		key(KEY_D,true)
		for i in 110:
			await ticks(1)
			if a.global_position.x > 4.5: break
		key(KEY_D,false); await ticks(18)
	close = false; wide = 3.25
	await shot(a,b,1.12,"PRICK  /  PROD  /  BELL RINGER","F, F, F")
	for i in 3:
		await hit(0,2); await ticks(9)
	await ticks(13); await score(b)
	for row in [["LANCE","Side + F",KEY_D],["SUN SPIKES","Up + F",KEY_W]]:
		await shot(a,b,1.12,row[0],row[1]); await hit(row[2]); await ticks(24); await score(b)
	await shot(a,b,5.0,"JOUST","Running + F"); key(KEY_D,true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x-b.global_position.x) < 2.4: break
	key(KEY_F,true); await ticks(3); key(KEY_F,false); await ticks(18); key(KEY_D,false); await score(b)
	await shot(a,b,1.12,"CROUCH","Hold down"); key(KEY_S,true); await ticks(52)
	say("ANKLE BITER","Down + F   /   Keep holding down to stay low"); await hit(0); await ticks(24); await score(b,55); key(KEY_S,false); await ticks(20)
	for row in [["SUN WHEEL","Air F",0,1.12,0.8],["SKY LANCE","Air forward + F",KEY_D,1.12,0.6],["TOLL","Air back + F",KEY_A,-1.12,0.7],["PIKE DROP","Air down + F",KEY_S,0.12,3.0]]:
		await shot(a,b,row[3],row[0],row[1],row[4])
		await hit(row[2],14 if row[2] == KEY_A else 3); await ticks(30); await score(b)
	wide = 4.4
	await place(a,b,6.0,1); say("FANFARE","Air up + F"); b.set_physics_process(false)
	a.global_position = Vector3(0,3,0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1,5,0); await ticks(2)
	key(KEY_W,true); key(KEY_F,true)
	for i in 30:
		if i == 3: key(KEY_W,false); key(KEY_F,false)
		b.global_position = a.global_position + Vector3(0.1,2,0); await ticks(1)
		if b.damage_percent > 0: break
	key(KEY_W,false); key(KEY_F,false); b.set_physics_process(true); await ticks(25); await score(b,55)
	wide = 3.2
	for row in [[3,"Tap G   /   Each gold light is a brother at home"],[34,"Hold G a little longer for two"],[60,"Hold G for all three   /   Six seconds to return after leaving"]]:
		await shot(a,b,3.0,"HORN CALL",row[1]); await special_key(0,row[0]); await ticks(65); await score(b,54)
	await shot(a,b,2.5,"HORN CALL   /   AIR","Air G   /   A flying brother")
	a.global_position.y = 1.65; a.velocity = Vector3.ZERO; await ticks(1)
	await special_key(0); await ticks(58); await score(b)
	await shot(a,b,1.3,"HORN CALL   /   EMPTY","G   /   Nobody home: a short toot")
	for br in a.brothers: br.send_home(5.0)
	await ticks(18); await special_key(0); await ticks(30); await score(b)
	await shot(a,b,2.2,"SPEAR VAULT","Side + G"); await special_key(KEY_D); await ticks(40); await score(b)
	await shot(a,b,2.2,"SPEAR VAULT   /   AIR","Air side + G   /   Once before landing")
	a.global_position.y = 0.65; a.velocity = Vector3.ZERO; await ticks(1)
	await special_key(KEY_D); await ticks(40); await score(b)
	wide = 4.6
	for solo in [false,true]:
		await shot(a,b,1.12,"SPIRAL LIFT","Up + G   /   Alone: shorter rise" if solo else "Up + G   /   Spend one brother for extra height")
		if solo:
			for br in a.brothers: br.send_home(5.0)
		await ticks(16); await special_key(KEY_W); await ticks(30); await score(b,65)
	wide = 3.2
	for turn in [false,true]:
		await shot(a,b,1.8,"HYPNO EYE","Down + G   /   Look away to avoid sleep" if turn else "Down + G   /   Eye contact puts them to sleep")
		if turn: b.facing = 1
		await ticks(12); await special_key(KEY_S); await ticks(22); print("SLEEP ",b.sleep_remaining); await score(b,58)
	close = true; await shot(a,b,5.0,"TAUNT   /   E","Look into my eye."); key(KEY_E,true); await ticks(2); key(KEY_E,false); await ticks(168)
	print("SHOWCASE_DONE"); quit()
