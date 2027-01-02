extends "res://newcomers/skirt.gd"
# Sidbin's long coat below the belt: sixteen hinged two-bone panels (Skirt00a/b..., made by
# tools/newcomers/variants/sidbin_rig_fighter.py). Each panel hangs by gravity whichever way up he
# is, trails in the wind of his own movement, is lifted clear of his legs and kept off the floor.
# A pose can also throw it: `flare` lifts every panel (a spin spreads the coat out like a disc),
# `front` lifts the panels that point the way he is facing in the world (+) or the other way (-), whichever way his body is turned.
const FLOOR_ROOM := 0.05
const SPRING := 210.0
const DRAG := 19.0
const TOP := 2.75             # a panel never folds further than this from hanging
var flare := 0.0
var front := 0.0
var floor_y := -1.0e6          # world height of the ground under him (set by the fighter)
var forward := Vector3.BACK    # his front, in the skeleton's rest space

func setup(a, skeleton: Skeleton3D) -> void:
	super(a, skeleton)
	thick = Vector3(0.122, 0.102, 0.074)
	for p in panels:
		var d1n: Vector3 = (p.d1 as Vector3).normalized()
		p["e"] = (p.axis as Vector3).cross(d1n).normalized()      # the way the panel swings when it lifts
		p["dn"] = d1n
		p["ahead"] = (p.out as Vector3).dot(forward)

# Smallest angle from `from` upward that keeps the far end of the panel above the floor.
func _off_floor(xf: Transform3D, pivot: Vector3, dir: Vector3, axis: Vector3, from: float) -> float:
	if (xf * (pivot + dir.rotated(axis, from))).y >= floor_y: return from
	var angle := from
	while angle < TOP:
		angle += STEP
		if (xf * (pivot + dir.rotated(axis, angle))).y >= floor_y:
			var lo := angle - STEP; var hi := angle
			for i in 4:
				var mid := (lo + hi) * 0.5
				if (xf * (pivot + dir.rotated(axis, mid))).y >= floor_y: hi = mid
				else: lo = mid
			return hi
	return from

# How far a panel must lift to hang straight down in the world, 0 to TOP. Upside down it folds right over.
func _hang(p: Dictionary, gravity: Vector3) -> float:
	var a := atan2(gravity.dot(p.e), gravity.dot(p.dn))
	if a < 0.0: a = TOP if a < -PI * 0.5 else 0.0
	return minf(a, TOP)

func solve(dt: float) -> void:
	var move := sk.get_bone_global_pose(hips) * sk.get_bone_global_rest(hips).affine_inverse()
	var back := move.affine_inverse()
	var caps := []
	for l in legs:
		var h: Vector3 = back * sk.get_bone_global_pose(l[0]).origin
		var k: Vector3 = back * sk.get_bone_global_pose(l[1]).origin
		var f: Vector3 = back * sk.get_bone_global_pose(l[2]).origin
		caps.append([h, k, thick.x, thick.y]); caps.append([k, f, thick.y, thick.z])
	var turn := (sk.global_basis * move.basis).orthonormalized()
	var wind: Vector3 = turn.inverse() * -actor.velocity
	var gravity: Vector3 = (turn.inverse() * Vector3.DOWN).normalized()
	var yaw: float = actor.model.rotation.y
	if dt > 0.0: turn_rate = lerpf(turn_rate, absf(angle_difference(last_yaw, yaw)) / dt, 0.4)
	else: turn_rate = 0.0
	last_yaw = yaw
	var xf := sk.global_transform * move
	var need_up := []; var need_low := []
	for p in panels: need_up.append(_off_floor(xf, p.p0, p.d1, p.axis, _lift(p.p0, p.d1, p.axis, caps, 0.16)))
	need_up = _soft_tent(need_up)
	for i in panels.size():
		var p := panels[i]
		var toward: float = (turn * (p.out as Vector3)).x * float(actor.facing)      # how far this panel points the way he faces, in the world
		var thrown: float = flare + (front * pow(maxf(0.0, toward), 0.6) if front > 0.0 else -front * pow(maxf(0.0, -toward), 0.6))
		p.flow = clampf(wind.dot(p.out) * 0.050 + maxf(0.0, wind.y) * 0.085 + turn_rate * 0.030, 0.0, 1.7) + thrown
		p.hang = _hang(p, gravity)
		var rest_up: float = maxf(need_up[i], maxf(p.flow * 0.85, p.hang * 0.92))
		if dt <= 0.0: p.up = rest_up; p.vu = 0.0
		else:
			p.vu += ((rest_up - p.up) * SPRING - p.vu * DRAG) * dt; p.up += p.vu * dt
			if p.up < need_up[i]: p.vu = clampf((need_up[i] - p.up) / dt * 0.10, p.vu, 3.0); p.up = need_up[i]
		p.up = clampf(p.up, 0.0, TOP)
		var knee: Vector3 = p.p0 + (p.d1 as Vector3).rotated(p.axis, p.up)
		need_low.append(_off_floor(xf, knee, p.d2, p.axis, _lift(knee, p.d2, p.axis, caps, 0.0)))
	need_low = _soft_tent(need_low)
	for i in panels.size():
		var p := panels[i]
		var rest_low: float = maxf(need_low[i], maxf(p.flow * 1.08, p.hang))
		if dt <= 0.0: p.low = rest_low; p.vl = 0.0
		else:
			p.vl += ((rest_low - p.low) * SPRING * 0.55 - p.vl * DRAG * 0.55) * dt; p.low += p.vl * dt
			if p.low < need_low[i]: p.vl = clampf((need_low[i] - p.low) / dt * 0.12, p.vl, 4.0); p.low = need_low[i]
		p.low = clampf(p.low, 0.0, TOP + 0.2)
		var ru := Basis(p.axis, p.up); var rl := Basis(p.axis, p.low)
		sk.set_bone_global_pose(p.a, move * Transform3D(ru * p.ra.basis, p.p0))
		sk.set_bone_global_pose(p.b, move * Transform3D(rl * p.rb.basis, p.p0 + ru * p.d1))
	sk.force_update_all_bone_transforms()

# A lifted panel carries its neighbours part of the way, less than a closed skirt would: the coat is open in front.
func _soft_tent(v: Array) -> Array:
	var n := v.size(); var out := v.duplicate()
	for pass_ in 2:
		var was := out.duplicate()
		for i in n: out[i] = maxf(was[i], maxf(was[posmod(i - 1, n)], was[(i + 1) % n]) * 0.78)
	return out

# Lowest point of the hem above the fighter's feet, for tests.
func hem_height() -> float:
	var low := 9.0
	for p in panels:
		var t: Transform3D = sk.global_transform * sk.get_bone_global_pose(p.b)
		low = minf(low, t.origin.y - actor.global_position.y)
		low = minf(low, (t * ((p.rb as Transform3D).basis.inverse() * (p.d2 as Vector3))).y - actor.global_position.y)
	return low
