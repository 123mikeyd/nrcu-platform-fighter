extends RefCounted
# Nous Girl's stance and moves. Same pose vocabulary as quark/poses.gd:
# (forward, up, outward) for arms and hands, ankles from the ground point under her.
const G := 0.148   # planted ankle
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# One hand near the headphones, weight on the back hip, always bobbing.
const STAND := {
	"hip": Vector2(-0.01, -0.025), "lean": 0.03, "twist": 0.20, "yaw": -0.50, "roll": 0.0, "head": 0.03,
	"LA": Vector3(-0.06, -0.95, 0.28), "LF": Vector3(0.42, -0.88, 0.02), "LH": Vector3(0.45, -0.88, 0.0),
	"RA": Vector3(-0.05, -0.92, 0.38), "RF": Vector3(0.72, 0.42, -0.08), "RH": Vector3(0.6, 0.7, 0),
	"LK": Vector3(-0.12, G, 0.11), "RK": Vector3(0.13, G, 0.10)}
const RUN := {
	"hip": Vector2(0.04, -0.07), "lean": 0.30, "twist": 0.0, "yaw": -0.22, "head": -0.18,
	"LA": Vector3(-0.40, -0.86, 0.32), "LF": Vector3(0.62, -0.10, 0.05), "LH": Vector3(0.8, 0.1, 0),
	"RA": Vector3(-0.40, -0.86, 0.32), "RF": Vector3(0.62, -0.10, 0.05), "RH": Vector3(0.8, 0.1, 0)}
# Down low on the balls of her feet, still listening.
const CROUCH := {
	"hip": Vector2(-0.11, -0.47), "lean": 0.62, "twist": 0.16, "yaw": -0.52, "head": 0.16,
	"LA": Vector3(0.62, -0.74, 0.22), "LF": Vector3(0.62, -0.76, -0.16), "LH": Vector3(0.75, -0.62, -0.1),
	"RA": Vector3(0.0, -0.90, 0.40), "RF": Vector3(0.66, 0.62, -0.20), "RH": Vector3(0.5, 0.8, 0),
	"LK": Vector3(0.15, G, 0.12), "RK": Vector3(-0.14, 0.235, 0.11), "LP": 0.0, "RP": 0.62, "GW": 1.0}
const L_GUARD := {"LA": Vector3(0.05, -0.90, 0.40), "LF": Vector3(0.66, 0.62, -0.20), "LH": Vector3(0.5, 0.8, 0)}
const R_GUARD := {"RA": Vector3(0.0, -0.90, 0.40), "RF": Vector3(0.66, 0.62, -0.20), "RH": Vector3(0.5, 0.8, 0)}
const OPEN := {"LA": Vector3(-0.30, -0.35, 0.88), "LF": Vector3(-0.15, 0.10, 0.95), "LH": Vector3(0, 0.3, 0.9),
	"RA": Vector3(-0.25, -0.35, 0.88), "RF": Vector3(-0.05, 0.10, 0.95), "RH": Vector3(0, 0.3, 0.9)}
const PLANT := {"LK": Vector3(-0.04, G, 0.08)}
const STEP := {"LK": Vector3(-0.22, G, 0.12), "RK": Vector3(0.24, G, 0.11)}
const STEP_L := {"LK": Vector3(0.24, G, 0.11), "RK": Vector3(-0.20, G, 0.12)}

static func moves() -> Dictionary:
	return {
	"SNARE": [[0.0, null],
		[0.035, m([STEP_L, R_GUARD, {"hip": Vector2(0, -0.05), "twist": 0.30, "yaw": -0.35, "LA": Vector3(-0.30, -0.80, 0.30), "LF": Vector3(0.80, 0.40, 0)}])],
		[0.08, m([STEP_L, R_GUARD, {"hip": Vector2(0.08, -0.06), "lean": 0.14, "twist": -0.55, "yaw": -0.22, "LA": Vector3(0.96, -0.02, 0.10), "LF": Vector3(1, 0.10, 0), "LH": Vector3(0.6, 0.8, 0)}])],
		[0.15, m([STEP_L, R_GUARD, {"hip": Vector2(0.08, -0.06), "lean": 0.13, "twist": -0.50, "yaw": -0.22, "LA": Vector3(0.95, -0.05, 0.10), "LF": Vector3(1, 0.08, 0), "LH": Vector3(0.6, 0.8, 0)}])],
		[0.30, null]],
	"HI-HAT": [[0.0, null],
		[0.03, m([STEP_L, L_GUARD, {"hip": Vector2(0.05, -0.06), "twist": -0.35, "yaw": -0.25, "RA": Vector3(-0.35, -0.50, 0.70), "RF": Vector3(0.40, 0.60, 0.40)}])],
		[0.08, m([STEP, L_GUARD, {"hip": Vector2(0.11, -0.07), "lean": 0.16, "twist": 0.70, "yaw": -0.22, "RA": Vector3(0.96, 0.04, 0.15), "RF": Vector3(1, 0.12, -0.10), "RH": Vector3(1, 0.1, -0.3)}])],
		[0.15, m([STEP, L_GUARD, {"hip": Vector2(0.11, -0.07), "lean": 0.16, "twist": 0.66, "yaw": -0.22, "RA": Vector3(0.95, 0.0, 0.10), "RF": Vector3(1, 0.06, -0.18), "RH": Vector3(1, 0.1, -0.3)}])],
		[0.30, null]],
	"KICK DRUM": [[0.0, null],
		[0.08, m([PLANT, L_GUARD, R_GUARD, {"hip": Vector2(0.02, -0.03), "lean": -0.05, "twist": 0.15, "yaw": -0.25, "RK": Vector3(0.20, 0.50, 0.08)}])],
		[0.14, m([PLANT, L_GUARD, R_GUARD, {"hip": Vector2(0.14, -0.03), "lean": -0.26, "twist": 0.10, "yaw": -0.15, "RK": Vector3(0.78, 0.86, 0.05)}])],
		[0.25, m([PLANT, L_GUARD, R_GUARD, {"hip": Vector2(0.14, -0.03), "lean": -0.24, "twist": 0.10, "yaw": -0.15, "RK": Vector3(0.76, 0.82, 0.05)}])],
		[0.35, m([STEP, L_GUARD, R_GUARD, {"hip": Vector2(0.06, -0.06), "lean": 0.05, "RK": Vector3(0.30, 0.28, 0.10)}])],
		[0.50, null]],
	"TURNTABLE": [[0.0, null],
		[0.09, m([PLANT, L_GUARD, R_GUARD, {"hip": Vector2(0, -0.07), "lean": 0.05, "twist": -0.70, "yaw": 0.55, "RK": Vector3(-0.30, 0.42, 0.20)}])],
		[0.16, m([PLANT, OPEN, {"hip": Vector2(0.08, -0.03), "lean": -0.20, "twist": 0.10, "yaw": -0.60, "RK": Vector3(0.66, 0.80, 0.34)}])],
		[0.26, m([PLANT, OPEN, {"hip": Vector2(0.10, -0.03), "lean": -0.22, "twist": 0.45, "yaw": -1.15, "RK": Vector3(0.74, 0.76, -0.05)}])],
		[0.37, m([PLANT, L_GUARD, R_GUARD, {"hip": Vector2(0.05, -0.04), "lean": 0.0, "twist": 0.25, "yaw": -0.70, "RK": Vector3(0.40, 0.46, 0.06)}])],
		[0.50, null]],
	"CROWD SURF": [[0.0, null],
		[0.08, {"hip": Vector2(-0.10, -0.44), "lean": -0.55, "twist": 0.0, "yaw": -0.25, "head": 0.35, "LA": Vector3(-0.80, -0.50, 0.30), "LF": Vector3(-0.50, -0.85, 0.10), "LH": Vector3(-0.8, -0.3, 0), "RA": Vector3(-0.30, 0.30, 0.90), "RF": Vector3(-0.20, 0.80, 0.50), "RH": Vector3(0, 1, 0.2), "LK": Vector3(0.18, 0.20, 0.10), "RK": Vector3(0.66, 0.30, 0.07)}],
		[0.34, {"hip": Vector2(-0.10, -0.44), "lean": -0.58, "twist": 0.0, "yaw": -0.25, "head": 0.35, "LA": Vector3(-0.80, -0.50, 0.30), "LF": Vector3(-0.50, -0.85, 0.10), "LH": Vector3(-0.8, -0.3, 0), "RA": Vector3(-0.30, 0.35, 0.90), "RF": Vector3(-0.20, 0.85, 0.45), "RH": Vector3(0, 1, 0.2), "LK": Vector3(0.18, 0.20, 0.10), "RK": Vector3(0.68, 0.30, 0.07)}],
		[0.54, null]],
	"TREBLE KICK": [[0.0, null],
		[0.06, m([PLANT, L_GUARD, R_GUARD, {"hip": Vector2(0, -0.12), "lean": 0.15, "twist": 0.0, "yaw": -0.30, "RK": Vector3(0.14, 0.44, 0.08)}])],
		[0.12, m([PLANT, {"hip": Vector2(0.03, 0.0), "lean": -0.42, "twist": 0.10, "yaw": -0.18, "head": -0.2, "LA": Vector3(-0.50, -0.70, 0.55), "LF": Vector3(-0.30, -0.80, 0.40), "LH": Vector3(-0.3, -0.7, 0.4), "RA": Vector3(-0.60, -0.55, 0.55), "RF": Vector3(-0.50, -0.70, 0.40), "RH": Vector3(-0.4, -0.7, 0.4), "RK": Vector3(0.40, 1.42, 0.05)}])],
		[0.24, m([PLANT, {"hip": Vector2(0.03, 0.0), "lean": -0.40, "twist": 0.10, "yaw": -0.18, "head": -0.2, "LA": Vector3(-0.50, -0.70, 0.55), "LF": Vector3(-0.30, -0.80, 0.40), "RA": Vector3(-0.60, -0.55, 0.55), "RF": Vector3(-0.50, -0.70, 0.40), "RK": Vector3(0.34, 1.46, 0.05)}])],
		[0.35, m([PLANT, L_GUARD, R_GUARD, {"hip": Vector2(0.02, -0.03), "lean": -0.05, "yaw": -0.30, "RK": Vector3(0.36, 0.60, 0.08)}])],
		[0.46, null]],
	# One palm down, one hand on the headphones, one leg all the way round.
	"BREAKBEAT": [[0.0, null],
		[0.055, {"hip": Vector2(0.0, -0.53), "lean": -0.55, "twist": -0.25, "head": 0.55, "LA": Vector3(-0.50, -0.84, 0.22), "LF": Vector3(-0.14, -0.99, 0.0), "LH": Vector3(-0.75, -0.65, 0.1), "LK": Vector3(0.16, G, 0.13), "LP": 0.0, "RK": Vector3(0.36, 0.20, 0.10), "RP": -0.25, "GW": 1.0, "yaw": 0.75}],
		[0.11, {"hip": Vector2(0.0, -0.53), "lean": -1.12, "twist": -0.25, "head": 0.55, "LA": Vector3(-0.50, -0.84, 0.22), "LF": Vector3(-0.14, -0.99, 0.0), "LH": Vector3(-0.75, -0.65, 0.1), "LK": Vector3(0.16, G, 0.13), "LP": 0.0, "RK": Vector3(0.66, 0.175, 0.06), "RP": -0.25, "GW": 1.0, "yaw": -0.45}],
		[0.22, {"hip": Vector2(0.0, -0.53), "lean": -1.12, "twist": -0.25, "head": 0.55, "LA": Vector3(-0.50, -0.84, 0.22), "LF": Vector3(-0.14, -0.99, 0.0), "LH": Vector3(-0.75, -0.65, 0.1), "LK": Vector3(0.16, G, 0.13), "LP": 0.0, "RK": Vector3(0.66, 0.175, 0.06), "RP": -0.25, "GW": 1.0, "yaw": -3.60}],
		[0.33, {"hip": Vector2(0.0, -0.53), "lean": -1.12, "twist": -0.25, "head": 0.55, "LA": Vector3(-0.50, -0.84, 0.22), "LF": Vector3(-0.14, -0.99, 0.0), "LH": Vector3(-0.75, -0.65, 0.1), "LK": Vector3(0.16, G, 0.13), "LP": 0.0, "RK": Vector3(0.66, 0.175, 0.06), "RP": -0.25, "GW": 1.0, "yaw": -6.45}],
		[0.41, {"hip": Vector2(0.0, -0.53), "lean": -0.30, "twist": -0.25, "head": 0.55, "LA": Vector3(-0.50, -0.84, 0.22), "LF": Vector3(-0.14, -0.99, 0.0), "LH": Vector3(-0.75, -0.65, 0.1), "LK": Vector3(0.16, G, 0.13), "LP": 0.0, "RK": Vector3(0.24, 0.20, 0.10), "RP": -0.25, "GW": 1.0, "yaw": -6.80}],
		[0.50, {"yaw": -6.80}]],
	"FEEDBACK": [[0.0, null],
		[0.07, m([OPEN, {"hip": Vector2(0, 0), "lean": 0.05, "twist": 0.0, "yaw": 0.9, "LK": Vector3(-0.38, 0.52, 0.14), "RK": Vector3(0.40, 0.52, 0.14)}])],
		[0.20, m([OPEN, {"hip": Vector2(0, 0), "lean": 0.05, "twist": 0.0, "yaw": -1.6, "LK": Vector3(0.36, 0.46, 0.14), "RK": Vector3(-0.36, 0.46, 0.14)}])],
		[0.33, m([OPEN, {"hip": Vector2(0, 0), "lean": 0.0, "twist": 0.0, "yaw": -3.8, "LK": Vector3(-0.44, 0.56, 0.16), "RK": Vector3(0.46, 0.56, 0.16)}])],
		[0.48, m([{"yaw": -6.78, "hip": Vector2(0, 0)}])]],
	"SIDE B": [[0.0, null],
		[0.07, m([L_GUARD, R_GUARD, {"lean": 0.10, "twist": 0.10, "yaw": -0.45, "LK": Vector3(-0.10, 0.44, 0.10), "RK": Vector3(0.16, 0.56, 0.10)}])],
		[0.12, m([OPEN, {"lean": -0.40, "twist": 0.0, "yaw": -0.75, "head": 0.15, "LK": Vector3(-0.02, 0.46, 0.08), "RK": Vector3(0.80, 0.82, 0.06)}])],
		[0.23, m([OPEN, {"lean": -0.38, "twist": 0.0, "yaw": -0.75, "head": 0.15, "LK": Vector3(-0.02, 0.46, 0.08), "RK": Vector3(0.79, 0.78, 0.06)}])],
		[0.42, null]],
	"REWIND": [[0.0, null],
		[0.07, m([L_GUARD, R_GUARD, {"lean": 0.25, "twist": 0.10, "yaw": -0.10, "LK": Vector3(0.05, 0.54, 0.08), "RK": Vector3(0.12, 0.46, 0.10)}])],
		[0.125, m([L_GUARD, R_GUARD, {"lean": 0.75, "twist": 0.10, "yaw": -0.05, "head": -0.4, "LK": Vector3(-0.78, 0.82, 0.06), "RK": Vector3(0.12, 0.42, 0.10)}])],
		[0.23, m([L_GUARD, R_GUARD, {"lean": 0.72, "twist": 0.10, "yaw": -0.05, "head": -0.4, "LK": Vector3(-0.77, 0.79, 0.06), "RK": Vector3(0.12, 0.42, 0.10)}])],
		[0.44, null]],
	"HIGH NOTE": [[0.0, null],
		[0.07, m([L_GUARD, R_GUARD, {"lean": 0.30, "twist": 0.0, "yaw": -0.25, "LK": Vector3(0.02, 0.46, 0.10), "RK": Vector3(0.18, 0.60, 0.08)}])],
		[0.125, m([OPEN, {"lean": -0.75, "twist": 0.0, "yaw": -0.15, "head": -0.1, "LK": Vector3(0.24, 0.50, 0.10), "RK": Vector3(0.20, 1.52, 0.05)}])],
		[0.24, m([OPEN, {"lean": -0.75, "twist": 0.0, "yaw": -0.15, "head": -0.1, "LK": Vector3(0.24, 0.50, 0.10), "RK": Vector3(0.06, 1.54, 0.05)}])],
		[0.34, m([L_GUARD, R_GUARD, {"lean": -0.15, "twist": 0.0, "yaw": -0.30, "LK": Vector3(0.10, 0.40, 0.10), "RK": Vector3(0.40, 0.66, 0.08)}])],
		[0.44, null]],
	"BASS STOMP": [[0.0, null],
		[0.11, m([OPEN, {"lean": 0.25, "twist": 0.0, "yaw": -0.35, "head": 0.3, "LK": Vector3(0.04, 0.58, 0.10), "RK": Vector3(0.12, 0.62, 0.10)}])],
		[0.17, {"lean": 0.05, "twist": 0.0, "yaw": -0.35, "head": 0.4, "LA": Vector3(-0.15, 0.70, 0.70), "LF": Vector3(0, 0.95, 0.20), "LH": Vector3(0, 1, 0), "RA": Vector3(-0.10, 0.70, 0.70), "RF": Vector3(0, 0.95, 0.20), "RH": Vector3(0, 1, 0), "LK": Vector3(0.0, 0.44, 0.10), "RK": Vector3(0.05, 0.12, 0.05)}],
		[0.62, {"lean": 0.05, "twist": 0.0, "yaw": -0.35, "head": 0.4, "LA": Vector3(-0.15, 0.70, 0.70), "LF": Vector3(0, 0.95, 0.20), "LH": Vector3(0, 1, 0), "RA": Vector3(-0.10, 0.70, 0.70), "RF": Vector3(0, 0.95, 0.20), "RH": Vector3(0, 1, 0), "LK": Vector3(0.0, 0.44, 0.10), "RK": Vector3(0.05, 0.12, 0.05)}]],
	# specials
	"Bass Note": [[0.0, null],
		[0.07, {"hip": Vector2(-0.05, -0.06), "lean": -0.05, "twist": 0.35, "yaw": -0.40, "LA": Vector3(0.10, -0.60, 0.75), "LF": Vector3(0.15, 0.95, -0.50), "LH": Vector3(0, 0.8, -0.5), "RA": Vector3(-0.50, -0.65, 0.40), "RF": Vector3(0.60, 0.40, -0.10), "RH": Vector3(0.4, 0.9, 0)}],
		[0.13, m([STEP, {"hip": Vector2(0.08, -0.06), "lean": 0.14, "twist": 0.45, "yaw": -0.25, "LA": Vector3(0.10, -0.60, 0.75), "LF": Vector3(0.15, 0.95, -0.50), "LH": Vector3(0, 0.8, -0.5), "RA": Vector3(1.0, -0.04, 0.05), "RF": Vector3(1, 0.06, 0), "RH": Vector3(0.3, 1, 0)}])],
		[0.24, m([STEP, {"hip": Vector2(0.07, -0.06), "lean": 0.12, "twist": 0.42, "yaw": -0.25, "LA": Vector3(0.10, -0.60, 0.75), "LF": Vector3(0.15, 0.95, -0.50), "LH": Vector3(0, 0.8, -0.5), "RA": Vector3(0.98, -0.08, 0.05), "RF": Vector3(1, 0.04, 0), "RH": Vector3(0.3, 1, 0)}])],
		[0.40, null]],
	"Beat Step": [[0.0, null],
		[0.04, {"hip": Vector2(0.05, -0.12), "lean": 0.45, "twist": -0.30, "yaw": -0.15, "head": -0.3, "LA": Vector3(0.80, -0.30, 0.30), "LF": Vector3(0.70, 0.70, -0.30), "RA": Vector3(-0.80, -0.40, 0.30), "RF": Vector3(-0.90, -0.10, 0.10), "RH": Vector3(-1, 0, 0), "LK": Vector3(0.34, 0.28, 0.08), "RK": Vector3(-0.46, 0.34, 0.10)}],
		[0.22, {"hip": Vector2(0.08, -0.12), "lean": 0.40, "twist": -0.55, "yaw": -0.10, "head": -0.3, "LA": Vector3(0.95, -0.05, 0.12), "LF": Vector3(0.80, 0.55, -0.40), "RA": Vector3(-0.80, -0.40, 0.30), "RF": Vector3(-0.90, -0.10, 0.10), "RH": Vector3(-1, 0, 0), "LK": Vector3(0.36, 0.20, 0.08), "RK": Vector3(-0.42, 0.28, 0.10)}],
		[0.36, null]],
	"Volume Up": [[0.0, null],
		[0.05, {"hip": Vector2(0, -0.16), "lean": 0.30, "twist": 0.0, "yaw": -0.35, "RA": Vector3(0.10, -0.95, 0.20), "RF": Vector3(0.50, -0.80, 0), "LA": Vector3(0.10, -0.60, 0.75), "LF": Vector3(0.15, 0.95, -0.50)}],
		[0.12, {"lean": -0.08, "twist": 0.45, "yaw": -0.30, "head": -0.35, "RA": Vector3(0.12, 1.0, 0.08), "RF": Vector3(0.05, 1.0, 0), "RH": Vector3(0, 1, 0), "LA": Vector3(0.10, -0.60, 0.75), "LF": Vector3(0.15, 0.95, -0.50), "LH": Vector3(0, 0.8, -0.5), "LK": Vector3(-0.10, 0.16, 0.08), "RK": Vector3(0.14, 0.44, 0.09)}],
		[0.45, {"lean": -0.08, "twist": 0.45, "yaw": -0.30, "head": -0.35, "RA": Vector3(0.12, 1.0, 0.08), "RF": Vector3(0.05, 1.0, 0), "RH": Vector3(0, 1, 0), "LA": Vector3(0.10, -0.60, 0.75), "LF": Vector3(0.15, 0.95, -0.50), "LH": Vector3(0, 0.8, -0.5), "LK": Vector3(-0.10, 0.16, 0.08), "RK": Vector3(0.14, 0.44, 0.09)}],
		[0.62, null]],
	"Drop the Beat": [[0.0, null],
		[0.14, {"hip": Vector2(0, 0.0), "lean": -0.20, "twist": 0.0, "yaw": -0.40, "head": -0.35, "LA": Vector3(0.05, 0.90, 0.45), "LF": Vector3(0.05, 1.0, -0.1), "LH": Vector3(0, 1, 0), "RA": Vector3(0.10, 0.90, 0.45), "RF": Vector3(0.05, 1.0, -0.1), "RH": Vector3(0, 1, 0), "LK": Vector3(-0.10, 0.20, 0.12), "RK": Vector3(0.12, 0.20, 0.12), "LP": 0.45, "RP": 0.45, "GW": 1.0}],
		[0.24, {"hip": Vector2(-0.12, -0.42), "lean": 1.30, "twist": 0.0, "yaw": -0.42, "head": -0.45, "LA": Vector3(0.46, -0.86, 0.22), "LF": Vector3(0.30, -0.95, 0.0), "LH": Vector3(0.9, -0.4, 0), "RA": Vector3(0.50, -0.84, 0.22), "RF": Vector3(0.32, -0.95, 0.0), "RH": Vector3(0.9, -0.4, 0), "LK": Vector3(-0.10, 0.18, 0.17), "RK": Vector3(0.10, 0.18, 0.17), "LP": 0.30, "RP": 0.30, "GW": 1.0}],
		[0.38, {"hip": Vector2(-0.12, -0.41), "lean": 1.25, "twist": 0.0, "yaw": -0.42, "head": -0.40, "LA": Vector3(0.44, -0.87, 0.22), "LF": Vector3(0.30, -0.95, 0.0), "LH": Vector3(0.9, -0.4, 0), "RA": Vector3(0.48, -0.85, 0.22), "RF": Vector3(0.32, -0.95, 0.0), "RH": Vector3(0.9, -0.4, 0), "LK": Vector3(-0.10, 0.18, 0.17), "RK": Vector3(0.10, 0.18, 0.17), "LP": 0.30, "RP": 0.30, "GW": 1.0}],
		[0.58, null]],
	}
