extends "res://tests/test_quark_kit.gd"
func run() -> void:
    await launch("nous_girl", "teknium")
    var a = arena.fighters[0]; var b = arena.fighters[1]
    await place(a,b,1.12,1)
    b.stocks = 1
    await hit(KEY_D); await ticks(50)
    check(b.damage_percent > 0 and not arena.has_node("FinalBlow"), "surviving hit stays live")
    await place(a,b,1.12,1)
    b.stocks = 2; b.damage_percent = 750
    await hit(KEY_D); await ticks(100)
    check(b.stocks == 1 and not b.has_node("ImpactTake") and not arena.has_node("FinalBlow"), "nonfinal KO goes directly to revival")
    await launch("nous_girl", "teknium")
    a = arena.fighters[0]; b = arena.fighters[1]
    b.stocks = 1; b.position.y = -30.0
    await ticks(90)
    check(arena.result_panel.visible and not arena.has_node("FinalBlow"), "unassisted fall skips replay")
    await launch("nous_girl", "teknium")
    a = arena.fighters[0]; b = arena.fighters[1]
    await place(a,b,1.12,1)
    b.stocks = 1; b.damage_percent = 750
    await ticks(12)
    await hit(KEY_D)
    var seen := false
    for i in 240:
        await ticks(1)
        if arena.has_node("FinalBlow") and not seen:
            seen = true
            check(arena.match_over and not arena.result_panel.visible and Engine.time_scale == 1.0, "winner confirmed and physics untouched")
            var replay = arena.get_node("FinalBlow")
            check(replay.has_method("signature") and replay.signature("nous_girl") == "equalizer" and replay.screen.material.get_shader_parameter("motif") == 1, "attacker selects Nous Girl equalizer, not Teknium")
            var player = replay.get_node_or_null("SignatureSound")
            check(player != null and player.bus == "SFX" and player.playing and player.stream.resource_path.ends_with("/equalizer.wav"), "Nous Girl plays her own sound on SFX")
            if replay.has_method("signature"):
                var samples := {}
                if replay.has_method("impact_sound"):
                    for id in replay.STYLES:
                        var sample = replay.impact_sound(id)
                        check(sample != null and sample.resource_path.ends_with("/" + replay.signature(id) + ".wav") and not samples.has(sample) and sample.get_length() < replay.LENGTH, "unique bounded sound: " + id)
                        samples[sample] = true
                    check(replay.impact_sound("unknown").resource_path.ends_with("/slam.wav"), "unregistered fighter keeps fallback")
                var ids = load("res://scripts/roster.gd").ids()
                var seen_styles := {}
                for id in ids:
                    var style = replay.signature(id)
                    check(style != "default" and not seen_styles.has(style), id + " unique: " + style)
                    seen_styles[style] = true
                check(replay.signature("unregistered") == "default", "future fighter fallback")
            key(KEY_ESCAPE,true); key(KEY_ESCAPE,false); await ticks(2)
            check(not arena.setup.visible and arena.result_panel.visible, "escape skips replay directly to results")
        if arena.result_panel.visible: break
    check(seen, "decisive hit gets cinematic before results")
    check(arena.result_panel.visible and b.stocks == 0 and not arena.has_node("FinalBlow"), "results restored")
    arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
    print("FINISH checks=",checks," failures=",failures); quit(int(failures > 0))
