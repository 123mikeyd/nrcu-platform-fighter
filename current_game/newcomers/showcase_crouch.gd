extends "res://newcomers/showcase_nous_girl.gd"
# Same filming setup, crouch only.
func run() -> void:
	await launch("nous_girl", "teknium")
	var layer := CanvasLayer.new(); layer.layer = 90; root.add_child(layer)
	title = label(40, 560, Color("7df3ff")); note = label(22, 612, Color.WHITE); layer.add_child(title); layer.add_child(note)
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.7; root.add_child(cam)
	process_frame.connect(follow)
	var a = arena.fighters[0]; var b = arena.fighters[1]
	wide = 2.5; close = true
	await shot(a, b, 5.0, "CROUCH", "Hold down")
	key(KEY_S, true); await ticks(110); key(KEY_S, false); await ticks(35)
	close = false
	await shot(a, b, 1.12, "BREAKBEAT", "Down + F"); await off_beat(a); await hit(KEY_S); await ticks(60)
	await shot(a, b, -1.12, "BREAKBEAT", "It hits behind her too"); await off_beat(a); await hit(KEY_S); await ticks(60)
	close = true
	await shot(a, b, 5.0, "BREAKBEAT", "Stay down and keep spinning"); key(KEY_S, true); await ticks(30)
	for i in 3: key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(33)
	await ticks(20); key(KEY_S, false); await ticks(30); close = false
	await shot(a, b, 1.3, "DROP THE BEAT", "Down + G, no Groove"); await off_beat(a); await special_key(KEY_S); await ticks(65)
	await shot(a, b, 1.3, "DROP THE BEAT", "Staying low, three Groove"); a.groove = 3; key(KEY_S, true); await ticks(35); await off_beat(a)
	key(KEY_G, true); await ticks(3); key(KEY_G, false); await ticks(75); key(KEY_S, false); await ticks(35)
	print("SHOWCASE_DONE"); quit()
