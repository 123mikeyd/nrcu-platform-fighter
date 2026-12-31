extends SceneTree
# Everyone who can win or lose a match must be standing on the results screen.
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1
func run() -> void:
	var config = load("res://scripts/match_config.gd")
	var screen = load("res://scripts/victory_screen.gd").new()
	root.add_child(screen)
	for who in ["teknium", "doge_man", "ggb", "turbofit", "don_piedro", "witcheer", "mephisto", "flownium", "fleety", "quark", "nous_girl"]:
		# Flownium fights as "bobo" plus one of his looks.
		var entry := {"id": "bobo" if who == "flownium" else who, "color": Color.WHITE, "costume": config.default_costume(who)}
		for pair in [[entry, {"id": "teknium", "color": Color.WHITE, "costume": "01"}], [{"id": "teknium", "color": Color.WHITE, "costume": "01"}, entry]]:
			screen.show_results([pair[0]], [pair[1]], "WINS")
			for i in 12: await process_frame
			var seen := 0
			for actor in screen.actors:
				for mesh in actor.visual.find_children("*", "MeshInstance3D", true, false):
					if mesh.is_visible_in_tree() and mesh.mesh: seen += 1; break
			check(screen.actors.size() == 2 and seen == 2, "%s visible as %s" % [who, "winner" if pair[0] == entry else "loser"])
			screen.clear()
			await process_frame
	screen.queue_free()
	await process_frame
	print("RESULTS_ROSTER_COMPLETE")
	quit(1 if failures else 0)
