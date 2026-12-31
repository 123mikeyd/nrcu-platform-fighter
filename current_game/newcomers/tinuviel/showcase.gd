extends "res://newcomers/film_base.gd"
# Real keys, fixed 60 Hz. Record with --write-movie ...avi --resolution 1280x720.
var overhead := false
var high := false
func follow() -> void:
	if not is_instance_valid(cam): return
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var gap: float = b.position.x - a.position.x
	var x: float = a.position.x + (a.velocity.x * 0.045 if close else clampf(gap * 0.46,-1.75,1.75))
	var y: float = a.position.y + (1.65 if overhead else (1.08 if high else (0.74 if close else 0.62)))
	var target := Vector3(x,y,0)
	focus = target if focus.distance_to(target)>2.1 else focus.lerp(target,0.32)
	cam.size = lerpf(cam.size, 2.95 if close else (5.5 if overhead else (4.6 if high else 3.2 + minf(absf(gap),4.0)*0.22)),0.24)
	cam.global_position = focus + Vector3(0,0,12); cam.current = true
func damage(b, hold := 55) -> void:
	var value: float = b.damage_percent
	print("FILM ",title.text," damage=",value," sleep=",b.sleep_remaining)
	note.text += "    /    %.0f damage" % value
	await ticks(hold)
func run() -> void:
	var pair := await film("tinuviel")
	var a = pair[0]; var b = pair[1]
	for player in pair:
		var marker = player.get_node_or_null("PlayerLabel")
		if marker: marker.layers = 0
	var bar := ColorRect.new(); bar.color = Color(0.025,0.035,0.095,0.77); bar.position=Vector2(0,568); bar.size=Vector2(1280,152)
	title.get_parent().add_child(bar); title.get_parent().move_child(bar,0)
	title.position.y = 580; note.position.y = 636
	title.add_theme_color_override("font_color", Color("ffe299"))
	close = true
	for row in [["TINUVIEL   /   RUN", "Hold a direction", false], ["SPRINT", "Double-tap and hold", true]]:
		await place(a,b,6.0,1); say(row[0],row[1]); b.global_position.x=7.6; a.global_position.x=-7.0; await ticks(25)
		for leg in [KEY_D,KEY_A]:
			if row[2]: key(leg,true); await ticks(3); key(leg,false); await ticks(3)
			key(leg,true)
			for i in 110:
				await ticks(1)
				if (leg == KEY_D and a.position.x > 4.5) or (leg == KEY_A and a.position.x < -5.0): break
			key(leg,false); await ticks(18)
	close = false
	await shot(a,b,1.12,"GLINT   /   GLEAM   /   PIROUETTE","F, F, F     3 + 4 + 7")
	for i in 3:
		await hit(0,2); await ticks(9)
	await ticks(18); await damage(b)
	for row in [["CRESCENT","Side + F",KEY_D],["FIRST STAR","Up + F",KEY_W]]:
		await shot(a,b,1.12,row[0],row[1]); await hit(row[2]); await ticks(24); await damage(b)
	await shot(a,b,1.12,"CURTSEY","Hold down"); key(KEY_S,true); await ticks(58)
	say("NIPHREDIL","Down + F     Flowers on both sides"); await hit(0); await ticks(27); await damage(b); key(KEY_S,false); await ticks(18)
	await shot(a,b,5.0,"NIGHTINGALE","Running + F"); key(KEY_D,true)
	for i in 60:
		await ticks(1)
		if absf(a.position.x-b.position.x)<2.0: break
	key(KEY_F,true); await ticks(3); key(KEY_F,false); await ticks(18); key(KEY_D,false); await ticks(12); await damage(b)
	for row in [["STARWHEEL","Air F",0,1.12,0.8],["COMET","Air forward + F",KEY_D,1.12,0.6],["TRESSES","Air back + F",KEY_A,-1.12,0.7],["FALLING STAR","Air down + F",KEY_S,0.12,3.0]]:
		high = row[4] > 1.5
		await shot(a,b,row[3],row[0],row[1],row[4]); await hit(row[2],14 if row[2]==KEY_A else 3); await ticks(34); high=false; await damage(b,65)
	overhead=true; await place(a,b,6.0,1); say("CORONA","Air up + F"); b.set_physics_process(false)
	a.global_position=Vector3(0,3,0); a.velocity=Vector3.ZERO; b.global_position=Vector3(0.1,4.7,0); await ticks(2)
	key(KEY_W,true); key(KEY_F,true)
	for i in 24:
		if i==3: key(KEY_F,false); key(KEY_W,false)
		if b.damage_percent>0: break
		b.global_position=a.global_position+Vector3(0.1,1.7,0); await ticks(1)
	key(KEY_F,false); key(KEY_W,false); b.set_physics_process(true); await ticks(20); overhead=false; await damage(b,64)
	high=true; await shot(a,b,3.0,"STARFALL","G     A hit hangs a star for eight seconds"); await special_key(0); await ticks(42); await damage(b,77); high=false
	await shot(a,b,1.9,"HAIR LASH","Side + G     One star per cast"); await special_key(KEY_D); await ticks(28); await damage(b,70)
	high=true; await shot(a,b,1.12,"MOONRISE","Up + G     Once per flight"); await special_key(KEY_W); await ticks(33); await damage(b,94); high=false
	for n in [0,1,2,3]:
		await shot(a,b,1.6,"LULLABY",["Down + G     No stars: no sleep","Down + G     One star: short sleep","Down + G     Two stars: longer sleep","Down + G     Three stars: longest sleep"][n])
		for i in n: a.hang_star(b); await ticks(12)
		key(KEY_S,true); await ticks(20); await special_key(0); await ticks(26); await damage(b,60+n*18); key(KEY_S,false)
	close=true; await shot(a,b,5.0,"TAUNT","E     Even the dark will sleep."); key(KEY_E,true); await ticks(2); key(KEY_E,false); print("TAUNT ",a.accepted_taunt.active); await ticks(175)
	process_frame.disconnect(follow); arena.queue_free(); await process_frame; await process_frame
	print("SHOWCASE_DONE"); quit()