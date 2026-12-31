extends SceneTree
# godot --path . -s res://newcomers/record_results.gd -- <id>
# Records the fighter's own idle and taunt into the library the results screen plays.
func _initialize() -> void: call_deferred("run")
func ticks(n: int) -> void:
	for i in n: await physics_frame
func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new(); e.keycode = code; e.physical_keycode = code; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events()
func record(a, frames: int) -> Animation:
	var sk: Skeleton3D = a.skeleton
	var base := "Model/" + str(a.model.get_path_to(sk))
	var out := Animation.new(); out.length = frames / 30.0; out.loop_mode = Animation.LOOP_LINEAR
	var turn := out.add_track(Animation.TYPE_ROTATION_3D); out.track_set_path(turn, "Model")
	var move := out.add_track(Animation.TYPE_POSITION_3D); out.track_set_path(move, "Model")
	var rows := []
	for i in sk.get_bone_count():
		var t := out.add_track(Animation.TYPE_ROTATION_3D); out.track_set_path(t, base + ":" + sk.get_bone_name(i)); rows.append(t)
	for f in frames:
		out.rotation_track_insert_key(turn, f / 30.0, a.model.quaternion); out.position_track_insert_key(move, f / 30.0, a.model.position)
		for i in rows.size(): out.rotation_track_insert_key(rows[i], f / 30.0, sk.get_bone_pose_rotation(i))
		await ticks(2)
	return out
func run() -> void:
	var id: String = OS.get_cmdline_user_args()[0]
	var arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
	var C = load("res://scripts/match_config.gd"); var slots = C.default_slots()
	slots[0].character = id; slots[0].costume = C.default_costume(id); slots[1].kind = "human"; slots[2].kind = "empty"; slots[3].kind = "empty"
	if not arena.start_match(slots, false): push_error("no match"); quit(1); return
	arena._cancel_ready(); await ticks(8)
	var a = arena.fighters[0]; for f in arena.fighters: f.controls_enabled = true
	a.reset_fighter(Vector3(-3, 0, 0), true); await ticks(30)
	var lib := AnimationLibrary.new()
	lib.add_animation("VictoryClap", await record(a, 60))
	key(KEY_E, true); await ticks(2); key(KEY_E, false)
	if not a.accepted_taunt.active: push_error("taunt did not start"); quit(1); return
	var length: float = load("res://scripts/posed_taunt.gd").length(id)
	lib.add_animation("VictoryDance_Taunt", await record(a, int(length * 30.0) - 1))
	var path := "res://assets/victory/%s_victory_v1.res" % id
	print("RECORDED ", ResourceSaver.save(lib, path, ResourceSaver.FLAG_COMPRESS), " ", path)
	quit()
