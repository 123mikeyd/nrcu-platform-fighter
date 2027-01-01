extends "res://tests/newcomer_kit_base.gd"
# Emo's body at each of his three sizes, measured on the drawn mesh (skinned by hand):
#   fit      the receiving capsules against the drawn body, standing, lying down and mid-headbutt, on both facings
#   mirror   facing left he is not drawn upside down or the wrong size, and the goggle leads
#   floor    nothing drawn goes below the floor in any move at any size
#   ledge    catching, hanging and climbing on both sides at every size
#   stages   standing, running and jumping on every stage at the biggest size; under, through and onto every platform
#   camera   a 2.8 m fighter and his name tag stay in the picture
#   RKO      Don's grab on each size leaves him the right way up and the right size
# Optional: -- @fit @floor @ledge @stages @camera @rko   only those parts.
const ME := "emo"
const H := "mixamorig_"
const TOP := Vector3(0, 1.40, -0.03)
const GOGGLE := Vector3(0, 1.03, 0.43)
var sk: Skeleton3D
var verts := []
var binds := []
var mats := []
func prepare(a) -> void:
	sk = a.skeleton
	verts.clear(); binds.clear()
	var body: MeshInstance3D = a.model.find_children("*", "MeshInstance3D", true, false)[0]
	var data: Array = body.mesh.surface_get_arrays(0); var skin: Skin = body.skin
	var n: int = data[Mesh.ARRAY_VERTEX].size(); var per: int = data[Mesh.ARRAY_BONES].size() / n
	for i in skin.get_bind_count():
		var bone := sk.find_bone(skin.get_bind_name(i)) if skin.get_bind_bone(i) < 0 else skin.get_bind_bone(i)
		binds.append([bone, skin.get_bind_pose(i)])
	for v in range(0, n, 3):
		var pairs := []
		for j in per:
			var w: float = data[Mesh.ARRAY_WEIGHTS][v * per + j]
			if w < 0.02: continue
			pairs.append([data[Mesh.ARRAY_BONES][v * per + j], w])
		verts.append([data[Mesh.ARRAY_VERTEX][v], pairs])
	mats.resize(binds.size())
# Where every sampled vertex is drawn now, in the world.
func skinned() -> Array:
	for i in binds.size(): mats[i] = sk.global_transform * sk.get_bone_global_pose(binds[i][0]) * binds[i][1]
	var out := []
	for v in verts:
		var p := Vector3.ZERO; var total := 0.0
		for pair in v[1]:
			p += (mats[pair[0]] * v[0]) * pair[1]; total += pair[1]
		out.append(p / maxf(total, 0.001))
	return out
func capsules(a) -> Array:
	var out := []
	for shape in a.get_hurtbox_shapes():
		if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
		var cap := shape.shape as CapsuleShape3D
		var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
		out.append([shape.to_global(-half), shape.to_global(half), cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length())])
	return out
# [drawn top, bottom, front, back, boxes top, bottom, front, back, the drawn point furthest outside every capsule (in the fight plane)]
func fit(a) -> Array:
	var now := skinned(); var caps := capsules(a)
	var f: float = a.facing; var o: Vector3 = a.global_position
	var d := [-9.0, 9.0, -9.0, 9.0]; var c := [-9.0, 9.0, -9.0, 9.0]; var bare := 0.0
	for p in now:
		d[0] = maxf(d[0], p.y - o.y); d[1] = minf(d[1], p.y - o.y); d[2] = maxf(d[2], (p.x - o.x) * f); d[3] = minf(d[3], (p.x - o.x) * f)
		var best := 9.0
		for cap in caps:
			var q: Vector3 = Geometry3D.get_closest_point_to_segment(Vector3(p.x, p.y, 0), Vector3(cap[0].x, cap[0].y, 0), Vector3(cap[1].x, cap[1].y, 0))
			best = minf(best, Vector2(p.x - q.x, p.y - q.y).length() - float(cap[2]))
		bare = maxf(bare, best)
	for cap in caps:
		for end in [cap[0], cap[1]]:
			c[0] = maxf(c[0], end.y + cap[2] - o.y); c[1] = minf(c[1], end.y - cap[2] - o.y)
			c[2] = maxf(c[2], (end.x - o.x) * f + cap[2]); c[3] = minf(c[3], (end.x - o.x) * f - cap[2])
	return d + c + [bare]
func grow(a, percent: float) -> void:
	a.damage_percent = percent
	for i in 90:
		await ticks(1)
		if a.stage == a.want_stage() and a.grow_clock < 0.0: return
func upright(a) -> bool:
	var crown: Vector3 = a.poses.spot("Head", TOP); var goggle: Vector3 = a.poses.spot("Head", GOGGLE)
	var big: float = pow(absf(a.model.global_basis.determinant()), 1.0 / 3.0)
	return crown.y - a.global_position.y > 1.12 * a.size and (goggle.x - a.global_position.x) * a.facing > 0.02 * a.size and absf(big - a.size) < 0.02 \
		and a._visual_root.rotation.length() < 0.01 and a._visual_root.position.length() < 0.01 and absf(absf(a._visual_root.scale.x) - 1.0) < 0.01 and absf(a._visual_root.scale.y - 1.0) < 0.01

func fit_part() -> void:
	await launch(ME, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	prepare(a)
	print("INFO sampled vertices %d. All numbers in metres, measured from his feet; front is the way he faces." % verts.size())
	for stage in [1, 2, 3]:
		for face in [1, -1]:
			for what in ["standing", "lying down (crouch)", "mid Goggle Bonk", "mid Eye Roll", "running"]:
				await place(a, b, 6.0, face)
				await grow(a, [0.0, 50.0, 100.0][stage - 1]); await ticks(45)
				var s: float = a.size
				match what:
					"lying down (crouch)":
						key(KEY_S, true); await ticks(30)
					"mid Goggle Bonk":
						await hit(fwd(face)); await ticks(11)
					"mid Eye Roll":
						await hit(KEY_W); await ticks(9)
					"running":
						key(fwd(face), true); await ticks(30)
				var m: Array = fit(a)
				var ok_up: bool = upright(a) if what == "standing" else true
				key(KEY_S, false); key(fwd(face), false)
				var worst: float = maxf(maxf(absf(m[0] - m[4]), absf(m[2] - m[6])), absf(m[3] - m[7]))
				check(worst < 0.16 * s and m[8] < 0.16 * s and absf(m[1] - m[5]) < 0.12 * s and ok_up, "size %d facing %s, %s: drawn top %.2f front %.2f back %.2f; capsules top %.2f front %.2f back %.2f bottom %.2f; worst edge difference %.2f, furthest drawn point outside every capsule %.2f" % [stage, "right" if face == 1 else "left", what, m[0], m[2], m[3], m[4], m[6], m[7], m[5], worst, m[8]])
				await ticks(30)

func floor_part() -> void:
	await launch(ME, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	prepare(a)
	var ground_moves := ["WHATEVER", "GOGGLE BONK", "EYE ROLL", "FLOP", "Heavy Sigh", "Rampage", "Little Brothers", "Whistle", "Cough"]
	for stage in [1, 3]:
		var worst := 9.0; var worst_at := ""
		for row in [[KEY_F, 0, 40], [KEY_F, KEY_D, 40], [KEY_F, KEY_W, 40], [KEY_F, KEY_S, 50], [KEY_G, 0, 110], [KEY_G, 0, 30], [KEY_G, KEY_D, 70], [KEY_G, KEY_S, 40], [KEY_G, KEY_S, 40], [KEY_E, 0, 200], [KEY_S, 0, 50], [KEY_D, 0, 60]]:
			await place(a, b, 6.0, 1); await grow(a, 0.0 if stage == 1 else 100.0); await ticks(10)
			if row[1]: key(row[1], true)
			key(row[0], true)
			var low := 9.0; var name := ""; var low_v := Vector3.ZERO; var low_t := 0.0
			for i in int(row[2]):
				await ticks(1)
				if i == (45 if row[0] in [KEY_S, KEY_D, KEY_G] and row[1] == 0 else 3):
					key(row[0], false)
					if row[1]: key(row[1], false)
				if a.last_move != "" and a.move_name != "": name = a.move_name
				var now := skinned()
				for n in now.size():
					if now[n].y - a.global_position.y < low:
						low = now[n].y - a.global_position.y; low_v = verts[n][0]; low_t = a.move_clock
			key(row[0], false)
			if name == "": name = {KEY_E: "taunt", KEY_S: "crouch", KEY_D: "run"}.get(row[0], "?")
			if low < worst:
				worst = low; worst_at = "%s, at %.2f s, the vertex that rests at %s" % [name, low_t, low_v]
			await ticks(20)
		# the pill roll, from a run
		await place(a, b, 6.0, 1); await grow(a, 0.0 if stage == 1 else 100.0); a.global_position.x = -6.0; await ticks(5)
		key(KEY_D, true); await ticks(20); key(KEY_F, true); await ticks(3); key(KEY_F, false)
		var low2 := 9.0
		for i in 45:
			await ticks(1)
			for p in skinned(): low2 = minf(low2, p.y - a.global_position.y)
		key(KEY_D, false)
		if low2 < worst:
			worst = low2; worst_at = "PILL ROLL"
		check(worst > -0.02 * a.size and a.last_move == "PILL ROLL", "size %d: through every ground move, the taunt, the crouch, the run and the roll the lowest drawn point is %.3f m (%s)" % [stage, worst, worst_at])
		# launched: nothing through the floor on the way up or down
		await place(a, b, 6.0, 1); await grow(a, 60.0 if stage == 1 else 100.0)
		if stage == 1: a.damage_percent = 45.0
		a.global_position.x = 0.0; await ticks(3)
		a.hit_source = b
		a.receive_contact_hit(12.0, Vector3(0.15, 1.0, 0), 7.0, a.global_position + Vector3(0, 0.8, 0), "body")
		var low3 := 9.0; var top := 0.0; var landed := -1
		for i in 300:
			await ticks(1)
			for p in skinned(): low3 = minf(low3, p.y)
			top = maxf(top, a.global_position.y)
			if i > 20 and a.is_grounded() and landed < 0: landed = i
			if landed >= 0 and i > landed + 40: break
		check(top > 1.0 and landed > 0 and low3 > -0.03 * a.size, "size %d launched %.1f m up and landed on tick %d: the lowest drawn point on the way was %.3f m" % [stage, top, landed, low3])

func ledge_part() -> void:
	await launch(ME, "teknium")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	prepare(a)
	var g = a.ledge_grab
	var arm_bones := []
	for n in ["LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"]: arm_bones.append(sk.find_bone(H + n))
	for stage in [1, 2, 3]:
		for sd in [1.0, -1.0]:
			var l
			for e in g.ledges():
				if e.side == sd and absf(e.edge.y) < 0.3: l = e
			b.reset_fighter(Vector3(0, 0.1, 0), true)
			a.reset_fighter(Vector3(-sd * 4.0, 0.1, 0), true); await grow(a, [0.0, 50.0, 100.0][stage - 1]); await ticks(10)
			var pct: float = a.damage_percent
			var spot: Vector3 = g.hang_spot(l.edge, sd)
			a.global_position = Vector3(spot.x + sd * 0.5, spot.y + 0.9, 0); a.velocity = Vector3.ZERO
			var caught := false
			for i in 120:
				await ticks(1)
				if g.phase == "hang":
					caught = true; break
			await ticks(20)
			var still: Vector3 = a.global_position
			var deep := 0.0; var arms := 0.0; var feet := 9.0
			for i in 50:
				await ticks(1)
				for id in arm_bones: arms = maxf(arms, rad_to_deg(sk.get_bone_pose_rotation(id).angle_to(sk.get_bone_rest(id).basis.get_rotation_quaternion())))
			for p in skinned():
				# how deep anything drawn sits inside the stage block (inside the edge and below its top)
				deep = maxf(deep, minf((l.edge.x - p.x) * sd, l.edge.y - p.y))
			var rim: Vector3 = a.poses.spot("Head", GOGGLE)
			var crown: Vector3 = a.poses.spot("Head", TOP)
			var hung: bool = caught and g.phase == "hang" and a.global_position.distance_to(still) < 0.02 and a.facing == -sd
			var size_ok: bool = a.stage == stage and a.damage_percent == pct
			key(KEY_W, true); await ticks(3); key(KEY_W, false)
			var climbing: bool = g.phase == "climb"
			var low := 9.0
			for i in 120:
				await ticks(1)
				if not g.active() and a.is_grounded(): break
			await ticks(20)
			var on: bool = a.is_grounded() and (l.edge.x - a.global_position.x) * sd > 0.2 and absf(a.global_position.y - l.edge.y) < 0.15
			var flags := {"hung": hung, "size": size_ok, "climbing": climbing, "on the stage": on, "upright": upright(a), "arms": arms < 0.5, "deep": deep < 0.16 * a.size, "crown": crown.y > l.edge.y}
			var bad := []
			for k in flags:
				if not flags[k]: bad.append(k)
			if not bad.is_empty(): print("INFO ledge fault: ", bad, " pos ", a.global_position, " facing ", a.facing, " phase ", g.phase, " crown ", a.poses.spot("Head", TOP) - a.global_position, " goggle ", a.poses.spot("Head", GOGGLE) - a.global_position, " det ", a.model.global_basis.determinant(), " size ", a.size, " vr ", a._visual_root.rotation, a._visual_root.position, a._visual_root.scale, " move ", a.move_name, " squat ", a.poses.squat)
			check(bad.is_empty(), "size %d, %s ledge: he catches it and hangs still by the goggle (rim %.2f m above the lip, %.2f m outside the corner, crown %.2f m above the lip), hands in pockets (%.2f deg), deepest drawn point inside the stage %.2f m; up climbs him onto the stage, upright" % [stage, "right" if sd > 0 else "left", rim.y - l.edge.y, (rim.x - l.edge.x) * sd, crown.y - l.edge.y, arms, deep])

func stages_part() -> void:
	var layout = load("res://scripts/stage_layouts.gd")
	var ids: Array = load("res://scripts/match_setup_legacy.gd").LEVEL_IDS
	for id in ids:
		await launch(ME, "teknium")
		var a = arena.fighters[0]; var b = arena.fighters[1]
		arena.apply_level(id); await ticks(10)
		b.reset_fighter(Vector3(5, 1.0, 0), true); a.reset_fighter(Vector3(-1, 1.0, 0), true); await ticks(40)
		await grow(a, 100.0); await ticks(20)
		var floor_y: float = a.global_position.y
		var x0: float = a.global_position.x
		key(KEY_A, true); await ticks(30); key(KEY_A, false); await ticks(20)
		var ran: float = x0 - a.global_position.x
		var peak := 0.0
		key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false)
		for i in 90:
			await ticks(1); peak = maxf(peak, a.global_position.y - floor_y)
		check(a.stage == 3 and a.is_grounded() and ran > 2.0 and peak > 2.0 and absf(a.global_position.y - floor_y) < 0.05 and upright(a), "%s: at twice the size he stands on the floor (y %.2f), runs %.1f m, jumps %.2f m and lands" % [id, floor_y, ran, peak])
		var surfaces: Array = layout.surfaces(id)
		for i in range(1, surfaces.size()):
			var at: Vector3 = surfaces[i][0]; var box: Vector3 = surfaces[i][1]
			var top_y: float = at.y + box.y * 0.5; var under_y: float = at.y - box.y * 0.5
			var half: float = box.x * 0.5
			var name := "%s platform %d (x %.1f, top %.2f m, underside %.2f m above the floor)" % [id, i, at.x, top_y, under_y - floor_y]
			# walk under it, from the side nearer the middle of the stage
			var from_side: float = -signf(at.x) if absf(at.x) > 0.1 else -1.0
			b.reset_fighter(Vector3(from_side * 7.0 if absf(at.x) > 0.1 else 7.0, floor_y + 0.05, 0), true)
			a.reset_fighter(Vector3(at.x + from_side * (half + 1.4), floor_y + 0.05, 0), true); await grow(a, 100.0); await ticks(10)
			var want: float = at.x - from_side * 0.4      # to its middle and past it
			var go: Key = KEY_D if from_side < 0 else KEY_A
			key(go, true)
			var low_y := 9.0; var high_y := -9.0
			for t in 90:
				await ticks(1)
				low_y = minf(low_y, a.global_position.y); high_y = maxf(high_y, a.global_position.y)
				if (a.global_position.x - want) * -from_side > 0.0: break
			key(go, false); await ticks(10)
			var passed: bool = (a.global_position.x - want) * -from_side > -0.1 and high_y - floor_y < 0.1 and low_y - floor_y > -0.1
			# jump up through it from underneath and land on it
			a.global_position.x = at.x; a.velocity = Vector3.ZERO; await ticks(10)
			key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false)
			var jumped := false; var huffed := false
			for t in 150:
				await ticks(1)
				if not jumped and a.velocity.y < 1.0 and a.global_position.y < top_y and t > 12:
					jumped = true; key(KEY_SPACE, true)
				elif jumped and t % 2 == 0: key(KEY_SPACE, false)
				if jumped and not huffed and a.velocity.y < 1.0 and a.global_position.y < top_y and a.jumps_used >= 2 and a.move_name == "":      # too high for two jumps: Big Huff
					huffed = true
					key(KEY_W, true); key(KEY_G, true)
				elif huffed and a.move_name == "Big Huff":
					key(KEY_G, false); key(KEY_W, false)
				if a.is_grounded() and t > 20: break
			key(KEY_SPACE, false); key(KEY_G, false); key(KEY_W, false); await ticks(15)
			var through: bool = a.is_grounded() and absf(a.global_position.y - top_y) < 0.08
			# drop onto it from above
			a.reset_fighter(Vector3(at.x, top_y + 3.5, 0), true); await grow(a, 100.0)
			for t in 120:
				await ticks(1)
				if a.is_grounded(): break
			await ticks(10)
			var landed: bool = a.is_grounded() and absf(a.global_position.y - top_y) < 0.08 and upright(a)
			check(passed and through and landed, "%s: at twice the size he walks under it %s, jumps up through it and lands on it %s, and lands on it from above %s%s" % [name, passed, through, landed, " (two jumps and a Big Huff to get that high)" if huffed else ""])

func camera_part() -> void:
	await launch(ME, "mephisto")
	var a = arena.fighters[0]; var b = arena.fighters[1]
	var tag = a.get_node("PlayerLabel")
	for level in ["weaver", "debug"]:      # weaver: the fixed stage camera. debug: the shared follow camera
		arena.apply_level(level); await ticks(10)
		var rows := [["side by side in the middle", -1.2, 0.0, 1.2, 0.0], ["at opposite edges", -6.5, 0.0, 6.5, 0.0]]
		if level == "debug": rows += [["him on the top platform, the opponent at the right edge", 0.0, 6.3, 7.5, 0.0], ["him at the left edge, the opponent on the top platform", -7.5, 0.0, 0.0, 6.3], ["him jumping from the top platform", 0.0, 6.3, 3.0, 0.0]]
		for row in rows:
			var hop: bool = str(row[0]).begins_with("him jumping")
			b.reset_fighter(Vector3(row[3], row[4] + 0.1, 0), true)
			a.reset_fighter(Vector3(row[1], row[2] + 0.1, 0), true); await grow(a, 100.0)
			for i in 150: await process_frame
			var stood: bool = absf(a.global_position.y - float(row[2])) < 0.3
			if hop:
				key(KEY_SPACE, true); await ticks(3); key(KEY_SPACE, false); await ticks(22)
			var cam: Camera3D = root.get_viewport().get_camera_3d()
			var crown: Vector3 = a.poses.spot("Head", TOP)
			var feet: Vector3 = a.global_position
			var label: Vector3 = tag.global_position
			var size: Vector2 = root.get_viewport().get_visible_rect().size
			var c: Vector2 = cam.unproject_position(crown); var f: Vector2 = cam.unproject_position(feet); var t: Vector2 = cam.unproject_position(label)
			var inside: bool = cam.is_position_in_frustum(crown) and cam.is_position_in_frustum(feet) and cam.is_position_in_frustum(label) and cam.is_position_in_frustum(b.global_position) and cam.is_position_in_frustum(b.global_position + Vector3(0, 2.2, 0))
			check(inside and a.stage == 3 and stood and t.y > 0.03 * size.y, "camera on %s, %s: his feet, crown and name tag and the opponent are all in the picture; the tag is %.0f %% of the way down the screen, his crown %.0f %%, his feet %.0f %% (he is %.0f %% of the screen tall)" % [level, row[0], 100.0 * t.y / size.y, 100.0 * c.y / size.y, 100.0 * f.y / size.y, 100.0 * (f.y - c.y) / size.y])

func rko_part() -> void:
	await launch("don_v2", ME)
	var a = arena.fighters[0]; var b = arena.fighters[1]
	for stage in [1, 2, 3]:
		for face in [1, -1]:
			await place(a, b, 6.0, face)
			await grow(b, [0.0, 50.0, 100.0][stage - 1]); await ticks(10)
			var pct: float = b.damage_percent
			a.global_position.x = -face * (1.1 + 0.25 * stage); await ticks(2)
			await special_key(fwd(face))
			var held := 0; var turned := 0.0
			for i in 200:
				await ticks(1)
				if is_instance_valid(b.caught_by):
					held += 1; turned = maxf(turned, absf(b._visual_root.rotation.z) + absf(b._visual_root.rotation.x))
				if held > 0 and not is_instance_valid(b.caught_by) and b.hitstun <= 0.0 and b.is_grounded() and i > 60: break
			for i in 120:
				await ticks(1)
				if b.hitstun <= 0.0 and b.is_grounded() and not (b.tumble and b.tumble.active) and b.grow_clock < 0.0: break
			await ticks(30)
			var tops := 0.0
			for shape in b.get_hurtbox_shapes(): tops = maxf(tops, shape.global_position.y + shape.shape.height * 0.5 - b.global_position.y)
			check(a.last_move == "RKO" and held > 5 and b.damage_percent > pct and upright(b) and b.size == float(b.kit.zilla.sizes[b.want_stage() - 1]) and absf(tops - 1.4 * b.size) < 0.15 * b.size, "Don's RKO on size %d from the %s: held for %d ticks and turned over %.0f degrees, %.0f damage; afterwards he is upright, x%.1f and his capsules reach %.2f m" % [stage, "left" if face == 1 else "right", held, rad_to_deg(turned), b.damage_percent - pct, b.size, tops])

func run() -> void:
	var only := Array(OS.get_cmdline_user_args())
	if only.is_empty() or only.has("@fit"): await fit_part()
	if only.is_empty() or only.has("@floor"): await floor_part()
	if only.is_empty() or only.has("@ledge"): await ledge_part()
	if only.is_empty() or only.has("@stages"): await stages_part()
	if only.is_empty() or only.has("@camera"): await camera_part()
	if only.is_empty() or only.has("@rko"): await rko_part()
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("EMO_BODY_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
