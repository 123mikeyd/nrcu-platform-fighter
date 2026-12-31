extends SceneTree
# godot --path . -s res://newcomers/arts_bro/closeup.gd -- <out.png> <size> <centre y> <view> MOVE:time ...
# Close-ups of single moments, played forward at 60 fps so the cloth is really moving.
# view: side, quarter, low, back, front.  MOVE may be "" for the stance, "@crouch" for the crouch.
var arena
func _initialize() -> void: call_deferred("run")
func ticks(n: int) -> void:
	for i in n: await physics_frame
func run() -> void:
	var args: Array = OS.get_cmdline_user_args()
	arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
	var C = load("res://scripts/match_config.gd"); var slots = C.default_slots()
	slots[0].character = "arts_bro"; slots[0].costume = C.default_costume("arts_bro"); slots[1].kind = "human"; slots[2].kind = "empty"; slots[3].kind = "empty"
	arena.start_match(slots, false); arena._cancel_ready(); await ticks(10)
	var a = arena.fighters[0]; var b = arena.fighters[1]; b.set_physics_process(false); b.hide(); b.global_position.x = 30
	a.controls_enabled = true; a.reset_fighter(Vector3.ZERO, true); await ticks(20); a.set_physics_process(false); a.velocity = Vector3.ZERO; a.facing = 1.0; a._visual_root.scale.x = 1.0
	for c in arena.find_children("*", "CanvasLayer", true, false): c.hide()
	for c in arena.find_children("*", "Control", true, false): c.hide()
	var cam := Camera3D.new(); arena.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = float(args[1])
	var views := {"side": Vector3(0, 0, 6), "quarter": Vector3(4.5, 1.0, 4), "low": Vector3(3.0, -3.2, 4.0), "back": Vector3(-4.5, 1.0, 4), "front": Vector3(6, 0.3, 0.5), "under": Vector3(0.6, -5.0, 1.5)}
	var shots := args.slice(4); var cell := 480
	var sheet := Image.create(shots.size() * cell, cell, false, Image.FORMAT_RGB8)
	for i in shots.size():
		var p: PackedStringArray = shots[i].split(":")
		var mv: String = p[0]; var want := float(p[1])
		var crouch := mv == "@crouch"
		if crouch: mv = ""
		a.crouch_held = crouch
		a.move_name = ""
		a.poses.airy = 1.0 if a.kit.normals.get(mv, {}).get("air", false) else 0.0
		a.poses.squat = 0.0
		for k in 20: a.poses.apply(1.0 / 60.0, "", 0.0)
		var t := 0.0
		while t < want: t += 1.0 / 60.0; a.poses.apply(1.0 / 60.0, mv, t)
		var mid := Vector3(0.1, float(args[2]), 0)
		cam.global_position = mid + views[args[3]]; cam.look_at(mid); cam.current = true
		await process_frame; await process_frame
		var img := root.get_texture().get_image(); var s := img.get_height()
		img = img.get_region(Rect2i((img.get_width() - s) / 2, 0, s, s)); img.resize(cell, cell); img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(0, 0, cell, cell), Vector2i(i * cell, 0))
	sheet.save_png(args[0]); print("CLOSEUP ok"); quit()
