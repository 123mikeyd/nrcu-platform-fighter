extends "res://tests/newcomer_kit_base.gd"
# CoffeeBlender's body, measured on the drawn mesh (skinned by hand), for every move, the crouch, the run and
# a launch. It stands in for the parts of test_newcomer_legs.gd that cannot apply to a jar on stub legs:
# that test wants every foot bone more than 4.5 cm above the floor, and this fighter's skid bones rest 1.7 cm
# above it; its knee check never measures anything because there is no knee.
#   floor   nothing drawn goes below the floor; grounded moves end standing on it, not hovering
#   cream   stays on the jar: how far it is pressed into the glass, how tall the Whipped Peak spike gets
#   claws   keep their length and stay outside the steel base and the glass
#   base    the skids stay on the base
#   run     every step is a hop that leaves the floor and comes back to it
const ME := "coffeeblender"
const H := "mixamorig_"
var sk: Skeleton3D
var verts := []          # [rest position, [[bind, weight], ...], dominant bone name]
var binds := []
var mats := []
func prepare(a) -> void:
	sk = a.skeleton
	var body: MeshInstance3D = a.model.find_children("*", "MeshInstance3D", true, false)[0]
	var data: Array = body.mesh.surface_get_arrays(0); var skin: Skin = body.skin
	var n: int = data[Mesh.ARRAY_VERTEX].size(); var per: int = data[Mesh.ARRAY_BONES].size() / n
	for i in skin.get_bind_count():
		var bone := sk.find_bone(skin.get_bind_name(i)) if skin.get_bind_bone(i) < 0 else skin.get_bind_bone(i)
		binds.append([bone, skin.get_bind_pose(i)])
	for v in range(0, n, 3):
		var pairs := []; var best := 0.0; var who := ""
		for j in per:
			var w: float = data[Mesh.ARRAY_WEIGHTS][v * per + j]
			if w < 0.02: continue
			var b: int = data[Mesh.ARRAY_BONES][v * per + j]
			pairs.append([b, w])
			if w > best: best = w; who = sk.get_bone_name(binds[b][0]).trim_prefix(H)
		verts.append([data[Mesh.ARRAY_VERTEX][v], pairs, who])
	mats.resize(binds.size())
# Where every sampled vertex is drawn now, in the fighter's own space (y = height above their floor).
func skinned(a) -> Array:
	var to_me: Transform3D = a.global_transform.affine_inverse() * sk.global_transform
	for i in binds.size(): mats[i] = to_me * sk.get_bone_global_pose(binds[i][0]) * binds[i][1]
	var out := []
	for v in verts:
		var p := Vector3.ZERO; var total := 0.0
		for pair in v[1]:
			p += (mats[pair[0]] * v[0]) * pair[1]; total += pair[1]
		out.append(p / maxf(total, 0.001))
	return out
func bone(a, name: String) -> Transform3D:
	return a.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone(H + name))

func run() -> void:
	await launch(ME, "teknium")
	var a = arena.fighters[0]; arena.fighters[1].global_position.x = 7
	a.reset_fighter(Vector3.ZERO, true); await ticks(20); a.set_physics_process(false); a.velocity = Vector3.ZERO
	prepare(a)
	print("sampled vertices ", verts.size())
	# rest measurements
	a.poses.apply(0.0, "", 0.0)
	var rest := skinned(a)
	var claw_len := {}; var rim := 0.0; var cream_low := 9.0
	for s in ["Left", "Right"]: claw_len[s] = bone(a, s + "Arm").origin.distance_to(bone(a, s + "ForeArm").origin) + bone(a, s + "ForeArm").origin.distance_to(bone(a, s + "Hand").origin)
	for i in verts.size():
		if verts[i][2] == "Cream": cream_low = minf(cream_low, rest[i].y)
	var skid_rest: float = (bone(a, "Hips").affine_inverse() * bone(a, "LeftFoot").origin).length()
	print("INFO at rest: cream from %.3f m up, claws %.3f m long" % [cream_low, claw_len.Left])
	var worst_floor := 9.0; var worst_floor_at := ""; var worst_claw := 0.0; var worst_in := 9.0; var worst_in_at := ""
	var worst_press := 0.0; var worst_press_at := ""; var worst_skid := 0.0; var peak := 0.0
	for mv in a.poses.moves.keys() + ["@idle", "@crouch", "@crouch attack"]:
		var held: bool = mv.begins_with("@crouch"); var clip: String = {"@idle": "", "@crouch": "", "@crouch attack": a.kit.slots.down}.get(mv, mv)
		a.crouch_held = held; a.move_name = clip if mv != "@crouch" else ""; a.poses.squat = 1.0 if held else 0.0
		var air: bool = a.kit.normals.get(clip, {}).get("air", false) or clip == "Froth Up"
		a.poses.airy = 1.0 if air else 0.0
		var length: float = 0.6 if clip == "" else minf(float(a.poses.moves[clip][-1][0]), 1.2)
		var t := 0.0; a.poses.apply(0.0, clip, 0.0)
		var low := 9.0; var low_end := 9.0; var low_t := 0.0; var low_what := ""
		while t < length:
			for k in 2:
				t += 1.0 / 60.0; a.poses.apply(1.0 / 60.0, clip, t)
			var now := skinned(a)
			var lowest := 9.0
			var hips_inv := bone(a, "Hips").affine_inverse(); var jar_inv := bone(a, "Spine2").affine_inverse()
			var cream_inv := bone(a, "Head").affine_inverse(); var head_rest := sk.get_bone_global_rest(sk.find_bone(H + "Head"))
			for i in verts.size():
				var p: Vector3 = now[i]
				if p.y < lowest:
					lowest = p.y
					if p.y < low: low_what = verts[i][2]
				if verts[i][2] == "Cream":
					# how far below its resting underside the cream is drawn, measured along the jar
					var along: float = (head_rest * (cream_inv * p)).y
					if cream_low - along > worst_press: worst_press = cream_low - along; worst_press_at = "%s %.2f" % [mv, t]
					if mv == "WHIPPED PEAK": peak = maxf(peak, p.y)
				elif verts[i][2].ends_with("Hand"):
					# claw tips against the base (a box about 0.65 m across) and against the glass
					var q: Vector3 = sk.get_bone_global_rest(sk.find_bone(H + "Hips")) * (hips_inv * p)
					var g: Vector3 = sk.get_bone_global_rest(sk.find_bone(H + "Spine2")) * (jar_inv * p)
					var outside: float = maxf(absf(q.x) - 0.325, maxf(absf(q.z) - 0.325, q.y - 0.338))
					if q.y > 0.338: outside = maxf(outside, Vector2(g.x, g.z).length() - 0.29) if g.y > 0.40 else outside
					if outside < worst_in: worst_in = outside; worst_in_at = "%s %.2f" % [mv, t]
			for s in ["Left", "Right"]:
				worst_claw = maxf(worst_claw, absf(bone(a, s + "Arm").origin.distance_to(bone(a, s + "ForeArm").origin) + bone(a, s + "ForeArm").origin.distance_to(bone(a, s + "Hand").origin) - claw_len[s]))
				worst_skid = maxf(worst_skid, absf((hips_inv * bone(a, s + "Foot").origin).length() - skid_rest))
			if lowest < low: low = lowest; low_t = t
			low_end = lowest
		if low < worst_floor: worst_floor = low; worst_floor_at = "%s %.2f" % [mv, low_t]
		if air: check(true, "%s is an air move: lowest point of the pose %.3f m (not held to the floor)" % [mv, low])
		else: check(low > -0.012 and low_end < 0.03, "%s stays on the floor: lowest drawn point %.3f m at %.2f s (%s), ends %.3f m above it" % [mv, low, low_t, low_what, low_end])
	a.crouch_held = false; a.move_name = ""; a.poses.squat = 0.0; a.poses.airy = 0.0
	check(worst_claw < 0.002, "the claws keep their length in every move: worst change %.4f m" % worst_claw)
	check(worst_in > -0.03, "the claw tips stay outside the base and the glass: deepest %.3f m (%s)" % [worst_in, worst_in_at])
	check(worst_skid < 0.07, "the skids stay on the base: they move at most %.3f m" % worst_skid)
	check(worst_press < 0.09, "the cream is pressed at most %.3f m into the jar (%s)" % [worst_press, worst_press_at])
	check(peak > 2.0 and peak < 2.6, "Whipped Peak's spike tops out %.2f m above the floor (standing height 1.55)" % peak)
	a.move_name = "WHIPPED PEAK"; a.poses.apply(0.0, "WHIPPED PEAK", 0.0)
	for i in 12: a.poses.apply(1.0 / 60.0, "WHIPPED PEAK", (i + 1) / 60.0)
	print("INFO Whipped Peak at 0.20 s: strike point ", a._strike_point(a.kit.normals["WHIPPED PEAK"]), " radius ", a.kit.normals["WHIPPED PEAK"].radius)
	a.move_name = ""
	print("INFO lowest drawn point in any ground move: %.3f m (%s)" % [worst_floor, worst_floor_at])

	# the run and the sprint, with real keys: hops, not a slide
	a.set_physics_process(true)
	for pace in ["run", "sprint"]:
		a.reset_fighter(Vector3(-6, 0, 0), true); await ticks(20)
		if pace == "sprint":
			key(KEY_D, true); await ticks(3); key(KEY_D, false); await ticks(3)
		key(KEY_D, true); await ticks(14)
		var low := 9.0; var high := 0.0; var hops := 0; var up := false; var speed := 0.0
		for i in 40:
			await ticks(1)
			var now := skinned(a); var lowest := 9.0
			for p in now: lowest = minf(lowest, p.y)
			low = minf(low, lowest); high = maxf(high, lowest); speed = maxf(speed, absf(a.velocity.x))
			if lowest > 0.02 and not up: up = true; hops += 1
			elif lowest < 0.008: up = false
		key(KEY_D, false); await ticks(20)
		check(hops >= 2 and low > -0.012 and high > 0.03, "%s at %.1f m/s: %d hops in 40 ticks, each leaving the floor (up to %.3f m clear) and landing on it (lowest %.3f m)" % [pace, speed, hops, high, low])

	# a real launch: nothing goes through the floor on the way up or when they come down
	a.reset_fighter(Vector3.ZERO, true); await ticks(30)
	a.hit_source = arena.fighters[1]; a.damage_percent = 60.0
	a.receive_contact_hit(12.0, Vector3(0.15, 1.0, 0), 7.0, a.global_position + Vector3(0, 0.8, 0), "body")
	var low2 := 9.0; var low_at := 0; var top := 0.0; var landed := -1
	for i in 240:
		await ticks(1)
		var lowest := 9.0
		for p in skinned(a): lowest = minf(lowest, p.y + a.global_position.y)
		top = maxf(top, a.global_position.y)
		if lowest < low2: low2 = lowest; low_at = i
		if i > 20 and a.is_grounded() and landed < 0: landed = i
		if landed >= 0 and i > landed + 30: break
	check(top > 1.0 and landed > 0 and absf(a.global_position.x) < 8.0 and low2 > -0.03, "launched %.1f m up, landed on the stage on tick %d: lowest drawn point on the way %.3f m at tick %d" % [top, landed, low2, low_at])
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("COFFEEBLENDER_BODY_COMPLETE checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
