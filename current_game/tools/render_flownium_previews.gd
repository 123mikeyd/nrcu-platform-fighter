extends SceneTree
# Run in graphical Godot, not --headless. Render the same idle fit used by the fighter.
class Stand extends Node3D:
    func is_grounded(): return true

func _initialize():
    run.call_deferred()

func run():
    var view := SubViewport.new()
    view.size = Vector2i(1024, 1280)
    view.transparent_bg = true
    view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    view.msaa_3d = Viewport.MSAA_4X
    root.add_child(view)
    var camera := Camera3D.new()
    view.add_child(camera)
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 4.6
    camera.position = Vector3(3, 1.9, 8)
    camera.look_at(Vector3(0, 1.55, 0))
    camera.environment = Environment.new()
    camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    camera.environment.ambient_light_color = Color(0.58, 0.63, 0.72)
    for spec in [[Vector3(-30, -35, 0), 1.25, Color('fff1df')], [Vector3(-20, 125, 0), 1.8, Color('a3d8ff')], [Vector3(10, 42, 0), 0.55, Color.WHITE]]:
        var light := DirectionalLight3D.new()
        view.add_child(light)
        light.rotation_degrees = spec[0]
        light.light_energy = spec[1]
        light.light_color = spec[2]
    for id in ["flownium", "suit", "jacket"]:
        var stand := Stand.new()
        view.add_child(stand)
        var pivot := Node3D.new()
        stand.add_child(pivot)
        var visual = preload("res://scripts/bobo_player_visual.gd").new()
        pivot.add_child(visual)
        var look = preload("res://scripts/flownium_look.gd").new()
        visual.add_child(look)
        if not look.setup(visual, id):
            quit(1)
            return
        look.set_process(false)
        look._process(0.0)
        for i in 3: await RenderingServer.frame_post_draw
        var image := view.get_texture().get_image()
        var rect := image.get_used_rect()
        print(id, " ", rect)
        if not Rect2i(1, 1, 1022, 1278).encloses(rect) or rect.size.y < 200:
            quit(1)
            return
        image = image.get_region(rect)
        image.resize(roundi(600.0 * rect.size.x / rect.size.y), 600, Image.INTERPOLATE_LANCZOS)
        if image.save_png(preload("res://scripts/match_config.gd").costume_portrait("bobo", id)) != OK:
            quit(1)
            return
        stand.free()
    quit()
