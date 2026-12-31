extends RefCounted
# Gottz's stance and moves. Same pose vocabulary as quark/poses.gd:
# (forward, up, outward) for arms and hands, ankles from the ground point under him.
# "roll" pitches the whole body about the hips (newcomers/gottz/rig.gd).
const G := 0.148   # planted ankle
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# Tall, square, unbothered. The near hand is in his jacket pocket (rig.gd puts it there).
const STAND := {
	"hip": Vector2(0.0, -0.03), "lean": 0.03, "twist": 0.10, "yaw": -0.42, "roll": 0.0, "head": 0.0,
	"LA": Vector3(-0.02, -0.97, 0.24), "LF": Vector3(0.22, -0.96, 0.10), "LH": Vector3(0.3, -0.95, 0.0),
	"RA": Vector3(-0.30, -0.88, 0.36), "RF": Vector3(0.62, -0.72, -0.30), "RH": Vector3(0.6, -0.5, -0.6),
	"LK": Vector3(-0.15, G, 0.17), "RK": Vector3(0.13, G, 0.16)}
# A deep flat-footed squat, forearm on his knee.
const CROUCH := {
	"hip": Vector2(-0.15, -0.48), "lean": 0.62, "twist": 0.10, "yaw": -0.50, "head": -0.14,
	"LA": Vector3(0.66, -0.66, 0.30), "LF": Vector3(0.80, -0.50, -0.30), "LH": Vector3(0.3, -0.95, -0.1),
	"LK": Vector3(-0.10, G, 0.24), "RK": Vector3(0.16, G, 0.24), "LP": 0.0, "RP": 0.0, "GW": 1.0}
const LAND := {"hip": Vector2(-0.02, -0.26), "lean": 0.36, "twist": 0.16, "head": -0.2,
	"LK": Vector3(-0.19, G, 0.20), "RK": Vector3(0.17, G, 0.20)}
const L_GUARD := {"LA": Vector3(0.10, -0.88, 0.36), "LF": Vector3(0.62, 0.66, -0.22), "LH": Vector3(0.5, 0.8, 0)}
const R_GUARD := {"RA": Vector3(0.05, -0.88, 0.40), "RF": Vector3(0.62, 0.66, -0.22), "RH": Vector3(0.5, 0.8, 0)}
const L_BACK := {"LA": Vector3(-0.55, -0.74, 0.38), "LF": Vector3(-0.50, -0.82, 0.25), "LH": Vector3(-0.5, -0.85, 0)}
const SPREAD := {"LA": Vector3(-0.25, 0.25, 0.93), "LF": Vector3(-0.30, 0.45, 0.84), "LH": Vector3(0, 0.5, 0.85),
	"RA": Vector3(-0.25, 0.25, 0.93), "RF": Vector3(-0.30, 0.45, 0.84), "RH": Vector3(0, 0.5, 0.85)}
const FOLDED := {"LA": Vector3(0.45, -0.78, 0.36), "LF": Vector3(0.22, 0.26, -0.94), "LH": Vector3(0, 0.2, -1),
	"RA": Vector3(0.45, -0.78, 0.36), "RF": Vector3(0.22, 0.34, -0.92), "RH": Vector3(0, 0.3, -1)}
const STEP := {"LK": Vector3(-0.25, G, 0.18), "RK": Vector3(0.27, G, 0.17)}
const STEP_L := {"LK": Vector3(0.27, G, 0.17), "RK": Vector3(-0.23, G, 0.18)}
const LUNGE := {"LK": Vector3(-0.36, G, 0.19), "RK": Vector3(0.34, G, 0.17)}

# Shared by the Haymaker's wind-up and the first key of the swing.
const WOUND := {"hip": Vector2(-0.16, -0.15), "lean": -0.10, "twist": -0.95, "yaw": -0.62, "head": 0.05,
	"LA": Vector3(0.80, -0.10, 0.25), "LF": Vector3(0.90, 0.32, -0.05), "LH": Vector3(0.6, 0.8, 0),
	"RA": Vector3(-0.86, -0.12, 0.46), "RF": Vector3(-0.28, 0.92, 0.22), "RH": Vector3(-0.2, 1, 0),
	"LK": Vector3(0.30, G, 0.17), "RK": Vector3(-0.30, G, 0.19)}
const TUCK := {"hip": Vector2(0, 0), "lean": 0.95, "twist": 0.0, "yaw": -0.25, "head": 0.50,
	"LA": Vector3(0.62, -0.72, 0.30), "LF": Vector3(0.70, -0.30, -0.62), "LH": Vector3(0.3, -0.2, -0.9),
	"RA": Vector3(0.62, -0.72, 0.30), "RF": Vector3(0.70, -0.30, -0.62), "RH": Vector3(0.3, -0.2, -0.9),
	"LK": Vector3(0.24, 0.72, 0.13), "RK": Vector3(0.29, 0.76, 0.13)}
# Launched, he sprawls: spread out and flailing. CANNONBALL is his tucked somersault, and a tumble
# must never look like one of his own attacks.
const SPRAWL := {"hip": Vector2(0, 0), "lean": -0.28, "twist": 0.2, "yaw": -0.50, "head": -0.25,
	"LA": Vector3(-0.50, 0.70, 0.50), "LF": Vector3(-0.72, 0.60, 0.34), "LH": Vector3(-0.7, 0.6, 0.3),
	"RA": Vector3(0.72, 0.48, 0.50), "RF": Vector3(0.86, 0.40, 0.30), "RH": Vector3(0.8, 0.5, 0.3),
	"LK": Vector3(-0.40, 0.42, 0.16), "RK": Vector3(0.44, 0.52, 0.14)}
const SEATED := {"hip": Vector2(-0.05, -0.64), "lean": 0.30, "roll": -0.45, "twist": 0.0, "yaw": -0.42, "head": 0.30}
const BRACED := {"hip": Vector2(-0.03, -0.17), "lean": 0.34, "twist": 0.55, "yaw": -0.25, "head": 0.34,
	"LA": Vector3(0.58, -0.42, 0.22), "LF": Vector3(0.22, 0.92, -0.30), "LH": Vector3(0, 1, 0),
	"RA": Vector3(0.62, -0.34, 0.24), "RF": Vector3(0.18, 0.94, -0.26), "RH": Vector3(0, 1, 0),
	"LK": Vector3(-0.28, G, 0.21), "RK": Vector3(0.26, G, 0.20)}

static func moves() -> Dictionary:
	return {
	# ---- F, F, F: a bored backhand, a forearm, then his head ----
	"SWAT": [[0.0, null],
		[0.05, m([STEP_L, {"hip": Vector2(0.0, -0.05), "lean": 0.02, "twist": 0.35, "yaw": -0.40, "LA": Vector3(0.60, -0.45, -0.45), "LF": Vector3(-0.25, 0.80, -0.55), "LH": Vector3(-0.3, 0.8, -0.5)}])],
		[0.10, m([STEP_L, {"hip": Vector2(0.08, -0.06), "lean": 0.10, "twist": -0.45, "yaw": -0.28, "head": -0.05, "LA": Vector3(0.90, 0.12, 0.35), "LF": Vector3(0.92, 0.22, 0.30), "LH": Vector3(0.7, 0.3, 0.6)}])],
		[0.17, m([STEP_L, {"hip": Vector2(0.08, -0.06), "lean": 0.09, "twist": -0.42, "yaw": -0.28, "head": -0.05, "LA": Vector3(0.88, 0.08, 0.40), "LF": Vector3(0.90, 0.16, 0.38), "LH": Vector3(0.7, 0.3, 0.6)}])],
		[0.32, null]],
	"FOREARM": [[0.0, null],
		[0.04, m([STEP_L, {"hip": Vector2(0.04, -0.06), "lean": 0.08, "twist": 0.10, "yaw": -0.35, "LA": Vector3(0.10, -0.60, 0.75), "LF": Vector3(0.55, 0.70, -0.40), "LH": Vector3(0.3, 0.8, -0.4)}])],
		[0.095, m([STEP, {"hip": Vector2(0.17, -0.09), "lean": 0.24, "twist": -0.75, "yaw": -0.22, "head": 0.10, "LA": Vector3(0.88, 0.10, 0.20), "LF": Vector3(0.05, 0.35, -0.93), "LH": Vector3(0, 0.3, -0.95)}])],
		[0.18, m([STEP, {"hip": Vector2(0.17, -0.09), "lean": 0.22, "twist": -0.70, "yaw": -0.22, "head": 0.10, "LA": Vector3(0.86, 0.06, 0.22), "LF": Vector3(0.05, 0.32, -0.94), "LH": Vector3(0, 0.3, -0.95)}])],
		[0.34, null]],
	"DOME": [[0.0, null],
		[0.10, m([STEP, L_BACK, {"hip": Vector2(-0.04, -0.03), "lean": -0.32, "twist": 0.0, "yaw": -0.30, "head": -0.25}])],
		[0.18, m([LUNGE, {"hip": Vector2(0.22, -0.16), "lean": 0.95, "twist": 0.0, "yaw": -0.22, "head": 0.30, "LA": Vector3(-0.70, -0.55, 0.40), "LF": Vector3(-0.85, -0.30, 0.30), "LH": Vector3(-0.9, -0.2, 0)}])],
		[0.28, m([LUNGE, {"hip": Vector2(0.22, -0.16), "lean": 0.92, "twist": 0.0, "yaw": -0.22, "head": 0.30, "LA": Vector3(-0.70, -0.55, 0.40), "LF": Vector3(-0.85, -0.30, 0.30), "LH": Vector3(-0.9, -0.2, 0)}])],
		[0.58, null]],
	# ---- side: a palm in the face at arm's length ----
	"STIFF ARM": [[0.0, null],
		[0.10, m([STEP_L, {"hip": Vector2(-0.04, -0.06), "lean": -0.04, "twist": 0.40, "yaw": -0.40, "LA": Vector3(-0.30, -0.75, 0.45), "LF": Vector3(0.62, 0.74, -0.05), "LH": Vector3(0.2, 1, 0)}])],
		[0.17, m([STEP, {"hip": Vector2(0.20, -0.08), "lean": 0.22, "twist": -0.80, "yaw": -0.22, "head": -0.08, "LA": Vector3(0.97, 0.12, 0.10), "LF": Vector3(1.0, 0.14, 0.0), "LH": Vector3(0.25, 1.0, 0.0)}])],
		[0.29, m([STEP, {"hip": Vector2(0.20, -0.08), "lean": 0.20, "twist": -0.76, "yaw": -0.22, "head": -0.08, "LA": Vector3(0.97, 0.08, 0.10), "LF": Vector3(1.0, 0.10, 0.0), "LH": Vector3(0.25, 1.0, 0.0)}])],
		[0.54, null]],
	# ---- up: he checks his watch and the elbow comes up with it ----
	"TIME CHECK": [[0.0, null],
		[0.06, m([STEP, {"hip": Vector2(0.0, -0.16), "lean": 0.22, "twist": 0.25, "yaw": -0.40, "LA": Vector3(0.25, -0.92, 0.25), "LF": Vector3(0.85, -0.35, -0.25), "LH": Vector3(0.8, -0.2, -0.4)}])],
		[0.13, m([STEP, {"hip": Vector2(0.08, 0.0), "lean": -0.10, "twist": -0.45, "yaw": -0.30, "head": 0.05, "LA": Vector3(0.72, 0.66, 0.12), "LF": Vector3(-0.30, 0.60, -0.74), "LH": Vector3(-0.5, 0.3, -0.8)}])],
		[0.25, m([STEP, {"hip": Vector2(0.08, 0.0), "lean": -0.08, "twist": -0.42, "yaw": -0.30, "head": 0.05, "LA": Vector3(0.72, 0.62, 0.12), "LF": Vector3(-0.30, 0.56, -0.76), "LH": Vector3(-0.5, 0.3, -0.8)}])],
		# ...and he does read the time on the way down
		[0.34, m([STEP, {"hip": Vector2(0.04, -0.03), "lean": 0.06, "twist": -0.30, "yaw": -0.42, "head": 0.34, "LA": Vector3(0.62, -0.42, 0.30), "LF": Vector3(0.10, 0.42, -0.90), "LH": Vector3(-0.2, 0.2, -0.95)}])],
		[0.46, m([STEP, {"hip": Vector2(0.04, -0.03), "lean": 0.06, "twist": -0.30, "yaw": -0.42, "head": 0.36, "LA": Vector3(0.62, -0.42, 0.30), "LF": Vector3(0.10, 0.42, -0.90), "LH": Vector3(-0.2, 0.2, -0.95)}])],
		[0.62, null]],
	# ---- down: from the squat, a heel along the floor ----
	"DOORSTOP": [[0.0, null],
		[0.06, {"hip": Vector2(-0.14, -0.52), "lean": 0.40, "twist": 0.0, "yaw": -0.45, "head": 0.0, "LA": Vector3(-0.35, -0.90, 0.25), "LF": Vector3(-0.30, -0.94, 0.12), "LH": Vector3(0.6, -0.8, 0), "LK": Vector3(-0.04, G, 0.25), "RK": Vector3(0.24, 0.24, 0.16), "LP": 0.0, "RP": -0.3, "GW": 1.0}],
		[0.13, {"hip": Vector2(-0.17, -0.55), "lean": -0.36, "twist": 0.0, "yaw": -0.40, "head": 0.25, "LA": Vector3(0.30, -0.80, 0.50), "LF": Vector3(0.75, -0.20, -0.35), "LH": Vector3(0.6, -0.7, -0.2), "LK": Vector3(-0.04, G, 0.25), "RK": Vector3(0.85, 0.165, 0.10), "LP": 0.0, "RP": -0.85, "GW": 1.0}],
		[0.26, {"hip": Vector2(-0.17, -0.55), "lean": -0.36, "twist": 0.0, "yaw": -0.40, "head": 0.25, "LA": Vector3(0.30, -0.80, 0.50), "LF": Vector3(0.75, -0.20, -0.35), "LH": Vector3(0.6, -0.7, -0.2), "LK": Vector3(-0.04, G, 0.25), "RK": Vector3(0.85, 0.165, 0.10), "LP": 0.0, "RP": -0.85, "GW": 1.0}],
		[0.39, {"hip": Vector2(-0.15, -0.55), "lean": 0.35, "twist": 0.0, "yaw": -0.45, "head": 0.0, "LA": Vector3(-0.20, -0.95, 0.25), "LF": Vector3(0.10, -0.98, 0.12), "LH": Vector3(0.6, -0.8, 0), "LK": Vector3(-0.04, G, 0.25), "RK": Vector3(0.30, 0.20, 0.20), "LP": 0.0, "RP": -0.2, "GW": 1.0}],
		[0.52, null]],
	# ---- running: the sole of a size-fourteen ----
	"BIG BOOT": [[0.0, null],
		[0.06, {"hip": Vector2(0.0, -0.05), "lean": 0.05, "twist": 0.10, "yaw": -0.30, "LA": Vector3(0.40, -0.80, 0.45), "LF": Vector3(0.80, 0.10, 0.20), "LH": Vector3(0.8, 0.4, 0), "LK": Vector3(-0.10, G, 0.14), "RK": Vector3(0.20, 0.62, 0.10)}],
		[0.11, {"hip": Vector2(0.06, -0.02), "lean": -0.16, "roll": -0.22, "twist": 0.20, "yaw": -0.20, "head": 0.25, "LA": Vector3(0.50, -0.30, 0.80), "LF": Vector3(0.75, 0.30, 0.55), "LH": Vector3(0.6, 0.6, 0.4), "LK": Vector3(-0.12, G, 0.14), "RK": Vector3(0.86, 0.92, 0.07)}],
		[0.31, {"hip": Vector2(0.06, -0.02), "lean": -0.15, "roll": -0.20, "twist": 0.20, "yaw": -0.20, "head": 0.25, "LA": Vector3(0.50, -0.30, 0.80), "LF": Vector3(0.75, 0.30, 0.55), "LH": Vector3(0.6, 0.6, 0.4), "LK": Vector3(-0.12, G, 0.14), "RK": Vector3(0.85, 0.90, 0.07)}],
		[0.43, {"hip": Vector2(0.04, -0.05), "lean": 0.05, "twist": 0.10, "yaw": -0.30, "LK": Vector3(-0.12, G, 0.14), "RK": Vector3(0.30, 0.50, 0.10)}],
		[0.58, null]],
	# ---- air ----
	"CANNONBALL": [[0.0, null],
		[0.08, m([TUCK, {"roll": 0.5}])],
		[0.22, m([TUCK, {"roll": 3.2}])],
		[0.38, m([TUCK, {"roll": 5.9}])],
		[0.52, {"roll": TAU}]],
	"BOTH BOOTS": [[0.0, null],
		[0.08, m([L_GUARD, R_GUARD, {"lean": 0.45, "roll": -0.25, "twist": 0.0, "yaw": -0.30, "head": 0.20, "LK": Vector3(0.10, 0.58, 0.10), "RK": Vector3(0.14, 0.62, 0.10)}])],
		[0.13, m([SPREAD, {"lean": 0.30, "roll": -0.95, "twist": 0.0, "yaw": -0.20, "head": 0.45, "LK": Vector3(0.84, 0.86, 0.08), "RK": Vector3(0.88, 0.92, 0.08)}])],
		[0.26, m([SPREAD, {"lean": 0.30, "roll": -0.92, "twist": 0.0, "yaw": -0.20, "head": 0.45, "LK": Vector3(0.83, 0.84, 0.08), "RK": Vector3(0.87, 0.90, 0.08)}])],
		[0.37, m([L_GUARD, R_GUARD, {"lean": 0.35, "roll": -0.30, "twist": 0.0, "yaw": -0.30, "head": 0.20, "LK": Vector3(0.14, 0.50, 0.10), "RK": Vector3(0.20, 0.56, 0.10)}])],
		[0.48, null]],
	"TRUST FALL": [[0.0, null],
		[0.08, m([FOLDED, {"lean": 0.25, "roll": 0.10, "twist": 0.0, "yaw": -0.35, "head": 0.1, "LK": Vector3(-0.05, 0.36, 0.12), "RK": Vector3(0.12, 0.44, 0.12)}])],
		[0.13, m([SPREAD, {"lean": -0.30, "roll": -0.95, "twist": 0.0, "yaw": -0.45, "head": -0.30, "LK": Vector3(0.40, 0.30, 0.12), "RK": Vector3(0.56, 0.44, 0.12)}])],
		[0.26, m([SPREAD, {"lean": -0.30, "roll": -0.92, "twist": 0.0, "yaw": -0.45, "head": -0.30, "LK": Vector3(0.40, 0.30, 0.12), "RK": Vector3(0.56, 0.44, 0.12)}])],
		[0.48, null]],
	"HEADER": [[0.0, null],
		[0.07, {"lean": 0.62, "twist": 0.0, "yaw": -0.35, "head": 0.50, "LA": Vector3(0.30, -0.90, 0.30), "LF": Vector3(0.70, -0.40, 0.20), "LH": Vector3(0.6, -0.6, 0), "RA": Vector3(0.30, -0.90, 0.30), "RF": Vector3(0.70, -0.40, 0.20), "RH": Vector3(0.6, -0.6, 0), "LK": Vector3(0.06, 0.50, 0.12), "RK": Vector3(0.18, 0.58, 0.12)}],
		[0.12, {"hip": Vector2(0.0, 0.06), "lean": -0.42, "twist": 0.0, "yaw": -0.30, "head": -0.70, "LA": Vector3(-0.55, -0.62, 0.55), "LF": Vector3(-0.72, -0.55, 0.42), "LH": Vector3(-0.7, -0.6, 0.3), "RA": Vector3(-0.55, -0.62, 0.55), "RF": Vector3(-0.72, -0.55, 0.42), "RH": Vector3(-0.7, -0.6, 0.3), "LK": Vector3(-0.34, 0.24, 0.13), "RK": Vector3(-0.16, 0.20, 0.13)}],
		[0.25, {"hip": Vector2(0.0, 0.06), "lean": -0.40, "twist": 0.0, "yaw": -0.30, "head": -0.70, "LA": Vector3(-0.55, -0.62, 0.55), "LF": Vector3(-0.72, -0.55, 0.42), "LH": Vector3(-0.7, -0.6, 0.3), "RA": Vector3(-0.55, -0.62, 0.55), "RF": Vector3(-0.72, -0.55, 0.42), "RH": Vector3(-0.7, -0.6, 0.3), "LK": Vector3(-0.34, 0.24, 0.13), "RK": Vector3(-0.16, 0.20, 0.13)}],
		[0.46, null]],

	"DEAD WEIGHT": [[0.0, null],
		[0.12, m([SPREAD, {"hip": Vector2(0, -0.10), "lean": 0.35, "roll": 0.0, "twist": 0.0, "yaw": -0.40, "head": 0.30, "LK": Vector3(0.10, 0.60, 0.13), "RK": Vector3(0.14, 0.64, 0.13)}])],
		[0.19, m([SEATED, FOLDED, {"LK": Vector3(0.62, 0.42, 0.14), "RK": Vector3(0.68, 0.50, 0.14)}])],
		[0.66, m([SEATED, FOLDED, {"LK": Vector3(0.62, 0.42, 0.14), "RK": Vector3(0.68, 0.50, 0.14)}])]],
	# He lands sitting, then stands.
	"Sit": [[0.0, m([SEATED, FOLDED, {"LK": Vector3(0.58, 0.24, 0.16), "RK": Vector3(0.64, 0.27, 0.16)}])],
		[0.12, m([SEATED, FOLDED, {"LK": Vector3(0.58, 0.22, 0.16), "RK": Vector3(0.64, 0.25, 0.16)}])],
		[0.36, null]],
	# ---- specials ----
	"Haymaker (wind-up)": [[0.0, null],
		[0.16, WOUND],
		[0.90, m([WOUND, {"hip": Vector2(-0.20, -0.20), "lean": -0.14, "twist": -1.10, "RA": Vector3(-0.90, -0.22, 0.38), "RF": Vector3(-0.40, 0.88, 0.25)}])],
		[9.0, m([WOUND, {"hip": Vector2(-0.20, -0.20), "lean": -0.14, "twist": -1.10, "RA": Vector3(-0.90, -0.22, 0.38), "RF": Vector3(-0.40, 0.88, 0.25)}])]],
	"Haymaker": [[0.0, WOUND],
		[0.06, m([WOUND, {"hip": Vector2(0.04, -0.10), "lean": 0.10, "twist": 0.10, "yaw": -0.40, "RA": Vector3(0.20, 0.90, 0.38), "RF": Vector3(0.70, 0.70, 0.05), "RH": Vector3(0.9, 0.3, 0), "LA": Vector3(0.30, -0.70, 0.60), "LF": Vector3(0.40, 0.30, 0.50)}])],
		[0.11, m([LUNGE, L_BACK, {"hip": Vector2(0.26, -0.17), "lean": 0.46, "twist": 0.95, "yaw": -0.15, "head": 0.05, "RA": Vector3(0.95, -0.02, 0.10), "RF": Vector3(0.97, -0.20, -0.10), "RH": Vector3(0.9, -0.4, 0)}])],
		[0.19, m([LUNGE, L_BACK, {"hip": Vector2(0.27, -0.18), "lean": 0.56, "twist": 1.10, "yaw": -0.12, "head": 0.05, "RA": Vector3(0.80, -0.52, -0.15), "RF": Vector3(0.55, -0.80, -0.25), "RH": Vector3(0.4, -0.9, 0)}])],
		[0.34, m([LUNGE, L_BACK, {"hip": Vector2(0.25, -0.18), "lean": 0.56, "twist": 1.05, "yaw": -0.14, "head": 0.05, "RA": Vector3(0.72, -0.62, -0.18), "RF": Vector3(0.45, -0.86, -0.25), "RH": Vector3(0.4, -0.9, 0)}])],
		[0.58, null]],
	"Shoulder Check": [[0.0, null],
		[0.05, {"hip": Vector2(0.08, -0.16), "lean": 0.50, "twist": -0.85, "yaw": -0.30, "head": 0.30, "LA": Vector3(0.45, -0.55, 0.30), "LF": Vector3(0.25, 0.70, -0.66), "LH": Vector3(0, 0.6, -0.8), "LK": Vector3(-0.46, 0.28, 0.14), "RK": Vector3(0.30, G, 0.15)}],
		[0.27, {"hip": Vector2(0.12, -0.16), "lean": 0.54, "twist": -0.92, "yaw": -0.30, "head": 0.30, "LA": Vector3(0.45, -0.55, 0.30), "LF": Vector3(0.25, 0.70, -0.66), "LH": Vector3(0, 0.6, -0.8), "LK": Vector3(-0.42, 0.22, 0.14), "RK": Vector3(0.34, G, 0.15)}],
		[0.38, m([LUNGE, {"hip": Vector2(0.04, -0.14), "lean": 0.25, "twist": -0.45, "yaw": -0.35, "head": 0.0}])],
		[0.54, null]],
	"Rising Knee": [[0.0, null],
		[0.05, {"hip": Vector2(0, -0.20), "lean": 0.30, "twist": 0.0, "yaw": -0.35, "LA": Vector3(0.60, 0.50, 0.40), "LF": Vector3(0.70, 0.60, -0.10), "LH": Vector3(0.7, 0.3, -0.3), "RA": Vector3(0.60, 0.50, 0.40), "RF": Vector3(0.70, 0.60, -0.10), "RH": Vector3(0.7, 0.3, -0.3)}],
		[0.12, {"hip": Vector2(0, 0), "lean": 0.12, "roll": -0.12, "twist": 0.30, "yaw": -0.30, "head": 0.10, "LA": Vector3(0.50, -0.62, 0.30), "LF": Vector3(0.74, -0.25, -0.30), "LH": Vector3(0.7, -0.5, -0.3), "RA": Vector3(0.50, -0.62, 0.30), "RF": Vector3(0.74, -0.25, -0.30), "RH": Vector3(0.7, -0.5, -0.3), "LK": Vector3(-0.16, 0.10, 0.12), "RK": Vector3(0.20, 0.64, 0.10)}],
		[0.46, {"hip": Vector2(0, 0), "lean": 0.12, "roll": -0.12, "twist": 0.30, "yaw": -0.30, "head": 0.10, "LA": Vector3(0.50, -0.62, 0.30), "LF": Vector3(0.74, -0.25, -0.30), "LH": Vector3(0.7, -0.5, -0.3), "RA": Vector3(0.50, -0.62, 0.30), "RF": Vector3(0.74, -0.25, -0.30), "RH": Vector3(0.7, -0.5, -0.3), "LK": Vector3(-0.16, 0.10, 0.12), "RK": Vector3(0.20, 0.64, 0.10)}],
		[0.64, null]],
	"Brace": [[0.0, null],
		[0.05, BRACED],
		[0.50, m([BRACED, {"hip": Vector2(-0.03, -0.19)}])],
		[0.64, null]],
	}
