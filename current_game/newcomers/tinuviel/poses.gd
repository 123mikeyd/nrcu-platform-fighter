extends RefCounted
# Tinuviel's stance and moves. Same pose vocabulary as quark/poses.gd: (forward, up, outward)
# for arms and hands, ankles from the ground point under her. Two keys are her own (body.gd):
#   palm  her right palm turned up to carry the star      hair  (lift, swing, growth)
# Nothing here kicks. The gown reaches the floor, so she turns, reaches, kneels and glides.
const G := 0.148   # planted ankle
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# The star rides over her open right hand, the hand nearest the camera.
const CARRY := {"RA": Vector3(0.16, -0.93, 0.26), "RF": Vector3(0.84, 0.34, 0.16), "RH": Vector3(0.90, 0.25, 0.10), "palm": 1.0}
const STAND := {
	"hip": Vector2(-0.01, -0.015), "lean": 0.02, "twist": 0.14, "yaw": -0.50, "roll": 0.0, "head": 0.02,
	"LA": Vector3(-0.16, -0.90, 0.40), "LF": Vector3(-0.02, -0.90, 0.44), "LH": Vector3(0.1, -0.8, 0.5),
	"RA": Vector3(0.16, -0.93, 0.26), "RF": Vector3(0.84, 0.34, 0.16), "RH": Vector3(0.90, 0.25, 0.10),
	"LK": Vector3(-0.10, G, 0.085), "RK": Vector3(0.10, G, 0.085), "palm": 1.0, "hair": Vector3.ZERO}
# In the air she hangs like a dancer at the top of a leap: feet together, toes pointed.
const RISE := {
	"hip": Vector2(0, 0), "lean": 0.06, "twist": 0.10, "yaw": -0.42, "head": -0.14,
	"LA": Vector3(-0.30, -0.66, 0.68), "LF": Vector3(-0.30, -0.52, 0.80), "LH": Vector3(-0.2, -0.3, 0.9),
	"RA": Vector3(0.20, -0.86, 0.40), "RF": Vector3(0.74, 0.56, 0.22), "RH": Vector3(0.8, 0.5, 0.1),
	"LK": Vector3(-0.12, 0.24, 0.06), "RK": Vector3(0.05, 0.33, 0.06), "LP": 0.95, "RP": 0.95, "GW": 1.0, "palm": 1.0, "hair": Vector3.ZERO}
const FALL := {
	"hip": Vector2(0, 0), "lean": -0.02, "twist": 0.10, "yaw": -0.42, "head": 0.10,
	"LA": Vector3(-0.20, -0.22, 0.95), "LF": Vector3(-0.12, 0.16, 0.98), "LH": Vector3(0, 0.4, 0.9),
	"RA": Vector3(0.22, -0.70, 0.62), "RF": Vector3(0.66, 0.60, 0.40), "RH": Vector3(0.7, 0.6, 0.2),
	"LK": Vector3(-0.05, 0.20, 0.06), "RK": Vector3(0.07, 0.27, 0.06), "LP": 0.95, "RP": 0.95, "GW": 1.0, "palm": 1.0, "hair": Vector3.ZERO}
const HURT := {"palm": 0.0}
# Launched, she does not tuck: knees to chest would drag her legs out through the front of the gown.
# She turns over laid out, like a dancer in a back walkover: arched, arms trailing, feet together
# and pointed, the gown streaming after her.
const TUMBLE := {
	"hip": Vector2(0, 0), "lean": -0.34, "twist": 0.0, "yaw": -0.34, "head": -0.28,
	"LA": Vector3(-0.34, 0.60, 0.72), "LF": Vector3(-0.50, 0.66, 0.56), "LH": Vector3(-0.5, 0.7, 0.5),
	"RA": Vector3(0.30, 0.62, 0.72), "RF": Vector3(0.46, 0.70, 0.54), "RH": Vector3(0.5, 0.7, 0.5),
	"LK": Vector3(0.10, 0.25, 0.06), "RK": Vector3(0.19, 0.31, 0.06), "LP": 0.95, "RP": 0.95, "GW": 1.0, "palm": 0.0, "hair": Vector3.ZERO}
# The mid-air jump: her knees lift the front of the gown a little, then she springs straight, the star held high.
const HOP_UP := {
	"hip": Vector2(0, 0), "lean": 0.24, "twist": 0.0, "yaw": -0.40, "head": 0.08,
	"LA": Vector3(-0.30, -0.90, 0.32), "LF": Vector3(-0.22, -0.94, 0.26), "LH": Vector3(-0.1, -1, 0.2),
	"LK": Vector3(0.08, 0.42, 0.07), "RK": Vector3(0.14, 0.47, 0.07), "LP": 0.95, "RP": 0.95, "GW": 1.0}
const LAND := {"hip": Vector2(-0.02, -0.15), "lean": 0.12, "twist": 0.10, "head": -0.05, "LK": Vector3(-0.11, G, 0.09), "RK": Vector3(0.12, G, 0.09)}
# She kneels on both knees, sitting back on her heels in the pooled gown, the star held low before her.
const CROUCH := {
	"hip": Vector2(-0.13, -0.42), "lean": 0.50, "twist": 0.10, "yaw": -0.50, "head": 0.12,
	"LA": Vector3(-0.30, -0.72, 0.62), "LF": Vector3(-0.10, -0.80, 0.60), "LH": Vector3(0, -0.6, 0.8),
	"RA": Vector3(0.34, -0.90, 0.26), "RF": Vector3(0.92, 0.10, 0.12), "RH": Vector3(0.95, 0.15, 0.1),
	"LK": Vector3(-0.11, 0.19, 0.07), "RK": Vector3(-0.105, 0.195, 0.07), "LP": 1.2, "RP": 1.2, "GW": 1.0, "palm": 1.0, "hair": Vector3(-0.10, 0, 0)}

const L_WING := {"LA": Vector3(-0.42, -0.66, 0.62), "LF": Vector3(-0.52, -0.42, 0.74), "LH": Vector3(-0.4, -0.2, 0.9)}
const L_HEART := {"LA": Vector3(0.20, -0.88, 0.30), "LF": Vector3(0.30, 0.62, -0.72), "LH": Vector3(0, 0.5, -0.8)}
const OPEN := {"LA": Vector3(-0.10, -0.12, 0.98), "LF": Vector3(0.0, 0.10, 0.99), "LH": Vector3(0, 0.3, 0.95),
	"RA": Vector3(-0.06, -0.12, 0.98), "RF": Vector3(0.04, 0.10, 0.99), "RH": Vector3(0, 0.3, 0.95), "palm": 0.0}
const STEP := {"LK": Vector3(-0.19, G, 0.09), "RK": Vector3(0.22, G, 0.09)}
const STEP_L := {"LK": Vector3(0.20, G, 0.09), "RK": Vector3(-0.18, G, 0.09)}
const TOES := {"LK": Vector3(-0.05, 0.215, 0.06), "RK": Vector3(0.07, 0.215, 0.06), "LP": 0.85, "RP": 0.85, "GW": 1.0}
# Turning on the ball of the left foot, the right foot tucked at the ankle.
const PIVOT := {"LK": Vector3(0.0, 0.205, 0.02), "RK": Vector3(0.05, 0.30, 0.07), "LP": 0.85, "RP": 0.95, "GW": 1.0}
const TOGETHER := {"LK": Vector3(-0.10, 0.22, 0.06), "RK": Vector3(0.04, 0.30, 0.06), "LP": 0.95, "RP": 0.95, "GW": 1.0}
const KNEEL := {"hip": Vector2(-0.13, -0.42), "LK": Vector3(-0.11, 0.19, 0.07), "RK": Vector3(-0.105, 0.195, 0.07), "LP": 1.2, "RP": 1.2, "GW": 1.0}
const TURN := -6.783   # one full turn from her standing yaw

static func moves() -> Dictionary:
	return {
	# A flick of the left fingers throws a glint of starlight.
	"GLINT": [[0.0, null],
		[0.035, m([CARRY, {"hip": Vector2(0, -0.02), "twist": 0.26, "yaw": -0.40, "LA": Vector3(-0.10, -0.70, 0.55), "LF": Vector3(0.55, 0.62, 0.20), "LH": Vector3(0.3, 0.9, 0)}])],
		[0.08, m([STEP_L, CARRY, {"hip": Vector2(0.07, -0.03), "lean": 0.10, "twist": -0.52, "yaw": -0.26, "LA": Vector3(0.95, 0.06, 0.14), "LF": Vector3(1.0, 0.14, 0.0), "LH": Vector3(0.7, 0.7, 0)}])],
		[0.15, m([STEP_L, CARRY, {"hip": Vector2(0.07, -0.03), "lean": 0.09, "twist": -0.48, "yaw": -0.26, "LA": Vector3(0.94, 0.03, 0.14), "LF": Vector3(1.0, 0.10, 0.0), "LH": Vector3(0.7, 0.7, 0)}])],
		[0.28, null]],
	# She offers the star itself at arm's length.
	"GLEAM": [[0.0, null],
		[0.03, m([STEP_L, L_WING, {"hip": Vector2(0.04, -0.03), "twist": -0.30, "yaw": -0.30, "RA": Vector3(-0.20, -0.80, 0.50), "RF": Vector3(0.70, 0.50, 0.20), "RH": Vector3(0.8, 0.5, 0), "palm": 1.0}])],
		[0.08, m([STEP, L_WING, {"hip": Vector2(0.10, -0.04), "lean": 0.12, "twist": 0.66, "yaw": -0.24, "RA": Vector3(0.96, 0.08, 0.12), "RF": Vector3(1.0, 0.16, -0.04), "RH": Vector3(0.9, 0.4, 0), "palm": 1.0}])],
		[0.15, m([STEP, L_WING, {"hip": Vector2(0.10, -0.04), "lean": 0.11, "twist": 0.62, "yaw": -0.24, "RA": Vector3(0.95, 0.05, 0.12), "RF": Vector3(1.0, 0.12, -0.04), "RH": Vector3(0.9, 0.4, 0), "palm": 1.0}])],
		[0.30, null]],
	# One full turn on the ball of her foot: sleeves, hair and gown fly out around her.
	"PIROUETTE": [[0.0, null],
		[0.07, m([PIVOT, {"hip": Vector2(0, -0.05), "lean": 0.04, "twist": -0.35, "yaw": 0.25, "LA": Vector3(0.30, -0.80, 0.40), "LF": Vector3(0.60, 0.20, -0.50), "RA": Vector3(0.30, -0.80, 0.40), "RF": Vector3(0.60, 0.20, -0.50), "palm": 0.0}])],
		[0.15, m([PIVOT, OPEN, {"hip": Vector2(0, 0.045), "lean": -0.04, "twist": 0.0, "yaw": -1.70, "head": -0.10, "hair": Vector3(0.25, 0, 0), "palm": 1.0}])],
		[0.25, m([PIVOT, OPEN, {"hip": Vector2(0, 0.05), "lean": -0.04, "twist": 0.0, "yaw": -4.10, "head": -0.10, "hair": Vector3(0.30, 0, 0), "palm": 1.0}])],
		[0.36, m([PIVOT, CARRY, L_WING, {"hip": Vector2(0, 0.02), "lean": 0.0, "twist": 0.10, "yaw": -6.30, "hair": Vector3(0.15, 0, 0)}])],
		[0.52, {"yaw": TURN}]],
	# Her arm sweeps from her hip to the sky and the star draws a crescent moon.
	"CRESCENT": [[0.0, null],
		[0.10, m([STEP_L, L_WING, {"hip": Vector2(-0.04, -0.06), "lean": 0.14, "twist": -0.55, "yaw": -0.44, "RA": Vector3(-0.40, -0.86, 0.30), "RF": Vector3(-0.10, -0.96, 0.25), "RH": Vector3(0.2, -0.9, 0.2), "palm": 0.0}])],
		[0.165, m([STEP, L_WING, {"hip": Vector2(0.06, -0.04), "lean": 0.10, "twist": 0.20, "yaw": -0.30, "RA": Vector3(0.78, -0.56, 0.24), "RF": Vector3(0.95, -0.25, 0.10), "RH": Vector3(1, 0, 0), "palm": 0.0}])],
		[0.24, m([STEP, L_WING, {"hip": Vector2(0.11, -0.02), "lean": -0.06, "twist": 0.78, "yaw": -0.22, "head": -0.18, "RA": Vector3(0.74, 0.64, 0.14), "RF": Vector3(0.50, 0.86, 0.0), "RH": Vector3(0.3, 1, 0), "palm": 0.0}])],
		[0.33, m([STEP, L_WING, {"hip": Vector2(0.10, -0.02), "lean": -0.06, "twist": 0.74, "yaw": -0.24, "head": -0.18, "RA": Vector3(0.60, 0.78, 0.14), "RF": Vector3(0.36, 0.93, 0.0), "RH": Vector3(0.2, 1, 0), "palm": 0.0}])],
		[0.50, null]],
	# Up on her toes, she sets the evening's first star overhead.
	"FIRST STAR": [[0.0, null],
		[0.06, m([L_WING, {"hip": Vector2(0, -0.09), "lean": 0.12, "twist": -0.10, "yaw": -0.40, "RA": Vector3(0.20, -0.95, 0.20), "RF": Vector3(0.70, -0.30, 0.10), "palm": 1.0}])],
		[0.12, m([TOES, L_WING, {"hip": Vector2(0.03, 0.055), "lean": -0.10, "twist": 0.30, "yaw": -0.34, "head": -0.38, "RA": Vector3(0.30, 0.95, 0.08), "RF": Vector3(0.22, 0.97, 0.0), "RH": Vector3(0.2, 1, 0), "palm": 0.0}])],
		[0.24, m([TOES, L_WING, {"hip": Vector2(0.03, 0.06), "lean": -0.10, "twist": 0.30, "yaw": -0.34, "head": -0.38, "RA": Vector3(0.26, 0.96, 0.08), "RF": Vector3(0.18, 0.98, 0.0), "RH": Vector3(0.2, 1, 0), "palm": 0.0}])],
		[0.46, null]],
	# From the curtsey she lays her palm on the earth and niphredil spring up on both sides.
	"NIPHREDIL": [[0.0, null],
		[0.06, m([KNEEL, L_WING, {"lean": 0.40, "twist": 0.10, "head": 0.10, "RA": Vector3(0.30, -0.60, 0.50), "RF": Vector3(0.50, 0.50, 0.30), "palm": 1.0}])],
		[0.12, m([KNEEL, L_WING, {"lean": 1.18, "twist": 0.34, "head": -0.20, "RA": Vector3(0.40, -0.90, 0.10), "RF": Vector3(0.30, -0.95, 0.0), "RH": Vector3(0.95, -0.3, 0), "palm": 0.0}])],
		[0.30, m([KNEEL, L_WING, {"lean": 1.18, "twist": 0.34, "head": -0.20, "RA": Vector3(0.40, -0.90, 0.10), "RF": Vector3(0.30, -0.95, 0.0), "RH": Vector3(0.95, -0.3, 0), "palm": 0.0}])],
		[0.40, m([KNEEL, L_WING, {"lean": 0.50, "twist": 0.12, "head": 0.10, "RA": Vector3(0.34, -0.88, 0.26), "RF": Vector3(0.90, 0.0, 0.12), "palm": 1.0}])],
		[0.50, null]],
	# The nightingale's swoop: she leaves the ground and glides in behind her star.
	"NIGHTINGALE": [[0.0, null],
		[0.08, {"hip": Vector2(0.05, -0.30), "roll": 0.95, "lean": 0.16, "twist": 0.30, "yaw": -0.24, "head": -0.70, "LA": Vector3(-0.86, 0.06, 0.48), "LF": Vector3(-0.92, 0.16, 0.36), "LH": Vector3(-0.9, 0.2, 0.3), "RA": Vector3(0.98, 0.06, 0.10), "RF": Vector3(1.0, 0.04, 0.0), "RH": Vector3(1, 0.1, 0), "LK": Vector3(-0.62, 0.50, 0.06), "RK": Vector3(-0.54, 0.40, 0.06), "LP": 1.0, "RP": 1.0, "GW": 1.0, "palm": 0.0, "hair": Vector3(-0.30, 0, 0)}],
		[0.32, {"hip": Vector2(0.05, -0.30), "roll": 0.92, "lean": 0.16, "twist": 0.30, "yaw": -0.24, "head": -0.70, "LA": Vector3(-0.86, 0.10, 0.48), "LF": Vector3(-0.92, 0.20, 0.36), "LH": Vector3(-0.9, 0.2, 0.3), "RA": Vector3(0.98, 0.04, 0.10), "RF": Vector3(1.0, 0.02, 0.0), "RH": Vector3(1, 0.1, 0), "LK": Vector3(-0.64, 0.52, 0.06), "RK": Vector3(-0.56, 0.42, 0.06), "LP": 1.0, "RP": 1.0, "GW": 1.0, "palm": 0.0, "hair": Vector3(-0.30, 0, 0)}],
		[0.54, null]],
	# aerials
	"STARWHEEL": [[0.0, null],
		[0.07, m([TOGETHER, OPEN, {"hip": Vector2(0, 0), "lean": 0.04, "twist": 0.0, "yaw": 0.90}])],
		[0.20, m([TOGETHER, OPEN, {"hip": Vector2(0, 0), "lean": 0.04, "twist": 0.0, "yaw": -1.70, "hair": Vector3(0.2, 0, 0)}])],
		[0.33, m([TOGETHER, OPEN, {"hip": Vector2(0, 0), "lean": 0.0, "twist": 0.0, "yaw": -4.00, "hair": Vector3(0.2, 0, 0)}])],
		[0.48, m([TOGETHER, {"yaw": TURN, "hip": Vector2(0, 0)}])]],
	"COMET": [[0.0, null],
		[0.07, m([TOGETHER, {"lean": 0.10, "twist": 0.0, "yaw": -0.40, "LA": Vector3(0.10, -0.80, 0.45), "LF": Vector3(0.50, 0.50, -0.20), "RA": Vector3(0.10, -0.80, 0.45), "RF": Vector3(0.50, 0.50, -0.20), "palm": 0.0}])],
		[0.12, {"roll": 0.40, "lean": 0.22, "twist": 0.0, "yaw": -0.30, "head": -0.40, "LA": Vector3(0.95, 0.04, 0.10), "LF": Vector3(1.0, 0.06, -0.10), "LH": Vector3(0.8, 0.5, 0), "RA": Vector3(0.95, 0.10, 0.10), "RF": Vector3(1.0, 0.12, -0.10), "RH": Vector3(0.8, 0.5, 0), "LK": Vector3(-0.36, 0.30, 0.06), "RK": Vector3(-0.26, 0.24, 0.06), "LP": 1.0, "RP": 1.0, "GW": 1.0, "palm": 0.0}],
		[0.23, {"roll": 0.38, "lean": 0.22, "twist": 0.0, "yaw": -0.30, "head": -0.40, "LA": Vector3(0.95, 0.02, 0.10), "LF": Vector3(1.0, 0.04, -0.10), "LH": Vector3(0.8, 0.5, 0), "RA": Vector3(0.95, 0.08, 0.10), "RF": Vector3(1.0, 0.10, -0.10), "RH": Vector3(0.8, 0.5, 0), "LK": Vector3(-0.42, 0.31, 0.06), "RK": Vector3(-0.26, 0.23, 0.06), "LP": 1.0, "RP": 1.0, "GW": 1.0, "palm": 0.0}],
		[0.42, null]],
	# A toss of her head and her hair lashes out behind her.
	"TRESSES": [[0.0, null],
		[0.07, m([TOGETHER, CARRY, L_WING, {"lean": 0.34, "twist": 0.0, "yaw": -0.36, "head": 0.40, "hair": Vector3(-0.1, 0, 0)}])],
		[0.125, m([TOGETHER, {"lean": -0.30, "twist": 0.0, "yaw": -0.30, "head": -0.52, "LA": Vector3(0.50, -0.50, 0.66), "LF": Vector3(0.70, 0.10, 0.66), "RA": Vector3(0.50, -0.50, 0.66), "RF": Vector3(0.70, 0.10, 0.66), "palm": 0.0, "hair": Vector3(1.45, 0, 0.9)}])],
		[0.23, m([TOGETHER, {"lean": -0.28, "twist": 0.0, "yaw": -0.30, "head": -0.50, "LA": Vector3(0.50, -0.50, 0.66), "LF": Vector3(0.70, 0.10, 0.66), "RA": Vector3(0.50, -0.50, 0.66), "RF": Vector3(0.70, 0.10, 0.66), "palm": 0.0, "hair": Vector3(1.40, 0, 0.9)}])],
		[0.44, null]],
	# Both hands sweep up and close a crown of stars over her head.
	"CORONA": [[0.0, null],
		[0.07, m([TOGETHER, {"lean": 0.14, "twist": 0.0, "yaw": -0.44, "head": 0.10, "LA": Vector3(0.0, -0.50, 0.86), "LF": Vector3(0.0, -0.20, 0.98), "RA": Vector3(0.0, -0.50, 0.86), "RF": Vector3(0.0, -0.20, 0.98), "palm": 0.0}])],
		[0.125, m([TOGETHER, {"lean": -0.12, "twist": 0.0, "yaw": -0.44, "head": -0.45, "LA": Vector3(0.04, 0.92, 0.36), "LF": Vector3(0.04, 0.98, -0.16), "LH": Vector3(0, 0.9, -0.4), "RA": Vector3(0.06, 0.92, 0.36), "RF": Vector3(0.06, 0.98, -0.16), "RH": Vector3(0, 0.9, -0.4), "palm": 0.0}])],
		[0.24, m([TOGETHER, {"lean": -0.12, "twist": 0.0, "yaw": -0.44, "head": -0.45, "LA": Vector3(0.04, 0.94, 0.32), "LF": Vector3(0.04, 0.98, -0.18), "LH": Vector3(0, 0.9, -0.4), "RA": Vector3(0.06, 0.94, 0.32), "RF": Vector3(0.06, 0.98, -0.18), "RH": Vector3(0, 0.9, -0.4), "palm": 0.0}])],
		[0.44, null]],
	# She folds her arms over the star and drops like one.
	"FALLING STAR": [[0.0, null],
		[0.11, m([TOGETHER, OPEN, {"lean": -0.10, "twist": 0.0, "yaw": -0.40, "head": -0.30}])],
		[0.17, {"lean": 0.10, "twist": 0.0, "yaw": -0.40, "head": 0.34, "LA": Vector3(0.30, -0.80, 0.34), "LF": Vector3(0.36, 0.66, -0.66), "LH": Vector3(0, 0.6, -0.8), "RA": Vector3(0.30, -0.80, 0.34), "RF": Vector3(0.36, 0.66, -0.66), "RH": Vector3(0, 0.6, -0.8), "LK": Vector3(-0.03, 0.20, 0.05), "RK": Vector3(0.04, 0.13, 0.05), "LP": 1.1, "RP": 1.1, "GW": 1.0, "palm": 0.0}],
		[0.62, {"lean": 0.10, "twist": 0.0, "yaw": -0.40, "head": 0.34, "LA": Vector3(0.30, -0.80, 0.34), "LF": Vector3(0.36, 0.66, -0.66), "LH": Vector3(0, 0.6, -0.8), "RA": Vector3(0.30, -0.80, 0.34), "RF": Vector3(0.36, 0.66, -0.66), "RH": Vector3(0, 0.6, -0.8), "LK": Vector3(-0.03, 0.20, 0.05), "RK": Vector3(0.04, 0.13, 0.05), "LP": 1.1, "RP": 1.1, "GW": 1.0, "palm": 0.0}]],
	# specials
	# She lifts the star overhead, lets it go, and points where it should fall.
	"Starfall": [[0.0, null],
		[0.10, m([TOES, L_WING, {"hip": Vector2(0, 0.04), "lean": -0.10, "twist": 0.20, "yaw": -0.42, "head": -0.40, "RA": Vector3(0.10, 0.98, 0.14), "RF": Vector3(0.04, 1.0, 0.0), "RH": Vector3(0, 1, 0), "palm": 0.6}])],
		[0.19, m([TOES, L_WING, {"hip": Vector2(0, 0.05), "lean": -0.12, "twist": 0.24, "yaw": -0.42, "head": -0.42, "RA": Vector3(0.08, 0.99, 0.14), "RF": Vector3(0.02, 1.0, 0.0), "RH": Vector3(0, 1, 0), "palm": 0.6}])],
		[0.27, m([STEP, L_WING, {"hip": Vector2(0.06, -0.03), "lean": 0.12, "twist": 0.62, "yaw": -0.28, "head": 0.05, "RA": Vector3(0.90, -0.36, 0.10), "RF": Vector3(0.94, -0.30, 0.0), "RH": Vector3(1, -0.2, 0), "palm": 0.0}])],
		[0.38, m([STEP, L_WING, {"hip": Vector2(0.06, -0.03), "lean": 0.11, "twist": 0.58, "yaw": -0.28, "head": 0.05, "RA": Vector3(0.90, -0.38, 0.10), "RF": Vector3(0.94, -0.32, 0.0), "RH": Vector3(1, -0.2, 0), "palm": 0.0}])],
		[0.52, null]],
	# She spins and her hair, grown long by her own enchantment, cracks like a whip.
	"Hair Lash": [[0.0, null],
		[0.08, m([PIVOT, CARRY, L_HEART, {"hip": Vector2(0, -0.05), "lean": 0.10, "twist": -0.30, "yaw": 0.10, "head": 0.25, "hair": Vector3(0.0, 0, 0.1)}])],
		[0.16, m([PIVOT, OPEN, {"hip": Vector2(0, 0.03), "lean": 0.10, "twist": 0.0, "yaw": -2.30, "head": 0.10, "hair": Vector3(0.62, 0, 1.3)}])],
		[0.25, m([PIVOT, OPEN, {"hip": Vector2(0, 0.03), "lean": 0.08, "twist": 0.0, "yaw": -3.70, "head": 0.10, "hair": Vector3(0.66, 0, 1.6)}])],
		[0.36, m([PIVOT, CARRY, L_WING, {"hip": Vector2(0, 0.0), "lean": 0.02, "twist": 0.10, "yaw": -5.90, "hair": Vector3(0.25, 0, 0.3)}])],
		[0.52, {"yaw": TURN}]],
	# Arms crossed over her heart, then opening as the moon lifts her.
	"Moonrise": [[0.0, null],
		[0.06, m([TOES, {"hip": Vector2(0, -0.16), "lean": 0.30, "twist": 0.0, "yaw": -0.42, "head": 0.25, "LA": Vector3(0.20, -0.86, 0.30), "LF": Vector3(0.30, 0.60, -0.72), "RA": Vector3(0.20, -0.86, 0.30), "RF": Vector3(0.30, 0.60, -0.72), "palm": 0.0}])],
		[0.16, {"hip": Vector2(0, 0), "lean": -0.22, "twist": 0.10, "yaw": -0.46, "head": -0.42, "LA": Vector3(-0.52, -0.66, 0.54), "LF": Vector3(-0.60, -0.50, 0.62), "LH": Vector3(-0.5, -0.4, 0.7), "RA": Vector3(-0.44, -0.70, 0.56), "RF": Vector3(-0.50, -0.56, 0.66), "RH": Vector3(-0.4, -0.5, 0.7), "LK": Vector3(-0.12, 0.20, 0.06), "RK": Vector3(0.10, 0.36, 0.06), "LP": 1.0, "RP": 1.0, "GW": 1.0, "palm": 0.0, "hair": Vector3(-0.1, 0, 0)}],
		[0.60, {"hip": Vector2(0, 0), "lean": -0.24, "twist": 0.10, "yaw": -0.46, "head": -0.44, "LA": Vector3(-0.56, -0.60, 0.56), "LF": Vector3(-0.64, -0.44, 0.62), "LH": Vector3(-0.5, -0.4, 0.7), "RA": Vector3(-0.48, -0.64, 0.58), "RF": Vector3(-0.54, -0.50, 0.66), "RH": Vector3(-0.4, -0.5, 0.7), "LK": Vector3(-0.14, 0.20, 0.06), "RK": Vector3(0.10, 0.38, 0.06), "LP": 1.0, "RP": 1.0, "GW": 1.0, "palm": 0.0, "hair": Vector3(-0.1, 0, 0)}],
		[0.78, null]],
	# Kneeling, a hand on her heart, she sings the watchers to sleep.
	"Lullaby": [[0.0, null],
		[0.12, m([KNEEL, L_HEART, {"lean": 0.30, "twist": 0.0, "yaw": -0.60, "head": 0.25, "RA": Vector3(0.30, -0.80, 0.50), "RF": Vector3(0.80, 0.20, 0.40), "RH": Vector3(0.8, 0.3, 0.4), "palm": 1.0}])],
		[0.26, m([KNEEL, L_HEART, {"lean": 0.12, "twist": 0.0, "yaw": -0.66, "head": -0.34, "RA": Vector3(0.50, -0.20, 0.84), "RF": Vector3(0.66, 0.30, 0.68), "RH": Vector3(0.7, 0.4, 0.6), "palm": 1.0}])],
		[0.46, m([KNEEL, L_HEART, {"lean": 0.10, "twist": 0.0, "yaw": -0.66, "head": -0.36, "RA": Vector3(0.50, -0.14, 0.85), "RF": Vector3(0.66, 0.36, 0.66), "RH": Vector3(0.7, 0.4, 0.6), "palm": 1.0}])],
		[0.64, null]],
	}
