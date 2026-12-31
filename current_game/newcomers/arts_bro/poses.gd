extends RefCounted
# Arts Bro's stance and moves. Same pose vocabulary as quark/poses.gd:
# (forward, up, outward) for arms and hands, ankles from the ground point under him.
# He paints with his hands. His right palm (the camera side) carries his paint unless a move
# needs that hand. Fists never come in to the chest and feet never go high: the shoulder cape
# and the robe do not allow it.
const G := 0.148   # planted ankle
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# The open palm with the paint over it.
const CARRY := {"RA": Vector3(0.10, -0.90, 0.40), "RF": Vector3(0.82, 0.30, 0.22), "RH": Vector3(0.90, 0.35, 0.10)}
# Upright, weight back, studying his subject. Left arm loose at his side.
const STAND := {
	"hip": Vector2(-0.01, -0.03), "lean": -0.02, "twist": 0.22, "yaw": -0.48, "roll": 0.0, "head": 0.05,
	"LA": Vector3(-0.12, -0.92, 0.36), "LF": Vector3(0.08, -0.97, 0.18), "LH": Vector3(0.15, -0.97, 0.10),
	"RA": Vector3(0.10, -0.90, 0.40), "RF": Vector3(0.82, 0.30, 0.22), "RH": Vector3(0.90, 0.35, 0.10),
	"LK": Vector3(-0.15, G, 0.13), "RK": Vector3(0.14, G, 0.12)}
# Down on his haunches over the floor, like a painter working on a canvas laid flat.
const CROUCH := {
	"hip": Vector2(-0.06, -0.44), "lean": 0.72, "twist": 0.10, "yaw": -0.50, "head": 0.10,
	"LA": Vector3(0.38, -0.88, 0.26), "LF": Vector3(0.52, -0.84, 0.06), "LH": Vector3(0.7, -0.7, 0.0),
	"RA": Vector3(0.20, -0.90, 0.40), "RF": Vector3(0.90, 0.10, 0.25), "RH": Vector3(0.95, 0.25, 0.10),
	"LK": Vector3(0.20, G, 0.15), "RK": Vector3(-0.12, G, 0.14)}
# Launched, he does not tuck: knees to chest throws the whole robe open like an umbrella. He turns
# over almost straight, bowed a little, arms folded into his sleeves, so the robe trails along his legs.
const TUMBLE := {
	"hip": Vector2(0, 0), "lean": 0.46, "twist": 0.0, "yaw": -0.34, "head": 0.55,
	"LA": Vector3(0.22, -0.90, 0.38), "LF": Vector3(0.50, 0.26, -0.82), "LH": Vector3(0.3, 0.3, -0.9),
	"RA": Vector3(0.22, -0.90, 0.38), "RF": Vector3(0.50, 0.36, -0.78), "RH": Vector3(0.3, 0.4, -0.85),
	"LK": Vector3(0.10, 0.25, 0.09), "RK": Vector3(0.18, 0.31, 0.10)}
# The mid-air jump: his knees come up under the robe, not through it.
const HOP_UP := {
	"hip": Vector2(0, 0), "lean": 0.30, "twist": 0.0, "yaw": -0.40, "head": 0.10,
	"LA": Vector3(-0.30, -0.90, 0.32), "LF": Vector3(-0.22, -0.94, 0.26), "LH": Vector3(-0.1, -1, 0.2),
	"LK": Vector3(0.08, 0.40, 0.11), "RK": Vector3(0.15, 0.46, 0.11)}
const L_REST := {"LA": Vector3(-0.12, -0.92, 0.36), "LF": Vector3(0.08, -0.97, 0.18), "LH": Vector3(0.15, -0.97, 0.10)}
const L_BACK := {"LA": Vector3(-0.55, -0.66, 0.50), "LF": Vector3(-0.68, -0.64, 0.36), "LH": Vector3(-0.7, -0.65, 0.3)}
const R_BACK := {"RA": Vector3(-0.55, -0.66, 0.50), "RF": Vector3(-0.68, -0.64, 0.36), "RH": Vector3(-0.7, -0.65, 0.3)}
const STEP := {"LK": Vector3(-0.22, G, 0.13), "RK": Vector3(0.24, G, 0.12)}
const STEP_L := {"LK": Vector3(0.24, G, 0.12), "RK": Vector3(-0.20, G, 0.13)}
const KNEEL := {"LK": Vector3(0.20, G, 0.15), "RK": Vector3(-0.12, G, 0.14)}

static func moves() -> Dictionary:
	return {
	# A quick tick mark with the left fingertips.
	"PENCIL": [[0.0, null],
		[0.035, m([STEP_L, {"hip": Vector2(0, -0.04), "twist": 0.25, "yaw": -0.40, "LA": Vector3(0.30, 0.20, 0.62), "LF": Vector3(0.55, 0.78, 0.10), "LH": Vector3(0.6, 0.75, 0)}])],
		[0.08, m([STEP_L, {"hip": Vector2(0.08, -0.06), "lean": 0.12, "twist": -0.50, "yaw": -0.25, "LA": Vector3(0.95, -0.02, 0.16), "LF": Vector3(0.98, -0.16, 0.0), "LH": Vector3(0.9, -0.4, 0)}])],
		[0.15, m([STEP_L, {"hip": Vector2(0.08, -0.06), "lean": 0.12, "twist": -0.46, "yaw": -0.25, "LA": Vector3(0.93, -0.14, 0.16), "LF": Vector3(0.94, -0.32, 0.0), "LH": Vector3(0.8, -0.6, 0)}])],
		[0.30, null]],
	# The paint hand cuts a level line, outside to front.
	"INK": [[0.0, null],
		[0.03, m([STEP_L, L_REST, {"hip": Vector2(0.04, -0.05), "twist": -0.40, "yaw": -0.32, "RA": Vector3(-0.30, -0.22, 0.92), "RF": Vector3(-0.10, 0.05, 0.99), "RH": Vector3(0, 0.1, 1)}])],
		[0.08, m([STEP, L_BACK, {"hip": Vector2(0.10, -0.07), "lean": 0.14, "twist": 0.75, "yaw": -0.22, "RA": Vector3(0.92, -0.02, 0.36), "RF": Vector3(0.98, 0.05, -0.15), "RH": Vector3(0.9, 0.1, -0.4)}])],
		[0.15, m([STEP, L_BACK, {"hip": Vector2(0.10, -0.07), "lean": 0.14, "twist": 0.70, "yaw": -0.22, "RA": Vector3(0.96, -0.05, 0.14), "RF": Vector3(0.95, 0.02, -0.30), "RH": Vector3(0.8, 0.1, -0.6)}])],
		[0.30, null]],
	# Both hands scoop low and throw the whole pot.
	"COLOUR": [[0.0, null],
		[0.09, m([STEP, {"hip": Vector2(-0.07, -0.17), "lean": 0.34, "twist": 0.0, "yaw": -0.36, "head": 0.15,
			"LA": Vector3(-0.42, -0.82, 0.38), "LF": Vector3(-0.20, -0.94, 0.26), "LH": Vector3(0.0, -1, 0.1), "RA": Vector3(-0.42, -0.82, 0.40), "RF": Vector3(-0.20, -0.94, 0.26), "RH": Vector3(0.0, -1, 0.1)}])],
		[0.145, m([STEP, {"hip": Vector2(0.14, -0.06), "lean": 0.0, "twist": 0.05, "yaw": -0.20, "head": -0.20,
			"LA": Vector3(0.74, 0.36, 0.57), "LF": Vector3(0.80, 0.50, 0.33), "LH": Vector3(0.7, 0.7, 0.2), "RA": Vector3(0.74, 0.38, 0.57), "RF": Vector3(0.80, 0.52, 0.30), "RH": Vector3(0.7, 0.7, 0.2)}])],
		[0.29, m([STEP, {"hip": Vector2(0.14, -0.04), "lean": -0.12, "twist": 0.05, "yaw": -0.20, "head": -0.30,
			"LA": Vector3(0.52, 0.62, 0.59), "LF": Vector3(0.50, 0.78, 0.38), "LH": Vector3(0.4, 0.9, 0.2), "RA": Vector3(0.52, 0.64, 0.57), "RF": Vector3(0.50, 0.80, 0.34), "RH": Vector3(0.4, 0.9, 0.2)}])],
		[0.52, null]],
	# One wide level stroke, from far behind him to all the way across.
	"BROAD STROKE": [[0.0, null],
		[0.10, m([STEP_L, {"hip": Vector2(-0.04, -0.07), "lean": 0.04, "twist": -0.75, "yaw": -0.52, "RA": Vector3(-0.55, 0.05, 0.83), "RF": Vector3(-0.75, 0.10, 0.65), "RH": Vector3(-0.8, 0.1, 0.5),
			"LA": Vector3(0.45, -0.76, 0.46), "LF": Vector3(0.62, -0.62, 0.20), "LH": Vector3(0.7, -0.6, 0.1)}])],
		[0.16, m([STEP, L_BACK, {"hip": Vector2(0.06, -0.08), "lean": 0.12, "twist": 0.10, "yaw": -0.32, "RA": Vector3(0.45, 0.02, 0.89), "RF": Vector3(0.75, 0.04, 0.66), "RH": Vector3(0.9, 0, 0.4)}])],
		[0.26, m([STEP, L_BACK, {"hip": Vector2(0.12, -0.09), "lean": 0.20, "twist": 0.95, "yaw": -0.18, "RA": Vector3(0.97, -0.06, -0.05), "RF": Vector3(0.90, -0.08, -0.42), "RH": Vector3(0.8, -0.1, -0.6)}])],
		[0.33, m([STEP, L_BACK, {"hip": Vector2(0.11, -0.09), "lean": 0.18, "twist": 0.90, "yaw": -0.20, "RA": Vector3(0.90, -0.22, -0.12), "RF": Vector3(0.72, -0.28, -0.60), "RH": Vector3(0.6, -0.3, -0.7)}])],
		[0.50, null]],
	# A streak of light thrown straight up from the floor.
	"HIGHLIGHT": [[0.0, null],
		[0.07, m([STEP, L_BACK, {"hip": Vector2(0, -0.17), "lean": 0.32, "twist": -0.30, "yaw": -0.34, "head": 0.10, "RA": Vector3(0.25, -0.95, 0.20), "RF": Vector3(0.62, -0.78, 0.05), "RH": Vector3(0.7, -0.6, 0)}])],
		[0.13, m([STEP, L_BACK, {"hip": Vector2(0.08, -0.04), "lean": 0.02, "twist": 0.50, "yaw": -0.22, "head": -0.25, "RA": Vector3(0.86, 0.40, 0.16), "RF": Vector3(0.62, 0.78, 0.0), "RH": Vector3(0.4, 0.9, 0)}])],
		[0.24, m([STEP, L_BACK, {"hip": Vector2(0.08, 0.0), "lean": -0.14, "twist": 0.70, "yaw": -0.22, "head": -0.40, "RA": Vector3(0.32, 0.94, 0.12), "RF": Vector3(0.10, 1.0, 0.0), "RH": Vector3(0, 1, 0)}])],
		[0.46, null]],
	# From the crouch: a palm pressed flat on the floor, and his shadow runs out both ways.
	"DROP SHADOW": [[0.0, null],
		[0.07, m([KNEEL, {"hip": Vector2(-0.04, -0.46), "lean": 0.85, "twist": -0.20, "yaw": -0.46, "head": 0.25, "LA": Vector3(0.55, -0.20, 0.60), "LF": Vector3(0.78, 0.35, 0.20), "LH": Vector3(0.9, 0.3, 0)}])],
		[0.12, m([KNEEL, {"hip": Vector2(0.0, -0.48), "lean": 1.26, "twist": -0.36, "yaw": -0.46, "head": 0.10, "LA": Vector3(0.60, -0.78, 0.18), "LF": Vector3(0.42, -0.90, 0.04), "LH": Vector3(0.95, -0.3, 0)}])],
		[0.30, m([KNEEL, {"hip": Vector2(0.0, -0.48), "lean": 1.24, "twist": -0.34, "yaw": -0.46, "head": 0.10, "LA": Vector3(0.60, -0.78, 0.18), "LF": Vector3(0.42, -0.90, 0.04), "LH": Vector3(0.95, -0.3, 0)}])],
		[0.42, m([KNEEL, {"hip": Vector2(-0.05, -0.45), "lean": 0.78, "twist": 0.0, "yaw": -0.50, "head": 0.10, "LA": Vector3(0.40, -0.86, 0.26), "LF": Vector3(0.55, -0.80, 0.06), "LH": Vector3(0.7, -0.7, 0)}])],
		[0.50, null]],
	# He slides in low, dragging a smear up through whoever is there.
	"SMEAR": [[0.0, null],
		[0.08, m([L_BACK, {"hip": Vector2(0.06, -0.20), "lean": 0.62, "twist": 0.55, "yaw": -0.14, "head": -0.35, "RA": Vector3(0.90, -0.36, 0.16), "RF": Vector3(0.98, -0.14, 0.0), "RH": Vector3(0.8, 0.5, 0),
			"LK": Vector3(-0.44, 0.26, 0.12), "RK": Vector3(0.26, G, 0.10)}])],
		[0.30, m([L_BACK, {"hip": Vector2(0.06, -0.18), "lean": 0.54, "twist": 0.62, "yaw": -0.14, "head": -0.35, "RA": Vector3(0.92, 0.12, 0.16), "RF": Vector3(0.94, 0.28, 0.0), "RH": Vector3(0.7, 0.7, 0),
			"LK": Vector3(-0.42, 0.24, 0.12), "RK": Vector3(0.26, G, 0.10)}])],
		[0.54, null]],
	# A pinwheel: one arm high, one low, paint flying off both.
	"SPLATTER": [[0.0, null],
		[0.07, {"hip": Vector2(0, 0), "lean": 0.05, "twist": 0.0, "yaw": 0.9, "LA": Vector3(-0.10, 0.50, 0.86), "LF": Vector3(-0.05, 0.62, 0.78), "LH": Vector3(0, 0.7, 0.7), "RA": Vector3(-0.10, -0.50, 0.86), "RF": Vector3(-0.05, -0.40, 0.92), "RH": Vector3(0, -0.3, 0.95),
			"LK": Vector3(-0.16, 0.40, 0.13), "RK": Vector3(0.18, 0.44, 0.13)}],
		[0.20, {"hip": Vector2(0, 0), "lean": 0.05, "twist": 0.0, "yaw": -1.6, "LA": Vector3(-0.10, 0.30, 0.95), "LF": Vector3(-0.05, 0.36, 0.93), "LH": Vector3(0, 0.4, 0.9), "RA": Vector3(-0.10, -0.30, 0.95), "RF": Vector3(-0.05, -0.22, 0.97), "RH": Vector3(0, -0.2, 0.98),
			"LK": Vector3(0.14, 0.36, 0.13), "RK": Vector3(-0.14, 0.38, 0.13)}],
		[0.33, {"hip": Vector2(0, 0), "lean": 0.0, "twist": 0.0, "yaw": -3.8, "LA": Vector3(-0.10, -0.40, 0.91), "LF": Vector3(-0.05, -0.30, 0.95), "LH": Vector3(0, -0.2, 0.98), "RA": Vector3(-0.10, 0.45, 0.89), "RF": Vector3(-0.05, 0.55, 0.83), "RH": Vector3(0, 0.6, 0.8),
			"LK": Vector3(-0.18, 0.42, 0.14), "RK": Vector3(0.18, 0.44, 0.14)}],
		[0.48, {"yaw": -6.763, "hip": Vector2(0, 0)}]],
	# He frames the shot with both hands, and the frame snaps shut.
	"CROP": [[0.0, null],
		[0.07, {"lean": -0.06, "twist": 0.0, "yaw": -0.40, "LA": Vector3(0.05, 0.25, 0.96), "LF": Vector3(0.35, 0.60, 0.72), "LH": Vector3(0.4, 0.8, 0.4), "RA": Vector3(0.05, -0.45, 0.89), "RF": Vector3(0.40, -0.30, 0.86), "RH": Vector3(0.5, -0.2, 0.8),
			"LK": Vector3(-0.14, 0.36, 0.12), "RK": Vector3(0.14, 0.42, 0.12)}],
		[0.12, {"lean": 0.22, "twist": 0.0, "yaw": -0.26, "head": -0.10, "LA": Vector3(0.90, 0.36, 0.24), "LF": Vector3(0.95, 0.28, -0.08), "LH": Vector3(0.3, 0.9, -0.3), "RA": Vector3(0.92, -0.18, 0.30), "RF": Vector3(0.97, -0.10, -0.10), "RH": Vector3(0.3, 0.9, -0.3),
			"LK": Vector3(-0.26, 0.34, 0.12), "RK": Vector3(0.02, 0.30, 0.12)}],
		[0.23, {"lean": 0.24, "twist": 0.0, "yaw": -0.26, "head": -0.10, "LA": Vector3(0.92, 0.26, 0.12), "LF": Vector3(0.96, 0.20, -0.12), "LH": Vector3(0.3, 0.9, -0.3), "RA": Vector3(0.94, -0.10, 0.16), "RF": Vector3(0.98, -0.04, -0.14), "RH": Vector3(0.3, 0.9, -0.3),
			"LK": Vector3(-0.28, 0.34, 0.12), "RK": Vector3(0.0, 0.30, 0.12)}],
		[0.42, null]],
	# Without looking: a long wash laid in behind him.
	"BACKGROUND": [[0.0, null],
		[0.07, {"lean": 0.20, "twist": 0.50, "yaw": -0.32, "head": 0.10, "LA": Vector3(0.20, -0.30, 0.93), "LF": Vector3(0.10, 0.20, 0.97), "LH": Vector3(0, 0.3, 0.95),
			"LK": Vector3(-0.06, 0.40, 0.12), "RK": Vector3(0.14, 0.42, 0.12)}],
		[0.115, {"lean": -0.22, "twist": 0.95, "yaw": -0.58, "head": 0.0, "LA": Vector3(-0.93, -0.30, 0.20), "LF": Vector3(-0.95, -0.30, 0.05), "LH": Vector3(-1, -0.2, 0),
			"LK": Vector3(-0.10, 0.30, 0.12), "RK": Vector3(0.22, 0.32, 0.12)}],
		[0.22, {"lean": -0.20, "twist": 0.90, "yaw": -0.58, "head": 0.0, "LA": Vector3(-0.88, -0.44, 0.20), "LF": Vector3(-0.90, -0.42, 0.06), "LH": Vector3(-1, -0.3, 0),
			"LK": Vector3(-0.10, 0.30, 0.12), "RK": Vector3(0.22, 0.32, 0.12)}],
		[0.44, null]],
	# An arc drawn over his head, horizon to horizon.
	"SKYLINE": [[0.0, null],
		[0.07, m([L_BACK, {"lean": 0.10, "twist": 0.30, "yaw": -0.36, "head": -0.20, "RA": Vector3(0.78, 0.52, 0.26), "RF": Vector3(0.62, 0.78, 0.0), "RH": Vector3(0.5, 0.85, 0),
			"LK": Vector3(-0.08, 0.30, 0.12), "RK": Vector3(0.10, 0.36, 0.12)}])],
		[0.125, m([L_BACK, {"lean": -0.20, "twist": 0.45, "yaw": -0.30, "head": -0.45, "RA": Vector3(0.10, 0.98, 0.16), "RF": Vector3(0.0, 1.0, 0.0), "RH": Vector3(0, 1, 0),
			"LK": Vector3(-0.04, 0.24, 0.12), "RK": Vector3(0.10, 0.30, 0.12)}])],
		[0.24, m([L_BACK, {"lean": -0.36, "twist": 0.55, "yaw": -0.30, "head": -0.50, "RA": Vector3(-0.50, 0.82, 0.22), "RF": Vector3(-0.66, 0.74, 0.05), "RH": Vector3(-0.7, 0.7, 0),
			"LK": Vector3(0.04, 0.24, 0.12), "RK": Vector3(0.14, 0.30, 0.12)}])],
		[0.44, null]],
	# He falls like a drop of paint: hands drawn up to a point, the robe belling out below.
	"DRIP": [[0.0, null],
		[0.11, {"lean": 0.22, "twist": 0.0, "yaw": -0.38, "head": 0.30, "LA": Vector3(-0.20, -0.20, 0.95), "LF": Vector3(-0.05, 0.20, 0.97), "LH": Vector3(0, 0.4, 0.9), "RA": Vector3(-0.15, -0.20, 0.95), "RF": Vector3(0.0, 0.20, 0.97), "RH": Vector3(0, 0.4, 0.9),
			"LK": Vector3(0.02, 0.52, 0.10), "RK": Vector3(0.10, 0.56, 0.10)}],
		[0.17, {"lean": 0.03, "twist": 0.0, "yaw": -0.38, "head": 0.42, "LA": Vector3(0.04, 0.98, 0.16), "LF": Vector3(0.02, 0.98, -0.20), "LH": Vector3(0, 1, -0.1), "RA": Vector3(0.06, 0.98, 0.16), "RF": Vector3(0.04, 0.98, -0.20), "RH": Vector3(0, 1, -0.1),
			"LK": Vector3(-0.02, 0.146, 0.06), "RK": Vector3(0.05, 0.146, 0.06)}],
		[0.62, {"lean": 0.03, "twist": 0.0, "yaw": -0.38, "head": 0.42, "LA": Vector3(0.04, 0.98, 0.16), "LF": Vector3(0.02, 0.98, -0.20), "LH": Vector3(0, 1, -0.1), "RA": Vector3(0.06, 0.98, 0.16), "RF": Vector3(0.04, 0.98, -0.20), "RH": Vector3(0, 1, -0.1),
			"LK": Vector3(-0.02, 0.146, 0.06), "RK": Vector3(0.05, 0.146, 0.06)}]],
	# specials
	# The paint in his palm, flicked off the fingers.
	"Ink Bolt": [[0.0, null],
		[0.07, m([L_REST, {"hip": Vector2(-0.04, -0.05), "lean": -0.04, "twist": -0.35, "yaw": -0.42, "RA": Vector3(-0.35, -0.40, 0.85), "RF": Vector3(0.20, 0.62, 0.76), "RH": Vector3(0.2, 0.8, 0.5)}])],
		[0.13, m([STEP, L_BACK, {"hip": Vector2(0.08, -0.07), "lean": 0.16, "twist": 0.50, "yaw": -0.25, "RA": Vector3(0.84, -0.50, 0.20), "RF": Vector3(0.92, -0.38, 0.0), "RH": Vector3(0.9, -0.4, 0)}])],
		[0.24, m([STEP, L_BACK, {"hip": Vector2(0.07, -0.07), "lean": 0.14, "twist": 0.46, "yaw": -0.25, "RA": Vector3(0.82, -0.54, 0.20), "RF": Vector3(0.90, -0.44, 0.0), "RH": Vector3(0.9, -0.4, 0)}])],
		[0.40, null]],
	# He is the brush: one long stroke with his whole body behind it.
	"Brush Dash": [[0.0, null],
		[0.04, {"hip": Vector2(0.05, -0.14), "lean": 0.55, "twist": 0.60, "yaw": -0.12, "head": -0.35, "RA": Vector3(0.95, -0.15, 0.12), "RF": Vector3(1.0, 0.0, 0.0), "RH": Vector3(1, 0.2, 0),
			"LA": Vector3(-0.85, -0.35, 0.35), "LF": Vector3(-0.95, -0.15, 0.15), "LH": Vector3(-1, 0, 0), "LK": Vector3(0.34, 0.24, 0.08), "RK": Vector3(-0.46, 0.32, 0.10)}],
		[0.22, {"hip": Vector2(0.08, -0.13), "lean": 0.50, "twist": 0.66, "yaw": -0.10, "head": -0.35, "RA": Vector3(0.97, -0.04, 0.12), "RF": Vector3(1.0, 0.06, 0.0), "RH": Vector3(1, 0.2, 0),
			"LA": Vector3(-0.85, -0.38, 0.35), "LF": Vector3(-0.95, -0.18, 0.15), "LH": Vector3(-1, 0, 0), "LK": Vector3(0.36, 0.20, 0.08), "RK": Vector3(-0.42, 0.28, 0.10)}],
		[0.36, null]],
	# A pirouette that draws a spiral up into the air and carries him with it.
	"Flourish": [[0.0, null],
		[0.05, m([L_REST, {"hip": Vector2(0, -0.16), "lean": 0.26, "twist": 0.0, "yaw": -0.30, "RA": Vector3(0.30, -0.90, 0.30), "RF": Vector3(0.60, -0.76, 0.10), "RH": Vector3(0.7, -0.6, 0)}])],
		[0.12, {"hip": Vector2(0, 0), "lean": -0.05, "twist": 0.0, "yaw": -1.5, "head": -0.30, "RA": Vector3(0.10, 0.76, 0.64), "RF": Vector3(0.05, 0.90, 0.42), "RH": Vector3(0, 1, 0.2),
			"LA": Vector3(-0.05, -0.62, 0.78), "LF": Vector3(-0.05, -0.74, 0.67), "LH": Vector3(0, -0.8, 0.6), "LK": Vector3(-0.08, 0.18, 0.08), "RK": Vector3(0.10, 0.36, 0.09)}],
		[0.30, {"hip": Vector2(0, 0), "lean": -0.05, "twist": 0.0, "yaw": -7.2, "head": -0.30, "RA": Vector3(0.10, 0.80, 0.60), "RF": Vector3(0.05, 0.92, 0.38), "RH": Vector3(0, 1, 0.2),
			"LA": Vector3(-0.05, -0.62, 0.78), "LF": Vector3(-0.05, -0.74, 0.67), "LH": Vector3(0, -0.8, 0.6), "LK": Vector3(-0.08, 0.18, 0.08), "RK": Vector3(0.10, 0.36, 0.09)}],
		[0.48, {"hip": Vector2(0, 0), "lean": -0.05, "twist": 0.0, "yaw": -12.6, "head": -0.30, "RA": Vector3(0.10, 0.84, 0.54), "RF": Vector3(0.05, 0.94, 0.34), "RH": Vector3(0, 1, 0.2),
			"LA": Vector3(-0.05, -0.62, 0.78), "LF": Vector3(-0.05, -0.74, 0.67), "LH": Vector3(0, -0.8, 0.6), "LK": Vector3(-0.08, 0.18, 0.08), "RK": Vector3(0.10, 0.36, 0.09)}],
		[0.62, {"yaw": -13.046}]],
	# Down to the floor and up in one pull: he draws himself, life size.
	"Living Sketch": [[0.0, null],
		[0.10, m([L_BACK, {"hip": Vector2(-0.02, -0.40), "lean": 0.85, "twist": 0.35, "yaw": -0.40, "head": 0.20, "RA": Vector3(0.56, -0.80, 0.20), "RF": Vector3(0.56, -0.83, 0.0), "RH": Vector3(0.9, -0.4, 0),
			"LK": Vector3(-0.16, G, 0.14), "RK": Vector3(0.20, G, 0.13)}])],
		[0.26, m([L_REST, {"hip": Vector2(0.04, 0.0), "lean": -0.12, "twist": 0.60, "yaw": -0.30, "head": -0.30, "RA": Vector3(0.58, 0.78, 0.22), "RF": Vector3(0.36, 0.93, 0.0), "RH": Vector3(0.2, 1, 0),
			"LK": Vector3(-0.16, G, 0.14), "RK": Vector3(0.20, G, 0.13)}])],
		[0.36, m([L_REST, {"hip": Vector2(0.04, 0.0), "lean": -0.12, "twist": 0.58, "yaw": -0.30, "head": -0.30, "RA": Vector3(0.56, 0.80, 0.22), "RF": Vector3(0.34, 0.94, 0.0), "RH": Vector3(0.2, 1, 0),
			"LK": Vector3(-0.16, G, 0.14), "RK": Vector3(0.20, G, 0.13)}])],
		[0.50, null]],
	# A snap of the open hand, and the drawing comes apart.
	"Splat": [[0.0, null],
		[0.06, m([L_REST, {"lean": -0.06, "twist": 0.30, "yaw": -0.36, "RA": Vector3(0.55, -0.35, 0.76), "RF": Vector3(0.80, 0.50, 0.33), "RH": Vector3(0.5, 0.85, 0.2)}])],
		[0.11, m([L_REST, {"lean": 0.04, "twist": 0.50, "yaw": -0.30, "RA": Vector3(0.90, 0.10, 0.42), "RF": Vector3(0.96, 0.25, 0.10), "RH": Vector3(0.4, 0.9, 0)}])],
		[0.20, m([L_REST, {"lean": 0.04, "twist": 0.48, "yaw": -0.30, "RA": Vector3(0.90, 0.08, 0.42), "RF": Vector3(0.96, 0.22, 0.10), "RH": Vector3(0.4, 0.9, 0)}])],
		[0.32, null]],
	}
