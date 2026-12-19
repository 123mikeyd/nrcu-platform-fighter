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
    p.controls_enabled = true
    p.attack_cooldown = 0.045
    key(KEY_S,true)
    key(KEY_G,true)
    key(KEY_G,false)
    key(KEY_S,false)
    assert(p._intent == "special" and p._intent_aim == Vector2.DOWN)
    for i in 2:
        p._physics_process(1.0/60)
        assert(not p.teknium_specials.grenade)
    p._physics_process(1.0/60)
    assert(is_instance_valid(p.teknium_specials.grenade) and p._intent == "")
    var first = p.teknium_specials.grenade
    p._physics_process(1.0/60)
    assert(first == p.teknium_specials.grenade)
    p.attack_cooldown = 0.08
    key(KEY_J,true);key(KEY_J,false)
    assert(p._intent == "attack")
    p._intent_until = Time.get_ticks_msec()-1
    p._physics_process(1.0/60)
    assert(p._intent == "")
    key(KEY_F,true);key(KEY_F,false)
    assert(p._intent == "attack")
    p._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
    assert(p._intent == "")
    p.attack_cooldown = 0.0
    p.velocity.x = 0.0
    key(KEY_D,true);key(KEY_D,false)
    p._physics_process(1.0/60)
    assert(p.velocity.x > 0.0)
    print("PASS: between-tick movement, buffered S+G on first legal tick, no repeats, expiry, focus reset")
    arena.queue_free()
    await process_frame
    await process_frame
    quit()
