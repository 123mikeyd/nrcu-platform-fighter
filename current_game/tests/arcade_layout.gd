extends SceneTree

func _initialize():
    run.call_deferred()

func key(code:int, down:bool):
    var e := InputEventKey.new()
    e.keycode = code
    e.pressed = down
    Input.parse_input_event(e)
    Input.flush_buffered_events()

func run():
    var arena = load("res://scenes/main.tscn").instantiate()
    root.add_child(arena)
    var slot = {"character":"teknium","kind":"human","device":-1,"difficulty":"normal","team":0}
    arena._spawn_match_fighter(slot,0,false,{},false,false)
    var p = arena.fighters.back()
    arena.setup.hide()
    arena.set_physics_process(false)
    p.set_physics_process(false)
    p.controls_enabled = true
    var deck := StaticBody3D.new()
    var collider := CollisionShape3D.new()
    var slab := BoxShape3D.new()
    slab.size = Vector3(14,1,3)
    collider.shape = slab
    deck.add_child(collider)
    arena.add_child(deck)
    deck.position.y = 4.5
    p.global_position = Vector3(0,5.1,0)
    await physics_frame
    for i in 18: p._physics_process(1.0/60)
    assert(p.is_grounded())
    var floor_y = p.position.y
    var controls = preload("res://scripts/arcade_input.gd")
    for preset in [1,2,0]:
        arena._apply_layout([preset])
        for player in [1,2]:
            for k in controls.table(player):
                var e = InputEventKey.new()
                e.keycode = k
                assert(controls.action(e,player,-1)==controls.table(player)[k])
                assert(controls.action(e,3-player,-1)=="")
        var aim = [KEY_W,KEY_W,KEY_UP][preset]
        var jump = [KEY_SPACE,KEY_L,KEY_C][preset]
        key(aim,true)
        for i in 3: p._physics_process(1.0/60)
        assert(p.jumps_used==(1 if preset==0 else 0))
        key(aim,false)
        if preset:
            key(jump,true);key(jump,false)
            p._physics_process(1.0/60)
            assert(p.jumps_used==1)
        for i in 80: p._physics_process(1.0/60)
        assert(p.is_grounded())
    print("PASS: layouts, isolated P2, aim without jump, L/C lift and classic W")
    await create_timer(0.65).timeout
    arena.queue_free()
    await process_frame
    await process_frame
    quit()
