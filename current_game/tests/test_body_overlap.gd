extends "res://tests/test_quark_kit.gd"
# Bodies stay solid in ordinary jumps, and a teleport that ends inside somebody throws nobody into the sky.
func sunk(a, b) -> float:
    var gap: Vector3 = b.global_position - a.global_position
    return maxf(0.0, 1.1 - Vector2(gap.x, maxf(0.0, absf(gap.y) - 0.7)).length())

func run():
    for names in [["flownium", "teknium"], ["quark", "teknium"], ["mephisto", "flownium"], ["don_piedro", "witcheer"]]:
        await launch(names[0], names[1])
        var a = arena.fighters[0]; var b = arena.fighters[1]
        for steer in [0, KEY_LEFT]:
            for delay in [0, 6, 12]:
                await place(a, b, 1.15, 1)
                key(KEY_ENTER, true)
                if steer: key(steer, true)
                await ticks(3); key(KEY_ENTER, false); await ticks(delay)
                key(KEY_SPACE, true)
                var deep := 0.0
                for i in 60:
                    if i == 3: key(KEY_SPACE, false)
                    if i == 14 and steer: key(steer, false)
                    await ticks(1)
                    if not (a.is_grounded() and b.is_grounded()): deep = maxf(deep, sunk(a, b))
                check(deep < 0.2, "%s jump under %s steer=%s delay=%d: bodies stay solid (%.2f m)" % [names[0], names[1], steer != 0, delay, deep])
    await launch("quark", "teknium")
    var a = arena.fighters[0]; var b = arena.fighters[1]
    for up in [0.6, 1.4, 2.2]:
        for gap in [1.6, 2.4, 3.2]:
            await place(a, b, gap, 1); b.position.y = up
            a.spawn_ring(b.global_position + Vector3(0, 0.8, 0))
            key(KEY_S, true); key(KEY_G, true); await ticks(3); key(KEY_G, false); key(KEY_S, false)
            var top := 0.0
            for i in 60:
                await ticks(1); top = maxf(top, maxf(a.position.y, b.position.y))
            check(top < 4.0, "Collapse into an airborne foe, gap %.1f up %.1f: nobody is launched (%.2f m)" % [gap, up, top])
            check(not b in a.get_collision_exceptions() and not a in b.get_collision_exceptions(), "gap %.1f up %.1f: solid again afterwards" % [gap, up])
    print("BODY_OVERLAP_COMPLETE failures=%d" % failures)
    quit(1 if failures else 0)
