extends SceneTree
var count := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
    count += 1
    print(("PASS " if ok else "FAIL ") + label)
    if not ok: failures += 1
func ticks(n: int) -> void:
    for i in n: await physics_frame
func key(code: Key, pressed: bool) -> void:
    var e := InputEventKey.new(); e.keycode = code; e.physical_keycode = code; e.pressed = pressed
    Input.parse_input_event(e); Input.flush_buffered_events()
func run() -> void:
    var config = load("res://scripts/match_config.gd")
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game); await process_frame
    var slots = config.default_slots()
    slots[0].character = "fleety"
    slots[1].character = "quark"
    slots[1].kind = "human"
    slots[2].kind = "empty"
    slots[3].kind = "empty"
    check(config.validate(slots, false).is_empty(), "newcomer matchup valid")
    check(game.start_match(slots, false), "newcomer matchup starts in production arena")
    await ticks(235)
    var fleet = game.fighters[0]
    var quark = game.fighters[1]
    check(fleet.character_id == "fleety" and quark.character_id == "quark", "both actual newcomers spawned")
    fleet.reset_fighter(Vector3(-1.14, 0, 0), true)
    quark.reset_fighter(Vector3.ZERO, true)
    fleet.facing = 1
    quark.facing = -1
    await ticks(18)
    key(KEY_F, true); await ticks(4); key(KEY_F, false); await ticks(26)
    check(quark.damage_percent > 0, "Fleety real palm contacts Quark")
    fleet.reset_fighter(Vector3.ZERO,  true)
    quark.reset_fighter(Vector3(1.21, 0, 0), true)
    fleet.facing = 1
    quark.facing = -1
    await ticks(18)
    key(KEY_PERIOD, true); await ticks(4); key(KEY_PERIOD, false); await ticks(42)
    check(fleet.damage_percent > 0, "Quark real P2 special contacts Fleety")
    check(fleet.controls_enabled and quark.controls_enabled, "both regain control")
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
        get_root().get_texture().get_image().save_png("user://newcomers-match.png")
    print("NEWCOMERS_MATCH checks=%d failures=%d" % [count, failures])
    if failures == 0: print("NEWCOMERS_MATCH_COMPLETE")
    quit(1 if failures else 0)
