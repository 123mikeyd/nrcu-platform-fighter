extends SceneTree

func _initialize():
    run.call_deferred()

func run():
    var cache = root.get_node("MatchPreparation")
    var failures := 0
    for look in ["flownium", "suit", "jacket", "01", "02", "03", "04"]:
        cache.select_resources([{"kind":"human", "character":"bobo", "costume":look}], "fortress")
        # Fixed-FPS headless tests can run thousands of frames before threaded IO finishes.
        var deadline := Time.get_ticks_msec() + 10000
        while not cache.is_ready() and cache.failures.is_empty() and Time.get_ticks_msec() < deadline:
            OS.delay_msec(1)
            await process_frame
        var ok: bool = cache.is_ready() and cache.failures.is_empty()
        ok = ok and cache.held.get("res://assets/bobo/bobo.glb") is PackedScene
        if look.is_valid_int():
            for suffix in ["Albedo", "MetalRough"]:
                ok = ok and cache.held.get("res://assets/costumes/bobo/%s/Bobo_%s_%s.png" % [look, look, suffix]) is Texture2D
        else:
            var scene = preload("res://scripts/flownium_look.gd").table().looks[look].scene
            ok = ok and cache.held.get(scene) is PackedScene
        print(look, " ready=", ok, " desired=", cache.desired)
        if not ok: failures += 1
    var menu = preload("res://scripts/temple_match_setup.gd").new()
    if menu.display_name("bobo") != "Flownium":
        print("FAIL roster/stage name: ", menu.display_name("bobo"))
        failures += 1
    var images := []
    for id in preload("res://scripts/match_config.gd").costume_ids("bobo"):
        var texture = menu.figure_texture("bobo", id)
        if not texture or texture.get_image().get_used_rect().size.y < 100 or texture in images:
            print("FAIL preview: ", id)
            failures += 1
        images.append(texture)
    menu.free()
    print("Flownium preparation + menu failures: ", failures)
    quit(1 if failures else 0)
