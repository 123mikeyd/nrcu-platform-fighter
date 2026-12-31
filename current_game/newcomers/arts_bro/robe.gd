extends "res://newcomers/skirt.gd"
# Arts Bro's robe: the same hinged panels as a skirt, but ankle length. Besides clearing the
# legs, each panel is kept off the floor, so in a crouch the hem spreads out around him
# instead of sinking through the ground.
const FLOOR_ROOM := 0.045     # the inner layers of cloth hang this far under a lifted panel

func setup(a, skeleton: Skeleton3D) -> void:
	super(a, skeleton)
	thick = Vector3(0.118, 0.098, 0.082)

# Smallest angle from `from` upward that keeps the far end of the panel above the floor.
func _off_floor(xf: Transform3D, pivot: Vector3, dir: Vector3, axis: Vector3, from: float, floor_y: float) -> float:
	if (xf * (pivot + dir.rotated(axis, from))).y >= floor_y: return from
	var angle := from
	while angle < LIMIT:
		angle += STEP
		if (xf * (pivot + dir.rotated(axis, angle))).y >= floor_y:
			var lo := angle - STEP; var hi := angle
			for i in 4:
				var mid := (lo + hi) * 0.5
				if (xf * (pivot + dir.rotated(axis, mid))).y >= floor_y: hi = mid
				else: lo = mid
			return hi
	return from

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
	# The floor, when he is standing on one.
	var xf := sk.global_transform * move
	var grounded: bool = actor.is_grounded()
	var floor_y: float = actor.global_position.y + FLOOR_ROOM if grounded else -1.0e6
	var need_up := []; var need_low := []
	for p in panels: need_up.append(_off_floor(xf, p.p0, p.d1, p.axis, _lift(p.p0, p.d1, p.axis, caps, 0.10), floor_y))
	need_up = _tent(need_up)
	for i in panels.size():
		var p := panels[i]
		p.flow = _flow(p, wind)
		p.hang = clampf(atan2(gravity.dot(p.out), -gravity.y), 0.0, 0.9)
		var rest_up: float = maxf(need_up[i], maxf(p.flow * 0.7, p.hang * 0.8))
		if dt <= 0.0: p.up = rest_up; p.vu = 0.0
		else:
			p.vu += ((rest_up - p.up) * STIFF - p.vu * DAMP) * dt; p.up += p.vu * dt
			if p.up < need_up[i]: p.vu = clampf((need_up[i] - p.up) / dt * 0.10, p.vu, 3.0); p.up = need_up[i]
			p.up = clampf(p.up, 0.0, LIMIT)
		var knee: Vector3 = p.p0 + p.d1.rotated(p.axis, p.up)
		need_low.append(_off_floor(xf, knee, p.d2, p.axis, _lift(knee, p.d2, p.axis, caps, 0.0), floor_y))
	need_low = _tent(need_low)
	for i in panels.size():
		var p := panels[i]
		var rest_low: float = maxf(need_low[i], maxf(p.flow, p.hang))
		if dt <= 0.0: p.low = rest_low; p.vl = 0.0
		else:
			p.vl += ((rest_low - p.low) * STIFF * 0.6 - p.vl * DAMP * 0.62) * dt; p.low += p.vl * dt
			if p.low < need_low[i]: p.vl = clampf((need_low[i] - p.low) / dt * 0.12, p.vl, 4.0); p.low = need_low[i]
			p.low = clampf(p.low, 0.0, LIMIT)
		var ru := Basis(p.axis, p.up); var rl := Basis(p.axis, p.low)
		sk.set_bone_global_pose(p.a, move * Transform3D(ru * p.ra.basis, p.p0))
		sk.set_bone_global_pose(p.b, move * Transform3D(rl * p.rb.basis, p.p0 + ru * p.d1))
	sk.force_update_all_bone_transforms()

# A long robe is heavier than a skirt: it flares less in a turn and barely in a run.
func _flow(p: Dictionary, wind: Vector3) -> float:
	return clampf(wind.dot(p.out) * 0.030 + maxf(0.0, wind.y) * 0.035 + turn_rate * 0.012, 0.0, 0.50)
