extends SceneTree

var failures := 0
var shots := OS.get_environment("STAGE_SHOTS")

func _initialize(): call_deferred("run")

func check(ok: bool, message: String):
    print(("PASS " if ok else "FAIL ") + message)
    if not ok: failures += 1

func sees_shelf(theme: Node) -> bool:
    for mesh in theme.find_children("*", "MeshInstance3D", true, false):
        var m = mesh.material_override
        if mesh.is_visible_in_tree() and mesh.global_position.z < -3 and m is StandardMaterial3D and m.albedo_texture and m.albedo_texture.resource_path == "res://assets/menu/shelf_background.png": return true
    return false

func run():
    ProjectSettings.set_setting("release/small_browser", true)
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var slots = load("res://scripts/match_config.gd").default_slots()
    slots[0].character = "witcheer"; slots[1].character = "doge_man"; slots[1].kind = "human"
    slots[2].kind = "empty"; slots[3].kind = "empty"
    for level in ["toy_room", "meadow"]:
        game.setup.level.select(game.SetupScript.LEVEL_IDS.find(level)); game.start_match(slots.duplicate(true), false); game._cancel_ready()
        await physics_frame
        var a = game.player_one; var b = game.player_two
        if level == "toy_room": check(game.stage_theme.get_node("ToyRoom/Toy_teknium").global_position.z < -20.0 and not sees_shelf(game.stage_theme), "the toys stand on shelves well behind the fight, and the old picture is gone")
        else:
            var bank = game.stage_theme.get_node("EarthBanks")
            var floor_shape = game.get_node("MainPlatform").get_child(1)
            var underside: float = floor_shape.global_position.y - floor_shape.shape.size.y * 0.5
            var near_low := INF
            for v in bank.mesh.get_faces():
                if v.z >= -2.5: near_low = minf(near_low, v.y)
            var bounds = preload("res://scripts/stage_bounds.gd")
            check(is_equal_approx(near_low, -24.0) and is_equal_approx(near_low, underside), "original deep dirt bank and solid underside agree")
            var space = game.get_world_3d().direct_space_state
            for side in [-1.0,1.0]:
                for y in [-3.0, bounds.bottom + 0.1, -22.0]:
                    var wall = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(side*14,y,0),Vector3(side*10,y,0),1))
                    check(wall.get("collider") == game.get_node("MainPlatform") and is_equal_approx(absf(wall.position.x),12.0), "solid Meadow wall at side %s height %s" % [side,y])
                a.global_position = Vector3(side*14,-5,0)
                var hit = a.move_and_collide(Vector3(-side*5,0,0))
                check(hit != null and hit.get_collider() == game.get_node("MainPlatform") and side*a.global_position.x >= 12.0, "fighter stopped outside dirt on side %s" % side)
                var outside = PhysicsRayQueryParameters3D.create(Vector3(side*14,1,0),Vector3(side*14,bounds.bottom-1,0),1)
                check(space.intersect_ray(outside).is_empty(), "can still fall beside the hill on side %s" % side)
                var lip = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(side*11.8,2,0),Vector3(side*11.8,-2,0),1))
                check(lip.get("collider") == game.get_node("MainPlatform") and absf(lip.position.y + 0.05) < 0.001, "unchanged landing height on side %s" % side)
        if shots != "":
            for i in 100:
                a.global_position = Vector3(12.65,-3.8,0) if level == "meadow" else Vector3(-4,0,0)
                b.global_position = Vector3(8,0,0) if level == "meadow" else Vector3(4,0,0)
                a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO
                await process_frame
            await RenderingServer.frame_post_draw
            check(root.get_texture().get_image().save_png(shots + "_" + level + ".png") == OK, "match camera captured")
    print("STAGE_SIGHTLINES_COMPLETE failures=", failures)
    quit(1 if failures else 0)
