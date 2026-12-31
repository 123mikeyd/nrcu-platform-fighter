extends RefCounted
# A skirt of hinged panels (bones Skirt00a/b... made by tools/newcomers/rig_fighter.py).
# Each panel is lifted outward to the first angle that clears both legs, then springs, swings
# and settles. Solved in the pelvis's own rest space, so it cannot end up on the wrong side of
# a fast leg the way a free particle can.
const STEP := 0.10
const LIMIT := 2.7
const STIFF := 290.0
const DAMP := 24.0
var sk: Skeleton3D
var actor
var hips := -1
var legs := []            # [upper bone, knee bone, foot bone]
var panels: Array[Dictionary] = []
var thick := Vector3(0.120, 0.106, 0.066)   # leg radius at hip, knee and ankle, metres
var last_yaw := 0.0
var turn_rate := 0.0

static func fits(skeleton: Skeleton3D) -> bool:
	return skeleton.find_bone("Skirt00a") >= 0 or skeleton.find_bone("mixamorig_Skirt00a") >= 0

func setup(a, skeleton: Skeleton3D) -> void:
	actor = a; sk = skeleton
	hips = sk.find_bone("mixamorig_Hips")
	for s in ["Left", "Right"]: legs.append([sk.find_bone("mixamorig_%sUpLeg" % s), sk.find_bone("mixamorig_%sLeg" % s), sk.find_bone("mixamorig_%sFoot" % s)])
	var heads := []; var middle := Vector3.ZERO
	for i in 64:
		var up := sk.find_bone("mixamorig_Skirt%02da" % i)
		if up < 0: break
		heads.append([up, sk.find_bone("mixamorig_Skirt%02db" % i)])
		middle += sk.get_bone_global_rest(up).origin
	middle /= heads.size()
	for h in heads:
		var ra := sk.get_bone_global_rest(h[0]); var rb := sk.get_bone_global_rest(h[1])
		var down := rb.origin - ra.origin
		var tip := rb.origin + rb.basis.y.normalized() * down.length() * 1.08
		var out := ra.origin - middle; out.y = 0.0; out = out.normalized()
		panels.append({"a": h[0], "b": h[1], "ra": ra, "rb": rb, "p0": ra.origin, "d1": down, "d2": tip - rb.origin, "out": out,
			"axis": down.cross(out).normalized(), "up": 0.0, "low": 0.0, "vu": 0.0, "vl": 0.0, "flow": 0.0, "hang": 0.0})

func _clear(from: Vector3, to: Vector3, caps: Array) -> float:
	var best := 9.0
	for c in caps:
		var pair := Geometry3D.get_closest_points_between_segments(from, to, c[0], c[1])
		var along: float = c[0].distance_to(pair[1]) / maxf(0.001, c[0].distance_to(c[1]))
		best = minf(best, pair[0].distance_to(pair[1]) - lerpf(c[2], c[3], along))
	return best

# First angle from hanging that is free of the legs.
func _lift(pivot: Vector3, dir: Vector3, axis: Vector3, caps: Array, skip: float) -> float:
	var angle := 0.0; var best := -9.0; var best_at := 0.0
	while angle <= LIMIT:
		var d := dir.rotated(axis, angle)
		var room := _clear(pivot + d * skip, pivot + d, caps)
		if room >= 0.0:
			if angle == 0.0: return 0.0
			var lo := angle - STEP; var hi := angle
			for i in 4:
				var mid := (lo + hi) * 0.5; var m := dir.rotated(axis, mid)
				if _clear(pivot + m * skip, pivot + m, caps) >= 0.0: hi = mid
				else: lo = mid
			return hi
		if room > best: best = room; best_at = angle
		angle += STEP
	return best_at

func _flow(p: Dictionary, wind: Vector3) -> float:
	return clampf(wind.dot(p.out) * 0.055 + maxf(0.0, wind.y) * 0.05 + turn_rate * 0.018, 0.0, 0.55)

func solve(dt: float) -> void:
	var move := sk.get_bone_global_pose(hips) * sk.get_bone_global_rest(hips).affine_inverse()
	var back := move.affine_inverse()
	var caps := []
	for l in legs:
		var h: Vector3 = back * sk.get_bone_global_pose(l[0]).origin
		var k: Vector3 = back * sk.get_bone_global_pose(l[1]).origin
		var f: Vector3 = back * sk.get_bone_global_pose(l[2]).origin
		caps.append([h, k, thick.x, thick.y]); caps.append([k, f, thick.y, thick.z])
	# Air drag and gravity, seen from the pelvis.
	var turn := (sk.global_basis * move.basis).orthonormalized()
	var wind: Vector3 = turn.inverse() * -actor.velocity
	var gravity: Vector3 = turn.inverse() * Vector3.DOWN
	var yaw: float = actor.model.rotation.y
	if dt > 0.0: turn_rate = lerpf(turn_rate, absf(angle_difference(last_yaw, yaw)) / dt, 0.4)
	last_yaw = yaw
	var need_up := []; var need_low := []
	for p in panels: need_up.append(_lift(p.p0, p.d1, p.axis, caps, 0.18))
	need_up = _tent(need_up)
	for i in panels.size():
		var p := panels[i]
		p.flow = _flow(p, wind)
		p.hang = clampf(atan2(gravity.dot(p.out), -gravity.y), 0.0, 0.9)
		var rest_up: float = maxf(need_up[i], maxf(p.flow * 0.7, p.hang * 0.8))
		if dt <= 0.0: p.up = rest_up; p.vu = 0.0
		else:
			p.vu += ((rest_up - p.up) * STIFF - p.vu * DAMP) * dt; p.up += p.vu * dt
			# A leg under the cloth always wins, and throws it upward a little.
			if p.up < need_up[i]: p.vu = clampf((need_up[i] - p.up) / dt * 0.10, p.vu, 3.0); p.up = need_up[i]
			p.up = clampf(p.up, 0.0, LIMIT)
		# The lower half starts from where the upper half really is this frame.
		need_low.append(_lift(p.p0 + p.d1.rotated(p.axis, p.up), p.d2, p.axis, caps, 0.0))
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

# Cloth cannot stretch sideways: a lifted panel carries its neighbours part of the way.
func _tent(v: Array) -> Array:
	var n := v.size(); var out := v.duplicate()
	for pass_ in 3:
		var was := out.duplicate()
		for i in n: out[i] = maxf(was[i], maxf(was[posmod(i - 1, n)], was[(i + 1) % n]) * 0.82)
	return out
