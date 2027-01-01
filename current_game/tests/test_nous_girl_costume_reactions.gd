extends "res://tests/test_newcomer_reactions.gd"
# The hit, launch and mid-air jump test (test_newcomer_reactions.gd, unchanged) with Nous Girl in the Hermes armour, costume 05:
#   -s res://tests/test_nous_girl_costume_reactions.gd -- nous_girl
# Only start() differs: it gives her costume 05. Other ids run exactly as in the test it extends.
func start(id: String) -> bool:
	if is_instance_valid(game):
		game.queue_free()
		await step(6)
	var config = load("res://scripts/match_config.gd")
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var slots = config.default_slots()
	slots[0].character = id
	if id == "nous_girl": slots[0].costume = "05"
	slots[1].character = "teknium" if id == "quark" else "quark"
	slots[1].kind = "human"
	slots[2].kind = "empty"
	slots[3].kind = "empty"
	if not game.start_match(slots, false):
		print("INFO %s: start_match refused the slots" % id)
		return false
	for i in 40:
		await step(15)
		if game.fighters.size() >= 2 and game.fighters[0].controls_enabled: break
	if game.fighters.size() < 2 or game.fighters[0].character_id != id:
		print("INFO %s: fighters in the match: %s" % [id, str(game.fighters.map(func(x): return x.character_id))])
		return false
	print("costume ", game.fighters[0].costume_id)
	return true
