extends RefCounted
# Glitchwave's cape: five hinged chains of three bones (CapeSkirt<column><a|b|c>, made by
# tools/newcomers/variants/glitchwave_rig_fighter.py) hanging from his upper back.
# Each link hangs by gravity, trails in the wind of his own movement, is lifted clear of his
# legs, hips and arms, and is kept above the floor: a low pose lays the hem along the ground
# behind him instead of sinking it. Solved in the chest's own rest space, as skirt.gd solves a
# skirt in the pelvis's, so the cloth cannot end up on the wrong side of a fast limb.
const STEP := 0.09
const LIMIT := 2.75
const LOW := -1.4              # how far forward of his spine line a link may fall
const TIP := 0.378            # length of the last link, metres (it has no child bone to measure)
const FLOOR := 0.045          # the hem stays this far above the ground
const STIFF := [150.0, 105.0, 80.0]
const DAMP := [17.0, 12.5, 10.0]
const CATCH := [0.55, 0.90, 1.12]   # how much of the wind each link takes
const PAD := [0.0, 0.015, 0.05]     # the ragged hem curls in toward him, so the last link keeps further off
var sk: Skeleton3D
var actor
var chest := -1
var cols: Array[Dictionary] = []
var limbs := []               # [bone from, bone to, radius from, radius to]
var last_yaw := 0.0
var turn_rate := 0.0
var clock := 0.0
var flare := 0.0              # extra lift a move can ask for (a spin throws the cape out)

func setup(a, skeleton: Skeleton3D) -> void:
	actor = a; sk = skeleton
	chest = sk.find_bone("mixamorig_Spine2")
	for i in 16:
		var ids := []
		for s in ["a", "b", "c"]: ids.append(sk.find_bone("mixamorig_CapeSkirt%d%s" % [i, s]))
		if ids[0] < 0: break
		var r := ids.map(func(b): return sk.get_bone_global_rest(b))
		var d3: Vector3 = r[2].basis.y.normalized() * TIP
		cols.append({"ids": ids, "rest": r, "p0": r[0].origin, "d": [r[1].origin - r[0].origin, r[2].origin - r[1].origin, d3],
			"ang": [0.0, 0.0, 0.0], "vel": [0.0, 0.0, 0.0]})
	var b := func(n: String) -> int: return sk.find_bone("mixamorig_" + n)
	for s in ["Left", "Right"]:
		limbs.append([b.call(s + "UpLeg"), b.call(s + "Leg"), 0.128, 0.108])
		limbs.append([b.call(s + "Leg"), b.call(s + "Foot"), 0.118, 0.100])
		limbs.append([b.call(s + "Arm"), b.call(s + "ForeArm"), 0.076, 0.068])
		limbs.append([b.call(s + "ForeArm"), b.call(s + "Hand"), 0.068, 0.062])
	limbs.append([b.call("LeftUpLeg"), b.call("RightUpLeg"), 0.150, 0.150])   # the seat of his trousers

func _room(from: Vector3, to: Vector3, caps: Array) -> float:
	var best := 9.0
	for c in caps:
		var pair := Geometry3D.get_closest_points_between_segments(from, to, c[0], c[1])
		var along: float = c[0].distance_to(pair[1]) / maxf(0.001, c[0].distance_to(c[1]))
		best = minf(best, pair[0].distance_to(pair[1]) - lerpf(c[2], c[3], along))
	return best

# The first angle at or behind `from` where the link touches neither limb nor floor.
func _free(pivot: Vector3, d: Vector3, from: float, caps: Array, skip: float, up: Vector3, room: float, edge: float, pad: float) -> float:
	var angle := from; var best := -9.0; var best_at := from
	while angle <= LIMIT:
		var fit := _fit(pivot, d.rotated(Vector3.RIGHT, angle), caps, skip, up, room, edge, pad)
		if fit >= 0.0:
			if angle == from: return from
			var lo := angle - STEP; var hi := angle
			for i in 4:
				var mid := (lo + hi) * 0.5
				if _fit(pivot, d.rotated(Vector3.RIGHT, mid), caps, skip, up, room, edge, pad) >= 0.0: hi = mid
				else: lo = mid
			return hi
		if fit > best: best = fit; best_at = angle
		angle += STEP
	return best_at

# Room around one link. The two outside strips also answer for the cloth beyond them.
func _fit(pivot: Vector3, v: Vector3, caps: Array, skip: float, up: Vector3, room: float, edge: float, pad: float) -> float:
	var fit := minf(_room(pivot + v * skip, pivot + v, caps) - pad, room + v.dot(up))
	if edge != 0.0: fit = minf(fit, _room(pivot + v * skip + Vector3(edge, 0, 0), pivot + v + Vector3(edge, 0, 0), caps) - pad)
	return fit

func solve(dt: float) -> void:
	if cols.is_empty(): return
	var move := sk.get_bone_global_pose(chest) * sk.get_bone_global_rest(chest).affine_inverse()
	var back := move.affine_inverse()
	var caps := []
	for l in limbs: caps.append([back * sk.get_bone_global_pose(l[0]).origin, back * sk.get_bone_global_pose(l[1]).origin, l[2], l[3]])
	var world: Transform3D = sk.global_transform * move
	var turn := world.basis.orthonormalized().inverse()
	var up: Vector3 = turn * Vector3.UP
	var wind: Vector3 = turn * -actor.velocity
	var grounded: bool = actor.is_grounded()
	var floor_y: float = actor.global_position.y + FLOOR
	var yaw: float = actor.model.rotation.y
	if dt > 0.0: turn_rate = lerpf(turn_rate, absf(angle_difference(last_yaw, yaw)) / dt, 0.4); clock += dt
	else: turn_rate = 0.0
	last_yaw = yaw
	# Where still cloth would hang, as an angle back from the line of his spine.
	var hang := clampf(atan2(up.z, up.y), LOW, 2.3)
	var blow := clampf(-wind.z * 0.085, -0.25, 1.15) + clampf(wind.y * 0.075, -0.3, 1.1) + clampf(turn_rate * 0.024, 0.0, 0.8) + flare
	var gust := clampf(wind.length() / 8.0, 0.0, 1.4)
	var need := []
	for c in cols: need.append([0.0, 0.0, 0.0])
	for s in 3:
		for i in cols.size():
			var c := cols[i]
			var pivot: Vector3 = c.p0
			for k in s: pivot += (c.d[k] as Vector3).rotated(Vector3.RIGHT, c.ang[k])
			var room: float = ((world * pivot).y - floor_y) if grounded else 9.0
			var from: float = 0.0 if s == 0 else maxf(LOW, float(c.ang[s - 1]) - 0.70)
			need[i][s] = _free(pivot, c.d[s], from, caps, 0.22 if s == 0 else 0.0, up, room, (0.075 * signf(pivot.x)) if (i == 0 or i == cols.size() - 1) else 0.0, PAD[s])
		# Cloth does not stretch sideways: a lifted strip carries its neighbours part of the way.
		for pass_ in 2:
			var was := need.map(func(n): return n[s])
			for i in cols.size(): need[i][s] = maxf(was[i], maxf(was[maxi(i - 1, 0)], was[mini(i + 1, cols.size() - 1)]) * 0.72)
		for i in cols.size():
			var c := cols[i]
			var ripple := 0.07 * gust * sin(clock * 17.0 + i * 1.3 - s * 1.1) * (0.4 + 0.3 * s)
			var from: float = 0.0 if s == 0 else maxf(LOW, float(c.ang[s - 1]) - 0.70)
			var want: float = maxf(need[i][s], hang + blow * CATCH[s] + ripple)
			if dt <= 0.0: c.ang[s] = want; c.vel[s] = 0.0
			else:
				c.vel[s] += ((want - c.ang[s]) * STIFF[s] - c.vel[s] * DAMP[s]) * dt
				c.ang[s] += c.vel[s] * dt
				# A limb or the ground under the cloth always wins, and throws it a little.
				if c.ang[s] < need[i][s]: c.vel[s] = clampf((need[i][s] - c.ang[s]) / dt * 0.08, c.vel[s], 3.0); c.ang[s] = need[i][s]
			c.ang[s] = clampf(c.ang[s], from, LIMIT)
	for c in cols:
		var at: Vector3 = c.p0
		for s in 3:
			var r := Basis(Vector3.RIGHT, c.ang[s])
			sk.set_bone_global_pose(c.ids[s], move * Transform3D(r * (c.rest[s] as Transform3D).basis, at))
			at += r * (c.d[s] as Vector3)
	sk.force_update_all_bone_transforms()

# Lowest point of the hem above the fighter's feet, for tests.
func hem_height() -> float:
	var low := 9.0
	for c in cols:
		var t: Transform3D = sk.global_transform * sk.get_bone_global_pose(c.ids[2])
		low = minf(low, (t * (Vector3.UP * TIP)).y - actor.global_position.y)
		low = minf(low, t.origin.y - actor.global_position.y)
	return low
