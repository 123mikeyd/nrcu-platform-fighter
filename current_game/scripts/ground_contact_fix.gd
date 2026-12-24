extends RefCounted
## Per-clip ground correction. Some grounded clips carry the hips too high or too low for their leg pose,
## so the soles sit off the floor. `table` is clip name -> measured sole height above the floor in metres
## (negative = sunk). The hips position track is moved by the opposite amount. Call once per player
## instance, on animations that instance owns (duplicates), never on a shared resource.
static func apply(player: AnimationPlayer, skeleton: Skeleton3D, hips := "Hips", table := {}) -> Array:
	var done: Array = []
	var bone := skeleton.find_bone(hips)
	if bone < 0: return done
	# metres of world "down" expressed in the hips' parent space (the rig is scaled and may be rotated)
	var to_local := skeleton.global_transform.basis.inverse()
	for clip in table:
		if not player.has_animation(clip): continue
		var animation := player.get_animation(clip)
		if animation.has_meta("ground_contact_fix"): continue
		var delta: Vector3 = to_local * Vector3(0.0, -float(table[clip]), 0.0)
		for track in animation.get_track_count():
			if animation.track_get_type(track) != Animation.TYPE_POSITION_3D: continue
			var path := str(animation.track_get_path(track))
			if not path.ends_with(":" + hips): continue
			for key in animation.track_get_key_count(track):
				animation.track_set_key_value(track, key, animation.track_get_key_value(track, key) + delta)
			animation.set_meta("ground_contact_fix", float(table[clip]))
			done.append(clip)
	return done
