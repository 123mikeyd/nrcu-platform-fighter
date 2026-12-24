extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
    var scene = load("res://scenes/main.tscn").instantiate()
    root.add_child(scene)
    await process_frame
    scene.show_setup()
    await process_frame
    var setup = scene.setup
    var roster = setup.roster
    print("SELECT roster=", setup.ORDER, " count=", setup.ORDER.size())
    print("SELECT bounds=", roster.position, " size=", roster.size, " minimum=", roster.get_combined_minimum_size())
    for tile in roster.get_children(): print("SELECT_TILE ", tile.name, " ", tile.position.x, " ", tile.size.x, " min=", tile.get_combined_minimum_size().x)
    var last_tile = roster.get_child(roster.get_child_count() - 1)
    var ok = "fleety" in setup.tiles and "quark" in setup.tiles and roster.position.x + last_tile.position.x + last_tile.size.x <= 1280.0 and roster.get_combined_minimum_size().x <= roster.size.x + 1.0
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
        get_root().get_texture().get_image().save_png("user://fleety-quark-select.png")
    print("SELECT_FLEETY_QUARK_", "PASS" if ok else "FAIL")
    quit(0 if ok else 1)
