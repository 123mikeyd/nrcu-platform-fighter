extends SceneTree
## Build res://assets/bobo/player_ground_attacks.res (Jab, Backhand, SkyPoke, OverheadChop).
## Mike 12-12 picked these from Bobo_Ground_Attack_Proposals_v001: sky poke = up attack, overhead chop = side attack,
## quick jab then backhand = neutral attack (one press each).
## godot --headless --path . -s res://tools/import_bobo_ground_attacks.gd -- <abs path to bobo_ground_attacks_v001.glb>
const CLIPS := ["Jab", "Backhand", "SkyPoke", "OverheadChop"]
func _init() -> void:
	var src: String = OS.get_cmdline_user_args()[0]
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(src, state) != OK:
		push_error("glb load failed"); quit(1); return
	var raw := doc.generate_scene(state, 30.0, false, true)
	var sk_new: Skeleton3D = raw.find_children("*", "Skeleton3D", true, false)[0]
	var game: Node = (load("res://assets/bobo/bobo.glb") as PackedScene).instantiate()
	var sk_game: Skeleton3D = game.find_children("*", "Skeleton3D", true, false)[0]
	var worst := 0.0
	var missing := 0
	for i in sk_game.get_bone_count():
		var j := sk_new.find_bone(sk_game.get_bone_name(i))
		if j < 0: missing += 1; continue
		var a: Transform3D = sk_game.get_bone_rest(i)
		var b: Transform3D = sk_new.get_bone_rest(j)
		worst = maxf(worst, a.origin.distance_to(b.origin))
		for k in 3: worst = maxf(worst, (a.basis[k] - b.basis[k]).length())
	print("REST bones game=%d new=%d missing=%d worst=%.6f" % [sk_game.get_bone_count(), sk_new.get_bone_count(), missing, worst])
	game.free()
	if missing or worst > 1e-3:
		push_error("rest mismatch"); raw.free(); quit(1); return
	var ap: AnimationPlayer = raw.find_children("*", "AnimationPlayer", true, false)[0]
	var ref: AnimationLibrary = load("res://assets/bobo/player_locomotion.res")
	var ref_anim: Animation = ref.get_animation(ref.get_animation_list()[0])
	var ref_paths := {}
	for t in ref_anim.get_track_count(): ref_paths[str(ref_anim.track_get_path(t))] = true
	var lib := AnimationLibrary.new()
	for c in CLIPS:
		var a: Animation = ap.get_animation(c).duplicate(true)
		for t in range(a.get_track_count() - 1, -1, -1):
			if not ref_paths.has(str(a.track_get_path(t))): a.remove_track(t)
		a.loop_mode = Animation.LOOP_NONE
		var first := 99.0
		for t in a.get_track_count():
			if a.track_get_key_count(t) > 0: first = minf(first, a.track_get_key_time(t, 0))
		print("CLIP ", c, " len ", a.length, " first_key ", first, " tracks ", a.get_track_count(), " (ref ", ref_anim.get_track_count(), ")")
		lib.add_animation(c, a)
	var err := ResourceSaver.save(lib, "res://assets/bobo/player_ground_attacks.res")
	print("SAVED ", err)
	raw.free()
	quit(0 if err == OK else 1)
