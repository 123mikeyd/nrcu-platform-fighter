extends SceneTree
# Flownium before a match: his three bodies are preloaded, he has one card and one portrait.
#   godot --headless --path . -s res://tests/test_flownium_preparation.gd

func _initialize():
	run.call_deferred()

func run():
	var cache = root.get_node("MatchPreparation")
	var config = preload("res://scripts/match_config.gd")
	var failures := 0
	cache.select_resources([{"kind": "human", "character": "flownium", "costume": config.default_costume("flownium")}], "fortress")
	var deadline := Time.get_ticks_msec() + 20000
	while not cache.is_ready() and cache.failures.is_empty() and Time.get_ticks_msec() < deadline:
		OS.delay_msec(1)
		await process_frame
	var ok: bool = cache.is_ready() and cache.failures.is_empty()
	for stage in [1, 2, 3]:
		var scene := "res://assets/flownium/flownium_stage%d.glb" % stage
		ok = ok and cache.held.get(scene) is PackedScene
		# the body file of each stage names the same scene the match preloads
		ok = ok and str(JSON.parse_string(FileAccess.get_file_as_string("res://flownium/bodies/stage_%d.json" % stage)).scene) == scene
	for old in ["default", "jacket", "suit"]:          # the three old models left the game
		if ResourceLoader.exists("res://assets/flownium/flownium_%s.glb" % old):
			print("FAIL old model still in the game: flownium_", old, ".glb"); failures += 1
	ok = ok and not cache.desired.has("res://assets/bobo/bobo.glb")
	print("three bodies ready=", ok, " desired=", cache.desired)
	if not ok: failures += 1
	cache.select_resources([], "fortress")
	var menu = preload("res://scripts/temple_match_setup.gd").new()
	if menu.display_name("flownium") != "Flownium":
		print("FAIL roster name: ", menu.display_name("flownium")); failures += 1
	if config.costume_ids("flownium") != ["01", "02", "03", "04"]:
		print("FAIL one card, four colours independent of suit stage: ", config.costume_ids("flownium")); failures += 1
	var texture = menu.figure_texture("flownium", "01")
	if not texture or texture.get_image().get_used_rect().size.y < 100:
		print("FAIL select portrait"); failures += 1
	menu.free()
	print("Flownium preparation + menu failures: ", failures)
	quit(1 if failures else 0)
