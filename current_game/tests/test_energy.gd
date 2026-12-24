extends "res://tests/test_merged_kit.gd"
# Flownium's drawn energy, checked on every rendered tick, on all three looks and in both directions:
# jets start at the visible fists and point away from his travel, the link ends on the true damage jet,
# the charge glow sits on the left fist, one bolt leaves per shot, and nothing stays lit afterwards.
# REVIEW=1 also saves one captioned frame per tick to user://flownium_energy/ (needs a rendered window).
var recording := OS.get_environment("REVIEW") == "1" and DisplayServer.get_name() != "headless"
var camera: Camera3D
var caption: Label
var index := 0
const TITLES := {"side": "Thruster side burst", "up": "Thruster lift", "tap": "Tapped blast", "full": "Charged blast", "bomb": "Bomb drop", "jab": "Quick jab", "sweep": "Hydraulic sweep", "neutral_air": "Air Superman", "side_air": "Air drop kick", "up_air": "Air backflip", "down_air": "Air down kick"}
const TOLERANCE := 0.002
# Runs after everything else each frame, so positions are read exactly as that frame is drawn.
# (process_frame comes before the effects move, and frame_post_draw never comes without a window.)
class LastInFrame extends Node:
	signal done
	func _ready() -> void: process_priority = 4096
	func _process(_delta: float) -> void: done.emit()
var settled := LastInFrame.new()

func near(a: Vector3, b: Vector3) -> bool: return a.distance_to(b) < TOLERANCE
func lit(node) -> bool: return node != null and is_instance_valid(node) and node.is_visible_in_tree()

## Both ends of a cone or cylinder whose length runs along its own Y axis.
func ends(node: MeshInstance3D) -> Array:
	var half: Vector3 = node.global_basis.y * node.mesh.height * 0.5
	return [node.global_position - half, node.global_position + half]

func jets_ok(p, fx, drawn) -> String:
	var away := Vector3.DOWN if p.special_move == "up" else Vector3(-p.special_facing, 0, 0)
	for i in 2:
		var fist: Vector3 = p.visual_emitter("LeftHand" if i == 0 else "RightHand", p.special_move)
		for flame in drawn.jets[i]:
			if not lit(flame): return "jet %d not drawn" % i
			var tip: Array = ends(flame)
			if not near(tip[0], fist): return "jet %d starts %.3f m from the fist" % [i, tip[0].distance_to(fist)]
			if (tip[1] - tip[0]).normalized().dot(away) < 0.999: return "jet %d points the wrong way" % i
		var link = fx.links[i]
		if not lit(link) or not lit(link.contact): return "link %d not drawn" % i
		if not link.contact.global_transform.is_equal_approx(fx.contact_xforms[i]): return "link %d is not on the damage jet" % i
		if not is_equal_approx(link.contact.mesh.height, fx.LENGTH) or not is_equal_approx(link.contact.mesh.top_radius, fx.RADIUS): return "link %d is not the damage jet's size" % i
		if lit(link.trail):
			var line: Array = ends(link.trail)
			if not near(line[0], fist) or not near(line[1], fx.contact_xforms[i].origin): return "link %d does not join fist and jet" % i
		elif not near(fist, fx.contact_xforms[i].origin): return "link %d has a gap" % i
	return ""

func charge_ok(p, fx, drawn) -> String:
	var fist: Vector3 = p.visual_emitter("LeftHand", "neutral")
	for part in [["orb", fx.orb], ["halo", drawn.halo], ["gathering ring", drawn.gather]]:
		if not lit(part[1]): return part[0] + " not drawn"
		if not near(part[1].global_position, fist): return "%s sits %.3f m off the fist" % [part[0], part[1].global_position.distance_to(fist)]
	if not lit(fx.charge_link) or not near(fx.charge_link.contact.global_position, p.special_hand_world("LeftHand")): return "charge link is not on the muzzle"
	return ""

## Names of any held energy still showing. Rings and afterimages are left out: they fade by themselves.
func leftovers(p, fx, drawn) -> Array:
	var out := []
	for i in 2:
		for flame in drawn.jets[i]:
			if lit(flame): out.append(str(flame.name))
	for node in [drawn.halo, drawn.gather]:
		if lit(node): out.append(str(node.name))
	if fx:
		for node in [fx.orb, fx.charge_link, fx.links[0], fx.links[1], fx.jets[0], fx.jets[1]]:
			if lit(node): out.append(str(node.name))
	return out

func film(p, look: String, move: String, face: float) -> void:
	if not camera:
		camera = Camera3D.new(); root.add_child(camera); camera.fov = 36
		var layer := CanvasLayer.new(); layer.layer = 100; root.add_child(layer)
		caption = Label.new(); layer.add_child(caption); caption.position = Vector2(32, 26)
		caption.add_theme_font_size_override("font_size", 24); caption.add_theme_constant_override("outline_size", 8)
		DirAccess.make_dir_recursive_absolute("user://flownium_energy")
	caption.text = "%s   /   %s" % [look, TITLES[move]]
	var center := Vector3(p.global_position.x + face * 0.4, maxf(1.65, p.global_position.y + 1.45), 0)
	camera.global_position = center + Vector3(0, 0.3, 8.6); camera.look_at(center); camera.make_current()
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg("user://flownium_energy/%05d.jpg" % index, 0.94) == OK, "frame saved") if index % 200 == 0 else root.get_texture().get_image().save_jpg("user://flownium_energy/%05d.jpg" % index, 0.94)
	index += 1

func sample(p, q, look: String, face: float, move: String) -> void:
	var side := forward(face)
	var keys: Array = {"side": [side, KEY_G], "up": [KEY_W, KEY_G], "tap": [KEY_G], "full": [KEY_G], "bomb": [KEY_S, KEY_G], "jab": [KEY_F], "sweep": [KEY_S, KEY_F], "neutral_air": [KEY_F], "side_air": [side, KEY_F], "up_air": [KEY_W, KEY_F], "down_air": [KEY_S, KEY_F]}[move]
	var aerial: bool = move.ends_with("air")
	await place(p, q, face, 7.0)
	if aerial:
		p.global_position.y = 4.0; p.velocity = Vector3.ZERO
		await pf(1)
	var drawn = p.get_node("FlowniumSpecialFx")
	var jets := 0; var charge := 0; var shots := {}; var bare := 0
	var fault := ""; var held := 150 if move == "full" else 2; var quiet := 0
	for i in 420:
		if i == 0 or i == held:
			for k in keys: key(k, i == 0)
		await physics_frame
		await settled.done
		if recording: await film(p, look, move, face)
		var fx = p.special_effect
		var wrong := ""
		if fx and fx.visible and fx.powered(p):
			jets += 1; wrong = jets_ok(p, fx, drawn)
		elif p.special_move == "neutral_charge" or (p.special_move == "neutral_release" and not p.special_fired):
			charge += 1; wrong = charge_ok(p, fx, drawn)
		else:
			var left := leftovers(p, fx, drawn)
			if not left.is_empty(): wrong = "still lit: " + ", ".join(left)
		if wrong != "" and fault == "": fault = "tick %d: %s" % [i, wrong]
		for shot in p.special_shots:
			if is_instance_valid(shot):
				shots[shot.get_instance_id()] = true
				if shot.get_node_or_null("Wake") == null: bare += 1
		quiet = quiet + 1 if p.special_move == "" and not p.cannon_airs.active and p.attack_cooldown <= 0 else 0
		if i > held + 4 and quiet > 24: break
	var id := "%s %s f=%d" % [look, move, int(face)]
	check(fault == "", "%s: drawn energy is right on every tick%s" % [id, "" if fault == "" else " (" + fault + ")"])
	match move:
		"side", "up": check(jets > 20 and charge == 0, "%s: jets burn (%d ticks)" % [id, jets])
		"tap", "full": check(charge > 20 and jets == 0 and shots.size() == 1 and bare == 0, "%s: charges %d ticks, one dressed bolt (%d, %d bare)" % [id, charge, shots.size(), bare])
		_: check(jets == 0 and charge == 0 and shots.is_empty(), id + ": no energy on a move that has none")
	check(quiet > 24, id + ": returns to rest")
	var fading := 0
	for part in drawn.ghosts + drawn.rings:
		if lit(part.node): fading += 1
	check(fading == 0 and not lit(drawn.flash), "%s: rings and afterimages are gone (%d)" % [id, fading])

func run() -> void:
	await open_game()
	root.add_child(settled)
	for look in LOOKS:
		for face in [1.0, -1.0]:
			var s: Array = await start(look)
			if s.is_empty(): quit(1); return
			for move in TITLES: await sample(s[0], s[1], look, face, move)
			# Hit in the middle of a charge: the glow must go out with it.
			await place(s[0], s[1], face, 7.0)
			key(KEY_G, true); await pf(30)
			check(lit(s[0].special_effect.orb), "%s f=%d: charging before the hit" % [look, int(face)])
			s[0].receive_hit(9.0, Vector3(-face, 0.4, 0), 6.0)
			await pf(3); await settled.done
			key(KEY_G, false)
			var left := leftovers(s[0], s[0].special_effect, s[0].get_node("FlowniumSpecialFx"))
			check(left.is_empty() and s[0].special_move == "", "%s f=%d: a hit puts the charge out %s" % [look, int(face), str(left)])
			await pf(60)
	print("ENERGY_COMPLETE checks=%d failures=%d frames=%d" % [checks, failed, index])
	quit(1 if failed else 0)
