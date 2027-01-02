extends SceneTree
# Arts Bro's VS screen in the real match start: holds the fight, skips, cancels, stays out of rematches.
const Intro = preload("res://scripts/vs_intro.gd")
const Config = preload("res://scripts/match_config.gd")
var checks := 0
var failures := 0
var m
func _initialize(): call_deferred("run")
func check(ok, text):
	checks += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ", text)
func slots(ids: Array) -> Array:
	var s = Config.default_slots()
	for i in 4:
		if i < ids.size(): s[i].character = ids[i]; s[i].costume = Config.default_costume(ids[i]); s[i].team = i % 2
		else: s[i].kind = "empty"
	return s
func key(k, d):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d; Input.parse_input_event(e); Input.flush_buffered_events()
func wait_for(test: Callable, limit := 1800) -> bool:
	for i in limit:
		if test.call(): return true
		await process_frame
	return false
func up() -> bool: return is_instance_valid(m.vs_intro)
func run():
	for id in Config.CHARACTERS:
		for costume in Config.costume_ids(id):
			var s = slots([id, "teknium"]); s[0].costume = costume
			check(Intro.plan_for(s, false).get("ok", false), "VS art for %s %s" % [id, costume])
	var three = slots(["fleety", "quark", "ggb"]); var four = slots(["fleety", "quark", "flownium", "don_piedro"])
	check(Intro.plan_for(three, false).get("ok", false) and Intro.plan_for(four, false).get("ok", false), "3 and 4 player layouts")
	check(Intro.plan_for(three, true).get("ok", false) and Intro.plan_for(four, true).get("ok", false), "team layouts")
	check(Intro.plan_for(slots(["doge_v2", "don_v2"]), false).get("ok", false) and Intro.Screen.roster_entry("doge_v2").display_name == "MIKEY D" and Intro.Screen.roster_entry("don_v2").display_name == "DON PIEDRO SAVASTANO", "the rebuilt pair get the VS screen under their own names (MIKEY D, DON PIEDRO SAVASTANO), with the old pair's pictures")
	var odd = slots(["fleety", "quark"]); odd[1].character = "nobody"
	check(Intro.begin(root, odd, false) == null, "a fighter without art skips the VS screen instead of blocking")
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame
	m.prepare_match(slots(["fleety", "quark"]), false)
	check(await wait_for(up), "VS screen appears from the menu start")
	check(m.preparing and not m.match_active() and m.ready_remaining == 0, "fight waits behind it")
	check(await wait_for(func(): return m.fighters.size() == 2) and up(), "fighters are built behind the card")
	check(not m.fighters[0].controls_enabled and m.fighters[0].process_mode == Node.PROCESS_MODE_DISABLED, "fighters are frozen behind it")
	var t := Time.get_ticks_msec()
	check(await wait_for(func(): return not m.preparing), "it opens by itself")
	check(m.ready_remaining > 0 or is_instance_valid(m.encounter), "READY starts under the ink")
	check(await wait_for(func(): return not up()), "it removes itself")
	check(await wait_for(func(): return m.fighters[0].controls_enabled), "players get control")
	print("VS_TIME ms=", Time.get_ticks_msec() - t)
	m.show_setup(); await process_frame
	m.prepare_match(slots(["fleety", "quark"]), false); await wait_for(up)
	m.show_setup(); await process_frame; await process_frame
	check(not up() and not m.preparing and m.setup.visible and m.ready_remaining == 0, "cancel goes back to the menu with no fight starting")
	for i in 150: await process_frame
	check(m.setup.visible and m.ready_remaining == 0, "nothing starts later after a cancel")
	m.prepare_match(slots(["fleety", "quark"]), false); await wait_for(up)
	await wait_for(func(): return m.vs_intro.screen.state() == "hold")
	key(KEY_ENTER, true); await process_frame; await process_frame; key(KEY_ENTER, false)
	check(await wait_for(func(): return up() and m.vs_intro.screen.state() == "exit"), "Enter skips it once the match is built")
	await wait_for(func(): return not up())
	m.show_setup(); await process_frame
	m.setup.level.select(m.setup.LEVEL_IDS.find("debug"))
	m.prepare_match(slots(["teknium", "doge_man"]), false); await wait_for(up)
	check(up() and m.fighters.is_empty() or m.vs_intro.entering(), "the card opens before the match is built")
	check(await wait_for(func(): return is_instance_valid(m.encounter)), "Teknium's Fortress intro is built behind the card")
	check(up() and not m.vs_intro.is_covered and m.encounter.clock == 0.0 and not m.encounter.HUD.visible, "it waits, frozen, until the card is done")
	var silent := true
	for sound in m.encounter.find_children("*", "AudioStreamPlayer", false, false): silent = silent and (sound.stream_paused or not sound.playing)
	check(silent, "its sound waits too")
	check(await wait_for(func(): return not m.preparing), "card hands over to the 3D intro")
	for i in 20: await physics_frame
	check(m.encounter.clock > 0.1 and m.encounter.HUD.visible and not m.encounter.get_node("Turbine").stream_paused, "3D intro then plays with sound")
	await wait_for(func(): return not up())
	m._reset_match(); var again := false
	for i in 600:
		again = again or up()
		if not m.preparing: break
		await process_frame
	check(not again and is_instance_valid(m.encounter), "a rematch skips the VS screen")
	m.show_setup(); await process_frame
	m.prepare_match(slots(["teknium", "doge_man"]), false)
	await wait_for(func(): return is_instance_valid(m.encounter))
	m.show_setup(); await process_frame; await process_frame
	check(not up() and not is_instance_valid(m.encounter) and m.setup.visible and m.get_node("FortressStageV2").visible, "cancel while the 3D intro waits cleans it up")
	m.prepare_match(slots(["fleety", "quark"]), false); await wait_for(up)
	await process_frame; await process_frame
	key(KEY_ENTER, true); await process_frame; await process_frame; key(KEY_ENTER, false)
	check(await wait_for(func(): return not m.preparing) and m.fighters.size() == 2 and m.ready_remaining > 0, "skip pressed during loading waits for a built match")
	m.queue_free(); await process_frame; await process_frame
	print("VS_INTRO checks=%d failures=%d" % [checks, failures]); quit(1 if failures else 0)
