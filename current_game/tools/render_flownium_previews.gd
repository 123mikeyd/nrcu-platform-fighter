extends "res://tests/newcomer_kit_base.gd"
# Select portrait, icon and card preview of Flownium, rendered from the body of one stage in the kit's own idle
# stance. Needs a window (not --headless):
#   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://tools/render_flownium_previews.gd [-- <out dir> [stage]]
# Writes flownium_full.png (600 px tall, transparent) and flownium_icon.png (292x192, head and shoulders). Without
# an out dir they go into the game: assets/character_select/ and a copy of the portrait to costume_previews/flownium_01.png.
const LAYER := 1 << 18
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var into_game := args.is_empty()
	var out: String = "res://assets/character_select" if into_game else str(args[0]); var stage := int(args[1]) if args.size() > 1 else 2
	await launch("flownium", "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	await place(a, b, 6.0, 1)
	b.global_position.x = 9.5; a.global_position.x = -5.0
	a.set_stage(stage, false); a.poses.idle_time = 0.0
	await ticks(50)
	a.set_physics_process(false); a.set_process(false)
	for node in arena.find_children("*", "Light3D", true, false): node.light_cull_mask &= ~LAYER      # the stage's lights do not reach the portrait
	var mesh: MeshInstance3D = a.skins[stage]
	mesh.layers = LAYER
	var view := SubViewport.new(); view.size = Vector2i(1280, 1600); view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; view.msaa_3d = Viewport.MSAA_4X; view.world_3d = root.world_3d
	root.add_child(view)
	var camera := Camera3D.new(); view.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL; camera.size = 2.5; camera.cull_mask = LAYER
	var at: Vector3 = a.global_position
	var angle := 1.06                                   # from his profile toward the camera: a three-quarter front view
	camera.global_position = at + Vector3(cos(angle) * 9.0, 1.35, sin(angle) * 9.0)
	camera.look_at(at + Vector3(0, 0.92, 0))
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_CLEAR_COLOR
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color(0.95, 0.97, 1.0)
	for spec in [[Vector3(-30, 25, 0), 2.3, Color("fff1df")], [Vector3(-20, 185, 0), 1.8, Color("a3d8ff")], [Vector3(10, 100, 0), 0.55, Color.WHITE]]:
		var light := DirectionalLight3D.new(); root.add_child(light)
		light.rotation_degrees = spec[0]; light.light_energy = spec[1]; light.light_color = spec[2]; light.light_cull_mask = LAYER
	for i in 4: await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	var rect := image.get_used_rect()
	print("used ", rect, " of ", image.get_size())
	if rect.size.y < 400 or rect.position.y < 2 or rect.end.y > image.get_height() - 2: print("ART_FAIL framing"); quit(1); return
	var full := image.get_region(rect)
	var k := 600.0 / rect.size.y
	full.resize(roundi(rect.size.x * k), 600, Image.INTERPOLATE_LANCZOS)
	full.save_png(out + "/flownium_full.png")
	if into_game: full.save_png("res://assets/costume_previews/flownium_01.png")
	# icon: head and shoulders at 1.2 times the portrait's scale, centred on the head
	var head: Vector2 = camera.unproject_position(a.bone_at("Head"))
	var per := 1.2 * k
	var w := roundi(292.0 / per); var h := roundi(192.0 / per)
	var top := rect.position.y - roundi(4.0 / per)
	var icon := Image.create(w, h, false, image.get_format())
	icon.blit_rect(image, Rect2i(roundi(head.x) - w / 2, top, w, h), Vector2i.ZERO)
	icon.resize(292, 192, Image.INTERPOLATE_LANCZOS)
	icon.save_png(out + "/flownium_icon.png")
	print("ART_DONE full ", full.get_size(), " icon ", icon.get_size()); quit()
