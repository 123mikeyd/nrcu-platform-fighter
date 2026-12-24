extends SceneTree
var checks := 0
var failures := 0
var arena
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok: failures += 1
    print(("PASS " if ok else "FAIL ") + label)
func ticks(n: int) -> void:
    for i in n: await physics_frame
func key(code: Key, down: bool) -> void:
    var e := InputEventKey.new()
    e.keycode = code; e.physical_keycode = code; e.pressed = down
    Input.parse_input_event(e)
    Input.flush_buffered_events()
func launch(who: String, foe: String, kind := "human") -> void:
    if arena: arena.free()
    arena = load("res://scenes/main.tscn").instantiate()
    root.add_child(arena)
    await process_frame
    var slots = load("res://scripts/match_config.gd").default_slots()
    slots[0].character = who; slots[0].kind = kind
    slots[1].character = foe; slots[1].kind = "human"
    slots[2].kind = "empty"; slots[3].kind = "empty"
    for s in [slots[0], slots[1]]: s.costume = load("res://scripts/match_config.gd").default_costume(s.character)
    var began: bool = arena.start_match(slots, false)
    if not began:
        check(false, "match starts: %s vs %s" % [who, foe]); print(load("res://scripts/match_config.gd").validate(slots, false)); quit(1); return
    arena._cancel_ready()
    await ticks(8)
    for f in arena.fighters: f.controls_enabled = true
func place(a, b, gap: float, face: int, height := 0.0) -> void:
    # Meet from far apart: teleporting through each other makes the body-push shove them wide.
    b.reset_fighter(Vector3.ZERO, true)
    a.reset_fighter(Vector3(-face * 7.0 * signf(gap), 0, 0), true)
    a.facing = face; b.facing = -face
    await ticks(10)
    a.position = Vector3(-face * gap, height if height > 0 else a.position.y, 0); b.position.x = 0
    a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO
    a.facing = face; b.facing = -face
    await ticks(1)
# Every move a player can reach must either ask for a sound or be on the short list of
# moves that already had one before this version.
func run() -> void:
    var table: Dictionary = load("res://scripts/fighter_sound.gd").MOVES
    var bank := DirAccess.get_files_at("res://assets/fighter_sfx")
    check(bank.size() > 70, "sound bank present")
    for who in table:
        for label in table[who]:
            for i in range(0, table[who][label].size(), 3):
                check(ResourceLoader.exists("res://assets/fighter_sfx/%s.wav" % table[who][label][i]), "%s %s -> %s" % [who, label, table[who][label][i]])
    for who in ["teknium", "doge_man", "ggb", "turbofit", "don_piedro", "witcheer", "mephisto", "flownium", "fleety", "quark"]:
        await launch(who, "teknium")
        var a = arena.fighters[0]; var b = arena.fighters[1]
        var box = a.get_node("FighterSound")
        for air in [false, true]:
            for button in [KEY_F, KEY_G]:
                for dir in [0, KEY_D, KEY_W, KEY_S]:
                    await place(a, b, 1.1, 1, 2.2 if air else 0.0)
                    if who == "quark" and dir == KEY_S and button == KEY_G: a.spawn_ring(a.global_position + Vector3(2, 0.8, 0))
                    a.last_move = ""
                    await ticks(1)
                    box.counts.clear(); box.waiting.clear()
                    if dir: key(dir, true)
                    key(button, true); await ticks(4); key(button, false)
                    if dir: key(dir, false)
                    await ticks(38)
                    var row: Dictionary = table.get(a.character_id, {})
                    var had: bool = (row.has(a.last_move) and row[a.last_move].is_empty()) or a.last_move == "Insufficient Funds"   # an empty guard is silent on purpose
                    var silent: bool = box.counts.is_empty() and box.waiting.is_empty()
                    if a.last_move == "" and silent: print("NOTE nothing happened: %s %s dir %d air %s" % [who, "F" if button == KEY_F else "G", dir, air]); continue
                    check(not silent or had, "%s %s%s dir %d: %s -> %s" % [who, "air " if air else "", "F" if button == KEY_F else "G", dir, a.last_move, "existing sound" if had and silent else str(box.counts.keys())])
                    if a.charging: a.release_special()
                    await ticks(6)
        await place(a, b, 4, 1); box.counts.clear()
        key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(9)
        key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(5)
        check(box.counts.has("jump") and (box.counts.has("air_jump") or box.counts.has("wing_flap")), "%s jump and second jump sound: %s" % [who, box.counts.keys()])
        a.reset_fighter(Vector3(-4, 0, 0), true); await ticks(20)
        check(not box.held.playing, "%s leaves no loop running after a reset" % who)
    print("FIGHTER_SOUND_COMPLETE checks=%d failures=%d" % [checks, failures])
    quit(1 if failures else 0)
