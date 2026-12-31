extends "res://tests/newcomer_kit_base.gd"
# godot --path . --write-movie out.avi --fixed-fps 60 -s res://newcomers/<id>/showcase.gd
# Real keys in a real match, captioned.
var title: Label
var note: Label
var cam: Camera3D
var wide := 3.9         # picture height for a two-shot
var close := false      # stay on her alone
var focus := Vector3(0, 1.1, 0)
func follow() -> void:
	if not is_instance_valid(cam) or arena.fighters.size() < 2: return
	var a: Vector3 = arena.fighters[0].global_position; var b: Vector3 = arena.fighters[1].global_position
	var gap := clampf(absf(a.x - b.x), 0.0, 6.0)
	var want := Vector3(clampf((a.x + b.x) * 0.5, a.x - 2.2, a.x + 2.2), maxf(1.0, a.y * 0.75 + 0.95), 0)
	if close: gap = 0.0; want = Vector3(a.x + arena.fighters[0].velocity.x * 0.05, 1.0, 0)
	focus = focus.lerp(want, 0.22) if focus.distance_to(want) < 4.0 else want
	cam.size = lerpf(cam.size, 2.7 if close else wide + gap * 0.35, 0.10)
	cam.global_position = focus + Vector3(0, 0.0, 12); cam.current = true
func say(a: String, b := "") -> void: title.text = a; note.text = b
func label(size: int, y: float, color: Color) -> Label:
	var l := Label.new(); l.position = Vector2(0, y); l.size = Vector2(1280, size + 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 10)
	return l
func shot(a, b, gap: float, name: String, text: String, height := 0.0, face := 1) -> void:
	await place(a, b, gap, face, height)
	say(name, text)
	if height == 0.0: await ticks(28)
# Call first: starts the match, hides the HUD and sets up captions and the follow camera.
func film(who: String, foe := "teknium") -> Array:
	await launch(who, foe)
	var layer := CanvasLayer.new(); layer.layer = 90; root.add_child(layer)
	title = label(40, 560, Color("7df3ff")); note = label(22, 612, Color.WHITE); layer.add_child(title); layer.add_child(note)
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.7; root.add_child(cam)
	wide = 2.7
	process_frame.connect(follow)
	return [arena.fighters[0], arena.fighters[1]]
