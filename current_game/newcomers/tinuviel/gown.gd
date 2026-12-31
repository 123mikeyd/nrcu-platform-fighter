extends "res://newcomers/skirt.gd"
# Tinuviel's floor-length gown on the shared hinged panels (Skirt00a/b...). Two things differ
# from a short skirt: the cloth is heavier, so it swings slower and settles softer, and a panel
# that would sink into the ground folds outward along it instead, so the gown pools around her
# when she kneels.
const SPRING := 230.0
const DRAG := 22.0
var floor_y := -1000.0     # world height of the ground under her; far below while she is airborne
var gap_mid := 0.05        # how far the fold and the hem stay above the ground
var gap_hem := 0.085
var flare := 0.0           # extra lift every panel is asked for (a twirl), radians

# First angle at or after `from` where the far end of a panel is above the ground plane.
func _over_floor(pivot: Vector3, dir: Vector3, axis: Vector3, from: float, normal: Vector3, level: float) -> float:
	var angle := from
	while angle < LIMIT:
		if normal.dot(pivot + dir.rotated(axis, angle)) >= level: return angle
		angle += 0.03
	return LIMIT

# Heavy cloth: a lifted panel carries its neighbours further than a light skirt does, so a knee
# under the gown raises a wide fold instead of poking out between two panels.
func _tent(v: Array) -> Array:
	var n := v.size(); var out := v.duplicate()
	for pass_ in 4:
		var was := out.duplicate()
		for i in n: out[i] = maxf(was[i], maxf(was[posmod(i - 1, n)], was[(i + 1) % n]) * 0.90)
	return out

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
	var gravity: Vector3 = turn.inverse() * Vector3.DOWN
	var yaw: float = actor.model.rotation.y
	if dt > 0.0: turn_rate = lerpf(turn_rate, absf(angle_difference(last_yaw, yaw)) / dt, 0.4)
	last_yaw = yaw
	# The ground, seen from the pelvis.
	var up: Vector3 = -gravity
	var ground: Vector3 = back * (sk.global_transform.affine_inverse() * Vector3(actor.global_position.x, floor_y, actor.global_position.z))
	var base := up.dot(ground)
	var need_up := []; var need_low := []
	for p in panels:
		var a := _lift(p.p0, p.d1, p.axis, caps, 0.18)
		need_up.append(_over_floor(p.p0, p.d1, p.axis, a, up, base + gap_mid))
	need_up = _tent(need_up)
	for i in panels.size():
		var p := panels[i]
		p.flow = _flow(p, wind)
		p.hang = clampf(atan2(gravity.dot(p.out), -gravity.y), 0.0, 0.9)
		var rest_up: float = maxf(need_up[i], maxf(p.flow * 0.55, p.hang * 0.8) + flare * 0.6)
		if dt <= 0.0: p.up = rest_up; p.vu = 0.0
		else:
			p.vu += ((rest_up - p.up) * SPRING - p.vu * DRAG) * dt; p.up += p.vu * dt
			if p.up < need_up[i]: p.vu = clampf((need_up[i] - p.up) / dt * 0.06, p.vu, 2.0); p.up = need_up[i]
			p.up = clampf(p.up, 0.0, LIMIT)
		var mid: Vector3 = p.p0 + p.d1.rotated(p.axis, p.up)
		var b := _lift(mid, p.d2, p.axis, caps, 0.0)
		need_low.append(_over_floor(mid, p.d2, p.axis, b, up, base + gap_hem))
	need_low = _tent(need_low)
	for i in panels.size():
		var p := panels[i]
		var rest_low: float = maxf(need_low[i], maxf(p.flow, p.hang) + flare)
		if dt <= 0.0: p.low = rest_low; p.vl = 0.0
		else:
			p.vl += ((rest_low - p.low) * SPRING * 0.6 - p.vl * DRAG * 0.6) * dt; p.low += p.vl * dt
			if p.low < need_low[i]: p.vl = clampf((need_low[i] - p.low) / dt * 0.08, p.vl, 3.0); p.low = need_low[i]
			p.low = clampf(p.low, 0.0, LIMIT)
		var ru := Basis(p.axis, p.up); var rl := Basis(p.axis, p.low)
		sk.set_bone_global_pose(p.a, move * Transform3D(ru * p.ra.basis, p.p0))
		sk.set_bone_global_pose(p.b, move * Transform3D(rl * p.rb.basis, p.p0 + ru * p.d1))
	sk.force_update_all_bone_transforms()
