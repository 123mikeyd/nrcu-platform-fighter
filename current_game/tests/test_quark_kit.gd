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
const FOES := ["teknium", "doge_man", "ggb", "turbofit", "don_piedro", "witcheer", "mephisto", "flownium", "fleety", "quark"]
func fwd(face: int) -> Key: return KEY_D if face == 1 else KEY_A
func back(face: int) -> Key: return KEY_A if face == 1 else KEY_D
func hit(dir: int, hold := 3) -> void:
    if dir: key(dir, true)
    key(KEY_F, true); await ticks(hold); key(KEY_F, false)
    if dir: key(dir, false)
func run() -> void:
    var ground := {"PALM STRIKE": [0, 5.0], "PHASE SWIPE": [1, 10.0], "SPARK UPPERCUT": [KEY_W, 8.0], "ENERGY SWEEP": [KEY_S, 7.0]}
    for foe in FOES:
        for face in [1, -1]:
            # A fresh match per side: crossing them over by teleport leaves a stale body push.
            await launch("quark", foe)
            var a = arena.fighters[0]; var b = arena.fighters[1]
            for label in ground:
                await place(a, b, 1.05, face)
                var dir: int = ground[label][0]
                await hit(fwd(face) if dir == 1 else dir)
                await ticks(30)
                check(a.last_move == label and is_equal_approx(b.damage_percent, ground[label][1]), "%s vs %s face %d dmg %.1f gap %.2f did %s" % [label, foe, face, b.damage_percent, absf(b.position.x - a.position.x), a.last_move])
            await place(a, b, -1.15, face, 0.7)
            await hit(back(face), 14); await ticks(30)
            check(a.last_move == "BACK-PHASE ELBOW" and is_equal_approx(b.damage_percent, 10.0) and a.facing == face, "BACK-PHASE ELBOW vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
            await place(a, b, 1.05, face)
            for i in 3:
                await hit(0, 2); await ticks(9)
            await ticks(40)
            check(a.last_move == "RING BREAKER" and is_equal_approx(b.damage_percent, 17.0), "3-hit string vs %s face %d dmg %.1f" % [foe, face, b.damage_percent])
            # aerials
            for row in [["CRACKLING FIELD", 0, 1.1, 0.9], ["PHASE SLASH", 1, 1.0, 0.95], ["PHASE DIVE", KEY_S, 0.15, 3.2]]:
                await place(a, b, row[2], face, row[3])
                await hit(fwd(face) if row[1] == 1 else row[1])
                await ticks(45)
                check(a.last_move == row[0] and b.damage_percent > 0, "%s vs %s face %d dmg %.1f" % [row[0], foe, face, b.damage_percent])
    await launch("quark", "teknium")
    var a = arena.fighters[0]; var b = arena.fighters[1]
    for face in [1, -1]:
        await place(a, b, 6.0, face)
        for i in 3: await hit(0, 2)
        await ticks(60)
        check(a.last_move == "RING BREAKER", "three fast taps on a miss still finish the string")
        await place(a, b, 6.0, face)
        await hit(0, 2); await ticks(40)
        check(a.last_move == "PALM STRIKE" and a.attack_cooldown <= 0 and a.move_name == "", "one tap is one palm and returns control")
        # running attack
        await place(a, b, 5.0, face)
        key(fwd(face), true)
        for i in 60:
            await ticks(1)
            if absf(a.global_position.x - b.global_position.x) < 2.2: break
        key(KEY_F, true); await ticks(3); key(KEY_F, false); await ticks(18); key(fwd(face), false); await ticks(20)
        check(a.last_move == "PHASE LUNGE" and is_equal_approx(b.damage_percent, 9.0), "running attack is Phase Lunge, dmg %.1f" % b.damage_percent)
        # up air against someone overhead. Hold them there: near the floor he lands before the hand is up.
        for row in [[1.8, 8.0], [3.0, 0.0]]:
            await place(a, b, 6.0, face)
            b.set_physics_process(false)
            a.global_position = Vector3(0, 3.0, 0); a.velocity = Vector3.ZERO
            b.global_position = a.global_position + Vector3(0.1, row[0], 0)
            await ticks(2)
            key(KEY_W, true); key(KEY_F, true)
            for i in 30:
                if i == 3: key(KEY_W, false); key(KEY_F, false)
                b.global_position = a.global_position + Vector3(0.1, row[0], 0)
                await ticks(1)
            b.set_physics_process(true)
            check(a.last_move == "ENERGY POP" and is_equal_approx(b.damage_percent, row[1]), "ENERGY POP at %.1f m overhead does %.0f, dmg %.1f" % [row[0], row[1], b.damage_percent])
        # misses
        for dir in [0, 1, KEY_W, KEY_S]:
            await place(a, b, 3.4, face)
            await hit(fwd(face) if dir == 1 else dir); await ticks(35)
            check(b.damage_percent == 0, "%s misses at 3.4" % a.last_move)
        # behind him is safe from a forward strike
        await place(a, b, -1.0, face)
        await hit(0); await ticks(30)
        check(b.damage_percent == 0, "palm does not hit behind him")
        # getting hit clears the attack
        await place(a, b, 1.05, face)
        key(KEY_F, true); await ticks(2); key(KEY_F, false)
        a.receive_hit(9, Vector3(-face, 0.4, 0), 6.0); await ticks(12)
        check(a.move_name == "" and b.damage_percent == 0, "a hit interrupts his strike")
    # planted feet: idle must not skate or sink
    await place(a, b, 5, 1); await ticks(30)
    var low := 9.0; var high := -9.0; var drift := 0.0; var at := []
    for i in 120:
        await ticks(1)
        for n in ["mixamorig_LeftFoot", "mixamorig_RightFoot"]:
            var p: Vector3 = (a.skeleton.global_transform * a.skeleton.get_bone_global_pose(a.skeleton.find_bone(n))).origin
            low = minf(low, p.y - a.global_position.y); high = maxf(high, p.y - a.global_position.y)
            if n.ends_with("LeftFoot"):
                if at.is_empty(): at = [p]
                drift = maxf(drift, at[0].distance_to(p))
    check(high - low < 0.012 and drift < 0.005, "idle feet planted: range %.4f drift %.4f" % [high - low, drift])
    # specials are untouched
    await place(a, b, 5, 1)
    key(KEY_W, true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(KEY_W, false); await ticks(4)
    check(a.last_move == "Quantum Leap" and a.live_rings.size() == 3 and a.recovery_spent, "Quantum Leap leaves three rings")
    await ticks(70)
    key(KEY_S, true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(KEY_S, false); await ticks(3)
    check(a.last_move == "Collapse / Relocate" and a.live_rings.size() == 2, "Collapse spends a ring")
    await place(a, b, 5, 1)
    key(KEY_G, true); await ticks(110); key(KEY_G, false); await ticks(4)
    check(is_equal_approx(a.damage_percent, 8.0), "full Overload costs him 8, got %.1f" % a.damage_percent)
    await ticks(60)
    check(a.fx.active_count() == 0 and a.fx.ribbon.is_empty(), "effects clean themselves up")
    check(a.fx.get_child_count() <= a.fx.MAX_LIVE + 2, "effect pool bounded: %d" % a.fx.get_child_count())
    # stepping out of a ring into an airborne fighter must not launch both
    for up in [1.4, 2.2]:
        await place(a, b, 2.4, 1); b.position.y = up; b.velocity = Vector3.ZERO
        a.spawn_ring(b.global_position + Vector3(0, 0.8, 0))
        key(KEY_S, true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(KEY_S, false)
        var top := 0.0
        for i in 60:
            await ticks(1)
            top = maxf(top, maxf(a.position.y, b.position.y))
        check(top < 4.0 and absf(a.position.x - b.position.x) > 0.8, "Collapse into an airborne fighter separates cleanly: top %.2f gap %.2f" % [top, absf(a.position.x - b.position.x)])
    # the CPU can use him
    await launch("quark", "teknium", "bot")
    a = arena.fighters[0]; b = arena.fighters[1]
    a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(1, 0, 0), true)
    var used := {}
    var dealt := 0.0
    for i in 3600:
        await ticks(1)
        used[a.last_move] = true
        if b.damage_percent > 60: dealt += b.damage_percent; b.reset_fighter(Vector3(1, 0, 0), true)
        if i % 900 == 899: a.reset_fighter(Vector3(-3, 0, 0), true)
    dealt += b.damage_percent
    used.erase("")
    check(dealt > 10, "CPU Quark lands hits: %.1f with %s" % [dealt, used.keys()])
    print("QUARK_KIT_COMPLETE checks=%d failures=%d" % [checks, failures])
    quit(1 if failures else 0)
