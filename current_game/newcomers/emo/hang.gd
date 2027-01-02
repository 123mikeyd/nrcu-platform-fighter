extends "res://scripts/procedural_ledge.gd"
# Emo on a ledge. His hands stay in his pockets, so he cannot grip: he hangs by the steel rim of his goggle,
# hooked over the lip, his body dangling. To climb he swings his weight up and flops over the edge.
# Rules, timing and input are the shared ledge's; only where the body goes and how it is posed are his.
func _out() -> float: return 0.41 * float(actor.size) - 0.07      # his middle, outside the corner
func _drop() -> float: return 0.80 * float(actor.size) - 0.03     # his feet, below the lip

func edge_offset(_clip: String, f: float) -> Vector3:
	return Vector3(f * _out(), _drop(), 0)

func body_position() -> Vector3:
	var spot := hang_spot(edge_point, side)
	if phase == "catch": return grab_from.lerp(spot, smoothstep(0.0, 0.09, elapsed))
	if phase == "hang": return spot
	var big: float = actor.size
	var keys := [
		[0.0, Vector2(_out(), -_drop())],
		[0.36, Vector2(_out() * 0.95, -_drop() * 0.62)],
		[0.60, Vector2(0.05 * big, -0.30 * big)],
		[0.80, Vector2(-0.40, -0.06 * big)],
		[1.0, Vector2(-0.6, 0.01)]]
	var t := climb_time()
	var i := 0
	while i < keys.size() - 2 and t > keys[i + 1][0]: i += 1
	var a = keys[i]; var b = keys[i + 1]
	var before = keys[maxi(i - 1, 0)]; var after = keys[mini(i + 2, keys.size() - 1)]
	var span: float = b[0] - a[0]
	var p: Vector2 = a[1].cubic_interpolate_in_time(b[1], before[1], after[1], (t - a[0]) / span, span, before[0] - a[0], after[0] - a[0])
	return Vector3(edge_point.x + side * p.x, edge_point.y + minf(p.y, 0.01), 0)

func pose() -> void:
	var rig = actor.poses
	actor._visual_root.scale = Vector3(actor.facing, 1, 1)
	actor._visual_root.rotation = Vector3.ZERO; actor._visual_root.position = Vector3.ZERO
	# a swing after the catch, then he just hangs there, bored
	var swing := 0.0
	if phase == "catch": swing = sin(elapsed * 11.0) * 0.20 * exp(-elapsed * 3.0)
	elif phase == "hang": swing = sin((hang_time + float(body.catch)) * 11.0) * 0.20 * exp(-(hang_time + float(body.catch)) * 3.0) + sin(hang_time * 1.9) * 0.035
	var hang := {"yaw": -0.24, "tip": -0.05 + swing, "bank": 0.0, "head": -0.22, "HB": 0.0, "HY": 0.0, "pv": 0.80, "floor": 0.0, "PL": 0.0, "SY": 1.05,
		"hip": Vector2.ZERO, "LS": 0.15 + swing * 2.5, "RS": -0.10 + swing * 3.2}
	var p: Dictionary = rig.blend(rig.stand, hang, 1.0)
	if phase == "climb":
		var keys := [[0.0, null],
			[0.34, {"tip": 0.42, "head": 0.30, "pv": 0.80, "SY": 0.98, "LS": 0.9, "RS": 0.7}],
			[0.60, {"tip": 1.38, "head": -0.10, "pv": 0.45, "SY": 1.0, "yaw": -0.45, "LS": 0.2, "RS": 0.0}],
			[0.82, {"tip": 0.70, "head": 0.20, "pv": 0.16, "SY": 0.95, "yaw": -0.60}],
			[1.0, {"tip": -0.05, "head": 0.10, "pv": 0.16, "SY": 1.0, "yaw": float(rig.stand.yaw), "LS": 0.0, "RS": 0.0}]]
		p = rig._keyed(p, keys, climb_time())
	p["spin"] = 0.0
	rig.write_now(p)
	fade()
