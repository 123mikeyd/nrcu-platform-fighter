extends "res://tests/test_merged_kit.gd"
# Fortress: the city stays presentation-only and light, and hands the shared arena back to every other stage.
func snapshot() -> Dictionary:
	var env: Environment = game._world_env(); var out := {}
	for k in ["background_color", "ambient_light_color", "ambient_light_energy", "fog_enabled"]: out[k] = env.get(k)
	return out
func run() -> void:
	await open_game()
	var s: Array = await start("flownium")
	var st = game.get_node("FortressStageV2")
	game.apply_level("toy_room"); await pf(5)
	var other := snapshot()
	game.apply_level("debug"); await pf(10)
	var city = st.get_node_or_null("CityBeneathOlympus")
	check(city != null and city.is_visible_in_tree(), "Fortress shows the city")
	var fortress := snapshot()
	check(fortress != other, "Fortress sets its own air")
	check(city.find_children("*", "CollisionObject3D", true, false).is_empty(), "the city has no collision")
	check(city.find_children("*", "Light3D", true, false).is_empty() and st.find_children("*", "Light3D", true, false).size() == 1, "one stage light, none in the city")
	var draws: int = city.get_child_count(); var prims := 0
	for n in city.get_children():
		if n is MultiMeshInstance3D: prims += n.multimesh.instance_count * n.multimesh.mesh.get_faces().size() / 3
		elif n is MeshInstance3D: prims += n.mesh.get_faces().size() / 3
		check(n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s casts no shadow" % n.name)
	check(draws <= 24 and prims <= 25000, "light: %d draws, %d triangles" % [draws, prims])
	var floor_shape: Vector3 = game.get_node("MainPlatform").get_child(1).shape.size
	check(floor_shape == Vector3(18, 1, 5) and game.get_node("MainPlatform").collision_layer == 1, "deck collision unchanged")
	for id in ["weaver", "toy_room", "hall", "meadow"]:
		game.apply_level(id); await pf(10)
		check(not city.is_visible_in_tree(), id + " hides the city")
		if id == "toy_room": check(snapshot() == other, "toy_room gets its own air back")
		game.apply_level("debug"); await pf(10)
		check(city.is_visible_in_tree() and snapshot() == fortress, "Fortress is the same after " + id)
	# The turn: five minutes of fighting, then red. Shortened here by moving the clock, never by changing the rule.
	check(city.TURN_AT == 300.0 and city.turn_at == 300.0, "turns after five minutes")
	await start("flownium"); game.apply_level("debug"); await pf(100) # a new match loads the selected stage
	check(city.fought > 0.5 and city.fought < 3.0 and city.turn == 0.0, "the clock runs from the start of the fight (%.2f)" % city.fought)
	var held: float = city.fought
	paused = true
	for i in 40: await process_frame
	paused = false
	check(absf(city.fought - held) < 0.1, "a pause stops the clock")
	city.fought = 299.0; await pf(30)
	check(city.turn == 0.0, "still daylight at 4:59")
	var rim: DirectionalLight3D = st.shaft_rim; var day_rim := rim.light_color
	city.fought = 312.0; await pf(3)
	check(city.turn > 0.3 and city.turn < 0.7, "halfway through the change at 5:12 (%.2f)" % city.turn)
	city.fought = 325.0; await pf(3)
	check(city.turn == 1.0 and rim.light_color != day_rim, "red by 5:25, fighters' rim light too")
	check(not city.get_node("Daylight").visible and city.get_node("FurnaceGlow").visible, "daylight is out, the furnace is lit")
	game.apply_level("toy_room"); await pf(5)
	check(snapshot() == other, "leaving while red still gives the other stage its own air")
	await start("flownium"); game.apply_level("debug"); await pf(20)
	check(city.turn == 0.0 and city.fought < 2.0 and rim.light_color == day_rim, "the next match starts in daylight (%.2f)" % city.fought)
	print("FORTRESS_CITY_COMPLETE checks=%d failures=%d" % [checks, failed])
	quit(1 if failed else 0)
