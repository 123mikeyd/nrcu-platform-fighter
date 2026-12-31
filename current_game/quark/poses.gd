extends RefCounted
# Quark's body, posed in code. Every pose is the same small dictionary, so a move is
# just a list of [time, pose] keys blended over whatever he was already doing.
#
# Directions and points are (forward, up, outward): outward is away from his midline on
# that side. Legs are solved from where the ankles should be, so planted feet stay planted.
#   hip   pelvis offset from standing     lean  forward bend        twist  right shoulder forward
#   yaw   turn away from the camera       roll  whole-body pitch    LA LF LH / RA RF RH  arm directions
#   LK RK ankles, from the ground point under him                  head   chin down

const H := "mixamorig_"
const STAND := {
	"hip": Vector2(0, -0.035), "lean": 0.05, "twist": 0.18, "yaw": -0.42, "roll": 0.0, "head": 0.0,
	# One hand folded behind his back, the other low and ready: a tinkerer who is not worried.
	"LA": Vector3(-0.42, -0.90, 0.30), "LF": Vector3(-0.30, -0.42, -0.86), "LH": Vector3(-0.1, -0.3, -0.95),
	"RA": Vector3(0.20, -0.93, 0.30), "RF": Vector3(0.90, -0.24, 0.02), "RH": Vector3(0.90, 0.38, 0.0),
	"LK": Vector3(-0.13, 0.148, 0.12), "RK": Vector3(0.12, 0.148, 0.12)}
const RUN := {
	"hip": Vector2(0.05, -0.085), "lean": 0.36, "twist": 0.0, "yaw": -0.22, "head": -0.22,
	"LA": Vector3(-0.72, -0.68, 0.30), "LF": Vector3(-0.90, -0.34, 0.10), "LH": Vector3(-1, -0.2, 0),
	"RA": Vector3(-0.62, -0.76, 0.34), "RF": Vector3(-0.92, -0.22, 0.14), "RH": Vector3(-1, -0.1, 0)}
# Mike's pick for the jump: the mild tuck.
const RISE := {
	"hip": Vector2(0, 0), "lean": 0.12, "twist": 0.1, "yaw": -0.36, "head": -0.12,
	"LA": Vector3(-0.30, -0.70, 0.66), "LF": Vector3(-0.15, -0.72, 0.58), "LH": Vector3(0, -0.6, 0.7),
	"RA": Vector3(0.18, -0.70, 0.66), "RF": Vector3(0.42, -0.42, 0.62), "RH": Vector3(0.4, -0.2, 0.7),
	"LK": Vector3(-0.12, 0.31, 0.11), "RK": Vector3(0.15, 0.40, 0.12)}
const FALL := {
	"hip": Vector2(0, 0), "lean": 0.02, "twist": 0.1, "yaw": -0.36, "head": 0.16,
	"LA": Vector3(-0.22, 0.02, 0.95), "LF": Vector3(-0.10, 0.44, 0.86), "LH": Vector3(0, 0.7, 0.6),
	"RA": Vector3(0.16, 0.02, 0.95), "RF": Vector3(0.30, 0.44, 0.80), "RH": Vector3(0.2, 0.7, 0.6),
	"LK": Vector3(-0.08, 0.20, 0.12), "RK": Vector3(0.10, 0.27, 0.12)}
const HURT := {
	"hip": Vector2(-0.10, -0.05), "lean": -0.52, "twist": -0.2, "yaw": -0.30, "head": -0.35,
	"LA": Vector3(0.62, -0.10, 0.60), "LF": Vector3(0.80, 0.35, 0.30), "LH": Vector3(0.9, 0.2, 0.2),
	"RA": Vector3(0.55, -0.22, 0.68), "RF": Vector3(0.78, 0.40, 0.30), "RH": Vector3(0.9, 0.3, 0.2)}
const CROUCH := {
	"hip": Vector2(-0.02, -0.20), "lean": 0.34, "twist": 0.24, "head": -0.25,
	"LK": Vector3(-0.19, 0.148, 0.16), "RK": Vector3(0.17, 0.148, 0.16)}
# Launched (timing in scripts/tumble_turn.gd): thrown back, then tucked while he rolls, then opened out.
const LAUNCH_THROWN := {
	"hip": Vector2(-0.06, 0.0), "lean": -0.62, "twist": 0.0, "yaw": -0.30, "head": 0.10,
	"LA": Vector3(0.80, 0.25, 0.50), "LF": Vector3(0.92, 0.30, 0.20), "LH": Vector3(0.9, 0.1, 0.2),
	"RA": Vector3(0.74, 0.10, 0.62), "RF": Vector3(0.90, 0.22, 0.30), "RH": Vector3(0.9, 0.0, 0.2),
	"LK": Vector3(0.30, 0.30, 0.10), "RK": Vector3(0.42, 0.42, 0.12)}
const LAUNCH_TUCK := {
	"hip": Vector2(0, 0), "lean": 1.25, "twist": 0.0, "yaw": -0.25, "head": 0.95,
	"LA": Vector3(0.40, -0.84, 0.36), "LF": Vector3(0.45, -0.62, -0.64), "LH": Vector3(0.3, -0.4, -0.85),
	"RA": Vector3(0.40, -0.84, 0.36), "RF": Vector3(0.45, -0.62, -0.64), "RH": Vector3(0.3, -0.4, -0.85),
	"LK": Vector3(0.21, 0.72, 0.09), "RK": Vector3(0.25, 0.76, 0.10)}
const LAUNCH_OPEN := {
	"hip": Vector2(0, 0), "lean": -0.06, "twist": 0.0, "yaw": -0.36, "head": 0.05,
	"LA": Vector3(-0.36, 0.52, 0.78), "LF": Vector3(-0.44, 0.70, 0.56), "LH": Vector3(-0.4, 0.8, 0.4),
	"RA": Vector3(0.58, 0.42, 0.70), "RF": Vector3(0.70, 0.56, 0.44), "RH": Vector3(0.6, 0.7, 0.3),
	"LK": Vector3(-0.16, 0.22, 0.14), "RK": Vector3(0.16, 0.30, 0.13)}
# The mid-air jump: knees snap up over the cushion, then both legs drive down and the arms go up.
const AIR_JUMP_UP := {
	"hip": Vector2(0, 0), "lean": 0.30, "twist": 0.0, "yaw": -0.36, "head": 0.10,
	"LA": Vector3(-0.30, -0.90, 0.32), "LF": Vector3(-0.22, -0.94, 0.26), "LH": Vector3(-0.1, -1, 0.2),
	"RA": Vector3(-0.22, -0.92, 0.34), "RF": Vector3(-0.12, -0.96, 0.26), "RH": Vector3(0, -1, 0.2),
	"LK": Vector3(0.12, 0.64, 0.10), "RK": Vector3(0.18, 0.68, 0.10)}
const AIR_JUMP_DOWN := {
	"hip": Vector2(0, 0.03), "lean": -0.10, "twist": 0.0, "yaw": -0.36, "head": -0.18,
	"LA": Vector3(-0.08, 0.95, 0.30), "LF": Vector3(0.0, 0.98, 0.18), "LH": Vector3(0, 1, 0.1),
	"RA": Vector3(0.12, 0.95, 0.30), "RF": Vector3(0.12, 0.98, 0.16), "RH": Vector3(0.1, 1, 0.1),
	"LK": Vector3(-0.02, 0.150, 0.07), "RK": Vector3(0.05, 0.165, 0.07)}

# Shared pieces of the attack poses.
const LEFT_BACK := {"LA": Vector3(-0.42, -0.86, 0.34), "LF": Vector3(0.18, 0.10, -0.98), "LH": Vector3(0.4, 0.3, -0.9)}
const CHAMBER := {"RA": Vector3(-0.62, -0.72, 0.36), "RF": Vector3(0.78, 0.24, 0.05), "RH": Vector3(0.5, 0.9, 0)}
const STEP := {"LK": Vector3(-0.24, 0.148, 0.13), "RK": Vector3(0.27, 0.148, 0.12)}
const STEP_LEFT := {"LK": Vector3(0.27, 0.148, 0.12), "RK": Vector3(-0.22, 0.148, 0.13)}

static func mix(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# [time, pose]; null means "whatever he would be doing without the attack".
static var MOVES := {
	"PALM STRIKE": [[0.0, null],
		[0.05, mix([STEP_LEFT, {"hip": Vector2(0.0, -0.06), "lean": 0.02, "twist": 0.30, "yaw": -0.35, "LA": Vector3(-0.50, -0.80, 0.30), "LF": Vector3(0.80, 0.35, 0.0), "LH": Vector3(0.5, 0.9, 0), "RA": Vector3(0.10, -0.95, 0.28), "RF": Vector3(0.70, 0.30, -0.45)}])],
		[0.105, mix([STEP_LEFT, {"hip": Vector2(0.10, -0.08), "lean": 0.18, "twist": -0.55, "yaw": -0.20, "LA": Vector3(0.95, -0.12, 0.10), "LF": Vector3(1.0, 0.10, 0.02), "LH": Vector3(0.35, 1.0, 0.0), "RA": Vector3(-0.45, -0.86, 0.32), "RF": Vector3(0.62, 0.20, 0.10), "RH": Vector3(0.4, 0.9, 0)}])],
		[0.20, mix([STEP_LEFT, {"hip": Vector2(0.11, -0.08), "lean": 0.17, "twist": -0.50, "yaw": -0.20, "LA": Vector3(0.94, -0.14, 0.10), "LF": Vector3(1.0, 0.08, 0.02), "LH": Vector3(0.35, 1.0, 0.0), "RA": Vector3(-0.45, -0.86, 0.32), "RF": Vector3(0.62, 0.20, 0.10), "RH": Vector3(0.4, 0.9, 0)}])],
		[0.34, null]],
	"SPARK CROSS": [[0.0, null],
		[0.03, mix([STEP_LEFT, CHAMBER, {"hip": Vector2(0.06, -0.08), "lean": 0.12, "twist": -0.45, "yaw": -0.20, "LA": Vector3(0.70, -0.55, 0.20), "LF": Vector3(0.70, 0.55, -0.1)}])],
		[0.085, mix([STEP, LEFT_BACK, {"hip": Vector2(0.14, -0.09), "lean": 0.22, "twist": 0.75, "yaw": -0.20, "RA": Vector3(1.0, -0.05, 0.05), "RF": Vector3(1.0, 0.06, -0.05), "RH": Vector3(1.0, 0.15, 0)}])],
		[0.18, mix([STEP, LEFT_BACK, {"hip": Vector2(0.14, -0.09), "lean": 0.20, "twist": 0.70, "yaw": -0.20, "RA": Vector3(1.0, -0.08, 0.05), "RF": Vector3(1.0, 0.04, -0.05), "RH": Vector3(1.0, 0.1, 0)}])],
		[0.32, null]],
	"RING BREAKER": [[0.0, null],
		[0.09, mix([STEP, {"hip": Vector2(-0.10, -0.12), "lean": -0.08, "twist": 0.10, "yaw": -0.30, "head": 0.1, "LA": Vector3(-0.50, -0.70, 0.40), "LF": Vector3(0.80, 0.30, -0.25), "LH": Vector3(0.4, 0.9, 0), "RA": Vector3(-0.55, -0.70, 0.42), "RF": Vector3(0.80, 0.35, -0.10), "RH": Vector3(0.4, 0.9, 0)}])],
		[0.145, mix([STEP, {"hip": Vector2(0.17, -0.13), "lean": 0.30, "twist": 0.06, "yaw": -0.16, "head": -0.15, "LA": Vector3(0.98, -0.12, -0.08), "LF": Vector3(1.0, 0.16, -0.06), "LH": Vector3(0.3, 1.0, 0.1), "RA": Vector3(0.98, -0.08, -0.05), "RF": Vector3(1.0, 0.12, -0.06), "RH": Vector3(0.3, 1.0, 0.1)}])],
		[0.29, mix([STEP, {"hip": Vector2(0.17, -0.12), "lean": 0.26, "twist": 0.06, "yaw": -0.16, "head": -0.1, "LA": Vector3(0.97, -0.16, -0.08), "LF": Vector3(1.0, 0.12, -0.06), "LH": Vector3(0.3, 1.0, 0.1), "RA": Vector3(0.97, -0.12, -0.05), "RF": Vector3(1.0, 0.08, -0.06), "RH": Vector3(0.3, 1.0, 0.1)}])],
		[0.52, null]],
	"PHASE SWIPE": [[0.0, null],
		[0.11, mix([STEP, LEFT_BACK, {"hip": Vector2(-0.07, -0.09), "lean": -0.02, "twist": -0.75, "yaw": -0.40, "RA": Vector3(-0.50, 0.42, 0.75), "RF": Vector3(-0.55, 0.75, 0.30), "RH": Vector3(-0.6, 0.8, 0)}])],
		[0.165, mix([STEP, LEFT_BACK, {"hip": Vector2(0.08, -0.10), "lean": 0.16, "twist": 0.10, "yaw": -0.30, "RA": Vector3(0.75, 0.22, 0.62), "RF": Vector3(0.95, 0.10, 0.30), "RH": Vector3(1, 0, 0.1)}])],
		[0.25, mix([STEP, LEFT_BACK, {"hip": Vector2(0.13, -0.11), "lean": 0.24, "twist": 0.95, "yaw": -0.16, "RA": Vector3(0.92, -0.36, -0.10), "RF": Vector3(0.88, -0.36, -0.42), "RH": Vector3(0.8, -0.4, -0.5)}])],
		[0.31, mix([STEP, LEFT_BACK, {"hip": Vector2(0.12, -0.11), "lean": 0.22, "twist": 0.90, "yaw": -0.18, "RA": Vector3(0.70, -0.66, -0.15), "RF": Vector3(0.55, -0.60, -0.55), "RH": Vector3(0.5, -0.6, -0.5)}])],
		[0.48, null]],
	"SPARK UPPERCUT": [[0.0, null],
		[0.07, mix([STEP, LEFT_BACK, {"hip": Vector2(0.0, -0.20), "lean": 0.34, "twist": -0.35, "yaw": -0.32, "head": -0.3, "RA": Vector3(-0.10, -0.98, 0.20), "RF": Vector3(0.55, -0.80, 0.05), "RH": Vector3(0.6, -0.7, 0)}])],
		[0.13, mix([STEP, LEFT_BACK, {"hip": Vector2(0.09, -0.06), "lean": 0.05, "twist": 0.55, "yaw": -0.22, "head": -0.2, "RA": Vector3(0.80, 0.42, 0.10), "RF": Vector3(0.50, 0.90, 0.0), "RH": Vector3(0.3, 1.0, 0)}])],
		[0.24, mix([STEP, LEFT_BACK, {"hip": Vector2(0.10, -0.03), "lean": -0.12, "twist": 0.70, "yaw": -0.22, "head": -0.35, "RA": Vector3(0.34, 0.95, 0.10), "RF": Vector3(0.12, 1.0, 0.0), "RH": Vector3(0, 1.0, 0)}])],
		[0.46, null]],
	"ENERGY SWEEP": [[0.0, null],
		[0.09, mix([STEP, LEFT_BACK, {"hip": Vector2(-0.04, -0.24), "lean": 0.55, "twist": -0.50, "yaw": -0.42, "head": -0.45, "RA": Vector3(-0.35, -0.70, 0.62), "RF": Vector3(-0.55, -0.60, 0.50), "RH": Vector3(-0.6, -0.5, 0.4)}])],
		[0.15, mix([STEP, LEFT_BACK, {"hip": Vector2(0.03, -0.26), "lean": 0.68, "twist": 0.15, "yaw": -0.32, "head": -0.55, "RA": Vector3(0.42, -0.80, 0.42), "RF": Vector3(0.70, -0.66, 0.25), "RH": Vector3(0.9, -0.3, 0)}])],
		[0.25, mix([STEP, LEFT_BACK, {"hip": Vector2(0.06, -0.26), "lean": 0.70, "twist": 0.75, "yaw": -0.22, "head": -0.55, "RA": Vector3(0.80, -0.58, 0.05), "RF": Vector3(0.92, -0.36, -0.15), "RH": Vector3(1, -0.1, -0.1)}])],
		[0.44, null]],
	"PHASE LUNGE": [[0.0, null],
		[0.06, mix([STEP, LEFT_BACK, CHAMBER, {"hip": Vector2(0.06, -0.15), "lean": 0.50, "twist": -0.35, "yaw": -0.18, "head": -0.4}])],
		[0.11, {"hip": Vector2(0.15, -0.17), "lean": 0.62, "twist": 0.70, "yaw": -0.12, "head": -0.5, "LA": Vector3(-0.88, -0.30, 0.30), "LF": Vector3(-0.95, -0.12, 0.10), "LH": Vector3(-1, 0, 0), "RA": Vector3(1.0, -0.10, 0.02), "RF": Vector3(1.0, 0.05, -0.04), "RH": Vector3(0.5, 0.9, 0), "LK": Vector3(-0.42, 0.25, 0.12), "RK": Vector3(0.24, 0.148, 0.10)}],
		[0.30, {"hip": Vector2(0.15, -0.16), "lean": 0.56, "twist": 0.66, "yaw": -0.12, "head": -0.45, "LA": Vector3(-0.88, -0.36, 0.30), "LF": Vector3(-0.95, -0.18, 0.10), "LH": Vector3(-1, 0, 0), "RA": Vector3(1.0, -0.14, 0.02), "RF": Vector3(1.0, 0.02, -0.04), "RH": Vector3(0.5, 0.9, 0), "LK": Vector3(-0.40, 0.22, 0.12), "RK": Vector3(0.26, 0.148, 0.10)}],
		[0.52, null]],
	"CRACKLING FIELD": [[0.0, null],
		[0.05, {"lean": 0.42, "twist": 0.0, "yaw": -0.50, "head": 0.35, "LA": Vector3(0.30, -0.60, 0.20), "LF": Vector3(0.50, 0.55, -0.65), "LH": Vector3(0.3, 0.8, -0.5), "RA": Vector3(0.40, -0.60, 0.20), "RF": Vector3(0.50, 0.55, -0.65), "RH": Vector3(0.3, 0.8, -0.5), "LK": Vector3(-0.02, 0.50, 0.10), "RK": Vector3(0.12, 0.56, 0.10)}],
		[0.10, {"lean": -0.10, "twist": 0.0, "yaw": -0.62, "head": -0.20, "LA": Vector3(0.05, 0.22, 0.98), "LF": Vector3(0.05, 0.40, 0.92), "LH": Vector3(0, 0.6, 0.8), "RA": Vector3(0.10, 0.22, 0.98), "RF": Vector3(0.10, 0.40, 0.92), "RH": Vector3(0, 0.6, 0.8), "LK": Vector3(-0.14, 0.22, 0.20), "RK": Vector3(0.14, 0.26, 0.20)}],
		[0.22, {"lean": 0.12, "twist": 0.0, "yaw": -0.62, "head": 0.05, "LA": Vector3(0.12, -0.15, 0.95), "LF": Vector3(0.20, 0.55, 0.60), "LH": Vector3(0, 0.8, 0.5), "RA": Vector3(0.18, -0.15, 0.95), "RF": Vector3(0.24, 0.55, 0.60), "RH": Vector3(0, 0.8, 0.5), "LK": Vector3(-0.10, 0.34, 0.16), "RK": Vector3(0.12, 0.40, 0.16)}],
		[0.27, {"lean": -0.20, "twist": 0.0, "yaw": -0.62, "head": -0.35, "LA": Vector3(0.0, 0.40, 0.95), "LF": Vector3(0.0, 0.52, 0.86), "LH": Vector3(0, 0.6, 0.8), "RA": Vector3(0.05, 0.40, 0.95), "RF": Vector3(0.05, 0.52, 0.86), "RH": Vector3(0, 0.6, 0.8), "LK": Vector3(-0.18, 0.18, 0.24), "RK": Vector3(0.18, 0.20, 0.24)}],
		[0.36, {"lean": -0.15, "twist": 0.0, "yaw": -0.58, "head": -0.25, "LA": Vector3(0.0, 0.30, 0.95), "LF": Vector3(0.0, 0.42, 0.88), "RA": Vector3(0.05, 0.30, 0.95), "RF": Vector3(0.05, 0.42, 0.88), "LK": Vector3(-0.16, 0.20, 0.22), "RK": Vector3(0.16, 0.22, 0.22)}],
		[0.50, null]],
	"PHASE SLASH": [[0.0, null],
		[0.085, mix([LEFT_BACK, {"lean": -0.18, "twist": -0.55, "yaw": -0.42, "head": -0.1, "RA": Vector3(-0.12, 0.92, 0.38), "RF": Vector3(-0.62, 0.78, 0.10), "RH": Vector3(-0.8, 0.5, 0), "LK": Vector3(-0.20, 0.34, 0.12), "RK": Vector3(0.14, 0.40, 0.12)}])],
		[0.14, mix([LEFT_BACK, {"lean": 0.16, "twist": 0.35, "yaw": -0.26, "head": -0.1, "RA": Vector3(0.82, 0.52, 0.16), "RF": Vector3(0.95, 0.32, 0.0), "RH": Vector3(1, 0.1, 0), "LK": Vector3(-0.28, 0.30, 0.12), "RK": Vector3(0.12, 0.32, 0.12)}])],
		[0.23, mix([LEFT_BACK, {"lean": 0.44, "twist": 0.80, "yaw": -0.18, "head": -0.25, "RA": Vector3(0.80, -0.55, -0.05), "RF": Vector3(0.72, -0.68, -0.15), "RH": Vector3(0.6, -0.8, 0), "LK": Vector3(-0.34, 0.34, 0.12), "RK": Vector3(0.02, 0.26, 0.12)}])],
		[0.30, mix([LEFT_BACK, {"lean": 0.44, "twist": 0.80, "yaw": -0.20, "head": -0.25, "RA": Vector3(0.52, -0.82, -0.05), "RF": Vector3(0.30, -0.90, -0.20), "RH": Vector3(0.2, -0.9, 0), "LK": Vector3(-0.32, 0.34, 0.12), "RK": Vector3(0.02, 0.26, 0.12)}])],
		[0.46, null]],
	"BACK-PHASE ELBOW": [[0.0, null],
		[0.07, {"lean": 0.22, "twist": 0.55, "yaw": -0.30, "head": 0.1, "LA": Vector3(0.75, -0.45, 0.20), "LF": Vector3(0.30, 0.85, -0.30), "LH": Vector3(0, 1, 0), "RA": Vector3(0.45, -0.80, 0.25), "RF": Vector3(0.55, 0.60, -0.50), "LK": Vector3(-0.06, 0.42, 0.12), "RK": Vector3(0.14, 0.44, 0.12)}],
		[0.115, {"lean": -0.30, "twist": 0.95, "yaw": -0.55, "head": 0.0, "LA": Vector3(-1.0, 0.10, 0.22), "LF": Vector3(0.70, 0.42, 0.45), "LH": Vector3(0.9, 0.3, 0.2), "RA": Vector3(0.50, -0.70, 0.35), "RF": Vector3(-0.45, 0.35, -0.80), "RH": Vector3(-0.8, 0.2, -0.5), "LK": Vector3(-0.10, 0.28, 0.12), "RK": Vector3(0.24, 0.30, 0.12)}],
		[0.22, {"lean": -0.28, "twist": 0.90, "yaw": -0.55, "head": 0.0, "LA": Vector3(-1.0, 0.04, 0.22), "LF": Vector3(0.70, 0.38, 0.45), "LH": Vector3(0.9, 0.3, 0.2), "RA": Vector3(0.50, -0.70, 0.35), "RF": Vector3(-0.45, 0.35, -0.80), "RH": Vector3(-0.8, 0.2, -0.5), "LK": Vector3(-0.10, 0.28, 0.12), "RK": Vector3(0.24, 0.30, 0.12)}],
		[0.42, null]],
	"ENERGY POP": [[0.0, null],
		[0.07, {"lean": 0.20, "twist": 0.05, "yaw": -0.52, "head": -0.3, "LA": Vector3(0.40, -0.75, 0.40), "LF": Vector3(0.45, 0.80, -0.30), "LH": Vector3(0.2, 1, 0), "RA": Vector3(0.40, -0.75, 0.40), "RF": Vector3(0.45, 0.80, -0.30), "RH": Vector3(0.2, 1, 0), "LK": Vector3(-0.06, 0.46, 0.12), "RK": Vector3(0.12, 0.50, 0.12)}],
		[0.11, {"lean": -0.08, "twist": 0.05, "yaw": -0.52, "head": -0.55, "LA": Vector3(0.04, 0.96, 0.10), "LF": Vector3(0.02, 1.0, -0.30), "LH": Vector3(0, 0.4, 0.9), "RA": Vector3(0.08, 0.96, 0.10), "RF": Vector3(0.02, 1.0, -0.30), "RH": Vector3(0, 0.4, 0.9), "LK": Vector3(-0.08, 0.17, 0.12), "RK": Vector3(0.08, 0.20, 0.12)}],
		[0.24, {"lean": -0.08, "twist": 0.05, "yaw": -0.52, "head": -0.50, "LA": Vector3(0.04, 0.94, 0.22), "LF": Vector3(0.02, 1.0, -0.10), "LH": Vector3(0, 0.4, 0.9), "RA": Vector3(0.08, 0.94, 0.22), "RF": Vector3(0.02, 1.0, -0.10), "RH": Vector3(0, 0.4, 0.9), "LK": Vector3(-0.08, 0.17, 0.12), "RK": Vector3(0.08, 0.20, 0.12)}],
		[0.42, null]],
	"PHASE DIVE": [[0.0, null],
		[0.09, {"lean": 0.42, "twist": 0.0, "yaw": -0.40, "head": 0.3, "LA": Vector3(0.20, -0.30, 0.85), "LF": Vector3(0.30, 0.80, 0.25), "RA": Vector3(0.25, -0.30, 0.85), "RF": Vector3(0.35, 0.80, 0.25), "LK": Vector3(0.02, 0.58, 0.10), "RK": Vector3(0.10, 0.60, 0.10)}],
		[0.14, {"lean": 0.04, "twist": 0.0, "yaw": -0.36, "head": 0.40, "LA": Vector3(-0.18, 0.88, 0.42), "LF": Vector3(-0.20, 0.92, 0.18), "LH": Vector3(-0.2, 1, 0), "RA": Vector3(-0.10, 0.88, 0.42), "RF": Vector3(-0.12, 0.92, 0.18), "RH": Vector3(-0.2, 1, 0), "LK": Vector3(-0.01, 0.146, 0.05), "RK": Vector3(0.05, 0.146, 0.05)}],
		[0.54, {"lean": 0.02, "twist": 0.0, "yaw": -0.36, "head": 0.40, "LA": Vector3(-0.18, 0.88, 0.42), "LF": Vector3(-0.20, 0.92, 0.18), "LH": Vector3(-0.2, 1, 0), "RA": Vector3(-0.10, 0.88, 0.42), "RF": Vector3(-0.12, 0.92, 0.18), "RH": Vector3(-0.2, 1, 0), "LK": Vector3(-0.01, 0.146, 0.05), "RK": Vector3(0.05, 0.146, 0.05)}],
		[0.62, null]],
	"Phase Rush": [[0.0, null],
		[0.05, {"hip": Vector2(0.10, -0.12), "lean": 0.58, "twist": 0.20, "yaw": -0.10, "head": -0.5, "LA": Vector3(-0.85, -0.42, 0.32), "LF": Vector3(-0.96, -0.20, 0.10), "LH": Vector3(-1, 0, 0), "RA": Vector3(-0.80, -0.45, 0.36), "RF": Vector3(-0.96, -0.18, 0.12), "RH": Vector3(-1, 0, 0), "LK": Vector3(-0.38, 0.27, 0.10), "RK": Vector3(-0.04, 0.23, 0.10)}],
		[9.0, {"hip": Vector2(0.10, -0.12), "lean": 0.58, "twist": 0.20, "yaw": -0.10, "head": -0.5, "LA": Vector3(-0.85, -0.42, 0.32), "LF": Vector3(-0.96, -0.20, 0.10), "LH": Vector3(-1, 0, 0), "RA": Vector3(-0.80, -0.45, 0.36), "RF": Vector3(-0.96, -0.18, 0.12), "RH": Vector3(-1, 0, 0), "LK": Vector3(-0.38, 0.27, 0.10), "RK": Vector3(-0.04, 0.23, 0.10)}]],
	# Held: both hands shaping the ring in front of him. Released: they push it out.
	"Overload hold": [[0.0, null],
		[0.12, mix([STEP, {"hip": Vector2(-0.05, -0.14), "lean": 0.10, "twist": 0.05, "yaw": -0.34, "head": 0.05, "LA": Vector3(0.42, -0.70, 0.40), "LF": Vector3(0.90, 0.42, -0.35), "LH": Vector3(0.6, 0.8, 0), "RA": Vector3(0.42, -0.80, 0.42), "RF": Vector3(0.92, 0.02, -0.30), "RH": Vector3(0.8, -0.5, 0)}])],
		[9.0, mix([STEP, {"hip": Vector2(-0.12, -0.19), "lean": 0.02, "twist": 0.05, "yaw": -0.34, "head": 0.1, "LA": Vector3(0.20, -0.76, 0.48), "LF": Vector3(0.90, 0.50, -0.35), "LH": Vector3(0.6, 0.8, 0), "RA": Vector3(0.20, -0.86, 0.48), "RF": Vector3(0.94, -0.02, -0.30), "RH": Vector3(0.8, -0.5, 0)}])]],
	"Overload": [[0.0, null],
		[0.045, mix([STEP, {"hip": Vector2(0.16, -0.12), "lean": 0.30, "twist": 0.06, "yaw": -0.16, "head": -0.1, "LA": Vector3(0.96, -0.10, 0.05), "LF": Vector3(1.0, 0.20, 0.0), "LH": Vector3(0.3, 1.0, 0.1), "RA": Vector3(0.96, -0.14, 0.05), "RF": Vector3(1.0, 0.02, 0.0), "RH": Vector3(0.3, 1.0, 0.1)}])],
		[0.30, mix([STEP, {"hip": Vector2(0.10, -0.10), "lean": 0.16, "twist": 0.06, "yaw": -0.18, "head": -0.05, "LA": Vector3(0.94, -0.20, 0.08), "LF": Vector3(1.0, 0.20, 0.0), "LH": Vector3(0.3, 1.0, 0.1), "RA": Vector3(0.94, -0.24, 0.08), "RF": Vector3(1.0, 0.02, 0.0), "RH": Vector3(0.3, 1.0, 0.1)}])],
		[0.62, null]],
	# Arrivals: he unfolds out of the ring he stepped through.
	"Collapse / Relocate": [[0.0, {"hip": Vector2(0, -0.12), "lean": 0.62, "twist": 0.0, "head": 0.4, "LA": Vector3(0.30, -0.70, 0.10), "LF": Vector3(0.50, 0.55, -0.70), "RA": Vector3(0.35, -0.70, 0.10), "RF": Vector3(0.50, 0.55, -0.70), "LK": Vector3(-0.04, 0.44, 0.10), "RK": Vector3(0.10, 0.48, 0.10)}],
		[0.12, {"hip": Vector2(0, -0.02), "lean": -0.10, "twist": 0.0, "head": -0.1, "LA": Vector3(0.0, -0.10, 0.98), "LF": Vector3(0.0, 0.20, 0.95), "RA": Vector3(0.05, -0.10, 0.98), "RF": Vector3(0.10, 0.20, 0.95)}],
		[0.36, null]],
	"Quantum Leap": [[0.0, {"hip": Vector2(0, -0.08), "lean": 0.55, "twist": 0.0, "head": 0.3, "LA": Vector3(0.25, 0.60, 0.40), "LF": Vector3(0.10, 0.95, -0.10), "RA": Vector3(0.30, 0.60, 0.40), "RF": Vector3(0.10, 0.95, -0.10), "LK": Vector3(-0.04, 0.46, 0.10), "RK": Vector3(0.12, 0.52, 0.10)}],
		[0.14, {"lean": -0.12, "twist": 0.0, "head": -0.3, "LA": Vector3(-0.05, 0.55, 0.85), "LF": Vector3(0.0, 0.85, 0.45), "RA": Vector3(0.05, 0.55, 0.85), "RF": Vector3(0.05, 0.85, 0.45), "LK": Vector3(-0.10, 0.20, 0.12), "RK": Vector3(0.10, 0.30, 0.12)}],
		[0.48, null]],
}

var actor
var sk: Skeleton3D
var stride := 0.0       # 0-1 through one full pair of steps
var pace := 0.0
var airy := 0.0
var squat := 0.0
var ouch := 0.0
var bones := {}
var rest := {}

# ---------------- launched, and the second jump ----------------
# The timing lives in scripts/tumble_turn.gd; these are the poses it lays over the body. Each
# fighter may replace any of them (poses.tumble, like poses.hurt). A light hit is untouched.
var aerial = preload("res://scripts/tumble_turn.gd").new()
var thrown := LAUNCH_THROWN.duplicate()       # the first tenth of a second of a launch
var tumble := LAUNCH_TUCK.duplicate()         # what he rolls in
var open_out := LAUNCH_OPEN.duplicate()   # upright again, before he lands or control returns
var hop_up := AIR_JUMP_UP.duplicate()       # the mid-air jump: knees snapped up
var hop_down := AIR_JUMP_DOWN.duplicate()   # then legs driven down, arms thrown up
var tumble_flail := 0.0                # limbs wave this much while he rolls (a sprawl, not a tuck)
var spin_centre := 0.3                 # what he turns about: 0 the hips, 1 the chest

static func mix_in(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := a.duplicate()
	for key in b: out[key] = lerp(a[key], b[key], w) if a.has(key) else b[key] * w
	return out

func air_shape(pose: Dictionary, delta: float) -> Dictionary:
	aerial.update(delta)
	if aerial.thrown > 0.0: pose = mix_in(pose, thrown, aerial.thrown)
	if aerial.tuck > 0.0: pose = mix_in(pose, _flail(tumble) if tumble_flail > 0.0 else tumble, aerial.tuck)
	if aerial.open > 0.0: pose = mix_in(pose, open_out, aerial.open)
	var hop: Vector2 = aerial.hop_weights()
	if hop.x > 0.0: pose = mix_in(pose, hop_up, hop.x)
	if hop.y > 0.0: pose = mix_in(pose, hop_down, hop.y)
	pose["spin"] = aerial.spin()
	return pose

func _flail(pose: Dictionary) -> Dictionary:
	var out := pose.duplicate()
	var t: float = aerial.clock * 13.0
	var n := 0.0
	for key in ["LA", "RF", "RA", "LF"]:
		if out.has(key): out[key] = out[key] + Vector3(sin(t + n), cos(t * 0.8 + n * 1.7), 0.0) * 0.30 * tumble_flail
		n += 1.9
	for key in ["LK", "RK"]:
		if out.has(key): out[key] = out[key] + Vector3(sin(t * 0.9 + n), cos(t * 1.1 + n), 0.0) * 0.10 * tumble_flail
		n += 2.6
	return out

# The roll: the finished pose is turned about the hips, so every limb turns with the body.
func _spin_body(p: Dictionary) -> void:
	var turn: float = p.get("spin", 0.0)
	if absf(turn) < 0.0005: return
	var model: Node3D = actor.model
	var hips: Vector3 = sk.get_bone_global_pose(bones.Hips).origin.lerp(sk.get_bone_global_pose(bones.Spine1).origin, spin_centre)
	var centre: Vector3 = model.get_parent().global_transform.affine_inverse() * (sk.global_transform * hips)
	var roll := Basis(Vector3.BACK, -turn)
	model.transform = Transform3D(roll * model.basis, centre + roll * (model.position - centre))

func setup(a) -> void:
	actor = a
	sk = a.skeleton
	aerial.setup(a)
	for n in ["Hips", "Spine", "Spine1", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]:
		bones[n] = sk.find_bone(H + n)
		rest[n] = sk.get_bone_global_rest(bones[n])

static func blend(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := a.duplicate()
	for key in b: out[key] = lerp(a[key], b[key], w)
	return out

# Stance feet move back at exactly ground speed, so they do not skate. The faster he goes,
# the shorter each foot is down and the longer both are in the air.
func _step_cycle(delta: float, speed: float) -> Dictionary:
	var down := lerpf(0.62, 0.30, clampf(speed / 8.0, 0, 1))
	var reach := lerpf(0.26, 0.50, clampf(speed / 6.0, 0, 1))
	stride = fposmod(stride + speed * delta / (reach / down), 1.0)
	var out := {}
	for side in ["L", "R"]:
		var p := fposmod(stride + (0.5 if side == "R" else 0.0), 1.0)
		if p < down:
			out[side + "K"] = Vector3(reach * (0.5 - p / down), 0.148, 0.10)
		else:
			var u := (p - down) / (1.0 - down)
			out[side + "K"] = Vector3(lerpf(-0.5, 0.5, smoothstep(0, 1, u)) * reach, 0.148 + 0.26 * sin(PI * u) * lerpf(0.45, 1.0, clampf(speed / 7.0, 0, 1)), 0.10)
	return out

func base_pose(delta: float) -> Dictionary:
	var grounded: bool = actor.is_grounded()
	var speed := absf(actor.velocity.x)
	pace = move_toward(pace, clampf(speed / 6.0, 0, 1) if grounded else 0.0, delta * 9.0)
	airy = move_toward(airy, 0.0 if grounded else 1.0, delta * 12.0)
	var ducking: bool = grounded and speed < 0.5 and actor.crouch_held and actor.move_name == ""
	squat = move_toward(squat, 1.0 if ducking or actor.landing_lag > 0 else 0.0, delta * 11.0)
	ouch = move_toward(ouch, 1.0 if actor.hitstun > 0 else 0.0, delta * (30.0 if actor.hitstun > 0 else 7.0))
	var pose := STAND.duplicate()
	# Breathing lives in the chest and arms. The feet do not ride it.
	var breath := sin(actor.frame_clock * 2.4)
	pose.lean += 0.018 * breath
	pose.RF += Vector3(0, 0.035 * breath, 0)
	if grounded and speed > 0.15:
		var steps := _step_cycle(delta, speed)
		pose = blend(pose, RUN, pace)
		pose = blend(pose, steps, clampf(speed / 1.2, 0, 1))
		pose.twist += 0.16 * sin(TAU * stride) * pace
	if squat > 0.0: pose = blend(pose, CROUCH, squat * (1.0 if ducking else 0.6))
	if airy > 0.0:
		pose = blend(pose, blend(RISE, FALL, smoothstep(2.5, -5.0, actor.velocity.y)), airy)
	if ouch > 0.0: pose = blend(pose, HURT, ouch)
	return air_shape(pose, delta)

func apply(delta: float, move: String, clock: float) -> void:
	var pose := base_pose(delta)
	if MOVES.has(move):
		var keys: Array = MOVES[move]
		var i := 0
		while i < keys.size() - 2 and clock >= keys[i + 1][0]: i += 1
		var a: Dictionary = pose if keys[i][1] == null else blend(pose, keys[i][1], 1.0)
		var b: Dictionary = pose if keys[i + 1][1] == null else blend(pose, keys[i + 1][1], 1.0)
		var span: float = keys[i + 1][0] - keys[i][0]
		var u := clampf((clock - keys[i][0]) / span, 0, 1)
		# Snap into the strike, ease out of it.
		pose = blend(a, b, 1.0 - pow(1.0 - u, 2.0) if keys[i + 1][1] != null and span < 0.12 else smoothstep(0, 1, u))
	_write(pose)

func _write(p: Dictionary) -> void:
	sk.reset_bone_poses()
	var model: Node3D = actor.model
	model.rotation = Vector3(0, PI * 0.5 + p.yaw, 0)
	model.position = Vector3(p.hip.x, p.hip.y, 0)
	sk.force_update_all_bone_transforms()
	_turn("Spine", Vector3.UP, p.twist * 0.5)
	_turn("Spine", Vector3.RIGHT, p.lean * 0.6)
	_turn("Spine1", Vector3.UP, p.twist * 0.5)
	_turn("Spine1", Vector3.RIGHT, p.lean * 0.4)
	_turn("Head", Vector3.UP, -p.twist * 0.55)
	_turn("Head", Vector3.RIGHT, p.head - p.lean * 0.35)
	for side in ["Left", "Right"]:
		var s: String = side[0]
		_aim(side + "Arm", side + "ForeArm", _dir(p[s + "A"], side))
		_aim(side + "ForeArm", side + "Hand", _dir(p[s + "F"], side))
		_aim_hand(side, _dir(p[s + "H"], side))
		_leg(side, p[s + "K"])
	_fingers(0.32)
	sk.force_update_all_bone_transforms()
	_spin_body(p)

func _dir(v: Vector3, side: String) -> Vector3:
	return (sk.global_basis.inverse() * Vector3(v.x * actor.facing, v.y, v.z * (-1.0 if side == "Left" else 1.0))).normalized()

func _turn(bone: String, axis: Vector3, angle: float) -> void:
	if absf(angle) < 0.0005: return
	var t := sk.get_bone_global_pose(bones[bone])
	t.basis = Basis(axis, angle) * t.basis
	sk.set_bone_global_pose(bones[bone], t)
	sk.force_update_all_bone_transforms()

func _aim(bone: String, child: String, dir: Vector3) -> void:
	var t := sk.get_bone_global_pose(bones[bone])
	var now := (sk.get_bone_global_pose(bones[child]).origin - t.origin).normalized()
	t.basis = Basis(Quaternion(now, dir)) * t.basis
	sk.set_bone_global_pose(bones[bone], t)
	sk.force_update_all_bone_transforms()

func _aim_hand(side: String, dir: Vector3) -> void:
	var id: int = bones[side + "Hand"]
	var t := sk.get_bone_global_pose(id)
	var along: Vector3 = (t.basis * (rest[side + "Hand"].basis.inverse() * (Vector3.RIGHT if side == "Left" else Vector3.LEFT))).normalized()
	var bend := Quaternion(along, dir)
	if bend.get_angle() > 1.25: bend = Quaternion(bend.get_axis(), 1.25)   # a wrist, not a hinge
	t.basis = Basis(bend) * t.basis
	sk.set_bone_global_pose(id, t)

func _leg(side: String, ankle: Vector3) -> void:
	var out := -1.0 if side == "Left" else 1.0
	var root: Vector3 = actor.global_position
	var goal := sk.global_transform.affine_inverse() * (root + Vector3(ankle.x * actor.facing, ankle.y, ankle.z * out))
	var up: int = bones[side + "UpLeg"]; var low: int = bones[side + "Leg"]; var foot: int = bones[side + "Foot"]
	var hip := sk.get_bone_global_pose(up).origin
	var thigh: float = rest[side + "UpLeg"].origin.distance_to(rest[side + "Leg"].origin)
	var shin: float = rest[side + "Leg"].origin.distance_to(rest[side + "Foot"].origin)
	var line := goal - hip
	var d := clampf(line.length(), 0.18, (thigh + shin) * 0.999)
	line = line.normalized()
	var pole := sk.global_basis.inverse() * Vector3(actor.facing, 0.05, 0.12 * out)
	pole = (pole - line * pole.dot(line)).normalized()
	var along := (thigh * thigh - shin * shin + d * d) / (2.0 * d)
	var knee := hip + line * along + pole * sqrt(maxf(0.0, thigh * thigh - along * along))
	_aim(side + "UpLeg", side + "Leg", (knee - hip).normalized())
	_aim(side + "Leg", side + "Foot", (hip + line * d - sk.get_bone_global_pose(low).origin).normalized())
	# Shoes stay level; the toes drop as a foot leaves the floor.
	var t := sk.get_bone_global_pose(foot)
	t.basis = Basis(Vector3.RIGHT, clampf((ankle.y - 0.16) * 1.7, 0.0, 0.75)) * rest[side + "Foot"].basis
	sk.set_bone_global_pose(foot, t)

func _fingers(curl: float) -> void:
	for side in ["Left", "Right"]:
		for finger in ["Index", "Middle", "Ring", "Pinky"]:
			for joint in [1, 2, 3]:
				var key: String = side + "Hand" + finger + str(joint)
				if not bones.has(key):
					bones[key] = sk.find_bone(H + key)
					if bones[key] >= 0: rest[key] = (sk.get_bone_global_rest(bones[key]).basis.inverse() * Vector3.BACK).normalized()
				if bones[key] < 0: continue
				sk.set_bone_pose_rotation(bones[key], sk.get_bone_pose_rotation(bones[key]) * Quaternion(rest[key], curl * (-1.0 if side == "Left" else 1.0)))
