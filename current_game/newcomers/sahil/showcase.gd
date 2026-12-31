extends "res://newcomers/film_base.gd"
var damage: Label
func say(a:String,b:="") -> void:
	super(a,b)
	print("SHOT ",Engine.get_physics_frames()," ",a)
func follow() -> void:
	super()
	if is_instance_valid(cam) and arena.fighters.size()==2:
		var a=arena.fighters[0]; var b=arena.fighters[1]
		for fighter in [a,b]:
			var marker=fighter.get_node_or_null("PlayerLabel")
			if marker: marker.hide()
		# Allow room overhead for both models during the upward launch.
		if title.text=="ZENITH" and b.global_position.y>a.global_position.y:
			cam.size=5.15
			cam.global_position=Vector3(a.global_position.x,a.global_position.y+1.58,12)
		elif title.text=="BLACKOUT":
			cam.size=5.8
			cam.global_position.y=2.1
		elif close:
			cam.global_position.y=.86
	if is_instance_valid(damage) and arena.fighters.size()>1:
		var amount:float=arena.fighters[1].damage_percent
		damage.text=("%.2f%%" % amount).replace(".00%","%") if amount>0 else ""
func landed(b) -> void:
	print("CONTACT ",title.text," ",b.damage_percent)
	check(b.damage_percent>0,title.text)
func run() -> void:
	var pair:=await film("sahil")
	var a=pair[0]; var b=pair[1]
	var bar:=ColorRect.new(); bar.color=Color(.035,.026,.07,.84)
	bar.position=Vector2(0,592); bar.size=Vector2(1280,128)
	title.get_parent().add_child(bar); title.get_parent().move_child(bar,0)
	title.position.y=598; note.position.y=654
	title.add_theme_color_override("font_color",Color("dfbaff"))
	damage=label(32,28,Color("fff4b3")); title.get_parent().add_child(damage)
	close = true
	for row in [["SAHIL   /   RUN", "Hold a direction", false], ["SPRINT", "Double-tap and hold", true]]:
		await place(a, b, 6.0, 1); say(row[0], row[1]); b.global_position.x = 7.6; a.global_position.x = -7.0; await ticks(25)
		for leg in [KEY_D, KEY_A]:
			if row[2]: key(leg, true); await ticks(3); key(leg, false); await ticks(3)
			key(leg, true)
			for i in 110:
				await ticks(1)
				if (leg == KEY_D and a.global_position.x > 4.5) or (leg == KEY_A and a.global_position.x < -5.0): break
			key(leg, false); await ticks(22)
	close = false
	wide=3.05
	await shot(a,b,1.12,"FOCUS  /  EXPOSE  /  FLASH","F, F, F    •    Prism")
	for i in 3:
		await hit(0,2); await ticks(9)
	await ticks(56); landed(b)
	for row in [["PARALLAX","Side + F",KEY_D],["SKYLIGHT","Up + F",KEY_W]]:
		await shot(a,b,1.12,row[0],row[1]); await hit(row[2]); await ticks(64); landed(b)
	await shot(a,b,1.12,"HORIZON","Hold down, then F    •    skims the floor")
	key(KEY_S,true); await ticks(42); await hit(0); await ticks(46); landed(b); key(KEY_S,false); await ticks(20)
	await shot(a, b, 5.0, "SLIPSTREAM", "Running + F"); key(KEY_D, true)
	for i in 60:
		await ticks(1)
		if absf(a.global_position.x - b.global_position.x) < 2.0: break
	key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(KEY_D, false); await ticks(50); landed(b)
	for row in [["APERTURE", "Air F", 0, 1.12, 0.9], ["VANISHING POINT", "Air side + F", KEY_D, 1.12, 0.7], ["BLACKOUT", "Air down + F", KEY_S, 0.12, 3.0]]:
		await shot(a, b, row[3], row[0], row[1], row[4]); await hit(row[2]); await ticks(65); landed(b)
	await shot(a, b, -1.12, "BLIND SPOT", "Air back + F", 0.7); await hit(KEY_A, 14); await ticks(60); landed(b)
	wide=4.4; await place(a, b, 6.0, 1); say("ZENITH", "Air up + F"); b.set_physics_process(false)
	a.global_position = Vector3(0, 3.0, 0); a.velocity = Vector3.ZERO; b.global_position = Vector3(0.1, 4.7, 0); await ticks(2)
	key(KEY_W, true); key(KEY_F, true)
	for i in 24:
		if i == 3: key(KEY_F, false); key(KEY_W, false)
		if b.damage_percent > 0: break
		b.global_position = a.global_position + Vector3(0.1, 1.7, 0); await ticks(1)
	key(KEY_F, false); key(KEY_W, false)
	print("ZENITH ", a.last_move, " dmg ", b.damage_percent)
	b.set_physics_process(true); await ticks(60); landed(b)
	wide=3.05
	for mode in [false,true]:
		var style:="DRIVE" if mode else "PRISM"
		title.add_theme_color_override("font_color",Color("ffbf70") if mode else Color("dfbaff"))
		if mode:
			close=true
			await shot(a,b,5,"STYLE SWITCH","Down + G    •    Drive: +25% on F, slower on foot")
			await special_key(KEY_S); await ticks(78)
			say("DRIVE  /  LOW GUARD","A shorter shot, draw and recovery")
			await ticks(58); close=false
			await place(a,b,1.12,1); a._style(true); say("DRIVE  /  PARALLAX","Side + F    •    10 becomes 12.5")
			await ticks(26); await hit(KEY_D); await ticks(70); landed(b)
		for row in [["INK STROKE","G",0,1.7 if mode else 3.6],["SAMURAI DRAW","Side + G",KEY_D,1.6 if mode else 2.65],["MECHA BOOST","Up + G",KEY_W,1.12]]:
			wide=4.4 if row[2]==KEY_W else 3.05
			await place(a,b,row[3],1); a._style(mode)
			say(row[0],row[1]+"    •    "+style); await ticks(30)
			await special_key(row[2]); await ticks(86); landed(b)
	close=true
	await place(a,b,5,1); a._style(true)
	say("STYLE SWITCH","Down + G    •    Prism: speed and range"); await ticks(24); await special_key(KEY_S); await ticks(75)
	say("TAUNT","E    •    Pick a universe."); key(KEY_E,true); await ticks(2); key(KEY_E,false); await ticks(158)
	process_frame.disconnect(follow)
	arena.queue_free(); await process_frame; await process_frame
	print("SHOWCASE_DONE checks=%d failures=%d" % [checks,failures]); quit(1 if failures else 0)
