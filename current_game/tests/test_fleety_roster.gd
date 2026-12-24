extends SceneTree

var failed := 0
var checks := 0
func _initialize() -> void: call_deferred("run")
func check(value: bool, label: String) -> void:
    checks += 1
    print(("PASS " if value else "FAIL ") + label)
    if not value: failed += 1
func ticks(n: int) -> void:
    for i in n: await physics_frame
func key(code: Key, pressed: bool) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.pressed = pressed
    Input.parse_input_event(event)
    Input.flush_buffered_events()
func run() -> void:
    var config = load("res://scripts/match_config.gd")
    var roster = load("res://scripts/roster.gd")
    var scope = load("res://scripts/release_scope.gd")
    check("fleety" in config.CHARACTERS and "fleety" in roster.ids() and scope.available("fleety"), "Fleety is selectable")
    check(config.default_costume("fleety") == "01", "Fleety default costume")
    for path in ["res://assets/character_select/fleety_full.png", "res://assets/character_select/fleety_icon.png", "res://assets/costume_previews/fleety_01.png", "res://fleet/fleety.glb"]:
        check(ResourceLoader.exists(path), "resource %s" % path)
    var stage = load("res://scenes/main.tscn").instantiate()
    root.add_child(stage)
    await process_frame
    var slots = config.default_slots()
    slots[0].character = "fleety"
    slots[1].character = "teknium"
    slots[1].kind = "human"
    slots[2].kind = "empty"
    slots[3].kind = "empty"
    check(config.validate(slots, false).is_empty(), "two-human slot configuration valid")
    check(stage.start_match(slots, false), "production match starts")
    await ticks(235)
    var fleety = stage.fighters[0]
    var target = stage.fighters[1]
    check(fleety.character_id == "fleety" and target.character_id == "teknium" and fleety.get_script().resource_path == "res://fleet/runner.gd", "real Fleety and Teknium instantiated")
    check(fleety.sk.get_bone_count() == 24 and fleety.sk.find_children("*", "MeshInstance3D", true, false)[0].is_visible_in_tree(), "visible Fleety skinned rig")
    fleety.reset_fighter(Vector3(-1.14, 0, 0), true)
    target.reset_fighter(Vector3.ZERO, true)
    fleety.facing = 1
    target.facing = -1
    await ticks(18)
    check(fleety.controls_enabled and fleety.is_grounded(), "Fleety actionable and grounded")
    key(KEY_F, true)
    await ticks(4)
    key(KEY_F, false)
    await ticks(26)
    check(target.damage_percent == 6.0, "ordinary F attack connected for six damage")
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
        get_root().get_texture().get_image().save_png("user://fleety-match.png")
    fleety.reset_fighter(Vector3(-2.7, 0, 0), true)
    target.reset_fighter(Vector3.ZERO, true)
    fleety.facing = 1
    target.facing = -1
    await ticks(18)
    key(KEY_F, true)
    await ticks(4)
    key(KEY_F, false)
    await ticks(26)
    check(target.damage_percent == 0.0, "distant F attack whiffs")
    print("FLEETY_ROSTER checks=%d failures=%d" % [checks, failed])
    if failed == 0: print("FLEETY_ROSTER_COMPLETE")
    quit(1 if failed else 0)
