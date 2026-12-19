extends SceneTree

func _initialize():
    run.call_deferred()

func run():
    var arena = load("res://scenes/main.tscn").instantiate()
    root.add_child(arena)
    var slot = {"character":"teknium","kind":"human","device":-1,"difficulty":"normal","team":0}
    arena._spawn_match_fighter(slot,0,false,{},false,false)
    var fighter = arena.fighters.back()
    var kit = fighter.teknium_specials
    var previews := Node3D.new()
    arena.add_child(previews)
    kit.warm_effects(Vector3.UP,previews)
    assert(kit.phase=="idle" and not kit.grenade and get_nodes_in_group("teknium_grenades").is_empty())
    kit.finish_warmup()
    previews.free()
    assert(not kit.cue.visible and kit.fx.size()==6)
    var ids = kit.ghosts.map(func(g):return g.node.get_instance_id())
    assert(ids.size()==6)
    for i in 3:
        kit.start(Vector2.DOWN)
        assert(is_instance_valid(kit.grenade) and kit.grenade.has_node("GrenadadaVisual"))
        kit.start(Vector2.DOWN)
        assert(not kit.grenade and fighter.last_move=="REMOTE DETONATION")
        fighter.recovery_spent=false
        kit.start(Vector2.UP)
        assert(kit.phase=="rise_charge")
        for j in 9: kit.afterimage(kit._laser_view())
        assert(kit.ghosts.all(func(g):return g.node.visible))
        kit.cancel()
        assert(kit.ghosts.all(func(g):return not g.node.visible))
        assert(ids==kit.ghosts.map(func(g):return g.node.get_instance_id()))
    print("PASS: warmup isolated, grenade throws and detonations, recovery trail reuse and cancel")
    arena.queue_free()
    await process_frame
    await process_frame
    quit()
