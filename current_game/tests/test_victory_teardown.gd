extends SceneTree

# Run via native070.sh: engine errors must fail even when all checks pass.
var failures := 0

func _initialize(): call_deferred("run")

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func run():
	var screen = preload("res://scripts/victory_screen.gd").new()
	root.add_child(screen)
	screen.dance_rng.seed = 70
	var winners = [{"id":"teknium"}]
	var losers = [{"id":"doge_man"}]
	for mode in ["instant", "presented", "replace"]:
		print("BEGIN ", mode)
		screen.show_results(winners, losers, "TEKNIUM WINS!")
		var old_view = screen.viewport
		var old_stage = screen.stage
		if mode == "presented":
			for i in 30: await process_frame
			check(screen.visible and screen.actors.size() == 2 and screen.title.text == "TEKNIUM WINS!", "victory presentation")
			for actor in screen.actors:
				check(actor.visual.is_visible_in_tree() and actor.player.is_playing(), actor.id + " animating")
				print(actor.id, " ", actor.player.current_animation, " t=", actor.player.current_animation_position)
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				check(root.get_texture().get_image().save_png("user://victory.png") == OK, "capture")
		if mode == "replace":
			screen.show_results(losers, winners, "DOGE WINS!")
			await process_frame
			check(screen.visible and screen.actors.size() == 2 and screen.actors[0].id == "doge_man" and screen.viewport != old_view, "replacement survives")
		screen.clear()
		screen.clear()
		check(not screen.visible and screen.actors.is_empty() and screen.viewport == null, "synchronous clear")
		for i in 3: await process_frame
		check(not is_instance_valid(old_view) and not is_instance_valid(old_stage) and screen.find_children("*", "SubViewport", true, false).is_empty(), "no stale victory world")
	print("VICTORY_TEARDOWN_COMPLETE failures=", failures)
	quit(int(failures != 0))
