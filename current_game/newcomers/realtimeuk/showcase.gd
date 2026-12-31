extends "res://newcomers/film_base.gd"
var curtain: ColorRect
var cut := false

func place(a,b,gap: float,face: int,height := 0.0) -> void:
	curtain.show()
	await super(a,b,gap,face,height)
	cut = true
	curtain.hide()

func follow() -> void:
	if not is_instance_valid(cam) or arena.fighters.size()<2: return
	var a: Vector3 = arena.fighters[0].global_position
	var b: Vector3 = arena.fighters[1].global_position
	var gap := minf(absf(a.x-b.x),5.)
	var height := maxf(wide+gap*.29,absf(a.y-b.y)+2.65)
	var center := Vector3(lerpf(a.x,b.x,.43),maxf(.77,(a.y+b.y)*.5+.78),0)
	if close:
		height = 2.77
		center = Vector3(a.x+arena.fighters[0].velocity.x*.055,.79,0)
	focus = center if cut or focus.distance_to(center)>2.8 else focus.lerp(center,.28)
	cam.size = height if cut or height > cam.size else lerpf(cam.size,height,.15)
	cam.global_position = focus+Vector3.BACK*12
	cam.current = true
	cut = false

func score(b) -> void:
	print("HIT ",title.text," ",b.damage_percent)
	note.text += "     /     %d damage" % roundi(b.damage_percent)
	await ticks(45)

func run() -> void:
	var pair := await film("realtimeuk")
	var a = pair[0]; var b = pair[1]
	for fighter in pair:
		var tag = fighter.get_node_or_null("PlayerLabel")
		if tag: tag.text = ""; tag.hide()
	var band := ColorRect.new()
	band.position = Vector2(0,585); band.size = Vector2(1280,135)
	band.color = Color("0a142bf5")
	title.get_parent().add_child(band); band.move_to_front(); title.move_to_front(); note.move_to_front()
	title.position.y = 595; note.position.y = 653
	curtain = ColorRect.new(); curtain.size = Vector2(1280,720); curtain.color = Color("0a142b")
	title.get_parent().add_child(curtain)
	title.add_theme_color_override("font_color",Color("ffda80"))
	close = true
	for row in [["REALTIMEUK    /    RUN", "Hold a direction", false], ["SPRINT", "Double-tap and hold", true]]:
		await place(a, b, 6.0, 1); say(row[0], row[1]); b.global_position.x = 7.6; a.global_position.x = -7.0; await ticks(25)
		for leg in [KEY_D, KEY_A]:
			if row[2]: key(leg, true); await ticks(3); key(leg, false); await ticks(3)
			key(leg, true)
			for i in 110:
				await ticks(1)
				if (leg == KEY_D and a.global_position.x > 4.5) or (leg == KEY_A and a.global_position.x < -5.0): break
			key(leg, false); await ticks(22)
	close = false
	await shot(a, b, 1.12, "PEEK / PALM / REVEAL", "F, F, F    /    4 + 4 + 7")
	for i in 3:
		await hit(0, 2); await ticks(9)
	await ticks(34); await score(b)
	wide = 3.15
	for row in [["FAN", "Side + F", KEY_D], ["POP-UP", "Up + F", KEY_W], ["UNDERHAND", "Down + F", KEY_S]]:
		await shot(a, b, 1.12, row[0], row[1]); await hit(row[2]); await ticks(34); await score(b)
	await shot(a, b, 5.0, "RUSH", "Running + F"); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.0: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(32); await score(b)
	for row in [["ORBIT", "Air F", 0, 1.12, 0.9], ["PITCH", "Air side + F", KEY_D, 1.12, 0.7], ["STAMP", "Air down + F", KEY_S, 0.12, 3.0]]:
		await shot(a, b, row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(34); await score(b)
	await shot(a, b, -1.12, "BLIND", "Air back + F", 0.7); await hit(KEY_A, 14); await ticks(34); await score(b)
	await place(a, b, 6.0, 1); wide = 4.6; cut = true; say("CROWN", "Air up + F"); b.set_physics_process(false)
	a.global_position = Vector3(0, 3.0, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.7, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 24:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 1.7, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	print("CROWN ", a.last_move, " dmg ", b.damage_percent)
	b.set_physics_process(true); await ticks(34); await score(b)
	wide = 2.95
	await shot(a,b,3.25,"DEAL   /   5","G    •    Fastest card. The hand cycles 5, 8, Ace.")
	await special_key(0); await ticks(32); await score(b)
	b.global_position.x = a.global_position.x+3.25; b.damage_percent = 0; b.velocity = Vector3.ZERO
	say("DEAL   /   8","G    •    Middle speed, more force"); await ticks(38)
	await special_key(0); await ticks(32); await score(b)
	b.global_position.x = a.global_position.x+3.25; b.damage_percent = 0; b.velocity = Vector3.ZERO
	say("DEAL   /   ACE","G    •    Slow, heaviest hit. Back to 5."); await ticks(38)
	await special_key(0); await ticks(39); await score(b)
	await shot(a,b,2.45,"CUT THE DECK","Side + G    •    Cross the packets and keep your card")
	await special_key(KEY_D); await ticks(33); await score(b)
	wide = 4.9
	await shot(a,b,1.12,"HOUSE OF CARDS","Up + G    •    One rise per airtime")
	await special_key(KEY_W); await ticks(41); await score(b)
	wide = 2.72
	await shot(a,b,1.12,"CROUCH","Hold down    •    Keep your hand visible")
	key(KEY_S,true); await ticks(60); say("UNDERHAND","Hold down + F    •    Slide the row low")
	await hit(0); await ticks(34); await score(b); key(KEY_S,false); await ticks(20)
	await shot(a,b,1.12,"STACK THE DECK","Down + G    •    Low check. Skip the 5 to get 8.")
	key(KEY_S,true); await ticks(20); key(KEY_G,true); await ticks(3); key(KEY_G,false); await ticks(32); await score(b)
	key(KEY_S,false); await ticks(20)
	await shot(a,b,4.0,"STACK TWICE","Down + G twice    •    Set up an Ace outside reach")
	for i in 2:
		await special_key(KEY_S); await ticks(43)
	say("DEAL   /   ACE","G    •    Cash in the hand"); await special_key(0); await ticks(43); await score(b)
	close = true
	await shot(a,b,5.0,"CARE TO CUT?","E    /    Taunt"); key(KEY_E,true); await ticks(2); key(KEY_E,false); await ticks(162)
	curtain.show()
	process_frame.disconnect(follow)
	arena.queue_free(); await ticks(4)
	print("SHOWCASE_DONE"); quit()