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
    for code in [KEY_SPACE, KEY_W]:
        # Two complete presses before the next simulation tick.
        for i in 2:
            key(code,true);key(code,false)
        p._physics_process(1.0/60)
        var first = p.velocity.y
        assert(p.jumps_used==1 and first>0 and p.position.y>floor_y)
        p._physics_process(1.0/60)
        assert(p.jumps_used==2 and p.velocity.y>first)
        print(code,": first velocity ",first," second ",p.velocity.y)
        key(code,true);key(code,false)
        p._physics_process(1.0/60)
        assert(p.jumps_used==2)
        # Simulate an expired input with no wall clock sleep.
        p._jump_presses[0]=0
        for i in 110: p._physics_process(1.0/60)
        assert(p.is_grounded() and p.jumps_used==0)
    key(KEY_SPACE,true)
    for i in 10: p._physics_process(1.0/60)
    assert(p.jumps_used==1 and p.velocity.y>0)
    key(KEY_SPACE,false)
    key(KEY_SPACE,true);key(KEY_SPACE,false)
    p._physics_process(1.0/60)
    assert(p.jumps_used==2)
    for i in 100:
        if p.position.y<floor_y+0.25 and p.velocity.y<0: break
        p._physics_process(1.0/60)
    key(KEY_SPACE,true);key(KEY_SPACE,false)
    for i in 10: p._physics_process(1.0/60)
    assert(p.jumps_used==1 and p.velocity.y>0)
    key(KEY_SPACE,true);key(KEY_SPACE,false)
    p._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
    p._physics_process(1.0/60)
    assert(p.jumps_used==1)
    for i in 95: p._physics_process(1.0/60)
    key(KEY_W,true);key(KEY_G,true);key(KEY_G,false);key(KEY_W,false)
    p._physics_process(1.0/60)
    assert(p.teknium_specials.phase=="rise_charge" and p._jump_presses.is_empty())
    print("PASS: instant lift, rapid Space/W double taps, no third jump, hold, pre-landing buffer, focus loss, Up+G")
    arena.queue_free()
    await process_frame
    await process_frame
    quit()
