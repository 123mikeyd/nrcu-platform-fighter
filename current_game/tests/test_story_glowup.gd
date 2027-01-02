extends SceneTree


const U = preload("res://scripts/unlocks.gd")
var failures := 0
var checks := 0

func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + message)

func _initialize(): call_deferred("run")

func _force_result(arena, loser) -> void:
	loser.stocks = 0
	arena._on_fighter_eliminated(loser)

func run():
	# Internal preserved Story regression; not an advertised release mode.
	ProjectSettings.set_setting("release/v069_scope", false)
	var save := OS.get_user_data_dir().path_join("glowup_test_unlocks.json")
	if FileAccess.file_exists(save): DirAccess.remove_absolute(save)
	U.path_override = save     # real locks, scratch save
	var arena = load("res://scenes/main.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	arena.open_story()
	for i in arena.story_character.item_count:
		if arena.story_character.get_item_metadata(i) == "teknium": arena.story_character.select(i)
	arena.story_action.pressed.emit()
	await process_frame
	var vs = arena.story_vs
	check(arena.story_state == "playing" and vs.visible, "START ENCOUNTER loads the fight behind the VS splash")
	check(arena.ready_remaining > 3.0 and not arena.ready_label.visible, "READY waits behind the splash")
	check(vs.hero_id == "teknium" and vs.opponent_id == "bobo", "splash shows hero vs current opponent")
	check(vs.left_art.texture != null and vs.right_art.texture != null, "Teknium (Arts Bro) and Bobo (in-game picture) portraits load")
	check(not U.is_locked("bobo") and not vs.silhouette, "playable Hermes Crab is shown in colour, not as a silhouette")
	check(not vs.left_art.flip_h and not vs.right_art.flip_h, "Teknium (drawn left) and Bobo (shot facing left) face inward unflipped")
	await create_timer(1.75).timeout
	check(vs.right_name.text == "HERMES CRAB" and vs.right_art.modulate.is_equal_approx(Color.WHITE), "shown in color with his name as VS lands")
	vs.skip()
	check(not vs.visible and arena.ready_remaining <= 1.35 and arena.ready_label.visible, "skip hands over to the normal READY")
	arena._cancel_ready()
	arena.player_two.controls_enabled = true
	arena.player_two.receive_hit(400, Vector3.RIGHT, 0)
	check(arena.story_state == "stage_complete" and arena.story_title.text == "TEKNIUM WINS!", "Story win title is TEKNIUM WINS!")
	check(arena.victory_screen.visible and arena.victory_screen.title.text == "TEKNIUM WINS!", "victory screen shows after a Story win")
	check(arena.story_panel.visible and arena.story_result_bar.visible and not arena.story_title.visible and arena.story_action.text == "NEXT ENCOUNTER", "compact bottom bar with NEXT ENCOUNTER over the victory screen")
	arena.story_action.pressed.emit()
	await process_frame
	check(not arena.victory_screen.visible and not arena.story_result_bar.visible and arena.story_title.visible, "next briefing returns to the full panel")
	check(arena.story_title.text == "STORY 02 / DON PIEDRO SAVASTANO" and arena.story_opponent() == "don_v2", "briefing 2 is Don Piedro, the rebuilt fighter")
	arena.story_action.pressed.emit()
	await process_frame
	check(vs.visible and not vs.silhouette and vs.right_name.text == "DON PIEDRO SAVASTANO" and arena.player_two.character_id == "don_v2", "Don is the next named available opponent")

	vs.skip()
	arena._cancel_ready()
	for i in 3: arena.player_one._handle_blast_zone()
	check(arena.story_state == "lost" and arena.story_title.text == "TRY AGAIN" and not arena.victory_screen.visible, "loss keeps TRY AGAIN panel")
	arena.story_action.pressed.emit()
	await process_frame
	check(arena.story_state == "playing" and not vs.visible, "Retry goes straight in, no splash")

	while arena.story_encounter < arena.story_route.size() - 1:
		arena._cancel_ready()
		if arena.player_two.character_id == "bobo": arena.player_two.receive_hit(400, Vector3.RIGHT, 0)
		else: _force_result(arena, arena.player_two)
		arena.story_action.pressed.emit()
		await process_frame
		arena.story_action.pressed.emit()
		await process_frame
		if arena.story_video.active: arena.story_video.skip()
		vs.skip()
	check(arena.player_two.character_id == arena.story_route.back() and arena.player_two.character_id != "mephisto", "last retained encounter matches route; rejected boss absent")
	check(arena.story_route.back() == "doge_v2" and vs.opponent_id == "doge_v2" and vs.right_name.text == "MIKEY D" and vs.right_art.texture != null, "the last opponent is the rebuilt Doge Man, under the plain name, with Doge Man's picture on the VS card")
	check(not "doge_man" in arena.story_route and not "don_piedro" in arena.story_route, "the old Doge Man and Don Piedro are not Story opponents")
	arena._cancel_ready()
	_force_result(arena, arena.player_two)
	var ending = arena.story_ending
	check(arena.story_state == "complete" and arena.story_title.text == "STORY COMPLETE?", "final clear: STORY COMPLETE?")
	check(arena.victory_screen.visible and arena.victory_screen.title.text == "STORY COMPLETE?" and ending.visible and not arena.story_panel.visible, "victory pose holds before the fade")
	check(ending.black.modulate.a < 0.05, "not black yet during the hold")
	await create_timer(ending.HOLD + ending.FADE + 0.4).timeout
	check(ending.black.modulate.a > 0.99 and ending.is_rolling(), "faded to black, credits rolling")
	var names := []
	for l in ending.roll.get_children(): names.append(l.text)
	check("123mikeyD" in names and "Quark2World" in names and "Arts Bro" in names and "Hermes Agent" in names and "GPT Astra & Claude Opus" in names, "credits use exact approved contributor names")
	check(arena.challenger_screen.visible == false, "no challenger interrupts the credits")
	ending.skip()
	check(arena.story_panel.visible and arena.story_action.text == "RESTART RUN" and "STORY COMPLETE?" in arena.story_detail.text, "result panel after credits")
	check(not arena.victory_screen.visible, "victory screen cleared after credits")
	await create_timer(1.9).timeout
	check(arena.challenger_screen.visible and arena.challenger_screen.challenger_id == "witcheer", "Witcheer approaches after the credits")

	check(arena.challenger_screen.portrait.visible and arena.challenger_screen.portrait.modulate == Color(0, 0, 0, 1), "approach silhouette")

	var locked_vs = load("res://scripts/story_vs_splash.gd").new()
	root.add_child(locked_vs)
	locked_vs.play("teknium", "witcheer", true, "LOCKED REVEAL FIXTURE")
	check(locked_vs.silhouette and locked_vs.right_name.text == "???" and locked_vs.right_art.modulate == Color(0,0,0,1), "locked opponent arrives as a black ??? silhouette")
	await create_timer(1.75).timeout
	check(locked_vs.right_name.text == "WITCHEER" and locked_vs.right_art.modulate.is_equal_approx(Color.WHITE), "locked opponent reveals in color with name")
	locked_vs.queue_free(); await process_frame
	U.path_override = ""
	if FileAccess.file_exists(save): DirAccess.remove_absolute(save)
	print("%s story glowup (%d checks, %d failed)" % ["PASS" if failures == 0 else "FAIL", checks, failures])
	if failures == 0: print("STORY_GLOWUP_COMPLETE")
	quit(1 if failures else 0)
