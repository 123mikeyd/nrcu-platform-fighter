extends RefCounted
# Glitchwave's stance and moves. Same pose vocabulary as quark/poses.gd:
# (forward, up, outward) for arms and hands, ankles from the ground point under him.
# KN is where the knife points, KS how much of it is in his hand, CF extra lift on the cape.
const G := 0.148   # planted ankle
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# Knife hand leading, blade turned down along the forearm, free hand open behind it.
const KNIFE := {"RA": Vector3(0.34, -0.90, 0.26), "RF": Vector3(0.90, 0.36, -0.22), "RH": Vector3(0.92, 0.30, -0.2), "KN": Vector3(0.50, -0.86, 0.0), "KS": 1.0}
const OFF := {"LA": Vector3(0.10, -0.93, 0.34), "LF": Vector3(0.74, 0.10, -0.30), "LH": Vector3(0.7, 0.6, -0.2)}
const STAND := {
	"hip": Vector2(0.0, -0.085), "lean": 0.17, "twist": 0.26, "yaw": -0.46, "roll": 0.0, "head": 0.10,
	"LA": Vector3(0.10, -0.93, 0.34), "LF": Vector3(0.74, 0.10, -0.30), "LH": Vector3(0.7, 0.6, -0.2),
	"RA": Vector3(0.34, -0.90, 0.26), "RF": Vector3(0.90, 0.36, -0.22), "RH": Vector3(0.92, 0.30, -0.2),
	"LK": Vector3(-0.21, G, 0.12), "RK": Vector3(0.19, G, 0.11), "KN": Vector3(0.50, -0.86, 0.0), "KS": 1.0, "CF": 0.0}
# The near arm while he runs: blade low and forward, riding the stride.
const RUN_GUARD := {"RA": Vector3(0.20, -0.95, 0.24), "RF": Vector3(0.93, -0.06, -0.14), "RH": Vector3(0.95, 0.0, -0.1), "KN": Vector3(-0.50, -0.80, 0.0)}
const RISE := {"RA": Vector3(0.30, -0.88, 0.30), "RF": Vector3(0.80, 0.45, -0.25), "RH": Vector3(0.8, 0.4, -0.2), "LA": Vector3(-0.35, -0.60, 0.70), "LF": Vector3(-0.30, -0.80, 0.45), "LH": Vector3(-0.3, -0.8, 0.4)}
const FALL := {"RA": Vector3(0.25, -0.60, 0.60), "RF": Vector3(0.75, 0.30, 0.10), "RH": Vector3(0.8, 0.3, 0), "LA": Vector3(-0.25, 0.10, 0.92), "LF": Vector3(-0.15, 0.50, 0.80), "LH": Vector3(0, 0.7, 0.6)}
# Three points on the ground: far foot, near knee, free hand. The blade waits behind his hip.
const CROUCH := {
	"hip": Vector2(-0.04, -0.435), "lean": 0.92, "twist": -0.34, "yaw": -0.50, "head": -0.50,
	"LA": Vector3(0.36, -0.92, 0.12), "LF": Vector3(0.30, -0.95, -0.04), "LH": Vector3(0.9, -0.3, 0),
	"RA": Vector3(-0.56, -0.74, 0.36), "RF": Vector3(-0.30, -0.60, 0.30), "RH": Vector3(-0.5, -0.5, 0.2), "KN": Vector3(-0.90, 0.36, 0.0),
	"LK": Vector3(0.20, G, 0.13), "RK": Vector3(-0.545, 0.150, 0.12), "LP": 0.0, "RP": 1.15, "GW": 1.0}
const LAND := {"hip": Vector2(-0.02, -0.26), "lean": 0.40, "twist": 0.10, "head": -0.1, "LK": Vector3(-0.22, G, 0.15), "RK": Vector3(0.20, G, 0.14)}
const HURT := {"KN": Vector3(0.2, -0.95, 0.0)}
const L_BACK := {"LA": Vector3(0.02, -0.86, 0.50), "LF": Vector3(0.22, -0.92, 0.32), "LH": Vector3(0.3, -0.9, 0.3)}
const L_REACH := {"LA": Vector3(0.62, -0.50, 0.40), "LF": Vector3(0.88, 0.10, -0.10), "LH": Vector3(0.8, 0.5, 0)}
const STEP := {"LK": Vector3(-0.26, G, 0.12), "RK": Vector3(0.27, G, 0.11)}
const DEEP := {"LK": Vector3(-0.44, G, 0.12), "RK": Vector3(0.40, G, 0.11), "LP": 0.55, "RP": 0.0, "GW": 1.0}

static func moves() -> Dictionary:
	return {
	# A torn line: the blade comes down across him from the far shoulder.
	"TEAR": [[0.0, null],
		[0.04, m([STEP, L_BACK, {"hip": Vector2(0.0, -0.09), "lean": 0.05, "twist": -0.50, "yaw": -0.40, "RA": Vector3(0.55, 0.45, -0.45), "RF": Vector3(-0.10, 0.85, -0.50), "RH": Vector3(0, 0.9, -0.4), "KN": Vector3(0.75, 0.65, 0.0)}])],
		[0.085, m([STEP, L_BACK, {"hip": Vector2(0.09, -0.11), "lean": 0.26, "twist": 0.50, "yaw": -0.32, "RA": Vector3(0.93, -0.12, 0.10), "RF": Vector3(0.95, -0.28, -0.05), "RH": Vector3(0.9, -0.4, 0), "KN": Vector3(0.80, -0.60, 0.0)}])],
		[0.16, m([STEP, L_BACK, {"hip": Vector2(0.09, -0.12), "lean": 0.30, "twist": 0.50, "yaw": -0.32, "RA": Vector3(0.78, -0.55, 0.12), "RF": Vector3(0.70, -0.70, -0.10), "RH": Vector3(0.6, -0.8, 0), "KN": Vector3(0.35, -0.93, 0.0)}])],
		[0.30, null]],
	# The same hand flips the knife over and rips back up the way it came.
	"BIT FLIP": [[0.0, null],
		[0.035, m([STEP, L_BACK, {"hip": Vector2(0.06, -0.14), "lean": 0.32, "twist": 0.45, "yaw": -0.32, "RA": Vector3(0.55, -0.82, 0.10), "RF": Vector3(0.80, -0.58, -0.10), "RH": Vector3(0.8, -0.6, 0), "KN": Vector3(0.90, -0.42, 0.0)}])],
		[0.085, m([STEP, L_BACK, {"hip": Vector2(0.12, -0.08), "lean": 0.08, "twist": 0.50, "yaw": -0.32, "head": -0.1, "RA": Vector3(0.90, 0.30, 0.12), "RF": Vector3(0.82, 0.56, 0.0), "RH": Vector3(0.7, 0.7, 0), "KN": Vector3(0.62, 0.78, 0.0)}])],
		[0.16, m([STEP, L_BACK, {"hip": Vector2(0.12, -0.07), "lean": 0.0, "twist": 0.50, "yaw": -0.32, "head": -0.15, "RA": Vector3(0.62, 0.74, 0.14), "RF": Vector3(0.30, 0.95, 0.0), "RH": Vector3(0.2, 1, 0), "KN": Vector3(0.20, 0.98, 0.0)}])],
		[0.30, null]],
	# A full lunge behind the point.
	"CRASH": [[0.0, null],
		[0.08, m([STEP, L_REACH, {"hip": Vector2(-0.06, -0.16), "lean": 0.20, "twist": -0.55, "yaw": -0.40, "RA": Vector3(-0.55, -0.72, 0.38), "RF": Vector3(0.72, -0.08, -0.10), "RH": Vector3(1, 0, 0), "KN": Vector3(1.0, 0.05, 0.0)}])],
		[0.14, m([DEEP, {"hip": Vector2(0.20, -0.27), "lean": 0.50, "twist": 0.50, "yaw": -0.32, "head": -0.32, "RA": Vector3(1.0, -0.02, 0.04), "RF": Vector3(1.0, 0.03, 0.0), "RH": Vector3(1, 0, 0), "KN": Vector3(1.0, 0.02, 0.0), "LA": Vector3(-0.62, -0.62, 0.50), "LF": Vector3(-0.72, -0.50, 0.42), "LH": Vector3(-0.8, -0.4, 0.3)}])],
		[0.26, m([DEEP, {"hip": Vector2(0.20, -0.26), "lean": 0.47, "twist": 0.50, "yaw": -0.32, "head": -0.30, "RA": Vector3(1.0, -0.06, 0.04), "RF": Vector3(1.0, 0.0, 0.0), "RH": Vector3(1, 0, 0), "KN": Vector3(1.0, 0.0, 0.0), "LA": Vector3(-0.62, -0.62, 0.50), "LF": Vector3(-0.72, -0.50, 0.42), "LH": Vector3(-0.8, -0.4, 0.3)}])],
		[0.50, null]],
	# Both hands on the hilt above his head; he skips the steps between there and the target.
	"LAG SPIKE": [[0.0, null],
		[0.10, m([STEP, {"hip": Vector2(-0.05, -0.02), "lean": -0.24, "twist": 0.10, "yaw": -0.38, "head": -0.15, "RA": Vector3(0.20, 0.96, 0.16), "RF": Vector3(-0.42, 0.88, -0.14), "RH": Vector3(-0.4, 0.9, 0), "KN": Vector3(0.55, 0.80, 0.0),
			"LA": Vector3(0.20, 0.96, 0.20), "LF": Vector3(-0.38, 0.86, -0.30), "LH": Vector3(-0.4, 0.9, 0)}])],
		[0.165, m([DEEP, {"hip": Vector2(0.16, -0.20), "lean": 0.62, "twist": 0.20, "yaw": -0.32, "head": -0.30, "RA": Vector3(0.86, -0.36, 0.08), "RF": Vector3(0.74, -0.66, -0.12), "RH": Vector3(0.6, -0.8, 0), "KN": Vector3(0.22, -0.97, 0.0),
			"LA": Vector3(0.84, -0.40, 0.12), "LF": Vector3(0.70, -0.66, -0.26), "LH": Vector3(0.6, -0.8, 0)}])],
		[0.28, m([DEEP, {"hip": Vector2(0.16, -0.22), "lean": 0.68, "twist": 0.20, "yaw": -0.32, "head": -0.34, "RA": Vector3(0.80, -0.50, 0.08), "RF": Vector3(0.62, -0.78, -0.12), "RH": Vector3(0.5, -0.85, 0), "KN": Vector3(0.12, -0.99, 0.0),
			"LA": Vector3(0.78, -0.54, 0.12), "LF": Vector3(0.58, -0.78, -0.26), "LH": Vector3(0.5, -0.85, 0)}])],
		[0.52, null]],
	# From the floor to as high as he can reach.
	"OVERFLOW": [[0.0, null],
		[0.06, m([STEP, L_BACK, {"hip": Vector2(0.0, -0.24), "lean": 0.42, "twist": -0.40, "yaw": -0.34, "head": -0.25, "RA": Vector3(0.30, -0.94, 0.05), "RF": Vector3(0.62, -0.78, -0.10), "RH": Vector3(0.7, -0.7, 0), "KN": Vector3(0.85, -0.50, 0.0)}])],
		[0.12, m([STEP, L_BACK, {"hip": Vector2(0.08, -0.07), "lean": 0.04, "twist": 0.40, "yaw": -0.32, "head": -0.25, "RA": Vector3(0.84, 0.36, 0.10), "RF": Vector3(0.60, 0.80, 0.0), "RH": Vector3(0.4, 0.9, 0), "KN": Vector3(0.42, 0.90, 0.0)}])],
		[0.24, m([STEP, L_BACK, {"hip": Vector2(0.08, 0.0), "lean": -0.16, "twist": 0.40, "yaw": -0.36, "head": -0.40, "RA": Vector3(0.30, 0.95, 0.08), "RF": Vector3(0.12, 0.99, 0.0), "RH": Vector3(0, 1, 0), "KN": Vector3(0.06, 1.0, 0.0), "LP": 0.4, "RP": 0.4, "GW": 1.0}])],
		[0.46, null]],
	# Two pictures of the blade fighting for the same strip of floor.
	"Z-FIGHT": [[0.0, null],
		[0.06, {"hip": Vector2(-0.08, -0.435), "lean": 0.86, "twist": -0.70, "yaw": -0.52, "head": -0.45, "RA": Vector3(-0.50, -0.76, 0.42), "RF": Vector3(-0.20, -0.74, 0.50), "RH": Vector3(0, -0.6, 0.6), "KN": Vector3(-0.70, -0.30, 0.60),
			"LA": Vector3(0.36, -0.92, 0.12), "LF": Vector3(0.30, -0.95, -0.04), "LH": Vector3(0.9, -0.3, 0), "LK": Vector3(0.20, G, 0.13), "RK": Vector3(-0.545, 0.150, 0.12), "LP": 0.0, "RP": 1.15, "GW": 1.0}],
		[0.12, {"hip": Vector2(0.08, -0.46), "lean": 1.10, "twist": 0.50, "yaw": -0.32, "head": -0.62, "RA": Vector3(0.80, -0.58, 0.10), "RF": Vector3(0.90, -0.42, -0.05), "RH": Vector3(0.9, -0.4, 0), "KN": Vector3(0.62, -0.78, 0.0),
			"LA": Vector3(0.20, -0.96, 0.18), "LF": Vector3(0.20, -0.97, 0.0), "LH": Vector3(0.9, -0.3, 0), "LK": Vector3(0.24, G, 0.13), "RK": Vector3(-0.60, 0.150, 0.12), "LP": 0.0, "RP": 1.15, "GW": 1.0}],
		[0.23, {"hip": Vector2(0.08, -0.46), "lean": 1.08, "twist": 0.50, "yaw": -0.32, "head": -0.62, "RA": Vector3(0.86, -0.50, 0.04), "RF": Vector3(0.95, -0.30, -0.10), "RH": Vector3(0.9, -0.4, 0), "KN": Vector3(0.30, -0.95, 0.0),
			"LA": Vector3(0.20, -0.96, 0.18), "LF": Vector3(0.20, -0.97, 0.0), "LH": Vector3(0.9, -0.3, 0), "LK": Vector3(0.24, G, 0.13), "RK": Vector3(-0.60, 0.150, 0.12), "LP": 0.0, "RP": 1.15, "GW": 1.0}],
		[0.44, null]],
	# He leaves the ground and arrives point first.
	"OVERRUN": [[0.0, null],
		[0.07, {"hip": Vector2(0.10, -0.30), "lean": 0.80, "twist": 0.30, "yaw": -0.32, "head": -0.55, "RA": Vector3(0.90, -0.30, 0.05), "RF": Vector3(1.0, 0.0, -0.05), "RH": Vector3(1, 0, 0), "KN": Vector3(1.0, 0.06, 0.0),
			"LA": Vector3(0.80, -0.50, 0.15), "LF": Vector3(0.95, 0.05, -0.25), "LH": Vector3(1, 0, 0), "LK": Vector3(-0.46, 0.34, 0.10), "RK": Vector3(-0.12, 0.26, 0.10)}],
		[0.13, {"hip": Vector2(0.18, -0.34), "lean": 1.12, "twist": 0.45, "yaw": -0.32, "head": -0.85, "RA": Vector3(0.99, 0.06, 0.04), "RF": Vector3(1.0, 0.08, -0.02), "RH": Vector3(1, 0, 0), "KN": Vector3(1.0, 0.08, 0.0),
			"LA": Vector3(0.96, 0.0, 0.12), "LF": Vector3(0.98, 0.10, -0.22), "LH": Vector3(1, 0, 0), "LK": Vector3(-0.66, 0.50, 0.10), "RK": Vector3(-0.50, 0.36, 0.10)}],
		[0.34, {"hip": Vector2(0.18, -0.36), "lean": 1.08, "twist": 0.45, "yaw": -0.32, "head": -0.80, "RA": Vector3(0.99, 0.02, 0.04), "RF": Vector3(1.0, 0.04, -0.02), "RH": Vector3(1, 0, 0), "KN": Vector3(1.0, 0.04, 0.0),
			"LA": Vector3(0.96, -0.04, 0.12), "LF": Vector3(0.98, 0.06, -0.22), "LH": Vector3(1, 0, 0), "LK": Vector3(-0.64, 0.44, 0.10), "RK": Vector3(-0.46, 0.30, 0.10)}],
		[0.54, null]],
	# Round and round with the blade out and the cape thrown wide.
	"INFINITE LOOP": [[0.0, null],
		[0.07, {"lean": 0.10, "twist": 0.00, "yaw": 0.90, "head": 0.0, "CF": 0.45, "RA": Vector3(0.10, -0.10, 0.99), "RF": Vector3(0.05, 0.0, 1.0), "RH": Vector3(0, 0, 1), "KN": Vector3(0.0, 0.05, 1.0),
			"LA": Vector3(0.20, -0.75, 0.55), "LF": Vector3(0.60, 0.40, -0.55), "LH": Vector3(0.4, 0.6, -0.5), "LK": Vector3(-0.10, 0.50, 0.12), "RK": Vector3(0.16, 0.62, 0.12)}],
		[0.20, {"lean": 0.10, "twist": 0.00, "yaw": -1.60, "head": 0.0, "CF": 0.6, "RA": Vector3(0.10, -0.06, 0.99), "RF": Vector3(0.05, 0.0, 1.0), "RH": Vector3(0, 0, 1), "KN": Vector3(0.0, 0.05, 1.0),
			"LA": Vector3(0.20, -0.75, 0.55), "LF": Vector3(0.60, 0.40, -0.55), "LH": Vector3(0.4, 0.6, -0.5), "LK": Vector3(-0.12, 0.54, 0.12), "RK": Vector3(0.18, 0.66, 0.12)}],
		[0.33, {"lean": 0.06, "twist": 0.00, "yaw": -3.80, "head": 0.0, "CF": 0.6, "RA": Vector3(0.10, -0.02, 0.99), "RF": Vector3(0.05, 0.02, 1.0), "RH": Vector3(0, 0, 1), "KN": Vector3(0.0, 0.05, 1.0),
			"LA": Vector3(0.20, -0.75, 0.55), "LF": Vector3(0.60, 0.40, -0.55), "LH": Vector3(0.4, 0.6, -0.5), "LK": Vector3(-0.10, 0.50, 0.12), "RK": Vector3(0.16, 0.62, 0.12)}],
		[0.48, {"yaw": -6.74, "CF": 0.2}]],
	# One flat line across the picture.
	"SCANLINE": [[0.0, null],
		[0.07, m([L_REACH, {"lean": 0.10, "twist": -0.75, "yaw": -0.50, "head": 0.0, "RA": Vector3(-0.35, 0.10, 0.92), "RF": Vector3(-0.80, 0.25, 0.50), "RH": Vector3(-0.9, 0.2, 0.3), "KN": Vector3(-0.95, 0.20, 0.2), "LK": Vector3(0.10, 0.50, 0.10), "RK": Vector3(-0.22, 0.40, 0.10)}])],
		[0.125, m([L_BACK, {"lean": 0.30, "twist": 0.50, "yaw": -0.32, "head": -0.2, "RA": Vector3(0.96, 0.08, 0.20), "RF": Vector3(1.0, 0.02, -0.06), "RH": Vector3(1, 0, 0), "KN": Vector3(1.0, 0.0, 0.0), "LK": Vector3(0.30, 0.52, 0.10), "RK": Vector3(-0.46, 0.44, 0.10)}])],
		[0.23, m([L_BACK, {"lean": 0.34, "twist": 0.50, "yaw": -0.32, "head": -0.2, "RA": Vector3(0.92, -0.04, -0.10), "RF": Vector3(0.96, -0.04, -0.26), "RH": Vector3(1, 0, -0.2), "KN": Vector3(0.98, -0.02, -0.2), "LK": Vector3(0.30, 0.50, 0.10), "RK": Vector3(-0.46, 0.42, 0.10)}])],
		[0.42, null]],
	# He does not look. The blade goes straight back the way he came.
	"ROLLBACK": [[0.0, null],
		[0.07, m([L_REACH, {"lean": 0.30, "twist": 0.40, "yaw": -0.32, "head": 0.1, "RA": Vector3(0.40, -0.70, 0.30), "RF": Vector3(0.50, 0.55, -0.40), "RH": Vector3(0.3, 0.8, -0.3), "KN": Vector3(-0.90, -0.40, 0.0), "LK": Vector3(0.10, 0.46, 0.10), "RK": Vector3(0.0, 0.40, 0.10)}])],
		[0.125, m([L_REACH, {"lean": 0.46, "twist": -0.85, "yaw": -0.42, "head": 0.0, "RA": Vector3(-0.80, -0.56, 0.26), "RF": Vector3(-0.86, -0.50, 0.10), "RH": Vector3(-0.9, -0.45, 0), "KN": Vector3(-0.90, -0.44, 0.0), "LK": Vector3(0.30, 0.50, 0.10), "RK": Vector3(-0.06, 0.34, 0.10)}])],
		[0.23, m([L_REACH, {"lean": 0.44, "twist": -0.80, "yaw": -0.42, "head": 0.0, "RA": Vector3(-0.80, -0.58, 0.26), "RF": Vector3(-0.86, -0.52, 0.10), "RH": Vector3(-0.9, -0.45, 0), "KN": Vector3(-0.90, -0.46, 0.0), "LK": Vector3(0.30, 0.50, 0.10), "RK": Vector3(-0.06, 0.34, 0.10)}])],
		[0.44, null]],
	# Straight up, as far as the picture goes.
	"SKYBOX": [[0.0, null],
		[0.07, m([L_BACK, {"lean": 0.22, "twist": -0.30, "yaw": -0.34, "head": -0.2, "RA": Vector3(0.30, -0.90, 0.20), "RF": Vector3(0.50, 0.70, -0.20), "RH": Vector3(0.2, 0.9, 0), "KN": Vector3(0.30, 0.95, 0.0), "LK": Vector3(0.02, 0.50, 0.10), "RK": Vector3(0.14, 0.56, 0.10)}])],
		[0.125, m([L_BACK, {"lean": -0.14, "twist": 0.15, "yaw": -0.52, "head": -0.50, "RA": Vector3(0.10, 0.99, 0.08), "RF": Vector3(0.04, 1.0, 0.0), "RH": Vector3(0, 1, 0), "KN": Vector3(0.02, 1.0, 0.0), "LK": Vector3(-0.12, 0.18, 0.10), "RK": Vector3(0.16, 0.50, 0.10)}])],
		[0.25, m([L_BACK, {"lean": -0.14, "twist": 0.15, "yaw": -0.52, "head": -0.50, "RA": Vector3(0.06, 0.99, 0.08), "RF": Vector3(0.02, 1.0, 0.0), "RH": Vector3(0, 1, 0), "KN": Vector3(0.0, 1.0, 0.0), "LK": Vector3(-0.12, 0.18, 0.10), "RK": Vector3(0.16, 0.48, 0.10)}])],
		[0.44, null]],
	# Both hands on the knife, point down, all the way to the ground.
	"DROPPED FRAME": [[0.0, null],
		[0.10, {"hip": Vector2(0.0, -0.10), "lean": -0.10, "twist": 0.00, "yaw": -0.36, "head": 0.1, "RA": Vector3(0.30, 0.90, 0.14), "RF": Vector3(-0.20, 0.96, -0.10), "RH": Vector3(0, 1, 0), "KN": Vector3(0.30, -0.95, 0.0),
			"LA": Vector3(0.30, 0.90, 0.18), "LF": Vector3(-0.16, 0.94, -0.26), "LH": Vector3(0, 1, 0), "LK": Vector3(0.0, 0.40, 0.11), "RK": Vector3(0.12, 0.46, 0.11)}],
		[0.16, {"hip": Vector2(0.0, -0.40), "lean": 0.36, "twist": 0.00, "yaw": -0.34, "head": 0.30, "RA": Vector3(0.50, -0.86, 0.02), "RF": Vector3(0.16, -0.98, -0.10), "RH": Vector3(0.1, -1, 0), "KN": Vector3(0.02, -1.0, 0.0),
			"LA": Vector3(0.50, -0.86, 0.06), "LF": Vector3(0.14, -0.97, -0.22), "LH": Vector3(0.1, -1, 0), "LK": Vector3(-0.50, 0.50, 0.12), "RK": Vector3(-0.36, 0.34, 0.12)}],
		[0.62, {"hip": Vector2(0.0, -0.40), "lean": 0.36, "twist": 0.00, "yaw": -0.34, "head": 0.30, "RA": Vector3(0.50, -0.86, 0.02), "RF": Vector3(0.16, -0.98, -0.10), "RH": Vector3(0.1, -1, 0), "KN": Vector3(0.02, -1.0, 0.0),
			"LA": Vector3(0.50, -0.86, 0.06), "LF": Vector3(0.14, -0.97, -0.22), "LH": Vector3(0.1, -1, 0), "LK": Vector3(-0.50, 0.50, 0.12), "RK": Vector3(-0.36, 0.34, 0.12)}]],
	# ---------------- specials ----------------
	"Glitch Knife": [[0.0, null],
		[0.08, m([STEP, L_REACH, {"hip": Vector2(-0.05, -0.14), "lean": 0.10, "twist": -0.75, "yaw": -0.46, "RA": Vector3(-0.60, 0.20, 0.70), "RF": Vector3(-0.50, 0.80, 0.20), "RH": Vector3(-0.4, 0.9, 0), "KN": Vector3(-0.70, 0.70, 0.0)}])],
		[0.135, m([DEEP, L_BACK, {"hip": Vector2(0.12, -0.24), "lean": 0.46, "twist": 0.50, "yaw": -0.32, "head": -0.3, "RA": Vector3(0.95, -0.22, 0.06), "RF": Vector3(1.0, -0.06, 0.0), "RH": Vector3(0.9, -0.3, 0), "KN": Vector3(1.0, 0.0, 0.0), "KS": 0.0}])],
		[0.25, m([DEEP, L_BACK, {"hip": Vector2(0.12, -0.24), "lean": 0.46, "twist": 0.50, "yaw": -0.32, "head": -0.3, "RA": Vector3(0.86, -0.44, 0.06), "RF": Vector3(0.90, -0.36, 0.0), "RH": Vector3(0.8, -0.6, 0), "KN": Vector3(1.0, 0.0, 0.0), "KS": 0.0}])],
		[0.40, null]],
	# The cloak comes across his face, and the next picture of him is somewhere else.
	"Frame Skip": [[0.0, null],
		[0.06, m([STEP, L_BACK, {"hip": Vector2(0.0, -0.22), "lean": 0.46, "twist": -0.55, "yaw": -0.36, "head": 0.25, "RA": Vector3(0.50, -0.62, -0.60), "RF": Vector3(-0.30, -0.40, -0.86), "RH": Vector3(-0.5, -0.3, -0.8), "KN": Vector3(-0.90, 0.10, -0.40)}])],
		[0.20, m([DEEP, L_REACH, {"hip": Vector2(0.14, -0.25), "lean": 0.58, "twist": -0.30, "yaw": -0.50, "head": 0.22, "RA": Vector3(-0.55, 0.20, 0.80), "RF": Vector3(-0.74, 0.40, 0.54), "RH": Vector3(-0.8, 0.4, 0.4), "KN": Vector3(-0.78, 0.56, 0.28), "CF": 0.5}])],
		[0.32, m([DEEP, L_REACH, {"hip": Vector2(0.14, -0.25), "lean": 0.56, "twist": -0.30, "yaw": -0.50, "head": 0.22, "RA": Vector3(-0.55, 0.14, 0.82), "RF": Vector3(-0.74, 0.34, 0.58), "RH": Vector3(-0.8, 0.4, 0.4), "KN": Vector3(-0.78, 0.52, 0.34)}])],
		[0.44, null]],
	# He folds into the cloak and is gone; it opens again higher up.
	"Cape Warp": [[0.0, null],
		[0.08, {"hip": Vector2(0.0, -0.26), "lean": 0.50, "twist": 0.0, "yaw": -0.36, "head": 0.35, "RA": Vector3(0.50, -0.50, -0.50), "RF": Vector3(-0.10, 0.50, -0.86), "RH": Vector3(-0.3, 0.6, -0.7), "KN": Vector3(-0.50, 0.85, 0.0),
			"LA": Vector3(0.50, -0.50, -0.50), "LF": Vector3(-0.10, 0.50, -0.86), "LH": Vector3(-0.3, 0.6, -0.7), "LK": Vector3(-0.12, G, 0.12), "RK": Vector3(0.12, G, 0.11)}],
		[0.30, {"lean": -0.30, "twist": 0.10, "yaw": -0.44, "head": -0.35, "CF": 1.0, "RA": Vector3(0.72, 0.62, 0.30), "RF": Vector3(0.78, 0.62, 0.10), "RH": Vector3(0.8, 0.6, 0), "KN": Vector3(0.80, 0.60, 0.0),
			"LA": Vector3(-0.66, 0.50, 0.56), "LF": Vector3(-0.78, 0.50, 0.38), "LH": Vector3(-0.8, 0.5, 0.3), "LK": Vector3(-0.34, 0.24, 0.14), "RK": Vector3(0.30, 0.52, 0.12)}],
		[0.46, {"lean": -0.26, "twist": 0.10, "yaw": -0.44, "head": -0.30, "CF": 0.6, "RA": Vector3(0.74, 0.56, 0.30), "RF": Vector3(0.80, 0.56, 0.10), "RH": Vector3(0.8, 0.6, 0), "KN": Vector3(0.80, 0.60, 0.0),
			"LA": Vector3(-0.66, 0.44, 0.60), "LF": Vector3(-0.78, 0.44, 0.42), "LH": Vector3(-0.8, 0.5, 0.3), "LK": Vector3(-0.32, 0.24, 0.14), "RK": Vector3(0.28, 0.50, 0.12)}],
		[0.66, null]],
	# He stops like a paused picture, then is back where the Echo stood.
	"Rewind": [[0.0, null],
		[0.07, {"hip": Vector2(-0.04, -0.03), "lean": -0.16, "twist": -0.30, "yaw": -0.42, "head": -0.20, "RA": Vector3(-0.30, -0.85, 0.42), "RF": Vector3(-0.50, -0.70, 0.30), "RH": Vector3(-0.5, -0.7, 0.3), "KN": Vector3(-0.60, -0.80, 0.0),
			"LA": Vector3(0.50, 0.30, 0.30), "LF": Vector3(0.50, 0.85, -0.10), "LH": Vector3(0.2, 1, 0)}],
		[0.14, {"hip": Vector2(0.0, -0.30), "lean": 0.46, "twist": 0.00, "yaw": -0.46, "head": -0.30, "CF": 0.8, "RA": Vector3(0.20, -0.30, 0.92), "RF": Vector3(0.30, -0.10, 0.94), "RH": Vector3(0.3, 0, 0.9), "KN": Vector3(0.50, 0.0, 0.86),
			"LA": Vector3(0.20, -0.30, 0.92), "LF": Vector3(0.30, -0.10, 0.94), "LH": Vector3(0.3, 0, 0.9), "LK": Vector3(-0.26, G, 0.16), "RK": Vector3(0.24, G, 0.15)}],
		[0.30, {"hip": Vector2(0.0, -0.28), "lean": 0.42, "twist": 0.00, "yaw": -0.46, "head": -0.26, "CF": 0.3, "RA": Vector3(0.20, -0.40, 0.88), "RF": Vector3(0.30, -0.20, 0.92), "RH": Vector3(0.3, 0, 0.9), "KN": Vector3(0.50, 0.0, 0.86),
			"LA": Vector3(0.20, -0.40, 0.88), "LF": Vector3(0.30, -0.20, 0.92), "LH": Vector3(0.3, 0, 0.9), "LK": Vector3(-0.26, G, 0.16), "RK": Vector3(0.24, G, 0.15)}],
		[0.50, null]],
	# No Echo to go back to: the picture only jumps.
	"Desync": [[0.0, null],
		[0.08, {"hip": Vector2(0.0, -0.20), "lean": 0.34, "twist": 0.00, "yaw": -0.46, "head": 0.20, "RA": Vector3(0.40, -0.60, -0.40), "RF": Vector3(0.10, 0.60, -0.76), "RH": Vector3(0, 0.7, -0.6), "KN": Vector3(-0.30, 0.90, 0.0),
			"LA": Vector3(0.40, -0.60, -0.40), "LF": Vector3(0.10, 0.60, -0.76), "LH": Vector3(0, 0.7, -0.6)}],
		[0.15, {"hip": Vector2(0.0, -0.10), "lean": -0.10, "twist": 0.00, "yaw": -0.50, "head": -0.20, "CF": 0.6, "RA": Vector3(0.15, -0.50, 0.85), "RF": Vector3(0.25, -0.30, 0.90), "RH": Vector3(0.3, 0, 0.9), "KN": Vector3(0.50, 0.0, 0.86),
			"LA": Vector3(0.15, -0.50, 0.85), "LF": Vector3(0.25, -0.30, 0.90), "LH": Vector3(0.3, 0, 0.9)}],
		[0.26, {"hip": Vector2(0.0, -0.10), "lean": -0.06, "twist": 0.00, "yaw": -0.50, "head": -0.16, "CF": 0.2, "RA": Vector3(0.15, -0.56, 0.82), "RF": Vector3(0.25, -0.36, 0.88), "RH": Vector3(0.3, 0, 0.9), "KN": Vector3(0.50, 0.0, 0.86),
			"LA": Vector3(0.15, -0.56, 0.82), "LF": Vector3(0.25, -0.36, 0.88), "LH": Vector3(0.3, 0, 0.9)}],
		[0.42, null]],
	}
