extends SceneTree
# Integration RED: ordinary P1/P2 inputs must route to decided kit moves.
var failures := 0
func _initialize(): call_deferred("run")
func ticks(n: int):
    for i in n: await physics_frame
func press(keycode: Key, down: bool):
    var event := InputEventKey.new()
    event.keycode = keycode
    event.physical_keycode = keycode
    event.pressed = down
    Input.parse_input_event(event)
    Input.flush_buffered_events()
func expect_route(fighter, expected: String):
    var actual: String = fighter.last_move
    print(("PASS " if actual == expected else "FAIL ") + fighter.character_id + " route " + expected + " got " + actual)
    if actual != expected: failures += 1
func run():
    var scene = load("res://scenes/main.tscn").instantiate()
    root.add_child(scene)
    await process_frame
    var config = load("res://scripts/match_config.gd")
    var slots = config.default_slots()
    slots[0].character = "fleety"
    slots[1].character = "quark"
    slots[1].kind = "human"
    slots[2].kind = "empty"
    slots[3].kind = "empty"
    if not config.validate(slots, false).is_empty() or not scene.start_match(slots, false):
        push_error("Fleety vs Quark production match could not start")
        quit(1); return
    await ticks(235)
    var fleety = scene.fighters[0]
    var quark = scene.fighters[1]
    if not fleety.controls_enabled or not quark.controls_enabled:
        push_error("Production match remained locked")
        quit(1); return
    fleety.reset_fighter(Vector3(-2,0,0),true)
    quark.reset_fighter(Vector3(2,0,0),true)
    await ticks(16)
    press(KEY_F,true); await ticks(2); press(KEY_F,false)
    expect_route(fleety,"Business Casual")
    await ticks(40)
    press(KEY_PERIOD,true); await ticks(2); press(KEY_PERIOD,false) # player two's special; it was L before v0.7
    expect_route(quark,"Overload")
    print("APPROVED_KIT_INPUTS failures=",failures)
    quit(1 if failures else 0)
