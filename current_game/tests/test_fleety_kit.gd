extends SceneTree
# Mike-approved later Fleety kit; exercises the production start_match and input sampler.
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
    checks += 1
    if not ok: failures += 1
    print(("PASS " if ok else "FAIL ") + label)
func ticks(n: int) -> void:
    for i in n: await physics_frame
func key(code: Key, pressed: bool) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.pressed = pressed
    Input.parse_input_event(event)
    Input.flush_buffered_events()
func tap(code: Key) -> void:
    key(code, true)
    await ticks(2)
    key(code, false)
func _initialize() -> void: call_deferred("run")
func run() -> void:
    var arena = load("res://scenes/main.tscn").instantiate()
    root.add_child(arena)
    await process_frame
    var slots = load("res://scripts/match_config.gd").default_slots()
    slots[0].character = "fleety"
    slots[1].character = "teknium"
    slots[1].kind = "human"
    slots[2].kind = "empty"
    slots[3].kind = "empty"
    check(arena.start_match(slots, false), "production start_match")
    arena._cancel_ready()
    await ticks(8)
    var a = arena.fighters[0]
    var b = arena.fighters[1]
    a.controls_enabled = true
    b.controls_enabled = true
    check(a.character_id == "fleety" and b.character_id == "teknium" and a.controls_enabled, "live human slots")
    # Direction first: sampled at the F/G edge. Every input releases before the next.
    var routes = [
        ["Business Casual", KEY_F, 0, false],
        ["Executive Decision", KEY_F, KEY_D, false],
        ["Promotion", KEY_F, KEY_W, false],
        ["Budget Cuts", KEY_F, KEY_S, false],
        ["Pocket Check", KEY_F, 0, true],
        ["Bounced Cheque", KEY_F, KEY_D, true],
        ["Kickback", KEY_F, KEY_A, true],
        ["Shakedown", KEY_F, KEY_W, true],
        ["Bear Market", KEY_F, KEY_S, true],
        ["Loose Change", KEY_G, 0, false],
        ["Overdraft", KEY_G, KEY_D, false],
        ["Corporate Ladder", KEY_G, KEY_W, false],
        ["Insufficient Funds", KEY_G, KEY_S, false]
    ]
    for face in [1, -1]:
        for row in routes:
            for hit in [true, false] if row[0] in ["Business Casual", "Executive Decision", "Overdraft", "Bear Market"] else [false]:
                var distance = 1.02 if hit else (7.5 if row[0] == "Overdraft" else 3.8)
                a.reset_fighter(Vector3(-face * distance, 0, 0), true)
                b.reset_fighter(Vector3.ZERO, true)
                a.facing = face
                b.facing = -face
                await ticks(6)
                if row[3]:
                    a.position.y = 1.25
                    a.velocity.y = 0
                    await ticks(2)
                if row[2]: key(row[2] if face == 1 or row[2] in [KEY_W, KEY_S] else KEY_A if row[2] == KEY_D else KEY_D, true)
                await tap(row[1])
                var label = a.last_move
                if row[2]: key(row[2] if face == 1 or row[2] in [KEY_W, KEY_S] else KEY_A if row[2] == KEY_D else KEY_D, false)
                check(label == row[0], "%s face=%d hit=%s route=%s" % [row[0], face, hit, label])
                await ticks(28)
                if row[0] in ["Business Casual", "Executive Decision", "Overdraft", "Bear Market"]:
                    check((b.damage_percent > 0) == hit, "%s contact face=%d hit=%s damage=%.1f" % [row[0], face, hit, b.damage_percent])
                if row[0] == "Loose Change": check(b.damage_percent == 0, "Loose Change is not a projectile")
    for row in [["Promotion", KEY_W, false, true], ["Budget Cuts", KEY_S, false, false], ["Bounced Cheque", KEY_D, true, false], ["Loose Change", 0, false, false]]:
        a.reset_fighter(Vector3(-1.0, 0, 0), true); b.reset_fighter(Vector3.ZERO, true)
        a.facing = 1; b.facing = -1
        await ticks(6)
        if row[2]: a.position.y = 0.9; a.velocity.y = 0
        if row[3]: b.position.y = 0.9; b.velocity.y = 0
        await ticks(2)
        if row[1]: key(row[1], true)
        await tap(KEY_G if row[0] == "Loose Change" else KEY_F)
        if row[1]: key(row[1], false)
        await ticks(28)
        check(b.damage_percent > 0, "%s connects against %s target (%.1f)" % [row[0], "elevated" if row[3] else "grounded", b.damage_percent])
    # A rear aerial must hit behind the facing, never silently use the front arc.
    for face in [1, -1]:
        a.reset_fighter(Vector3.ZERO, true); b.reset_fighter(Vector3(-face * 1.02, 0, 0), true)
        a.facing = face; b.facing = face
        await ticks(40)
        a.position.x = face * 3.0; b.position.x = a.position.x - face * 1.25
        a.velocity = Vector3.ZERO; b.velocity = Vector3.ZERO
        a.wind_push_x = 0; b.wind_push_x = 0
        a.position.y = 1.25; a.velocity.y = 0
        await ticks(2)
        print("REAR_PRE face=",face," a=",a.position," b=",b.position," v=",b.velocity," wind=",b.wind_push_x)
        key(KEY_A if face == 1 else KEY_D, true)
        await tap(KEY_F)
        key(KEY_A if face == 1 else KEY_D, false)
        await ticks(26)
        check(a.last_move == "Kickback" and b.damage_percent > 0, "Kickback contacts behind face=%d move=%s damage=%.1f gap=%.2f" % [face, a.last_move, b.damage_percent, (b.position.x-a.position.x)*face])
    # The neutral aerial hits once on each side, never a multi-frame damage loop. (tests/test_fleety_airs.gd
    # covers where every air attack hits and misses, and what each one does.)
    for way in [-1, 1]: # the side in front of him last: the next check resets him onto that side's ground
        a.reset_fighter(Vector3.ZERO, true); b.reset_fighter(Vector3(way * 1.1, 0, 0), true)
        a.facing = 1; b.facing = -way
        await ticks(6)
        a.position.y = 0.7; a.velocity.y = 0
        await ticks(2)
        var left_arm = a.sk.find_bone("LeftArm")
        var idle_arm_pose = a.sk.get_bone_pose_rotation(left_arm)
        await tap(KEY_F); await ticks(8)
        check(a.last_move == "Pocket Check" and a.sk.get_bone_pose_rotation(left_arm).angle_to(idle_arm_pose) > 0.3, "Pocket Check flings the arms wide")
        for i in 14:
            b.position.x = a.position.x + way * 1.1
            b.velocity = Vector3.ZERO
            await ticks(1)
        check(is_equal_approx(b.damage_percent, 6.0), "Pocket Check hits a target on side %d exactly once (%.1f)" % [way, b.damage_percent])
        await ticks(90) # let the target finish reeling before the next check
    # A second tap brings the double kick, but holding F does not auto-repeat.
    a.reset_fighter(Vector3(-1.3, 0, 0), true); b.reset_fighter(Vector3.ZERO, true)
    a.facing = 1; b.facing = -1
    await ticks(6)
    key(KEY_F, true); await ticks(18); check(a.last_move == "Business Casual" and a.combo_step == 1, "held F is one elbow")
    key(KEY_F, false); await ticks(4)
    await tap(KEY_F); await ticks(15)
    print("COMBO_GAP step2=",(b.position.x-a.position.x)," target_y=",b.position.y)
    await tap(KEY_F)
    check(a.last_move == "Business Casual" and a.combo_step == 2, "without a Last Cent the string ends on the double kick")
    await ticks(25)
    check(b.damage_percent >= 12, "Business Casual follow-ups connect at ordinary starting range (%.1f)" % b.damage_percent)
    # Meter earned through real running input; consumed once by reverse Overdraft.
    a.reset_fighter(Vector3(-5, 0, 0), true); b.reset_fighter(Vector3(5, 0, 0), true)
    a.facing = 1; await ticks(6)
    key(KEY_D, true); await ticks(52); key(KEY_D, false)
    check(a.last_cent, "running earns Last Cent")
    await tap(KEY_G); await ticks(5) # neutral Loose Change, no meter spend
    check(a.last_cent, "neutral special preserves meter")
    await ticks(35)
    key(KEY_D, true); await tap(KEY_G); key(KEY_D, false)
    check(a.last_move == "Overdraft", "side G starts dash")
    key(KEY_A, true); await tap(KEY_G); key(KEY_A, false)
    check(not a.last_cent and a.last_move == "Overdraft", "reverse dash spends Last Cent")
    await ticks(35)
    check(not a.last_cent, "meter not re-earned without running")
    # A stored cent is optional and adds one spinning back kick, never auto-spent.
    a.reset_fighter(Vector3(-5, 0, 0), true); b.reset_fighter(Vector3(5, 0, 0), true)
    a.facing = 1; await ticks(6)
    key(KEY_D, true); await ticks(52); key(KEY_D, false)
    check(a.last_cent, "combo extension starts with earned cent")
    a.position.x = -1.3; a.velocity = Vector3.ZERO
    b.position.x = 0; b.velocity = Vector3.ZERO
    await ticks(5)
    await tap(KEY_F); await ticks(15)
    await tap(KEY_F); await ticks(15)
    check(a.last_cent and a.combo_step == 2, "elbow and double kick keep the optional cent")
    await tap(KEY_F); await ticks(20)
    check(a.combo_step == 3 and not a.last_cent, "third F spends it on the spinning back kick")
    await ticks(28)
    check(b.damage_percent >= 26, "elbow, both kicks and the spinning kick all connect (%.1f)" % b.damage_percent)
    # Running + F is a running dropkick, not the standing heel.
    a.reset_fighter(Vector3(-6, 0, 0), true); b.reset_fighter(Vector3(6, 0, 0), true)
    a.facing = 1; await ticks(6)
    key(KEY_D, true); await ticks(44)
    check(a.velocity.x > 6.3, "running speed reached")
    await tap(KEY_F); key(KEY_D, false)
    check(a.last_move == "Late for Work", "running side F routes running dropkick")
    await ticks(38)
    # A mistimed dodge does not create a strike or meter; a real timed punch does.
    a.reset_fighter(Vector3.ZERO, true); b.reset_fighter(Vector3(1.1, 0, 0), true)
    a.facing = 1; b.facing = -1
    await ticks(8)
    key(KEY_S, true); await tap(KEY_G); key(KEY_S, false)
    await ticks(35)
    check(a.damage_percent == 0 and b.damage_percent == 0 and not a.last_cent, "empty counter expires without damage or meter")
    a.reset_fighter(Vector3.ZERO, true); b.reset_fighter(Vector3(1.1, 0, 0), true)
    a.facing = 1; b.facing = -1
    await ticks(8)
    key(KEY_S, true); await tap(KEY_G); key(KEY_S, false)
    await tap(KEY_COMMA); await ticks(12)
    check(a.damage_percent == 0 and a.last_cent and b.damage_percent > 0, "timed dodge blocks ordinary Teknium strike, retaliates, and earns cent (%.1f)" % b.damage_percent)
    # Air up G grants lift and locks out a second activation before landing.
    a.reset_fighter(Vector3(-3, 0, 0), true); b.reset_fighter(Vector3(3, 0, 0), true)
    a.facing = 1; await ticks(8)
    a.position.y = 1.5; a.velocity.y = -1
    await ticks(2)
    key(KEY_W, true); await tap(KEY_G); key(KEY_W, false)
    check(a.last_move == "Corporate Ladder" and a.velocity.y > 0, "air up G arrests fall and climbs")
    await ticks(35)
    check(not a.is_grounded(), "recovery lockout tested before landing")
    a.attack_cooldown = 0; a.move_name = ""; a.last_move = ""
    key(KEY_W, true); await tap(KEY_G); key(KEY_W, false)
    check(a.recovery_used and a.last_move == "", "second recovery activation blocked before landing")
    # Discover the actual positive platform lip instead of assuming a stage width.
    var lip := 0.0
    for i in range(20, 130):
        var x := i * 0.1
        var ray := PhysicsRayQueryParameters3D.create(Vector3(x, 0.35, 0), Vector3(x, -0.6, 0))
        if arena.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
            lip = x - 0.1
            break
    check(lip > 2 and lip < 13, "main platform lip discovered at %.2f" % lip)
    if lip > 2:
        a.reset_fighter(Vector3(lip + 0.65, -0.32, 0), true)
        b.reset_fighter(Vector3.ZERO, true)
        a.facing = 1
        a.velocity.y = -4
        await ticks(2)
        check(not a.is_grounded(), "recovery begins falling outside lip")
        key(KEY_A, true); key(KEY_W, true)
        await tap(KEY_G); key(KEY_W, false)
        await ticks(75); key(KEY_A, false)
        check(a.is_grounded() and a.position.x < lip and a.stocks == 3, "Corporate Ladder returns from right lip (x=%.2f y=%.2f)" % [a.position.x, a.position.y])
    # Opponent's ordinary F must still reach Fleety's inherited receiver.
    a.reset_fighter(Vector3.ZERO, true); b.reset_fighter(Vector3(1.1, 0, 0), true)
    a.facing = 1; b.facing = -1
    await ticks(8)
    await tap(KEY_COMMA); await ticks(22)
    check(a.damage_percent > 0, "baseline Teknium ordinary F damages Fleety")
    arena.queue_free()
    await process_frame
    await process_frame
    print("FLEETY_KIT checks=%d failures=%d" % [checks, failures])
    if failures == 0: print("FLEETY_KIT_COMPLETE")
    quit(1 if failures else 0)
