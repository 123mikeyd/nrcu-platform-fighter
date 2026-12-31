extends "res://tests/test_merged_kit.gd"
# Toy Room and Weaver scenery: presentation only, light, only our own fighters as toys, and the arena handed back clean.
func snapshot() -> Dictionary:
	var env: Environment = game._world_env(); var out := {}
	for k in ["background_mode", "background_color", "ambient_light_color", "ambient_light_energy", "fog_enabled"]: out[k] = env.get(k)
	return out
func run() -> void:
	await open_game()
	await start("flownium")
	game.apply_level("debug"); await pf(10)
	var fortress := snapshot()
	game.apply_level("toy_room"); await pf(10)
	var room = game.stage_theme.get_node_or_null("ToyRoom")
	check(room != null and room.is_visible_in_tree(), "Toy Room shows the bedroom")
	check(room.find_children("*", "CollisionObject3D", true, false).is_empty() and room.find_children("*", "Light3D", true, false).is_empty(), "no collision and no lights in the scenery")
	check(room.find_children("*", "Skeleton3D", true, false).is_empty() and room.find_children("*", "AnimationPlayer", true, false).is_empty(), "the toys are not live fighters")
	# Newcomers get their toys in a later pass (newcomers/CHECKLIST.md), so the shelves hold the released ten.
	var playable: Array = load("res://scripts/release_scope.gd").RELEASED.duplicate(); var toys := []
	for n in room.get_children():
		if str(n.name).begins_with("Toy_"): toys.append(str(n.name).trim_prefix("Toy_"))
	toys.sort(); playable.sort()
	check(toys == playable, "the toys are exactly the released fighters: %s" % str(toys))
	var draws := 0; var prims := 0
	for n in room.find_children("*", "GeometryInstance3D", true, false):
		draws += 1
		if n is MultiMeshInstance3D: prims += n.multimesh.instance_count * n.multimesh.mesh.get_faces().size() / 3
		else: prims += n.mesh.get_faces().size() / 3
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: check(false, "%s casts a shadow" % n.name)
	check(draws <= 32 and prims <= 60000, "light: %d draws, %d triangles" % [draws, prims])
	var deck = game.get_node("MainPlatform"); var ruler = room.get_node("Ruler")
	check(deck.get_child(1).shape.size == Vector3(24, 1, 5) and ruler.mesh.size == Vector3(24, 1, 5) and ruler.global_position.is_equal_approx(deck.get_child(1).global_position), "the ruler is exactly the floor you stand on")
	game.apply_level("debug"); await pf(10)
	check(snapshot() == fortress, "Fortress gets its own air back")
	game.apply_level("weaver"); await pf(10)
	var art = game.stage_theme.art; var sky = art.get_node_or_null("ScenicBackdropTear_NoCollision")
	check(sky != null and sky.is_visible_in_tree() and sky.material_override.get_shader_parameter("noise") != null, "Weaver has its sky")
	var loose := 0
	for c in art.get_children():
		if c is MeshInstance3D and c.mesh is QuadMesh and c.position.z == -10: loose += 1
	check(loose == 0, "the old separate star nodes are gone")
	var w = game.stage_theme; w.set_physics_process(false)
	w.backdrop_open = 2.35; w.sync_surfaces()
	check(is_equal_approx(sky.material_override.get_shader_parameter("tear"), 2.35), "Hermes still tears the backdrop open")
	w.reset_trial()
	check(sky.material_override.get_shader_parameter("tear") == 0.0, "and it closes again for the next match")
	game.apply_level("debug"); await pf(10)
	check(snapshot() == fortress, "Fortress is the same after Weaver")
	print("TOY_ROOM_COMPLETE checks=%d failures=%d" % [checks, failed])
	quit(1 if failed else 0)
