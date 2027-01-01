extends SceneTree




var failures := 0
var U = load("res://scripts/unlocks.gd")
const SAVE := "user://test_unlocks_gauntlet.json"
const BAG := "user://test_unlocks_bag.json"
func check(ok: bool, message: String):
	if not ok:
		failures += 1
		printerr("FAIL: " + message)
	else:
		print("ok   " + message)
func _initialize(): call_deferred("run")

func _wipe():
	for p in [SAVE, BAG]:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

func _force_result(arena, loser) -> void:
	loser.stocks = 0
	arena._on_fighter_eliminated(loser)

func _option_ids(option: OptionButton) -> Dictionary:
	var out := {}
	for i in option.item_count:
		out[option.get_item_metadata(i)] = {"disabled": option.is_item_disabled(i), "text": option.get_item_text(i)}
	return out

func _versus(arena) -> void:
	var slots = arena.Config.default_slots()
	slots[0].character = "teknium"; slots[0].kind = "human"
	slots[1].character = "doge_man"; slots[1].kind = "bot"
	slots[2].kind = "empty"; slots[3].kind = "empty"
	arena.start_match(slots, false)
	await process_frame
	arena._cancel_ready()
	_force_result(arena, arena.player_two)

func run():
	# Internal legacy progression, not the release-wide availability policy.
	ProjectSettings.set_setting("release/v069_scope", false)
	U.path_override = SAVE
	U.bag_path_override = BAG
	_wipe()
	var dev = root.get_node("/root/DevMode")
	dev.enabled = false

	for id in ["teknium", "turbofit", "doge_v2", "ggb", "don_v2", "flownium", "fleety", "quark"]: check(U.is_playable(id), "starter %s playable on a fresh save" % id)
	for id in ["witcheer", "mephisto"]: check(U.is_locked(id), "%s locked on a fresh save" % id)
	check(U.is_playable("don_v2") and U.is_playable("doge_v2"), "Don Piedro and Doge Man (the rebuilt fighters) start playable")
	check(U.is_locked("don_piedro") and U.is_locked("doge_man"), "the old Don Piedro and Doge Man are hidden and cannot be unlocked")
	check(U.next_challenger() == "", "no challenger on a fresh save")

	var arena = load("res://scenes/main.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	arena.show_setup()
	await process_frame
	var row = arena.setup.rows[0]
	var ids := _option_ids(row.character)
	check(arena.setup.tiles.has("don_v2") and not arena.setup.tiles.has("don_piedro") and not arena.setup.tiles.has("doge_man") and not row.character.visible, "visible versus roster includes Don Piedro once, as the rebuilt fighter")
	check(ids.get("mephisto", {}).get("disabled", false) and ids.mephisto.text == "??? (Locked)", "Mephisto shows ??? (Locked) in versus")
	check(not ids.get("teknium", {"disabled": true}).disabled, "Teknium selectable in versus")
	for r in arena.setup.rows:
		check(not r.character.is_item_disabled(r.character.selected), "default slot pick is unlocked (%s)" % r.character.get_selected_metadata())


	await _versus(arena)
	check(U.versus_matches() == 1 and U.next_challenger() == "", "1 versus match: no challenger yet")
	for i in range(1, U.mephisto_match_threshold()):
		arena.show_setup()
		await _versus(arena)
	check(U.versus_matches() == U.mephisto_match_threshold() and U.next_challenger() == "mephisto", "configured versus threshold: Mephisto condition met")
	await create_timer(1.9).timeout
	var cs = arena.challenger_screen
	check(cs.visible and cs.mode == "approach" and cs.title.text == "A NEW FIGHTER APPROACHES!", "approach screen appears after the result")
	check(not arena.result_panel.visible, "result panel hidden behind approach screen")
	await create_timer(1.0).timeout
	cs.secondary.pressed.emit(); await process_frame
	check(arena.setup.visible and U.is_locked("mephisto"), "LATER returns to setup without unlocking")
	await _versus(arena); await create_timer(1.9).timeout
	check(cs.visible and cs.challenger_id == "mephisto", "earned challenge returns after LATER")
	await create_timer(1.0).timeout
	cs.primary.pressed.emit()
	await process_frame
	check(arena.story_state == "challenger" and arena.player_two.character_id == "mephisto" and arena.player_one.character_id == "teknium", "FIGHT starts P1's fighter vs MEPHISTO")
	arena._cancel_ready()
	_force_result(arena, arena.player_one)
	check(cs.visible and cs.mode == "escaped" and U.is_locked("mephisto"), "losing the challenger: GOT AWAY, still locked")
	await create_timer(1.0).timeout
	cs.primary.pressed.emit()
	await process_frame
	check(arena.setup.visible, "continue returns to setup")
	await _versus(arena)
	await create_timer(1.9).timeout
	check(cs.visible and cs.challenger_id == "mephisto", "MEPHISTO challenges again after the next match")
	await create_timer(1.0).timeout
	cs.primary.pressed.emit()
	await process_frame
	arena._cancel_ready()
	_force_result(arena, arena.player_two)
	check(cs.mode == "joined" and cs.title.text == "MEPHISTO JOINS THE BATTLE!" and U.is_playable("mephisto"), "beating MEPHISTO unlocks him")
	await create_timer(1.0).timeout
	cs.primary.pressed.emit()
	await process_frame
	ids = _option_ids(arena.setup.rows[0].character)
	check(not ids.mephisto.disabled and ids.mephisto.text == "Mephisto", "MEPHISTO selectable in versus after unlock")


	for score in [U.BOBO_SCORE - 1, U.BOBO_SCORE]:
		var file := FileAccess.open(BAG, FileAccess.WRITE)
		file.store_string(JSON.stringify({"doge_man": score})); file.close()
		check(U.best_bag_score() == score and U.is_playable("bobo") and U.next_challenger() == "", "bag score persists and unlocks nothing; Hermes Crab is already playable")


	arena.open_story()
	var story_ids := _option_ids(arena.story_character)
	check(story_ids.has("ggb") and not story_ids.ggb.disabled, "unlocked GGB is a Story hero")
	check(story_ids.get("witcheer", {}).get("disabled", false) and not story_ids.get("mephisto", {}).get("disabled", true), "Witcheer locked and earned Mephisto available in Story")
	check(story_ids.has("don_v2") and not story_ids.don_v2.disabled and not story_ids.has("don_piedro") and not story_ids.has("doge_man"), "Don Piedro (rebuilt) available as a Story hero; the old pair are not listed")
	for i in arena.story_character.item_count:
		if arena.story_character.get_item_metadata(i) == "teknium": arena.story_character.select(i)
	arena.story_action.pressed.emit()
	await process_frame
	check(arena.story_route == ["bobo", "don_v2", "witcheer", "ggb", "turbofit", "doge_v2"], "Teknium route skips Teknium, meets the rebuilt Don Piedro and Doge Man; rejected Mephisto boss absent")
	for n in arena.story_route.size():
		var opp: String = arena.story_route[n]
		if opp == "turbofit":
			check(arena.story_video.active and arena.story_video.clip_id == "turbofit_celebration", "Turbo entrance precedes its encounter")
			arena.story_video.skip()
			check(not paused and arena.story_vs.visible, "Turbo skip hands off to VS")
		arena.story_vs.skip()
		check(arena.story_state == "playing" and arena.player_two.character_id == opp, "encounter %d vs %s" % [n + 1, opp])
		check(opp != "mephisto", "rejected Mephisto boss remains absent")
		arena._cancel_ready()
		if opp == "bobo":
			arena.player_two.controls_enabled = true
			arena.player_two.receive_hit(400, Vector3.RIGHT, 0)
		else:
			_force_result(arena, arena.player_two)
		if n < arena.story_route.size() - 1:
			check(arena.story_state == "stage_complete" and arena.story_action.text == "NEXT ENCOUNTER", "win %d offers NEXT ENCOUNTER" % (n + 1))
			arena.story_action.pressed.emit()
			await process_frame
			check(arena.story_title.text.begins_with("STORY %02d /" % (n + 2)), "briefing %d shown (%s)" % [n + 2, arena.story_title.text])
			arena.story_action.pressed.emit()
			await process_frame
	check(arena.story_state == "complete" and "STORY COMPLETE" in arena.story_detail.text, "final win completes Story")
	check(U.story_clears() == 1 and "teknium" in U.story_heroes(), "Story clear saved with hero")
	check(arena.story_title.text == "STORY COMPLETE?" and arena.story_ending.visible and not arena.story_panel.visible, "final win plays STORY COMPLETE? ending before the result panel")
	arena.story_ending.skip()   # credits: skip to the result panel
	check(arena.story_panel.visible, "result panel after the credits")
	await create_timer(1.9).timeout
	check(cs.visible and cs.challenger_id == "witcheer", "Witcheer approaches after Story complete")
	await create_timer(1.0).timeout
	cs.primary.pressed.emit()
	await process_frame
	check(arena.player_one.character_id == "teknium" and arena.player_two.character_id == "witcheer", "Story hero fights Witcheer")
	arena._cancel_ready()
	_force_result(arena, arena.player_two)
	check(U.is_playable("witcheer"), "Witcheer unlocked")
	check(arena.story_video.active and arena.story_video.clip_id == "witcheer_unlock", "first Witcheer unlock plays its movie")
	arena.story_video.skip()
	check(not paused and cs.mode == "joined", "unlock movie skip returns to joined card")
	await create_timer(1.0).timeout
	cs.primary.pressed.emit()
	await process_frame


	arena.open_story()
	arena.story_action.pressed.emit()
	await process_frame
	arena._cancel_ready()
	arena.player_two.controls_enabled = true
	arena.player_two.receive_hit(400, Vector3.RIGHT, 0)
	arena.story_action.pressed.emit(); await process_frame
	arena.story_action.pressed.emit(); await process_frame
	arena._cancel_ready()
	_force_result(arena, arena.player_one)
	check(arena.story_state == "lost" and arena.story_action.text == "RETRY", "loss offers RETRY")
	arena.story_action.pressed.emit(); await process_frame
	check(arena.story_encounter == 1 and arena.player_two.character_id == "don_v2", "retry keeps the current encounter")


	_wipe()
	U.record_story_clear("teknium"); U.record_story_clear("turbofit"); U.record_story_clear("doge_man")
	check(not U.condition_met("mephisto") and U.next_challenger() == "witcheer", "three Story clears alone never earn Mephisto")
	U.record_unlock("witcheer")
	for i in U.mephisto_match_threshold() - 1: U.record_versus_match()
	check(not U.condition_met("mephisto") and U.next_challenger() == "", "below configured versus threshold remains locked")
	U.record_versus_match()
	check(U.condition_met("mephisto") and U.next_challenger() == "mephisto" and U.is_locked("mephisto"), "threshold earns challenge, never automatic unlock")
	check(U.CHALLENGER_DIFFICULTY.mephisto == "hard", "Mephisto challenger remains Hard")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	check(saved.versus_matches == U.mephisto_match_threshold() and saved.story_clears == 3 and saved.unlocked == ["witcheer"], "persisted counters and unlock membership exact")


	_wipe()
	dev.enabled = true
	check(U.is_playable("mephisto") and U.is_playable("ggb") and U.is_playable("don_v2"), "Dev Mode unlocks all beta fighters")
	check(U.is_locked("don_piedro") and U.is_locked("doge_man"), "Dev Mode does not bring back the hidden old pair")
	check(U.next_challenger() == "", "no challengers in Dev Mode")
	dev.enabled = false
	arena.queue_free()
	await process_frame
	_wipe()
	print("UNLOCKS_GAUNTLET failures=", failures)
	print("UNLOCKS_GAUNTLET_COMPLETE");quit(1 if failures else 0)
