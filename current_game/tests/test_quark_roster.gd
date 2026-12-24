extends SceneTree
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, title: String) -> void:
    checks += 1
    print(("PASS " if ok else "FAIL ") + title)
    if not ok: failures += 1
func ticks(n: int) -> void:
    for i in n: await physics_frame
func key(code: Key, down: bool) -> void:
    var e := InputEventKey.new()
    e.keycode = code
    e.physical_keycode = code
    e.pressed = down
    Input.parse_input_event(e)
    Input.flush_buffered_events()
func place(a, b, gap: float, facing: float) -> void:
    a.reset_fighter(Vector3(-gap * facing, 0, 0), true)
    b.reset_fighter(Vector3.ZERO, true)
    a.facing = facing
    b.facing = -facing
    a.velocity = Vector3.ZERO
    b.velocity = Vector3.ZERO
func run() -> void:
    var config = load("res://scripts/match_config.gd")
    check("quark" in config.CHARACTERS and "quark" in load("res://scripts/roster.gd").ids(), "Quark in private roster")
    for path in ["res://quark/quark.glb", "res://assets/character_select/quark_full.png", "res://assets/character_select/quark_icon.png", "res://assets/costume_previews/quark_01.png"]:
        check(ResourceLoader.exists(path), "resource %s" % path)
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    var slots = config.default_slots()
    slots[0].character = "quark"
    slots[1].character = "teknium"
    slots[1].kind = "human"
    slots[2].kind = "empty"
    slots[3].kind = "empty"
    check(config.validate(slots, false).is_empty(), "Quark vs Teknium slots valid")
    check(stage.start_match(slots, false), "normal production match starts")
    await ticks(235)
    var a = stage.fighters[0]
    var b = stage.fighters[1]
    check(a.character_id == "quark" and a.get_script().resource_path == "res://quark/fighter.gd" and b.character_id == "teknium", "Quark subclass and Teknium opponent live")
    check(a.skeleton.get_bone_count() == 66 and a.skeleton.find_children("*", "MeshInstance3D", true, false)[0].is_visible_in_tree(), "approved Quark skinned model visible")
    for direction in [1.0, -1.0]:
        for action in [KEY_F, KEY_G]:
            for gap in [1.21, 3.15]:
                place(a, b, gap, direction)
                await ticks(18)
                check(a.is_grounded() and a.controls_enabled, "Quark grounded and actionable")
                key(action, true)
                await ticks(5)
                key(action, false)
                await ticks(38)
                var close: bool = gap < 2.0
                var damage_ok: bool = is_equal_approx(b.damage_percent, 5.0) if action == KEY_F and close else (b.damage_percent > 6.0 and b.damage_percent < 10.0) if action == KEY_G and close else is_zero_approx(b.damage_percent)
                var expected_move := "PALM STRIKE" if action == KEY_F else "Overload"
                check(a.last_move == expected_move and damage_ok, "Quark %s facing %s gap %.2f move %s damage %.1f close=%s" % ["F" if action == KEY_F else "G", str(direction), gap, a.last_move, b.damage_percent, close])
                if DisplayServer.get_name() != "headless" and direction == 1.0 and action == KEY_F and gap < 2.0:
                    await RenderingServer.frame_post_draw
                    get_root().get_texture().get_image().save_png("user://quark-match.png")
    print("QUARK_ROSTER checks=%d failures=%d" % [checks, failures])
    if failures == 0: print("QUARK_ROSTER_COMPLETE")
    quit(1 if failures else 0)
