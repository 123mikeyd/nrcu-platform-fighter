extends RefCounted
# SudoNightwing's stances and moves. Same pose vocabulary as quark/poses.gd:
# (forward, up, outward) for arms, hands and the blade; ankles from the ground point under him.
# Extra channels (rig.gd): roll = whole body pitched about the hips, BL = where the blade points,
# GR = how far the sword hand has gone to the hilt on his back.
const G := 0.148   # planted ankle
const YAW := -0.45
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# ---------------- A-Side: the DJ. Upright, loose, weight rocking on the back foot. ----------------
const A_STAND := {
	"hip": Vector2(-0.02, -0.03), "lean": 0.0, "twist": 0.16, "yaw": YAW, "roll": 0.0, "head": 0.02, "GR": 0.0, "BL": Vector3(0.2, -0.95, 0.0),
	"LA": Vector3(-0.12, -0.95, 0.22), "LF": Vector3(0.30, -0.93, 0.05), "LH": Vector3(0.4, -0.9, 0.0),
	"RA": Vector3(0.10, -0.93, 0.30), "RF": Vector3(0.60, -0.55, 0.0), "RH": Vector3(0.7, -0.4, 0.0),
	"LK": Vector3(0.12, G, 0.12), "RK": Vector3(-0.15, G, 0.11)}
# Down on his haunches, one hand flicking through a crate of records.
const A_CROUCH := {
	"hip": Vector2(-0.06, -0.50), "lean": 0.58, "twist": 0.12, "yaw": -0.50, "head": 0.0,
	"LA": Vector3(0.50, -0.82, 0.20), "LF": Vector3(0.62, -0.76, -0.05), "LH": Vector3(0.8, -0.5, 0.0),
	"RA": Vector3(0.10, -0.93, 0.30), "RF": Vector3(0.60, -0.55, 0.0), "RH": Vector3(0.7, -0.4, 0.0),
	"LK": Vector3(0.17, G, 0.14), "RK": Vector3(-0.16, 0.235, 0.12), "LP": 0.0, "RP": 0.62, "GW": 1.0}
const A_LAND := {"hip": Vector2(-0.02, -0.22), "lean": 0.30, "twist": 0.16, "head": -0.10, "LK": Vector3(0.17, G, 0.16), "RK": Vector3(-0.19, G, 0.15)}
const A_RISE := {
	"hip": Vector2(0, 0), "lean": 0.06, "twist": 0.1, "yaw": YAW, "head": -0.14, "BL": Vector3(0.2, -0.95, 0.0),
	"LA": Vector3(-0.10, 0.45, 0.85), "LF": Vector3(0.10, 0.90, 0.40), "LH": Vector3(0.1, 1.0, 0.1),
	"RA": Vector3(0.10, -0.85, 0.45), "RF": Vector3(0.50, -0.55, 0.30), "RH": Vector3(0.5, -0.5, 0.3),
	"LK": Vector3(-0.16, 0.20, 0.10), "RK": Vector3(0.20, 0.52, 0.12)}
const A_FALL := {
	"hip": Vector2(0, 0), "lean": 0.04, "twist": 0.1, "yaw": YAW, "head": 0.16, "BL": Vector3(0.2, -0.95, 0.0),
	"LA": Vector3(-0.20, 0.10, 0.95), "LF": Vector3(-0.05, 0.55, 0.80), "LH": Vector3(0, 0.8, 0.5),
	"RA": Vector3(0.15, -0.30, 0.90), "RF": Vector3(0.30, 0.30, 0.85), "RH": Vector3(0.2, 0.7, 0.6),
	"LK": Vector3(-0.10, 0.22, 0.13), "RK": Vector3(0.12, 0.30, 0.13)}

# ---------------- B-Side: the ninja. Low and still, the blade forward. ----------------
const B_STAND := {
	"hip": Vector2(-0.04, -0.20), "lean": 0.16, "twist": 0.34, "yaw": YAW, "roll": 0.0, "head": -0.06, "GR": 0.0, "BL": Vector3(0.74, 0.67, -0.05),
	"LA": Vector3(0.40, -0.62, 0.55), "LF": Vector3(0.78, 0.50, -0.15), "LH": Vector3(0.6, 0.8, 0.0),
	"RA": Vector3(0.22, -0.88, 0.36), "RF": Vector3(0.88, -0.38, 0.12), "RH": Vector3(0.95, -0.1, 0.1),
	"LK": Vector3(-0.31, G, 0.15), "RK": Vector3(0.29, G, 0.13)}
# One knee down, the blade level across the front.
const B_CROUCH := {
	"hip": Vector2(-0.04, -0.41), "lean": 0.78, "twist": 0.30, "yaw": -0.45, "head": -0.34, "BL": Vector3(0.93, 0.36, -0.05),
	"LA": Vector3(0.30, -0.90, 0.28), "LF": Vector3(0.55, -0.80, 0.10), "LH": Vector3(0.8, -0.5, 0.0),
	"RA": Vector3(0.45, -0.80, 0.36), "RF": Vector3(0.93, -0.22, 0.10), "RH": Vector3(1.0, 0.0, 0.1),
	"LK": Vector3(-0.40, 0.225, 0.13), "RK": Vector3(0.27, G, 0.13), "LP": 0.85, "RP": 0.0, "GW": 1.0}
const B_LAND := {"hip": Vector2(-0.03, -0.32), "lean": 0.36, "twist": 0.30, "head": -0.16, "LK": Vector3(-0.31, G, 0.16), "RK": Vector3(0.29, G, 0.14)}
const B_RISE := {
	"hip": Vector2(0, 0), "lean": 0.16, "twist": 0.2, "yaw": YAW, "head": -0.20, "BL": Vector3(-0.72, -0.62, 0.30),
	"LA": Vector3(0.45, -0.20, 0.80), "LF": Vector3(0.70, 0.55, 0.30), "LH": Vector3(0.6, 0.8, 0.0),
	"RA": Vector3(-0.35, -0.80, 0.45), "RF": Vector3(-0.55, -0.72, 0.40), "RH": Vector3(-0.6, -0.7, 0.3),
	"LK": Vector3(-0.20, 0.24, 0.10), "RK": Vector3(0.22, 0.56, 0.12)}
const B_FALL := {
	"hip": Vector2(0, 0), "lean": 0.12, "twist": 0.2, "yaw": YAW, "head": 0.10, "BL": Vector3(-0.50, 0.80, 0.30),
	"LA": Vector3(0.30, -0.10, 0.92), "LF": Vector3(0.50, 0.45, 0.72), "LH": Vector3(0.4, 0.8, 0.4),
	"RA": Vector3(-0.25, -0.55, 0.78), "RF": Vector3(-0.50, -0.20, 0.82), "RH": Vector3(-0.6, 0.0, 0.8),
	"LK": Vector3(-0.14, 0.24, 0.14), "RK": Vector3(0.16, 0.34, 0.14)}
# Laid over the shared gait: both arms swept back, the sword trailing.
const B_RUN := {
	"LA": Vector3(-0.55, -0.80, 0.25), "LF": Vector3(-0.80, -0.58, 0.14), "LH": Vector3(-0.8, -0.5, 0.1),
	"RA": Vector3(-0.50, -0.82, 0.30), "RF": Vector3(-0.78, -0.58, 0.24), "RH": Vector3(-0.8, -0.5, 0.2),
	"BL": Vector3(-0.90, -0.30, 0.30)}

static func side_a() -> Dictionary:
	return {"stand": A_STAND, "crouch": _full(A_STAND, A_CROUCH), "land": _full(A_STAND, A_LAND), "rise": _full(A_STAND, A_RISE), "fall": _full(A_STAND, A_FALL), "bounce": 0.024, "run": {}}
static func side_b() -> Dictionary:
	return {"stand": B_STAND, "crouch": _full(B_STAND, B_CROUCH), "land": _full(B_STAND, B_LAND), "rise": _full(B_STAND, B_RISE), "fall": _full(B_STAND, B_FALL), "bounce": 0.0, "run": B_RUN}
# Both sides' poses carry the same keys, so one can be blended into the other.
static func _full(stand: Dictionary, pose: Dictionary) -> Dictionary:
	var out := stand.duplicate()
	out.merge({"LP": 0.0, "RP": 0.0, "GW": 0.0})
	out.merge(pose, true)
	return out

# ---------------- being hit, launched, and the second jump ----------------
# Head and chest snap back from the blow, hands thrown open.
const HURT := {
	"hip": Vector2(-0.12, -0.06), "lean": -0.50, "twist": -0.28, "yaw": -0.30, "head": -0.30,
	"LA": Vector3(0.50, 0.05, 0.80), "LF": Vector3(0.78, 0.42, 0.40), "LH": Vector3(0.8, 0.4, 0.3),
	"RA": Vector3(0.45, -0.25, 0.80), "RF": Vector3(0.80, 0.30, 0.45), "RH": Vector3(0.8, 0.4, 0.3),
	"BL": Vector3(0.25, 0.95, 0.10)}
const THROWN := {
	"hip": Vector2(-0.06, 0.0), "lean": -0.60, "twist": 0.0, "yaw": -0.30, "head": -0.10,
	"LA": Vector3(0.70, 0.40, 0.55), "LF": Vector3(0.85, 0.45, 0.25), "LH": Vector3(0.9, 0.2, 0.2),
	"RA": Vector3(0.66, 0.25, 0.68), "RF": Vector3(0.85, 0.35, 0.35), "RH": Vector3(0.9, 0.1, 0.2),
	"LK": Vector3(0.32, 0.30, 0.12), "RK": Vector3(0.46, 0.44, 0.14), "BL": Vector3(0.3, 0.9, 0.2)}
# He is flung open, limbs spread like a record sleeve in the wind. Mirror Ball is his tucked spin, so the tumble is not a tuck.
const TUMBLE := {
	"hip": Vector2(0, 0), "lean": -0.38, "twist": 0.0, "yaw": -0.25, "head": -0.05,
	"LA": Vector3(-0.30, 0.62, 0.70), "LF": Vector3(-0.50, 0.78, 0.35), "LH": Vector3(-0.5, 0.8, 0.2),
	"RA": Vector3(0.55, 0.45, 0.68), "RF": Vector3(0.80, 0.50, 0.30), "RH": Vector3(0.8, 0.5, 0.2),
	"LK": Vector3(-0.32, 0.40, 0.20), "RK": Vector3(0.38, 0.50, 0.22), "BL": Vector3(0.6, 0.75, 0.2)}
const OPEN_OUT := {
	"hip": Vector2(0, 0), "lean": -0.04, "twist": 0.0, "yaw": YAW, "head": 0.05,
	"LA": Vector3(-0.36, 0.40, 0.82), "LF": Vector3(-0.40, 0.72, 0.55), "LH": Vector3(-0.4, 0.8, 0.4),
	"RA": Vector3(0.50, 0.30, 0.78), "RF": Vector3(0.66, 0.56, 0.48), "RH": Vector3(0.6, 0.7, 0.3),
	"LK": Vector3(-0.16, 0.22, 0.14), "RK": Vector3(0.16, 0.30, 0.13), "BL": Vector3(0.5, 0.85, 0.1)}
# The mid-air jump: a pirouette. Arms folded in and one knee drawn up as he turns, then thrown open.
const HOP_UP := {
	"hip": Vector2(0, 0), "lean": 0.04, "twist": 0.0, "yaw": YAW, "head": 0.0,
	"LA": Vector3(0.30, -0.80, 0.30), "LF": Vector3(0.55, 0.30, -0.78), "LH": Vector3(0.3, 0.5, -0.8),
	"RA": Vector3(0.30, -0.80, 0.30), "RF": Vector3(0.55, 0.45, -0.70), "RH": Vector3(0.3, 0.6, -0.7),
	"LK": Vector3(0.0, 0.15, 0.06), "RK": Vector3(0.14, 0.62, 0.02), "BL": Vector3(0.0, -1.0, 0.1)}
const HOP_DOWN := {
	"hip": Vector2(0, 0.02), "lean": -0.08, "twist": 0.0, "yaw": YAW, "head": -0.16,
	"LA": Vector3(0.0, 0.25, 0.97), "LF": Vector3(0.0, 0.40, 0.92), "LH": Vector3(0, 0.5, 0.85),
	"RA": Vector3(0.0, 0.25, 0.97), "RF": Vector3(0.0, 0.40, 0.92), "RH": Vector3(0, 0.5, 0.85),
	"LK": Vector3(-0.02, 0.150, 0.07), "RK": Vector3(0.05, 0.170, 0.07), "BL": Vector3(0.0, 0.45, 0.9)}

# ---------------- pieces ----------------
const STEP := {"LK": Vector3(-0.24, G, 0.13), "RK": Vector3(0.27, G, 0.12)}
const STEP_L := {"LK": Vector3(0.26, G, 0.12), "RK": Vector3(-0.22, G, 0.13)}
const XSTEP := {"LK": Vector3(0.24, G, 0.08), "RK": Vector3(-0.20, G, 0.10)}      # side-on, chest to the camera
const WIDE := {"LK": Vector3(-0.32, G, 0.15), "RK": Vector3(0.30, G, 0.13)}
const L_BACK := {"LA": Vector3(-0.55, -0.72, 0.42), "LF": Vector3(-0.72, -0.55, 0.42), "LH": Vector3(-0.8, -0.4, 0.4)}
const L_GUARD := {"LA": Vector3(0.40, -0.62, 0.55), "LF": Vector3(0.78, 0.50, -0.15), "LH": Vector3(0.6, 0.8, 0.0)}
const L_HIP := {"LA": Vector3(-0.30, -0.62, 0.72), "LF": Vector3(0.42, -0.50, -0.76), "LH": Vector3(0.5, -0.6, -0.6)}
const SPLIT := {"hip": Vector2(0.0, -0.655), "lean": 0.0, "twist": 0.0, "yaw": -0.30, "head": -0.05,
	"LK": Vector3(0.74, 0.100, 0.06), "RK": Vector3(-0.74, 0.125, 0.06), "LP": -0.9, "RP": 1.1, "GW": 1.0,
	"LA": Vector3(-0.30, 0.86, 0.42), "LF": Vector3(-0.38, 0.88, 0.28), "LH": Vector3(-0.4, 0.9, 0.2),
	"RA": Vector3(0.30, 0.86, 0.42), "RF": Vector3(0.38, 0.88, 0.28), "RH": Vector3(0.4, 0.9, 0.2)}
const KNEEL := {"LK": Vector3(-0.03, 0.105, 0.14), "RK": Vector3(0.05, 0.105, 0.13), "LP": 1.25, "RP": 1.25, "GW": 1.0}
const SLIDE := {"hip": Vector2(0.45, -0.50), "lean": -0.12, "roll": -0.60, "twist": 0.0, "yaw": -1.05, "head": -0.15,
	"LA": Vector3(0.72, 0.38, -0.55), "LF": Vector3(0.80, 0.50, -0.30), "LH": Vector3(0.8, 0.5, -0.3),
	"RA": Vector3(-0.72, 0.38, 0.55), "RF": Vector3(-0.80, 0.50, 0.30), "RH": Vector3(-0.8, 0.5, 0.3)}
# a tight ball, in his own frame
const BALL := {"hip": Vector2(0, 0), "lean": 0.95, "twist": 0.0, "yaw": -0.35, "head": 0.58,
	"LA": Vector3(0.50, -0.78, 0.36), "LF": Vector3(0.78, -0.10, -0.60), "LH": Vector3(0.5, 0.0, -0.85),
	"RA": Vector3(0.50, -0.78, 0.36), "RF": Vector3(0.78, -0.10, -0.60), "RH": Vector3(0.5, 0.0, -0.85),
	"LK": Vector3(0.24, 0.66, 0.09), "RK": Vector3(0.28, 0.70, 0.09)}
# one straight vertical line
const LINE := {"hip": Vector2(0, 0), "lean": 0.0, "twist": 0.0, "roll": 0.0, "yaw": -0.32,
	"LK": Vector3(-0.01, 0.125, 0.055), "RK": Vector3(0.03, 0.125, 0.055), "LP": 1.25, "RP": 1.25, "GW": 1.0}
const TOP := {"hip": Vector2(0, 0), "lean": -0.10, "twist": 0.0, "head": -0.26,
	"LA": Vector3(0.10, 0.20, 0.97), "LF": Vector3(0.22, 0.36, 0.90), "LH": Vector3(0.1, 0.75, 0.65),
	"RA": Vector3(0.10, 0.20, 0.97), "RF": Vector3(0.22, 0.36, 0.90), "RH": Vector3(0.1, 0.75, 0.65),
	"LK": Vector3(-0.01, 0.125, 0.05), "RK": Vector3(0.05, 0.30, 0.07), "LP": 1.2, "RP": 1.2, "GW": 1.0, "BL": Vector3(0.12, 0.30, 0.95)}

static func moves() -> Dictionary:
	return {
	# ================= A-Side ground =================
	# Two flat open-hand chops across the chest, the arms crossing like a fader slid over and back.
	"CROSSFADE": [[0.0, null],
		[0.04, m([XSTEP, {"hip": Vector2(0.0, -0.06), "lean": 0.04, "twist": -0.30, "yaw": -1.00, "RA": Vector3(-0.55, -0.15, 0.80), "RF": Vector3(-0.25, 0.10, 0.95), "RH": Vector3(0, 0.1, 1), "LA": Vector3(-0.25, -0.80, -0.50), "LF": Vector3(-0.70, 0.20, -0.68), "LH": Vector3(-0.8, 0.2, -0.5)}])],
		[0.085, m([XSTEP, {"hip": Vector2(0.12, -0.08), "lean": 0.10, "twist": 0.55, "yaw": -0.90, "RA": Vector3(0.93, -0.15, 0.33), "RF": Vector3(0.98, -0.12, 0.10), "RH": Vector3(1, -0.1, 0), "LA": Vector3(-0.25, -0.80, -0.50), "LF": Vector3(-0.70, 0.20, -0.68), "LH": Vector3(-0.8, 0.2, -0.5)}])],
		[0.14, m([XSTEP, {"hip": Vector2(0.12, -0.08), "lean": 0.10, "twist": 0.50, "yaw": -0.90, "RA": Vector3(0.90, -0.20, 0.10), "RF": Vector3(0.93, -0.16, -0.32), "RH": Vector3(0.9, -0.1, -0.4), "LA": Vector3(-0.25, -0.80, -0.50), "LF": Vector3(-0.70, 0.20, -0.68), "LH": Vector3(-0.8, 0.2, -0.5)}])],
		[0.195, m([XSTEP, {"hip": Vector2(0.16, -0.08), "lean": 0.10, "twist": -0.55, "yaw": -1.10, "LA": Vector3(0.93, -0.10, -0.33), "LF": Vector3(0.98, -0.06, -0.10), "LH": Vector3(1, 0, 0), "RA": Vector3(0.60, -0.45, 0.50), "RF": Vector3(0.70, -0.30, -0.62), "RH": Vector3(0.7, -0.2, -0.7)}])],
		[0.25, m([XSTEP, {"hip": Vector2(0.16, -0.08), "lean": 0.10, "twist": -0.50, "yaw": -1.10, "LA": Vector3(0.90, -0.14, -0.10), "LF": Vector3(0.93, -0.10, 0.30), "LH": Vector3(0.9, 0, 0.4), "RA": Vector3(0.60, -0.45, 0.50), "RF": Vector3(0.70, -0.30, -0.62), "RH": Vector3(0.7, -0.2, -0.7)}])],
		[0.36, null]],
	# A long stepping side kick, heel first, the body laid back away from it.
	"BOOGIE SHOE": [[0.0, null],
		[0.06, {"hip": Vector2(0.02, -0.04), "lean": 0.0, "roll": -0.12, "twist": 0.0, "yaw": -1.00, "head": 0.0, "LK": Vector3(0.28, 0.58, 0.04), "RK": Vector3(-0.12, G, 0.10), "LA": Vector3(0.45, -0.70, 0.35), "LF": Vector3(0.60, 0.50, -0.30), "LH": Vector3(0.5, 0.8, 0), "RA": Vector3(-0.45, -0.55, 0.55), "RF": Vector3(-0.30, 0.20, 0.80), "RH": Vector3(-0.2, 0.5, 0.8)}],
		[0.135, {"hip": Vector2(0.14, -0.03), "lean": 0.0, "roll": -0.52, "twist": 0.0, "yaw": -1.25, "head": -0.10, "LK": Vector3(1.05, 0.98, 0.0), "RK": Vector3(-0.12, G, 0.10), "LA": Vector3(0.62, -0.62, 0.30), "LF": Vector3(0.85, -0.35, -0.10), "LH": Vector3(0.9, -0.3, 0), "RA": Vector3(-0.78, 0.25, 0.50), "RF": Vector3(-0.85, 0.42, 0.25), "RH": Vector3(-0.8, 0.5, 0.2)}],
		[0.23, {"hip": Vector2(0.14, -0.03), "lean": 0.0, "roll": -0.50, "twist": 0.0, "yaw": -1.25, "head": -0.10, "LK": Vector3(1.04, 0.95, 0.0), "RK": Vector3(-0.12, G, 0.10), "LA": Vector3(0.62, -0.62, 0.30), "LF": Vector3(0.85, -0.35, -0.10), "LH": Vector3(0.9, -0.3, 0), "RA": Vector3(-0.78, 0.22, 0.50), "RF": Vector3(-0.85, 0.40, 0.25), "RH": Vector3(-0.8, 0.5, 0.2)}],
		[0.32, {"hip": Vector2(0.06, -0.04), "lean": 0.0, "roll": -0.15, "twist": 0.0, "yaw": -0.95, "head": 0.0, "LK": Vector3(0.42, 0.50, 0.05), "RK": Vector3(-0.12, G, 0.10), "LA": Vector3(0.45, -0.70, 0.35), "LF": Vector3(0.60, 0.40, -0.30), "LH": Vector3(0.5, 0.8, 0), "RA": Vector3(-0.45, -0.55, 0.55), "RF": Vector3(-0.30, 0.10, 0.80), "RH": Vector3(-0.2, 0.5, 0.8)}],
		[0.42, null]],
	# The disco point: hip out, one arm punched up on the diagonal, the other hand on his hip.
	"FEVER POINT": [[0.0, null],
		[0.055, {"hip": Vector2(0.0, -0.14), "lean": 0.10, "roll": 0.0, "twist": 0.0, "yaw": -1.20, "head": 0.15, "LK": Vector3(0.26, G, 0.06), "RK": Vector3(-0.26, G, 0.08), "LA": Vector3(-0.35, -0.85, -0.40), "LF": Vector3(-0.62, -0.68, -0.40), "LH": Vector3(-0.6, -0.7, -0.4), "RA": Vector3(-0.55, -0.75, 0.36), "RF": Vector3(0.75, -0.50, -0.42), "RH": Vector3(0.7, -0.6, -0.4)}],
		[0.115, {"hip": Vector2(-0.10, -0.02), "lean": 0.0, "roll": 0.12, "twist": 0.0, "yaw": -1.30, "head": -0.22, "LK": Vector3(0.30, G, 0.06), "RK": Vector3(-0.26, G, 0.08), "LA": Vector3(0.56, 0.82, -0.10), "LF": Vector3(0.58, 0.81, -0.05), "LH": Vector3(0.58, 0.81, 0), "RA": Vector3(-0.58, -0.74, 0.34), "RF": Vector3(0.78, -0.48, -0.40), "RH": Vector3(0.7, -0.6, -0.4)}],
		[0.23, {"hip": Vector2(-0.11, -0.02), "lean": 0.0, "roll": 0.13, "twist": 0.0, "yaw": -1.30, "head": -0.22, "LK": Vector3(0.30, G, 0.06), "RK": Vector3(-0.26, G, 0.08), "LA": Vector3(0.54, 0.83, -0.10), "LF": Vector3(0.56, 0.82, -0.05), "LH": Vector3(0.58, 0.81, 0), "RA": Vector3(-0.58, -0.74, 0.34), "RF": Vector3(0.78, -0.48, -0.40), "RH": Vector3(0.7, -0.6, -0.4)}],
		[0.40, null]],
	# Straight down into the splits, arms thrown up. Both legs hit along the floor.
	"FLOOR SPLIT": [[0.0, null],
		[0.05, {"hip": Vector2(0.0, -0.30), "lean": 0.05, "twist": 0.0, "yaw": -0.35, "head": 0.0, "LK": Vector3(0.62, G, 0.10), "RK": Vector3(-0.66, G, 0.10), "LP": -0.3, "RP": 0.3, "GW": 1.0, "LA": Vector3(-0.30, 0.30, 0.90), "LF": Vector3(-0.20, 0.70, 0.70), "LH": Vector3(-0.2, 0.9, 0.4), "RA": Vector3(0.30, 0.30, 0.90), "RF": Vector3(0.20, 0.70, 0.70), "RH": Vector3(0.2, 0.9, 0.4)}],
		[0.11, SPLIT],
		[0.30, m([SPLIT, {"hip": Vector2(0.0, -0.650)}])],
		[0.34, m([SPLIT, {"hip": Vector2(0.0, -0.56), "lean": 0.25, "RK": Vector3(-0.74, 0.17, 0.32), "LK": Vector3(0.62, 0.105, 0.08)}])],
		[0.38, m([SPLIT, {"hip": Vector2(-0.02, -0.52), "lean": 0.50, "LK": Vector3(0.40, G, 0.10), "RK": Vector3(-0.50, 0.16, 0.62), "LP": 0.0, "RP": 0.6}])],
		[0.44, null]],
	# Down on both knees and sliding, laid far back, arms wide.
	"KNEE SLIDE": [[0.0, null],
		[0.07, m([KNEEL, SLIDE, {"roll": -0.30, "hip": Vector2(0.38, -0.46)}])],
		[0.14, m([KNEEL, SLIDE])],
		[0.38, m([KNEEL, SLIDE, {"roll": -0.56}])],
		[0.56, null]],
	# ================= air =================
	# Tucked tight and turning over: a mirror ball.
	"MIRROR BALL": [[0.0, null],
		[0.06, m([BALL, {"roll": 0.5}])],
		[0.20, m([BALL, {"roll": 2.7}])],
		[0.35, m([BALL, {"roll": 5.3}])],
		[0.48, {"roll": TAU}]],
	# Both fists clasped overhead and brought down like an axe.
	"DROP THE BASS": [[0.0, null],
		[0.07, {"lean": -0.38, "twist": 0.0, "yaw": -0.32, "head": -0.20, "LA": Vector3(0.10, 0.97, 0.22), "LF": Vector3(-0.20, 0.96, -0.16), "LH": Vector3(-0.2, 0.9, -0.3), "RA": Vector3(0.10, 0.97, 0.22), "RF": Vector3(-0.20, 0.96, -0.16), "RH": Vector3(-0.2, 0.9, -0.3), "LK": Vector3(-0.30, 0.34, 0.10), "RK": Vector3(-0.20, 0.42, 0.10)}],
		[0.13, {"lean": 0.45, "twist": 0.0, "yaw": -0.28, "head": 0.0, "LA": Vector3(0.95, -0.20, 0.18), "LF": Vector3(0.96, -0.25, -0.16), "LH": Vector3(0.9, -0.4, -0.2), "RA": Vector3(0.95, -0.20, 0.18), "RF": Vector3(0.96, -0.25, -0.16), "RH": Vector3(0.9, -0.4, -0.2), "LK": Vector3(0.12, 0.30, 0.10), "RK": Vector3(0.26, 0.38, 0.10)}],
		[0.23, {"lean": 0.62, "twist": 0.0, "yaw": -0.28, "head": 0.10, "LA": Vector3(0.86, -0.48, 0.18), "LF": Vector3(0.84, -0.52, -0.16), "LH": Vector3(0.8, -0.6, -0.2), "RA": Vector3(0.86, -0.48, 0.18), "RF": Vector3(0.84, -0.52, -0.16), "RH": Vector3(0.8, -0.6, -0.2), "LK": Vector3(0.16, 0.30, 0.10), "RK": Vector3(0.30, 0.38, 0.10)}],
		[0.44, null]],
	# Flat and face down, both legs driven out behind him. Poses in his own frame; the roll lays him flat.
	"BACKSPIN": [[0.0, null],
		[0.065, {"roll": 0.95, "lean": 0.30, "twist": 0.0, "yaw": -0.20, "head": -0.30, "LA": Vector3(0.50, 0.70, 0.45), "LF": Vector3(0.40, 0.90, 0.10), "LH": Vector3(0.3, 0.9, 0), "RA": Vector3(0.50, 0.70, 0.45), "RF": Vector3(0.40, 0.90, 0.10), "RH": Vector3(0.3, 0.9, 0), "LK": Vector3(0.22, 0.52, 0.09), "RK": Vector3(0.26, 0.58, 0.09)}],
		[0.12, {"roll": 1.50, "lean": -0.16, "twist": 0.0, "yaw": -0.20, "head": -0.55, "LA": Vector3(0.12, 0.98, 0.28), "LF": Vector3(0.05, 1.0, 0.10), "LH": Vector3(0, 1, 0), "RA": Vector3(0.12, 0.98, 0.28), "RF": Vector3(0.05, 1.0, 0.10), "RH": Vector3(0, 1, 0), "LK": Vector3(-0.06, 0.13, 0.07), "RK": Vector3(0.0, 0.16, 0.07), "LP": 1.2, "RP": 1.2, "GW": 1.0}],
		[0.23, {"roll": 1.50, "lean": -0.16, "twist": 0.0, "yaw": -0.20, "head": -0.55, "LA": Vector3(0.12, 0.98, 0.28), "LF": Vector3(0.05, 1.0, 0.10), "LH": Vector3(0, 1, 0), "RA": Vector3(0.12, 0.98, 0.28), "RF": Vector3(0.05, 1.0, 0.10), "RH": Vector3(0, 1, 0), "LK": Vector3(-0.06, 0.13, 0.07), "RK": Vector3(0.0, 0.16, 0.07), "LP": 1.2, "RP": 1.2, "GW": 1.0}],
		[0.44, null]],
	# One straight line, one arm driven straight up.
	"TREBLE": [[0.0, null],
		[0.05, {"lean": 0.22, "twist": -0.2, "yaw": -0.32, "head": -0.10, "LA": Vector3(0.10, -0.90, 0.40), "LF": Vector3(0.30, -0.60, 0.20), "LH": Vector3(0.3, -0.6, 0.2), "RA": Vector3(0.10, -0.95, 0.25), "RF": Vector3(0.40, 0.85, -0.20), "RH": Vector3(0.2, 1.0, 0), "LK": Vector3(-0.08, 0.40, 0.09), "RK": Vector3(0.10, 0.48, 0.09)}],
		[0.105, m([LINE, {"head": -0.42, "LA": Vector3(0.02, -1.0, 0.13), "LF": Vector3(0.02, -1.0, 0.04), "LH": Vector3(0, -1, 0), "RA": Vector3(0.02, 1.0, 0.07), "RF": Vector3(0.0, 1.0, 0.0), "RH": Vector3(0, 1, 0)}])],
		[0.21, m([LINE, {"head": -0.42, "LA": Vector3(0.02, -1.0, 0.13), "LF": Vector3(0.02, -1.0, 0.04), "LH": Vector3(0, -1, 0), "RA": Vector3(0.02, 1.0, 0.07), "RF": Vector3(0.0, 1.0, 0.0), "RH": Vector3(0, 1, 0)}])],
		[0.42, null]],
	# The needle comes down: legs pressed together, toes first, arms streaming up behind him.
	"NEEDLE DROP": [[0.0, null],
		[0.10, {"lean": 0.25, "roll": 0.0, "twist": 0.0, "yaw": -0.32, "head": 0.25, "LA": Vector3(-0.10, -0.20, 0.97), "LF": Vector3(0.10, 0.50, 0.85), "LH": Vector3(0, 0.8, 0.6), "RA": Vector3(-0.10, -0.20, 0.97), "RF": Vector3(0.10, 0.50, 0.85), "RH": Vector3(0, 0.8, 0.6), "LK": Vector3(0.04, 0.58, 0.07), "RK": Vector3(0.10, 0.62, 0.07)}],
		[0.16, m([LINE, {"lean": -0.34, "roll": -0.30, "head": 0.50, "LA": Vector3(-0.66, 0.62, 0.42), "LF": Vector3(-0.78, 0.55, 0.28), "LH": Vector3(-0.8, 0.5, 0.2), "RA": Vector3(-0.66, 0.62, 0.42), "RF": Vector3(-0.78, 0.55, 0.28), "RH": Vector3(-0.8, 0.5, 0.2)}])],
		[0.62, m([LINE, {"lean": -0.34, "roll": -0.30, "head": 0.50, "LA": Vector3(-0.66, 0.62, 0.42), "LF": Vector3(-0.78, 0.55, 0.28), "LH": Vector3(-0.8, 0.5, 0.2), "RA": Vector3(-0.66, 0.62, 0.42), "RF": Vector3(-0.78, 0.55, 0.28), "RH": Vector3(-0.8, 0.5, 0.2)}])]],
	# ================= B-Side ground: sword cuts =================
	# Two short cuts, out and back, like scratching a record.
	"SCRATCH": [[0.0, null],
		[0.055, m([STEP, L_GUARD, {"hip": Vector2(0.0, -0.16), "lean": 0.05, "twist": -0.30, "yaw": -0.45, "RA": Vector3(0.20, 0.55, 0.65), "RF": Vector3(0.10, 0.95, 0.25), "RH": Vector3(0, 1, 0.1), "BL": Vector3(-0.45, 0.88, 0.10)}])],
		[0.105, m([STEP, L_BACK, {"hip": Vector2(0.10, -0.18), "lean": 0.24, "twist": 0.62, "yaw": -0.32, "RA": Vector3(0.90, -0.20, 0.22), "RF": Vector3(0.96, -0.26, 0.0), "RH": Vector3(0.95, -0.3, 0), "BL": Vector3(0.92, -0.38, 0.0)}])],
		[0.17, m([STEP, L_BACK, {"hip": Vector2(0.10, -0.18), "lean": 0.24, "twist": 0.58, "yaw": -0.32, "RA": Vector3(0.86, -0.32, 0.22), "RF": Vector3(0.90, -0.42, 0.0), "RH": Vector3(0.9, -0.4, 0), "BL": Vector3(0.84, -0.54, 0.0)}])],
		[0.245, m([STEP, L_BACK, {"hip": Vector2(0.06, -0.14), "lean": 0.04, "twist": 0.16, "yaw": -0.42, "head": -0.10, "RA": Vector3(0.74, 0.42, 0.36), "RF": Vector3(0.60, 0.78, 0.12), "RH": Vector3(0.5, 0.85, 0), "BL": Vector3(0.30, 0.95, 0.0)}])],
		[0.32, m([STEP, L_BACK, {"hip": Vector2(0.06, -0.14), "lean": 0.02, "twist": 0.12, "yaw": -0.42, "head": -0.10, "RA": Vector3(0.70, 0.46, 0.36), "RF": Vector3(0.52, 0.83, 0.12), "RH": Vector3(0.4, 0.9, 0), "BL": Vector3(0.16, 0.98, 0.0)}])],
		[0.52, null]],
	# A long lunge, arm and blade in one line. His longest reach.
	"LONG PLAY": [[0.0, null],
		[0.09, m([L_GUARD, {"hip": Vector2(-0.10, -0.20), "lean": 0.10, "twist": -0.62, "yaw": -0.55, "head": 0.0, "RA": Vector3(-0.50, -0.72, 0.42), "RF": Vector3(0.72, -0.12, 0.30), "RH": Vector3(0.9, 0, 0.1), "BL": Vector3(0.99, 0.08, 0.0), "LK": Vector3(-0.30, G, 0.15), "RK": Vector3(0.20, G, 0.13), "LA": Vector3(0.78, -0.25, 0.40), "LF": Vector3(0.95, 0.10, 0.10), "LH": Vector3(0.9, 0.3, 0)}])],
		[0.175, m([L_BACK, {"hip": Vector2(0.30, -0.30), "lean": 0.50, "twist": 0.86, "yaw": -0.20, "head": -0.32, "RA": Vector3(0.99, 0.02, 0.10), "RF": Vector3(1.0, 0.03, 0.0), "RH": Vector3(1, 0, 0), "BL": Vector3(1.0, 0.03, 0.0), "LK": Vector3(-0.52, 0.165, 0.14), "RK": Vector3(0.62, G, 0.12), "LP": 0.45, "RP": 0.0, "GW": 1.0, "LA": Vector3(-0.86, -0.30, 0.40), "LF": Vector3(-0.95, -0.20, 0.20), "LH": Vector3(-1, -0.1, 0.1)}])],
		[0.28, m([L_BACK, {"hip": Vector2(0.30, -0.30), "lean": 0.48, "twist": 0.84, "yaw": -0.20, "head": -0.32, "RA": Vector3(0.99, 0.0, 0.10), "RF": Vector3(1.0, 0.01, 0.0), "RH": Vector3(1, 0, 0), "BL": Vector3(1.0, 0.01, 0.0), "LK": Vector3(-0.52, 0.165, 0.14), "RK": Vector3(0.62, G, 0.12), "LP": 0.45, "RP": 0.0, "GW": 1.0, "LA": Vector3(-0.86, -0.32, 0.40), "LF": Vector3(-0.95, -0.22, 0.20), "LH": Vector3(-1, -0.1, 0.1)}])],
		[0.46, m([L_GUARD, {"hip": Vector2(0.14, -0.24), "lean": 0.28, "twist": 0.50, "yaw": -0.36, "head": -0.12, "RA": Vector3(0.62, -0.62, 0.30), "RF": Vector3(0.94, -0.20, 0.10), "RH": Vector3(1, 0, 0), "BL": Vector3(0.90, 0.40, 0.0), "LK": Vector3(-0.40, G, 0.15), "RK": Vector3(0.44, G, 0.13)}])],
		[0.62, null]],
	# A rising cut from the floor to straight overhead. Launcher.
	"HIGH CUT": [[0.0, null],
		[0.10, m([WIDE, L_GUARD, {"hip": Vector2(-0.02, -0.30), "lean": 0.40, "twist": -0.36, "yaw": -0.45, "head": -0.10, "RA": Vector3(0.10, -0.95, 0.30), "RF": Vector3(0.45, -0.86, 0.15), "RH": Vector3(0.6, -0.8, 0), "BL": Vector3(0.62, -0.78, 0.0)}])],
		[0.165, m([WIDE, L_BACK, {"hip": Vector2(0.06, -0.16), "lean": 0.12, "twist": 0.40, "yaw": -0.36, "head": -0.16, "RA": Vector3(0.86, 0.05, 0.25), "RF": Vector3(0.88, 0.45, 0.05), "RH": Vector3(0.8, 0.6, 0), "BL": Vector3(0.78, 0.62, 0.0)}])],
		[0.225, m([WIDE, L_BACK, {"hip": Vector2(0.06, -0.03), "lean": -0.14, "twist": 0.55, "yaw": -0.40, "head": -0.34, "RA": Vector3(0.30, 0.93, 0.18), "RF": Vector3(0.10, 0.99, 0.05), "RH": Vector3(0, 1, 0), "BL": Vector3(-0.06, 1.0, 0.0)}])],
		[0.32, m([WIDE, L_BACK, {"hip": Vector2(0.06, -0.03), "lean": -0.16, "twist": 0.55, "yaw": -0.40, "head": -0.34, "RA": Vector3(0.26, 0.95, 0.18), "RF": Vector3(0.04, 1.0, 0.05), "RH": Vector3(0, 1, 0), "BL": Vector3(-0.16, 0.98, 0.0)}])],
		[0.60, null]],
	# Down on one knee, the blade swept round along the floor.
	"LOW END": [[0.0, null],
		[0.08, m([L_GUARD, {"hip": Vector2(-0.06, -0.39), "lean": 0.30, "twist": -0.72, "yaw": -0.55, "head": -0.10, "LK": Vector3(-0.40, 0.225, 0.13), "RK": Vector3(0.27, G, 0.13), "LP": 0.85, "RP": 0.0, "GW": 1.0, "RA": Vector3(-0.45, -0.66, 0.60), "RF": Vector3(-0.50, -0.55, 0.66), "RH": Vector3(-0.5, -0.5, 0.7), "BL": Vector3(-0.70, -0.22, 0.68)}])],
		[0.15, m([L_BACK, {"hip": Vector2(0.0, -0.41), "lean": 0.46, "twist": 0.0, "yaw": -0.45, "head": -0.16, "LK": Vector3(-0.40, 0.225, 0.13), "RK": Vector3(0.27, G, 0.13), "LP": 0.85, "RP": 0.0, "GW": 1.0, "RA": Vector3(0.40, -0.72, 0.56), "RF": Vector3(0.62, -0.50, 0.60), "RH": Vector3(0.6, -0.4, 0.7), "BL": Vector3(0.50, -0.26, 0.82)}])],
		[0.21, m([L_BACK, {"hip": Vector2(0.06, -0.41), "lean": 0.56, "twist": 0.74, "yaw": -0.32, "head": -0.22, "LK": Vector3(-0.40, 0.225, 0.13), "RK": Vector3(0.27, G, 0.13), "LP": 0.85, "RP": 0.0, "GW": 1.0, "RA": Vector3(0.74, -0.64, 0.18), "RF": Vector3(0.92, -0.38, 0.0), "RH": Vector3(1, -0.2, 0), "BL": Vector3(0.99, -0.13, 0.0)}])],
		[0.29, m([L_BACK, {"hip": Vector2(0.06, -0.41), "lean": 0.56, "twist": 0.86, "yaw": -0.30, "head": -0.22, "LK": Vector3(-0.40, 0.225, 0.13), "RK": Vector3(0.27, G, 0.13), "LP": 0.85, "RP": 0.0, "GW": 1.0, "RA": Vector3(0.74, -0.60, -0.05), "RF": Vector3(0.86, -0.36, -0.30), "RH": Vector3(0.9, -0.2, -0.3), "BL": Vector3(0.88, -0.08, -0.46)}])],
		[0.58, null]],
	# A running slash that carries him through.
	"CUT THE TRACK": [[0.0, null],
		[0.07, m([L_GUARD, {"hip": Vector2(0.08, -0.26), "lean": 0.62, "twist": -0.50, "yaw": -0.25, "head": -0.40, "LK": Vector3(-0.46, 0.26, 0.12), "RK": Vector3(0.34, G, 0.12), "RA": Vector3(-0.40, -0.82, 0.40), "RF": Vector3(-0.62, -0.62, 0.48), "RH": Vector3(-0.7, -0.5, 0.5), "BL": Vector3(-0.90, -0.10, 0.42)}])],
		[0.15, m([L_BACK, {"hip": Vector2(0.14, -0.26), "lean": 0.55, "twist": 0.40, "yaw": -0.25, "head": -0.36, "LK": Vector3(-0.50, 0.20, 0.12), "RK": Vector3(0.44, G, 0.12), "RA": Vector3(0.72, -0.36, 0.55), "RF": Vector3(0.92, -0.05, 0.36), "RH": Vector3(0.9, 0.1, 0.3), "BL": Vector3(0.80, 0.16, 0.56)}])],
		[0.24, m([L_BACK, {"hip": Vector2(0.16, -0.24), "lean": 0.42, "twist": 0.90, "yaw": -0.25, "head": -0.30, "LK": Vector3(-0.50, 0.18, 0.12), "RK": Vector3(0.46, G, 0.12), "LP": 0.4, "GW": 1.0, "RA": Vector3(0.78, 0.40, 0.42), "RF": Vector3(0.74, 0.64, 0.16), "RH": Vector3(0.7, 0.7, 0), "BL": Vector3(0.52, 0.84, 0.10)}])],
		[0.42, m([L_BACK, {"hip": Vector2(0.14, -0.24), "lean": 0.40, "twist": 0.88, "yaw": -0.25, "head": -0.28, "LK": Vector3(-0.48, G, 0.13), "RK": Vector3(0.44, G, 0.12), "RA": Vector3(0.76, 0.42, 0.42), "RF": Vector3(0.70, 0.68, 0.16), "RH": Vector3(0.7, 0.7, 0), "BL": Vector3(0.46, 0.88, 0.10)}])],
		[0.66, null]],
	# ================= specials =================
	# A backhand snap of the far hand sends one record out flat.
	"Spin a Record": [[0.0, null],
		[0.07, m([STEP, {"hip": Vector2(-0.04, -0.08), "lean": 0.05, "twist": 0.62, "yaw": -0.60, "head": 0.0, "LA": Vector3(0.60, -0.30, -0.74), "LF": Vector3(-0.30, 0.30, -0.90), "LH": Vector3(-0.5, 0.2, -0.8)}])],
		[0.14, m([STEP, {"hip": Vector2(0.08, -0.08), "lean": 0.14, "twist": -0.70, "yaw": -0.30, "head": -0.05, "LA": Vector3(0.88, -0.36, 0.30), "LF": Vector3(0.98, -0.16, 0.10), "LH": Vector3(1, 0.0, 0)}])],
		[0.25, m([STEP, {"hip": Vector2(0.08, -0.08), "lean": 0.12, "twist": -0.64, "yaw": -0.30, "head": -0.05, "LA": Vector3(0.86, -0.30, 0.40), "LF": Vector3(0.96, -0.06, 0.22), "LH": Vector3(1, 0.1, 0.1)}])],
		[0.42, null]],
	# A blurred dash, then a flying kick.
	"Fast Forward": [[0.0, null],
		[0.045, {"hip": Vector2(0.10, -0.20), "lean": 0.74, "roll": 0.0, "twist": 0.10, "yaw": -0.16, "head": -0.50, "LA": Vector3(-0.80, -0.50, 0.32), "LF": Vector3(-0.92, -0.32, 0.20), "LH": Vector3(-1, -0.2, 0.1), "RA": Vector3(-0.76, -0.54, 0.36), "RF": Vector3(-0.90, -0.34, 0.26), "RH": Vector3(-1, -0.2, 0.2), "BL": Vector3(-0.92, -0.25, 0.30), "LK": Vector3(-0.48, 0.32, 0.10), "RK": Vector3(0.30, 0.20, 0.10)}],
		[0.20, {"hip": Vector2(0.10, -0.18), "lean": 0.70, "roll": 0.0, "twist": -0.10, "yaw": -0.16, "head": -0.50, "LA": Vector3(-0.80, -0.50, 0.32), "LF": Vector3(-0.92, -0.32, 0.20), "LH": Vector3(-1, -0.2, 0.1), "RA": Vector3(-0.76, -0.54, 0.36), "RF": Vector3(-0.90, -0.34, 0.26), "RH": Vector3(-1, -0.2, 0.2), "BL": Vector3(-0.92, -0.25, 0.30), "LK": Vector3(0.28, 0.22, 0.10), "RK": Vector3(-0.50, 0.34, 0.10)}],
		[0.255, {"hip": Vector2(0.08, 0.16), "lean": 0.0, "roll": -0.50, "twist": 0.0, "yaw": -0.85, "head": 0.05, "LA": Vector3(0.30, -0.50, 0.80), "LF": Vector3(0.60, 0.40, 0.50), "LH": Vector3(0.6, 0.6, 0.3), "RA": Vector3(-0.70, 0.10, 0.70), "RF": Vector3(-0.80, 0.40, 0.45), "RH": Vector3(-0.8, 0.5, 0.3), "BL": Vector3(-0.85, 0.45, 0.25), "LK": Vector3(1.00, 0.90, 0.0), "RK": Vector3(0.12, 0.62, 0.10)}],
		[0.42, {"hip": Vector2(0.08, 0.16), "lean": 0.0, "roll": -0.48, "twist": 0.0, "yaw": -0.85, "head": 0.05, "LA": Vector3(0.30, -0.50, 0.80), "LF": Vector3(0.60, 0.40, 0.50), "LH": Vector3(0.6, 0.6, 0.3), "RA": Vector3(-0.70, 0.10, 0.70), "RF": Vector3(-0.80, 0.40, 0.45), "RH": Vector3(-0.8, 0.5, 0.3), "BL": Vector3(-0.85, 0.45, 0.25), "LK": Vector3(1.00, 0.88, 0.0), "RK": Vector3(0.12, 0.62, 0.10)}],
		[0.54, {"hip": Vector2(0.02, -0.16), "lean": 0.30, "roll": 0.0, "twist": 0.0, "yaw": -0.50, "head": -0.1, "LK": Vector3(0.24, G, 0.12), "RK": Vector3(-0.22, G, 0.13)}],
		[0.74, null]],
	# Up like a top: upright, both arms out, turning.
	"45 RPM": [[0.0, null],
		[0.05, {"hip": Vector2(0, -0.16), "lean": 0.16, "twist": 0.0, "yaw": 0.60, "head": 0.0, "LA": Vector3(0.40, -0.60, 0.50), "LF": Vector3(0.50, 0.30, -0.70), "LH": Vector3(0.3, 0.3, -0.8), "RA": Vector3(0.40, -0.60, 0.50), "RF": Vector3(0.50, 0.30, -0.70), "RH": Vector3(0.3, 0.3, -0.8)}],
		[0.12, m([TOP, {"yaw": -1.6}])],
		[0.30, m([TOP, {"yaw": -9.2}])],
		[0.50, m([TOP, {"yaw": -16.2}])],
		[0.66, {"yaw": YAW - TAU * 3.0}]],
	# He draws the ninjato from over his shoulder: the blade comes out and whips up and forward.
	"Flip to B-Side": [[0.0, null],
		[0.095, m([STEP, L_GUARD, {"hip": Vector2(-0.02, -0.12), "lean": 0.04, "twist": -0.30, "yaw": -0.55, "head": 0.0, "GR": 1.0, "RA": Vector3(0.40, 0.80, 0.45), "RF": Vector3(-0.80, 0.40, -0.40), "RH": Vector3(-0.5, 0.5, -0.6), "BL": Vector3(-0.30, 0.90, 0.30)}])],
		[0.135, m([STEP, L_GUARD, {"hip": Vector2(0.03, -0.10), "lean": 0.0, "twist": 0.10, "yaw": -0.45, "head": -0.14, "GR": 0.0, "RA": Vector3(0.30, 0.92, 0.25), "RF": Vector3(-0.10, 0.98, 0.15), "RH": Vector3(0, 1, 0), "BL": Vector3(-0.42, 0.90, 0.10)}])],
		[0.175, m([STEP, L_BACK, {"hip": Vector2(0.08, -0.16), "lean": 0.16, "twist": 0.55, "yaw": -0.34, "head": -0.16, "GR": 0.0, "RA": Vector3(0.84, 0.50, 0.20), "RF": Vector3(0.86, 0.50, 0.05), "RH": Vector3(0.85, 0.5, 0), "BL": Vector3(0.76, 0.65, 0.0)}])],
		[0.215, m([STEP, L_BACK, {"hip": Vector2(0.12, -0.26), "lean": 0.36, "twist": 0.74, "yaw": -0.30, "head": -0.24, "GR": 0.0, "RA": Vector3(0.88, -0.30, 0.22), "RF": Vector3(0.95, -0.28, 0.05), "RH": Vector3(0.95, -0.3, 0), "BL": Vector3(0.96, -0.27, 0.0)}])],
		[0.31, m([STEP, L_BACK, {"hip": Vector2(0.12, -0.26), "lean": 0.36, "twist": 0.70, "yaw": -0.30, "head": -0.24, "GR": 0.0, "RA": Vector3(0.86, -0.36, 0.22), "RF": Vector3(0.92, -0.38, 0.05), "RH": Vector3(0.9, -0.4, 0), "BL": Vector3(0.92, -0.39, 0.0)}])],
		[0.60, null]],
	# The blade goes home over his shoulder and he turns it into a spin kick.
	"Flip to A-Side": [[0.0, null],
		[0.06, m([{"hip": Vector2(0.0, -0.08), "lean": 0.0, "twist": -0.20, "yaw": -0.45, "head": 0.0, "GR": 0.35, "RA": Vector3(0.30, 0.92, 0.25), "RF": Vector3(-0.30, 0.90, 0.20), "RH": Vector3(-0.3, 0.9, 0), "BL": Vector3(-0.50, 0.30, -0.30), "LA": Vector3(0.30, -0.80, 0.50), "LF": Vector3(0.60, 0.20, 0.30), "LH": Vector3(0.6, 0.5, 0.2), "LK": Vector3(-0.06, G, 0.09), "RK": Vector3(0.20, G, 0.12)}])],
		[0.115, m([{"hip": Vector2(0.0, -0.08), "lean": 0.0, "twist": -0.30, "yaw": -0.45, "head": 0.0, "GR": 1.0, "RA": Vector3(0.40, 0.80, 0.45), "RF": Vector3(-0.80, 0.40, -0.40), "RH": Vector3(-0.5, 0.5, -0.6), "BL": Vector3(-0.50, -0.30, -0.30), "LA": Vector3(0.30, -0.80, 0.50), "LF": Vector3(0.60, 0.20, 0.30), "LH": Vector3(0.6, 0.5, 0.2), "LK": Vector3(-0.06, G, 0.09), "RK": Vector3(0.20, G, 0.12)}])],
		[0.19, m([{"hip": Vector2(0.02, -0.05), "lean": -0.10, "roll": -0.20, "twist": 0.0, "yaw": -3.20, "head": 0.0, "GR": 0.0, "RA": Vector3(0.10, -0.30, 0.95), "RF": Vector3(0.20, 0.20, 0.95), "RH": Vector3(0.2, 0.4, 0.9), "LA": Vector3(0.10, -0.30, 0.95), "LF": Vector3(0.20, 0.20, 0.95), "LH": Vector3(0.2, 0.4, 0.9), "LK": Vector3(-0.04, G, 0.08), "RK": Vector3(0.50, 0.60, 0.08)}])],
		[0.27, m([{"hip": Vector2(0.06, -0.03), "lean": -0.16, "roll": -0.32, "twist": 0.0, "yaw": -6.10, "head": 0.0, "GR": 0.0, "RA": Vector3(0.10, -0.30, 0.95), "RF": Vector3(0.20, 0.20, 0.95), "RH": Vector3(0.2, 0.4, 0.9), "LA": Vector3(0.10, -0.30, 0.95), "LF": Vector3(0.20, 0.20, 0.95), "LH": Vector3(0.2, 0.4, 0.9), "LK": Vector3(-0.04, G, 0.08), "RK": Vector3(0.98, 0.96, 0.04)}])],
		[0.33, m([{"hip": Vector2(0.06, -0.03), "lean": -0.16, "roll": -0.30, "twist": 0.0, "yaw": YAW - TAU - 0.25, "head": 0.0, "GR": 0.0, "RA": Vector3(0.10, -0.30, 0.95), "RF": Vector3(0.20, 0.20, 0.95), "RH": Vector3(0.2, 0.4, 0.9), "LA": Vector3(0.10, -0.30, 0.95), "LF": Vector3(0.20, 0.20, 0.95), "LH": Vector3(0.2, 0.4, 0.9), "LK": Vector3(-0.04, G, 0.08), "RK": Vector3(0.96, 0.92, 0.04)}])],
		[0.42, m([{"hip": Vector2(0.03, -0.06), "lean": 0.0, "roll": -0.08, "twist": 0.0, "yaw": YAW - TAU, "head": 0.0, "GR": 0.0, "LK": Vector3(-0.08, G, 0.10), "RK": Vector3(0.40, 0.40, 0.08)}])],
		[0.58, {"yaw": YAW - TAU}]],
	}

# The same air attacks and specials with the ninjato in his hand: only the sword arm and the blade change.
static func moves_b() -> Dictionary:
	var base := moves()
	var over := {
		"MIRROR BALL": {"RA": Vector3(0.80, 0.50, 0.30), "RF": Vector3(0.82, 0.55, 0.12), "RH": Vector3(0.8, 0.6, 0), "BL": Vector3(0.80, 0.60, 0.0)},
		"DROP THE BASS": [null, {"BL": Vector3(-0.50, 0.86, 0.0)}, {"BL": Vector3(0.93, -0.36, 0.0)}, {"BL": Vector3(0.74, -0.67, 0.0)}, null],
		"BACKSPIN": [null, {"RA": Vector3(0.0, -0.90, 0.42), "RF": Vector3(0.0, -0.95, 0.30), "RH": Vector3(0, -1, 0.1), "BL": Vector3(0.10, -0.99, 0.0)}, {"RA": Vector3(-0.30, -0.92, 0.24), "RF": Vector3(-0.34, -0.93, 0.12), "RH": Vector3(-0.4, -0.9, 0), "BL": Vector3(-0.89, -0.45, 0.0)}, {"RA": Vector3(-0.30, -0.92, 0.24), "RF": Vector3(-0.34, -0.93, 0.12), "RH": Vector3(-0.4, -0.9, 0), "BL": Vector3(-0.89, -0.45, 0.0)}, null],
		"TREBLE": [null, {"BL": Vector3(0.50, 0.86, 0.0)}, {"BL": Vector3(0.0, 1.0, 0.0)}, {"BL": Vector3(0.0, 1.0, 0.0)}, null],
		"NEEDLE DROP": [null, {"BL": Vector3(0.30, 0.90, 0.30)}, {"RA": Vector3(0.42, -0.88, 0.22), "RF": Vector3(0.55, -0.83, 0.10), "RH": Vector3(0.6, -0.8, 0), "BL": Vector3(0.70, -0.71, 0.0)}, {"RA": Vector3(0.42, -0.88, 0.22), "RF": Vector3(0.55, -0.83, 0.10), "RH": Vector3(0.6, -0.8, 0), "BL": Vector3(0.70, -0.71, 0.0)}],
		"Spin a Record": {"RA": Vector3(-0.30, -0.85, 0.45), "RF": Vector3(-0.50, -0.70, 0.50), "RH": Vector3(-0.6, -0.6, 0.5), "BL": Vector3(-0.80, -0.45, 0.40)},
	}
	var out := {}
	for label in over:
		var keys: Array = []
		var src: Array = base[label]
		for i in src.size():
			var pose = src[i][1]
			var add = over[label][i] if over[label] is Array else over[label]
			if pose == null or add == null or (pose as Dictionary).size() < 4: keys.append(src[i])
			else: keys.append([src[i][0], m([pose, add])])
		out[label] = keys
	return out
