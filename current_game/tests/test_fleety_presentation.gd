extends SceneTree
# Production match, ordinary key edges, and measurements on the visible Fleety skeleton.
var checks := 0
var failures := 0
var arena
var a
var b
func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok: failures += 1
    print(("PASS " if ok else "FAIL ") + message)
func ticks(n: int) -> void:
    for i in n: await physics_frame
func key(code: Key, down: bool) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.pressed = down
    Input.parse_input_event(event)
    Input.flush_buffered_events()
func tap(code: Key) -> void:
    key(code, true)
    await ticks(2)
    key(code, false)
func bone_direction(name: String) -> Vector3:
    a.sk.force_update_all_bone_transforms()
    var bone: int = a.sk.find_bone(name)
    return (a.sk.get_bone_global_pose(bone).basis * Vector3.UP).normalized()
func bone_point(name: String) -> Vector3:
    a.sk.force_update_all_bone_transforms()
    return a.sk.global_transform * a.sk.get_bone_global_pose(a.sk.find_bone(name)).origin
func reset(gap := 4.0, face := 1) -> void:
    a.reset_fighter(Vector3(-face * gap, 0, 0), true)
    b.reset_fighter(Vector3.ZERO, true)
    a.facing = face
    b.facing = -face
    await ticks(8)
    a.position.x = -face * gap
    b.position.x = 0
    a.velocity = Vector3.ZERO
    b.velocity = Vector3.ZERO
    a.wind_push_x = 0
    b.wind_push_x = 0
    await ticks(2)
func _initialize() -> void: call_deferred("run")
func run() -> void:
    arena = load("res://scenes/main.tscn").instantiate()
    root.add_child(arena)
    await process_frame
    var slots = load("res://scripts/match_config.gd").default_slots()
    slots[0].character = "fleety"
    slots[1].character = "teknium"
    slots[1].kind = "human"
    slots[2].kind = "empty"
    slots[3].kind = "empty"
    check(arena.start_match(slots, false), "production match")
    arena._cancel_ready()
    await ticks(8)
    a = arena.fighters[0]
    b = arena.fighters[1]
    a.controls_enabled = true
    b.controls_enabled = true
    check(a.character_id == "fleety" and b.character_id == "teknium", "real opponent and visible rig")
    await ladder()
    await loose_change()
    await insufficient_funds()
    arena.queue_free()
    await process_frame
    await process_frame
    a = null
    b = null
    arena = null
    print("FLEETY_PRESENTATION checks=%d failures=%d" % [checks, failures])
    if failures == 0: print("FLEETY_PRESENTATION_COMPLETE")
    quit(1 if failures else 0)
func ladder() -> void:
    for face in [1, -1]:
        await reset(4.0, face)
        a.position.y = 2.5
        a.velocity.y = -1.0
        await ticks(2)
        var left_idle := bone_direction("LeftUpLeg")
        var right_idle := bone_direction("RightUpLeg")
        var hand_idle := bone_direction("LeftArm")
        key(KEY_W, true)
        await tap(KEY_G)
        key(KEY_W, false)
        check(a.last_move == "Corporate Ladder" and a.velocity.y > 0, "ladder ordinary Up+G rises face=%d" % face)
        for phase in ["launch", "climb", "late ascent"]:
            if phase == "climb": await ticks(17)
            if phase == "late ascent": await ticks(16)
            var leg_delta: float = bone_direction("LeftUpLeg").angle_to(left_idle) + bone_direction("RightUpLeg").angle_to(right_idle)
            var arm_delta: float = bone_direction("LeftArm").angle_to(hand_idle)
            var foot_split: float = absf(bone_point("LeftFoot").y - bone_point("RightFoot").y)
            print("LADDER_POSE face=%d phase=%s clock=%.3f leg=%.3f arm=%.3f feet=%.3f y=%.3f trail_dx=%.3f" % [face, phase, a.move_clock, leg_delta, arm_delta, foot_split, a.position.y, absf(bone_point("RightFoot").x-bone_point("RightUpLeg").x)])
            check(leg_delta > 0.38 and arm_delta > 0.28 and foot_split > 0.08, "ladder step and reaching hand visible %s face=%d" % [phase, face])
            if phase == "climb": check(absf(bone_point("RightFoot").x-bone_point("RightUpLeg").x) < 0.32, "trailing foot hangs below hip instead of split-kick face=%d" % face)
        await ticks(21)
        check(a.move_name == "" and not a.is_grounded(), "late flight after attack action ends face=%d" % face)
        var flight_legs: float = bone_direction("LeftUpLeg").angle_to(left_idle) + bone_direction("RightUpLeg").angle_to(right_idle)
        check(flight_legs > 0.36, "ladder step held during descending flight face=%d delta=%.3f" % [face, flight_legs])
        await ticks(80)
        check(a.is_grounded() and a.move_name == "" and a.attack_cooldown <= 0, "ladder lands with normal control face=%d" % face)
        await tap(KEY_G)
        check(a.last_move == "Loose Change", "ordinary G actionable after ladder landing face=%d" % face)
func loose_change() -> void:
    for face in [1, -1]:
        await reset(1.1, face)
        b.position.x = a.position.x - face * 1.1
        b.velocity = Vector3.ZERO
        b.facing = face
        await ticks(2)
        var idle_hand := bone_point("LeftHand")
        var hip := bone_point("LeftUpLeg")
        key(KEY_G, true)
        await ticks(2)
        key(KEY_G, false)
        var pocket_hand := bone_point("LeftHand")
        var pocket_gap := pocket_hand.distance_to(bone_point("LeftUpLeg"))
        print("LOOSE_POCKET face=%d clock=%.3f idle_hip=%.3f pocket_hip=%.3f hand_travel=%.3f" % [face, a.move_clock, idle_hand.distance_to(hip), pocket_gap, pocket_hand.distance_to(idle_hand)])
        check(a.last_move == "Loose Change" and pocket_gap < 0.56, "Loose Change hand reaches pocket before reveal face=%d" % face)
        await ticks(8)
        var second_pocket_gap := bone_point("RightHand").distance_to(bone_point("RightUpLeg"))
        check(second_pocket_gap < 0.60, "other hand stays on its pocket during the kick face=%d gap=%.3f" % [face, second_pocket_gap])
        check((bone_point("RightFoot").x - bone_point("RightUpLeg").x) * face > 0.6, "push kick extends after the pocket beat face=%d" % face)
        # Tek starts behind Fleety: the pocket reveal must whiff.
        # P2's actual ordinary attack interrupts; no manual receive_hit injection.
        key(KEY_COMMA, true)
        await ticks(2)
        key(KEY_COMMA, false)
        await ticks(25)
        print("LOOSE_INTERRUPT face=%d a_damage=%.1f b_damage=%.1f move=%s b_move=%s gap=%.3f" % [face, a.damage_percent, b.damage_percent, a.move_name, b.last_move, absf(a.position.x-b.position.x)])
        check(a.damage_percent > 0 and a.move_name == "" and b.damage_percent == 0, "opponent ordinary strike interrupts Loose Change face=%d" % face)
        check(bone_point("LeftHand").distance_to(bone_point("LeftUpLeg")) > pocket_gap, "pocket pose clears on interruption face=%d" % face)
func insufficient_funds() -> void:
    for face in [1, -1]:
        await reset(1.1, face)
        key(KEY_S, true)
        await tap(KEY_G)
        key(KEY_S, false)
        await ticks(5)
        var knee_up: float = bone_point("LeftLeg").y - bone_point("RightLeg").y
        check(a.last_move == "Insufficient Funds" and a.counter_window > 0 and knee_up > 0.2, "shin check raises the lead knee face=%d" % face)
        await ticks(24)
        check(a.counter_window <= 0 and b.damage_percent == 0 and not a.last_cent, "empty counter misses without hit or meter face=%d" % face)
        check(bone_point("LeftLeg").y - bone_point("RightLeg").y < knee_up - 0.15, "knee comes down after an empty check face=%d" % face)
        key(KEY_COMMA, true)
        await ticks(2)
        key(KEY_COMMA, false)
        await ticks(18)
        print("LATE_PUNISH face=%d a_damage=%.1f b_damage=%.1f b_move=%s gap=%.3f a_hitstun=%.3f" % [face, a.damage_percent, b.damage_percent, b.last_move, absf(a.position.x-b.position.x), a.hitstun])
        check(a.damage_percent > 0 and b.damage_percent == 0, "late real strike punishes expired counter face=%d" % face)
        await reset(1.1, face)
        key(KEY_S, true)
        await tap(KEY_G)
        key(KEY_S, false)
        key(KEY_COMMA, true)
        await ticks(2)
        key(KEY_COMMA, false)
        var counter_reach := 0.0
        for i in 14:
            await ticks(1)
            counter_reach = maxf(counter_reach, (bone_point("LeftFoot").x - bone_point("LeftUpLeg").x) * face)
        print("COUNTER_CUE face=%d clock=%.3f a_damage=%.1f b_damage=%.1f reach=%.3f" % [face, a.move_clock, a.damage_percent, b.damage_percent, counter_reach])
        check(a.damage_percent == 0 and b.damage_percent > 0 and a.last_cent, "real timed strike counter rewards and blocks face=%d" % face)
        check(counter_reach > 0.6, "checked hit turns into a kick, unlike the empty check face=%d reach=%.2f" % [face, counter_reach])
        await ticks(30)
        check(a.move_name == "" and not a.counter_recognized_visual, "recognized cue clears at normal recovery face=%d" % face)
