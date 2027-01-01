extends SceneTree
# godot --path . -s res://newcomers/sudonightwing/select_art.gd
# Writes SudoNightwing's select-screen pictures from the game's own model, so the ninjato on his back is in them
# (the shared Blender tool renders the bare model, which has no sword):
#   assets/character_select/sudonightwing_full.png (382 x 861), sudonightwing_icon.png (382 x 510),
#   assets/costume_previews/sudonightwing_01.png (382 x 861)
func _initialize() -> void: call_deferred("run")
func ticks(n: int) -> void:
	for i in n: await physics_frame
func run() -> void:
	var arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
	var C = load("res://scripts/match_config.gd"); var slots = C.default_slots()
	slots[0].character = "sudonightwing"; slots[0].costume = C.default_costume("sudonightwing"); slots[1].kind = "human"; slots[2].kind = "empty"; slots[3].kind = "empty"
	arena.start_match(slots, false); arena._cancel_ready(); await ticks(10)
	var a = arena.fighters[0]
	a.controls_enabled = true; a.reset_fighter(Vector3.ZERO, true); await ticks(40)
	a.set_physics_process(false); a.velocity = Vector3.ZERO; a.facing = 1.0; a._visual_root.scale.x = 1.0
	a.frame_clock = 0.0
	for i in 30: a.poses.apply(1.0 / 60.0, "", 0.0)
	a.poses.gear.fit()
	var vp := SubViewport.new()
	vp.size = Vector2i(764, 1722); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var copy: Node3D = a._visual_root.duplicate()
	vp.add_child(copy); copy.global_transform = Transform3D.IDENTITY
	for n in copy.find_children("*", "Label3D", true, false): n.hide()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.62, 0.66, 0.76); env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	for row in [[Vector3(-48, 35, 0), 1.5], [Vector3(-20, -150, 0), 0.9]]:
		var sun := DirectionalLight3D.new(); sun.rotation_degrees = row[0]; sun.light_energy = row[1]; vp.add_child(sun)
	var cam := Camera3D.new(); vp.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var top := 1.86; var low := -0.02
	cam.size = (top - low) / 0.93
	var mid := Vector3(0.0, (top + low) * 0.5, 0)
	cam.global_position = mid + Vector3(0.62, 0.06, 0.78).normalized() * 8.0
	cam.look_at(mid); cam.current = true
	for i in 6: await process_frame
	var img: Image = vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var icon: Image = img.get_region(Rect2i(0, 0, 764, 1020))
	img.resize(382, 861, Image.INTERPOLATE_LANCZOS)
	icon.resize(382, 510, Image.INTERPOLATE_LANCZOS)
	print("ART ", img.save_png("res://assets/character_select/sudonightwing_full.png"), " ", icon.save_png("res://assets/character_select/sudonightwing_icon.png"), " ", img.save_png("res://assets/costume_previews/sudonightwing_01.png"))
	vp.queue_free(); arena.queue_free(); await ticks(3); OS.delay_msec(300); await ticks(2)
	quit()
