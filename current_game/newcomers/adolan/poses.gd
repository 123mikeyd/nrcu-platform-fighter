extends RefCounted
# Adolan's stance and moves, in real metres for his own body (see body.gd for his extra words).
# Arms and the horn are (forward, up, toward the camera on his right / away on his left);
# ankles are measured from the ground point under him.
const G := 0.078   # planted ankle
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# Broadside to the crowd so his eye and spiral read, the horn planted upright beside him.
const STAND := {
	"hip": Vector2(0, -0.012), "lean": 0.0, "twist": 0.0, "yaw": -1.05, "roll": 0.0, "head": 0.0,
	"LA": Vector3(0.25, -0.95, 0.05), "LF": Vector3(0.50, -0.86, -0.05), "LH": Vector3(0.5, -0.85, 0),
	"RA": Vector3(-0.50, -0.81, 0.29), "RF": Vector3(-0.70, 0.50, 0.50), "RH": Vector3(0, 1, 0),
	"LK": Vector3(0.09, G, 0.05), "RK": Vector3(-0.09, G, 0.05),
	"SD": Vector3(0.04, 1.0, 0.0), "SS": 0.0, "SM": 0.0, "T": 0.0, "BT": 0.0, "HT": 0.0, "HY": 0.0, "W": 0.0, "LT": 0.0, "RT": 0.0}
const RISE := {
	"hip": Vector2(0, 0), "lean": 0.0, "twist": 0.1, "yaw": -0.95, "head": 0.0, "T": 0.08, "HT": -0.05,
	"LA": Vector3(0.30, 0.55, 0.50), "LF": Vector3(0.25, 0.95, 0.10), "LH": Vector3(0.2, 1, 0),
	"RA": Vector3(-0.45, -0.70, 0.40), "RF": Vector3(-0.50, 0.60, 0.55),
	"LK": Vector3(0.11, 0.20, 0.05), "RK": Vector3(-0.07, 0.25, 0.05), "SD": Vector3(-0.10, 1.0, 0.0), "SS": 0.10}
const FALL := {
	"hip": Vector2(0, 0), "lean": 0.0, "twist": 0.0, "yaw": -1.05, "head": 0.0, "T": -0.06, "HT": 0.08,
	"LA": Vector3(0.20, 0.35, 0.85), "LF": Vector3(0.30, 0.85, 0.40), "LH": Vector3(0.2, 1, 0),
	"RA": Vector3(-0.50, -0.45, 0.60), "RF": Vector3(-0.45, 0.70, 0.50),
	"LK": Vector3(0.10, 0.13, 0.06), "RK": Vector3(-0.11, 0.17, 0.06), "SD": Vector3(0.10, 1.0, 0.0), "SS": 0.14}
const HURT := {
	"hip": Vector2(-0.03, -0.02), "lean": 0.0, "twist": -0.2, "yaw": -0.95, "head": 0.0, "T": -0.42, "HT": -0.22,
	"LA": Vector3(0.55, 0.20, 0.70), "LF": Vector3(0.75, 0.55, 0.30), "LH": Vector3(0.8, 0.5, 0),
	"RA": Vector3(-0.60, -0.50, 0.55), "RF": Vector3(-0.60, 0.50, 0.55), "SD": Vector3(-0.45, 0.88, 0.1), "SS": 0.12}
# Launched (timing shared: scripts/tumble_turn.gd). He is two discs on noodle legs, so he cannot tuck:
# he is flung back, then turns over like a thrown pinwheel, limbs out and waving, the horn turning
# with him. It turns backward; his WHEEL attack rolls forward with the horn couched.
const THROWN := {
	"hip": Vector2(-0.04, 0.0), "lean": 0.0, "twist": -0.2, "yaw": -0.95, "head": 0.0, "T": -0.58, "HT": -0.26,
	"LA": Vector3(0.70, 0.35, 0.55), "LF": Vector3(0.85, 0.45, 0.25), "LH": Vector3(0.8, 0.5, 0),
	"RA": Vector3(-0.45, -0.50, 0.60), "RF": Vector3(-0.30, 0.65, 0.55), "SD": Vector3(-0.55, 0.80, 0.1), "SS": 0.12,
	"LK": Vector3(0.17, 0.17, 0.05), "RK": Vector3(0.07, 0.21, 0.05)}
const TUMBLE := {
	"hip": Vector2(0, 0), "lean": 0.0, "twist": 0.0, "yaw": -1.05, "head": 0.0, "T": 0.0, "HT": 0.0,
	"LA": Vector3(0.60, 0.72, 0.30), "LF": Vector3(0.66, 0.74, 0.10), "LH": Vector3(0.5, 0.85, 0),
	"RA": Vector3(-0.60, 0.25, 0.60), "RF": Vector3(-0.70, 0.55, 0.40), "SD": Vector3(-0.30, 0.95, 0.0), "SS": 0.28,
	"LK": Vector3(0.17, 0.20, 0.05), "RK": Vector3(-0.17, 0.24, 0.05)}
const OPEN_OUT := {
	"hip": Vector2(0, 0), "lean": 0.0, "twist": 0.0, "yaw": -1.05, "head": 0.0, "T": 0.0, "HT": 0.05,
	"LA": Vector3(0.45, 0.80, 0.35), "LF": Vector3(0.50, 0.85, 0.10), "LH": Vector3(0.3, 0.95, 0),
	"RA": Vector3(-0.50, -0.45, 0.60), "RF": Vector3(-0.45, 0.70, 0.50), "SD": Vector3(0.0, 1.0, 0.0), "SS": 0.10,
	"LK": Vector3(0.12, 0.12, 0.06), "RK": Vector3(-0.12, 0.15, 0.06)}
# The mid-air jump: feet snatched up under him, then both legs shot down and the horn thrust up.
const HOP_UP := {
	"hip": Vector2(0, 0), "lean": 0.0, "twist": 0.0, "yaw": -1.0, "head": 0.0, "T": 0.16, "HT": 0.06,
	"LA": Vector3(0.20, -0.90, 0.35), "LF": Vector3(0.30, -0.90, 0.20), "LH": Vector3(0.3, -0.9, 0),
	"RA": Vector3(-0.50, -0.70, 0.40), "RF": Vector3(-0.50, 0.55, 0.55), "SD": Vector3(-0.14, 1.0, 0.0), "SS": -0.06,
	"LK": Vector3(0.10, 0.25, 0.05), "RK": Vector3(-0.04, 0.27, 0.05)}
const HOP_DOWN := {
	"hip": Vector2(0, 0.02), "lean": 0.0, "twist": 0.0, "yaw": -1.05, "head": 0.0, "T": -0.05, "HT": -0.08,
	"LA": Vector3(0.15, 0.97, 0.20), "LF": Vector3(0.10, 1.0, 0.05), "LH": Vector3(0, 1, 0),
	"RA": Vector3(-0.30, 0.20, 0.70), "RF": Vector3(-0.30, 0.90, 0.30), "SD": Vector3(0.0, 1.0, 0.0), "SS": 0.32,
	"LK": Vector3(0.05, G, 0.05), "RK": Vector3(-0.05, G + 0.012, 0.05)}
const CROUCH := {
	"hip": Vector2(0.30, -0.12), "lean": 0.0, "twist": 0.0, "yaw": -1.15, "head": 0.0, "T": -1.15, "HT": 0.15, "HY": 0.0,
	"LA": Vector3(0.70, -0.50, 0.20), "LF": Vector3(0.90, -0.10, 0.0), "LH": Vector3(1, 0, 0),
	"RA": Vector3(0.70, -0.50, 0.50), "RF": Vector3(0.90, -0.20, 0.30), "SD": Vector3(-1.0, 0.0, 0.05), "SS": 0.10,
	"LK": Vector3(0.44, G, 0.05), "RK": Vector3(0.33, G, 0.05), "LP": 0.0, "RP": 0.0, "GW": 1.0}
const LAND := {
	"hip": Vector2(0.0, -0.07), "T": 0.10, "HT": 0.06,
	"LK": Vector3(0.13, G, 0.06), "RK": Vector3(-0.13, G, 0.06), "LP": 0.0, "RP": 0.0, "GW": 1.0}

# The call: horn raised to the sky, mouthpiece at his face, the free hand pointing where they should go.
const BLOW := {
	"yaw": -1.0, "twist": 0.0, "T": -0.08, "HT": -0.14, "hip": Vector2(0, -0.01),
	"RA": Vector3(-0.20, 0.90, 0.35), "RF": Vector3(-0.40, 0.85, 0.35), "SD": Vector3(-0.20, 0.95, 0.20), "SS": 0.30, "SM": 1.0,
	"LA": Vector3(0.85, -0.10, 0.10), "LF": Vector3(1.0, 0.10, 0.0), "LH": Vector3(1, 0, 0),
	"LK": Vector3(0.11, G, 0.05), "RK": Vector3(-0.11, G, 0.05)}
# How long he blows depends on how long G is held, so the keys are made for each call.
static func horn_call(until: float, done: float) -> Array:
	return [[0.0, null], [0.12, BLOW], [maxf(until, 0.13), m([BLOW, {"T": -0.12, "HT": -0.18}])], [maxf(done, 0.2), null]]
static func lift_carried() -> Array:
	var ride := m([BLOW, {"T": 0.0, "HT": -0.20, "LA": Vector3(0.60, 0.50, 0.40), "LF": Vector3(0.70, 0.70, 0.20), "LK": Vector3(0.09, G, 0.05), "RK": Vector3(-0.09, G, 0.05)}])
	return [[0.0, null], [0.05, {"hip": Vector2(0, -0.05), "LK": Vector3(0.10, G, 0.05), "RK": Vector3(-0.10, G, 0.05)}], [0.14, ride], [0.50, ride], [0.66, null]]
const WHEEL := {
	"yaw": -1.45, "twist": 0.0, "W": 0.0, "T": 0.0, "BT": 0.0, "HT": 0.0, "hip": Vector2(0, 0),
	"LA": Vector3(0.90, 0.30, 0.10), "LF": Vector3(0.95, 0.30, 0.0), "LH": Vector3(1, 0.3, 0),
	"RA": Vector3(-0.90, 0.20, 0.20), "RF": Vector3(-0.80, 0.50, 0.30), "SD": Vector3(0.0, 1.0, 0.0), "SS": 0.0,
	"LK": Vector3(0.12, 0.17, 0.05), "RK": Vector3(-0.12, 0.17, 0.05)}
static func lift_solo() -> Array:
	return [[0.0, null], [0.06, m([WHEEL, {"W": 0.6}])], [0.30, m([WHEEL, {"W": 7.0}])], [0.52, m([WHEEL, {"W": 12.0}])], [0.66, {"W": 2.0 * TAU}]]
# ---- his brothers
const BROTHER_WHEEL := WHEEL
static func brother_charge() -> Array:
	var run := {"yaw": -0.90, "twist": 0.15, "T": 0.38, "HY": 0.10, "RA": Vector3(0.60, -0.60, 0.40), "RF": Vector3(1.0, -0.10, 0.10), "SD": Vector3(-1.0, 0.08, 0.0), "SS": -0.30, "LA": Vector3(-0.70, -0.40, 0.50), "LF": Vector3(-0.90, -0.20, 0.40), "LT": 1.0, "RT": 1.0}
	return [[0.0, null], [0.08, run], [99.0, run]]

static func moves() -> Dictionary:
	return {
	# ---- F, F, F: two pricks with the narrow end, then the bell comes down like a clapper
	"PRICK": [[0.0, null],
		[0.035, {"yaw": -0.80, "twist": 0.10, "T": -0.06, "RA": Vector3(-0.50, -0.60, 0.60), "RF": Vector3(0.10, 0.30, 0.95), "SD": Vector3(-0.55, 0.85, 0.0), "SS": 0.05, "LA": Vector3(0.50, -0.60, 0.30), "LF": Vector3(0.80, 0.30, 0.0)}],
		[0.08, {"yaw": -0.90, "twist": 0.15, "T": 0.14, "HY": 0.10, "hip": Vector2(0.03, -0.02), "RA": Vector3(0.75, -0.60, 0.30), "RF": Vector3(0.98, -0.20, 0.10), "SD": Vector3(-0.96, 0.28, 0.0), "SS": -0.12, "LA": Vector3(-0.30, -0.80, 0.40), "LF": Vector3(-0.50, -0.60, 0.50), "LK": Vector3(0.14, G, 0.05), "RK": Vector3(-0.10, G, 0.05)}],
		[0.15, {"yaw": -0.90, "twist": 0.14, "T": 0.13, "HY": 0.10, "hip": Vector2(0.03, -0.02), "RA": Vector3(0.74, -0.61, 0.30), "RF": Vector3(0.98, -0.21, 0.10), "SD": Vector3(-0.96, 0.27, 0.0), "SS": -0.11, "LA": Vector3(-0.30, -0.80, 0.40), "LF": Vector3(-0.50, -0.60, 0.50), "LK": Vector3(0.14, G, 0.05), "RK": Vector3(-0.10, G, 0.05)}],
		[0.28, null]],
	"PROD": [[0.0, null],
		[0.03, {"yaw": -0.92, "twist": 0.05, "T": 0.0, "RA": Vector3(-0.20, -0.50, 0.70), "RF": Vector3(0.60, 0.30, 0.70), "SD": Vector3(-0.98, -0.05, 0.0), "SS": 0.20, "LA": Vector3(0.40, -0.70, 0.30), "LF": Vector3(0.70, 0.20, 0.0), "LK": Vector3(0.14, G, 0.05), "RK": Vector3(-0.10, G, 0.05)}],
		[0.08, {"yaw": -0.90, "twist": 0.16, "T": 0.20, "HY": 0.10, "hip": Vector2(0.05, -0.02), "RA": Vector3(0.80, -0.20, 0.30), "RF": Vector3(1.0, 0.15, 0.10), "SD": Vector3(-0.99, -0.14, 0.0), "SS": -0.25, "LA": Vector3(-0.40, -0.75, 0.40), "LF": Vector3(-0.60, -0.50, 0.50), "LK": Vector3(0.17, G, 0.05), "RK": Vector3(-0.11, G, 0.05)}],
		[0.15, {"yaw": -0.90, "twist": 0.15, "T": 0.19, "HY": 0.10, "hip": Vector2(0.05, -0.02), "RA": Vector3(0.79, -0.21, 0.30), "RF": Vector3(1.0, 0.14, 0.10), "SD": Vector3(-0.99, -0.13, 0.0), "SS": -0.24, "LA": Vector3(-0.40, -0.75, 0.40), "LF": Vector3(-0.60, -0.50, 0.50), "LK": Vector3(0.17, G, 0.05), "RK": Vector3(-0.11, G, 0.05)}],
		[0.30, null]],
	"BELL RINGER": [[0.0, null],
		[0.09, {"yaw": -0.75, "twist": 0.0, "T": -0.20, "hip": Vector2(-0.02, -0.01), "RA": Vector3(-0.30, 0.70, 0.60), "RF": Vector3(-0.20, 0.95, 0.30), "SD": Vector3(-0.60, 0.80, 0.0), "SS": 0.20, "LA": Vector3(0.70, -0.30, 0.30), "LF": Vector3(0.90, 0.20, 0.10), "LK": Vector3(0.14, G, 0.05), "RK": Vector3(-0.10, G, 0.05)}],
		[0.15, {"yaw": -0.90, "twist": 0.15, "T": 0.30, "HY": 0.10, "hip": Vector2(0.06, -0.04), "RA": Vector3(0.80, 0.10, 0.40), "RF": Vector3(0.95, -0.25, 0.15), "SD": Vector3(0.95, -0.22, 0.0), "SS": 0.25, "LA": Vector3(-0.50, -0.60, 0.50), "LF": Vector3(-0.70, -0.30, 0.50), "LK": Vector3(0.16, G, 0.05), "RK": Vector3(-0.12, G, 0.05)}],
		[0.25, {"yaw": -0.90, "twist": 0.15, "T": 0.32, "HY": 0.10, "hip": Vector2(0.06, -0.04), "RA": Vector3(0.80, 0.05, 0.40), "RF": Vector3(0.95, -0.30, 0.15), "SD": Vector3(0.93, -0.32, 0.0), "SS": 0.25, "LA": Vector3(-0.50, -0.60, 0.50), "LF": Vector3(-0.70, -0.30, 0.50), "LK": Vector3(0.16, G, 0.05), "RK": Vector3(-0.12, G, 0.05)}],
		[0.37, {"yaw": -0.80, "twist": 0.10, "T": 0.10, "RA": Vector3(0.30, -0.50, 0.60), "RF": Vector3(0.50, 0.30, 0.70), "SD": Vector3(0.50, 0.80, 0.0), "SS": 0.10}],
		[0.52, null]],
	# ---- side + F: a fencer's lunge, turned edge-on behind the point
	"LANCE": [[0.0, null],
		[0.10, {"yaw": -0.95, "twist": -0.15, "T": -0.22, "HY": -0.10, "hip": Vector2(-0.05, -0.03), "RA": Vector3(-0.75, -0.40, 0.50), "RF": Vector3(-0.30, 0.20, 0.90), "SD": Vector3(-1.0, 0.02, 0.0), "SS": 0.30, "LA": Vector3(0.80, -0.10, 0.30), "LF": Vector3(0.95, 0.20, 0.10), "LH": Vector3(1, 0.3, 0), "LK": Vector3(0.10, G, 0.05), "RK": Vector3(-0.14, G, 0.05)}],
		[0.16, {"yaw": -0.85, "twist": 0.20, "T": 0.42, "HY": 0.10, "hip": Vector2(0.10, -0.06), "RA": Vector3(0.90, -0.30, 0.25), "RF": Vector3(1.0, 0.0, 0.10), "SD": Vector3(-1.0, 0.02, 0.0), "SS": -0.32, "LA": Vector3(-0.75, -0.30, 0.50), "LF": Vector3(-0.90, -0.10, 0.40), "LH": Vector3(-1, 0, 0), "LK": Vector3(0.22, G, 0.05), "RK": Vector3(-0.16, G, 0.05), "RP": 0.4}],
		[0.27, {"yaw": -0.85, "twist": 0.19, "T": 0.40, "HY": 0.10, "hip": Vector2(0.10, -0.06), "RA": Vector3(0.90, -0.31, 0.25), "RF": Vector3(1.0, -0.01, 0.10), "SD": Vector3(-1.0, 0.03, 0.0), "SS": -0.31, "LA": Vector3(-0.75, -0.30, 0.50), "LF": Vector3(-0.90, -0.10, 0.40), "LH": Vector3(-1, 0, 0), "LK": Vector3(0.22, G, 0.05), "RK": Vector3(-0.16, G, 0.05), "RP": 0.4}],
		[0.40, {"yaw": -0.70, "twist": 0.15, "T": 0.10, "hip": Vector2(0.03, -0.02), "RA": Vector3(0.20, -0.70, 0.50), "RF": Vector3(0.60, 0.20, 0.60), "SD": Vector3(-0.85, 0.50, 0.0), "SS": -0.05}],
		[0.52, null]],
	# ---- up + F: he springs and butts upward with his crown of spikes
	"SUN SPIKES": [[0.0, null],
		[0.06, {"hip": Vector2(0.0, -0.10), "yaw": -1.0, "T": 0.25, "HT": 0.20, "LK": Vector3(0.12, G, 0.05), "RK": Vector3(-0.12, G, 0.05), "LA": Vector3(-0.30, -0.90, 0.20), "LF": Vector3(-0.50, -0.80, 0.20), "SD": Vector3(-0.20, 0.97, 0.0), "SS": 0.15}],
		[0.12, {"hip": Vector2(0.10, 0.14), "yaw": -1.0, "T": 0.52, "HT": 0.42, "LK": Vector3(0.12, 0.15, 0.05), "RK": Vector3(-0.04, 0.12, 0.05), "LP": 0.5, "RP": 0.5, "LA": Vector3(-0.60, -0.60, 0.40), "LF": Vector3(-0.80, -0.50, 0.30), "RA": Vector3(-0.70, -0.50, 0.40), "RF": Vector3(-0.60, 0.40, 0.60), "SD": Vector3(-0.55, 0.82, 0.0), "SS": 0.20}],
		[0.24, {"hip": Vector2(0.10, 0.11), "yaw": -1.0, "T": 0.50, "HT": 0.40, "LK": Vector3(0.12, 0.12, 0.05), "RK": Vector3(-0.04, 0.10, 0.05), "LP": 0.5, "RP": 0.5, "LA": Vector3(-0.60, -0.60, 0.40), "LF": Vector3(-0.80, -0.50, 0.30), "RA": Vector3(-0.70, -0.50, 0.40), "RF": Vector3(-0.60, 0.40, 0.60), "SD": Vector3(-0.55, 0.82, 0.0), "SS": 0.20}],
		[0.34, {"hip": Vector2(0.02, -0.05), "T": 0.10, "HT": 0.05, "LK": Vector3(0.12, G, 0.05), "RK": Vector3(-0.12, G, 0.05)}],
		[0.46, null]],
	# ---- down + F: lying back like a setting sun, he shoots the horn along the floor like a cue
	"ANKLE BITER": [[0.0, null],
		[0.05, m([CROUCH, {"RA": Vector3(0.20, -0.60, 0.70), "RF": Vector3(0.70, -0.30, 0.60), "SS": 0.30}])],
		[0.11, m([CROUCH, {"hip": Vector2(0.34, -0.12), "T": -1.05, "RA": Vector3(0.90, -0.25, 0.30), "RF": Vector3(1.0, -0.10, 0.10), "SS": -0.35}])],
		[0.22, m([CROUCH, {"hip": Vector2(0.34, -0.12), "T": -1.05, "RA": Vector3(0.90, -0.26, 0.30), "RF": Vector3(1.0, -0.11, 0.10), "SS": -0.34}])],
		[0.36, m([CROUCH, {"SS": 0.05}])],
		[0.44, null]],
	# ---- running + F
	"JOUST": [[0.0, null],
		[0.06, {"yaw": -0.90, "twist": 0.15, "T": 0.45, "HY": 0.10, "hip": Vector2(0.04, -0.04), "RA": Vector3(0.60, -0.60, 0.40), "RF": Vector3(1.0, -0.10, 0.10), "SD": Vector3(-1.0, 0.06, 0.0), "SS": -0.30, "LA": Vector3(-0.70, -0.40, 0.50), "LF": Vector3(-0.90, -0.20, 0.40), "LK": Vector3(0.14, G, 0.05), "RK": Vector3(-0.20, 0.16, 0.05), "LT": 1.0, "RT": 1.0}],
		[0.32, {"yaw": -0.90, "twist": 0.15, "T": 0.42, "HY": 0.10, "hip": Vector2(0.04, -0.04), "RA": Vector3(0.60, -0.60, 0.40), "RF": Vector3(1.0, -0.10, 0.10), "SD": Vector3(-1.0, 0.05, 0.0), "SS": -0.30, "LA": Vector3(-0.70, -0.40, 0.50), "LF": Vector3(-0.90, -0.20, 0.40), "LK": Vector3(0.14, G, 0.05), "RK": Vector3(-0.20, 0.14, 0.05), "LT": 1.0, "RT": 1.0}],
		[0.54, null]],
	# ---- air
	"SUN WHEEL": [[0.0, null],
		[0.06, {"yaw": -1.45, "twist": 0.0, "W": 0.4, "T": 0.0, "BT": 0.0, "HT": 0.0, "LA": Vector3(0.90, 0.30, 0.10), "LF": Vector3(0.95, 0.30, 0.0), "LH": Vector3(1, 0.3, 0), "RA": Vector3(-0.90, 0.20, 0.20), "RF": Vector3(-0.80, 0.50, 0.30), "SD": Vector3(0.0, 1.0, 0.0), "SS": 0.0, "LK": Vector3(0.12, 0.17, 0.05), "RK": Vector3(-0.12, 0.17, 0.05)}],
		[0.20, {"yaw": -1.45, "twist": 0.0, "W": 3.3, "T": 0.0, "BT": 0.0, "HT": 0.0, "LA": Vector3(0.90, 0.30, 0.10), "LF": Vector3(0.95, 0.30, 0.0), "LH": Vector3(1, 0.3, 0), "RA": Vector3(-0.90, 0.20, 0.20), "RF": Vector3(-0.80, 0.50, 0.30), "SD": Vector3(0.0, 1.0, 0.0), "SS": 0.0, "LK": Vector3(0.12, 0.17, 0.05), "RK": Vector3(-0.12, 0.17, 0.05)}],
		[0.34, {"yaw": -1.45, "twist": 0.0, "W": 5.9, "T": 0.0, "BT": 0.0, "HT": 0.0, "LA": Vector3(0.90, 0.30, 0.10), "LF": Vector3(0.95, 0.30, 0.0), "LH": Vector3(1, 0.3, 0), "RA": Vector3(-0.90, 0.20, 0.20), "RF": Vector3(-0.80, 0.50, 0.30), "SD": Vector3(0.0, 1.0, 0.0), "SS": 0.0, "LK": Vector3(0.12, 0.17, 0.05), "RK": Vector3(-0.12, 0.17, 0.05)}],
		[0.50, {"W": TAU}]],
	"SKY LANCE": [[0.0, null],
		[0.07, {"yaw": -0.70, "T": -0.20, "RA": Vector3(-0.50, 0.20, 0.60), "RF": Vector3(0.20, 0.60, 0.70), "SD": Vector3(-0.70, 0.70, 0.0), "SS": 0.25, "LK": Vector3(0.10, 0.20, 0.05), "RK": Vector3(-0.06, 0.22, 0.05)}],
		[0.12, {"yaw": -0.90, "twist": 0.15, "T": 0.55, "HY": 0.1, "RA": Vector3(0.70, -0.60, 0.30), "RF": Vector3(0.90, -0.45, 0.10), "SD": Vector3(-0.82, 0.57, 0.0), "SS": -0.30, "LA": Vector3(-0.70, 0.10, 0.50), "LF": Vector3(-0.80, 0.40, 0.40), "LK": Vector3(-0.05, 0.14, 0.05), "RK": Vector3(-0.20, 0.20, 0.05)}],
		[0.23, {"yaw": -0.90, "twist": 0.15, "T": 0.53, "HY": 0.1, "RA": Vector3(0.70, -0.60, 0.30), "RF": Vector3(0.90, -0.45, 0.10), "SD": Vector3(-0.82, 0.57, 0.0), "SS": -0.30, "LA": Vector3(-0.70, 0.10, 0.50), "LF": Vector3(-0.80, 0.40, 0.40), "LK": Vector3(-0.05, 0.14, 0.05), "RK": Vector3(-0.20, 0.20, 0.05)}],
		[0.42, null]],
	"TOLL": [[0.0, null],
		[0.07, {"yaw": -1.0, "T": 0.15, "RA": Vector3(-0.20, 0.60, 0.70), "RF": Vector3(0.10, 0.90, 0.40), "SD": Vector3(0.30, 0.95, 0.0), "SS": 0.25, "LK": Vector3(0.10, 0.18, 0.05), "RK": Vector3(-0.08, 0.20, 0.05)}],
		[0.125, {"yaw": -1.20, "twist": -0.30, "T": -0.30, "RA": Vector3(-0.85, -0.20, 0.40), "RF": Vector3(-1.0, 0.0, 0.20), "SD": Vector3(-0.97, 0.22, 0.0), "SS": 0.28, "LA": Vector3(0.80, 0.0, 0.30), "LF": Vector3(0.90, 0.30, 0.10), "LK": Vector3(0.16, 0.15, 0.05), "RK": Vector3(0.02, 0.20, 0.05)}],
		[0.23, {"yaw": -1.20, "twist": -0.30, "T": -0.32, "RA": Vector3(-0.85, -0.25, 0.40), "RF": Vector3(-1.0, -0.05, 0.20), "SD": Vector3(-0.96, -0.08, 0.0), "SS": 0.28, "LA": Vector3(0.80, 0.0, 0.30), "LF": Vector3(0.90, 0.30, 0.10), "LK": Vector3(0.16, 0.15, 0.05), "RK": Vector3(0.02, 0.20, 0.05)}],
		[0.44, null]],
	"FANFARE": [[0.0, null],
		[0.07, {"T": -0.05, "RA": Vector3(-0.40, -0.60, 0.60), "RF": Vector3(-0.20, 0.50, 0.80), "SD": Vector3(0.0, 1.0, 0.0), "SS": -0.20, "LK": Vector3(0.10, 0.20, 0.05), "RK": Vector3(-0.08, 0.22, 0.05)}],
		[0.125, {"yaw": -1.0, "T": 0.0, "HT": -0.20, "RA": Vector3(-0.35, 0.85, 0.50), "RF": Vector3(-0.30, 0.95, 0.20), "SD": Vector3(-0.22, 1.0, 0.0), "SS": 0.35, "LA": Vector3(0.40, -0.70, 0.30), "LF": Vector3(0.50, -0.80, 0.10), "LK": Vector3(0.08, 0.10, 0.05), "RK": Vector3(-0.08, 0.12, 0.05)}],
		[0.24, {"yaw": -1.0, "T": 0.0, "HT": -0.20, "RA": Vector3(-0.35, 0.85, 0.50), "RF": Vector3(-0.30, 0.95, 0.20), "SD": Vector3(-0.22, 1.0, 0.0), "SS": 0.34, "LA": Vector3(0.40, -0.70, 0.30), "LF": Vector3(0.50, -0.80, 0.10), "LK": Vector3(0.08, 0.10, 0.05), "RK": Vector3(-0.08, 0.12, 0.05)}],
		[0.44, null]],
	"PIKE DROP": [[0.0, null],
		[0.11, {"yaw": -0.90, "T": 0.10, "RA": Vector3(-0.40, 0.40, 0.60), "RF": Vector3(0.0, 0.90, 0.50), "SD": Vector3(0.0, 1.0, 0.0), "SS": 0.30, "LK": Vector3(0.10, 0.20, 0.05), "RK": Vector3(-0.10, 0.20, 0.05)}],
		[0.17, {"yaw": -0.95, "twist": 0.15, "T": 0.12, "HT": 0.20, "RA": Vector3(0.20, -0.50, 0.80), "RF": Vector3(0.60, -0.30, 0.70), "SD": Vector3(-0.06, 1.0, 0.0), "SS": -0.38, "LA": Vector3(0.60, -0.50, -0.30), "LF": Vector3(0.30, -0.50, 0.80), "LK": Vector3(0.06, 0.17, 0.05), "RK": Vector3(-0.02, 0.14, 0.05)}],
		[0.62, {"yaw": -0.95, "twist": 0.15, "T": 0.12, "HT": 0.20, "RA": Vector3(0.20, -0.50, 0.80), "RF": Vector3(0.60, -0.30, 0.70), "SD": Vector3(-0.06, 1.0, 0.0), "SS": -0.38, "LA": Vector3(0.60, -0.50, -0.30), "LF": Vector3(0.30, -0.50, 0.80), "LK": Vector3(0.06, 0.17, 0.05), "RK": Vector3(-0.02, 0.14, 0.05)}]],
		# ---- specials
	"Horn Call": horn_call(0.50, 0.80),
	"Spear Vault": [[0.0, null],
		[0.08, {"yaw": -0.95, "T": 0.30, "hip": Vector2(0.03, -0.07), "RA": Vector3(0.30, 0.50, 0.80), "RF": Vector3(0.60, 0.70, 0.40), "LA": Vector3(0.60, 0.20, 0.40), "LF": Vector3(0.80, 0.50, 0.20), "LK": Vector3(0.12, G, 0.05), "RK": Vector3(-0.12, G, 0.05), "SD": Vector3(-0.75, 0.66, 0.0), "SS": -0.60}],
		[0.24, {"yaw": -1.10, "T": -0.75, "HT": 0.20, "hip": Vector2(0.05, 0.0), "RA": Vector3(0.10, 0.80, 0.60), "RF": Vector3(0.30, 0.90, 0.40), "LA": Vector3(0.50, 0.50, 0.60), "LF": Vector3(0.50, 0.85, 0.30), "LK": Vector3(0.30, 0.22, 0.05), "RK": Vector3(0.24, 0.14, 0.05), "LP": 0.3, "RP": 0.3, "SD": Vector3(-0.20, 0.98, 0.0), "SS": -0.60}],
		[0.36, {"yaw": -1.10, "T": -1.05, "HT": 0.25, "hip": Vector2(0.05, 0.0), "RA": Vector3(-0.30, 0.70, 0.60), "RF": Vector3(-0.50, 0.80, 0.40), "LA": Vector3(-0.30, 0.60, 0.60), "LF": Vector3(-0.20, 0.90, 0.30), "LK": Vector3(0.32, 0.22, 0.05), "RK": Vector3(0.26, 0.14, 0.05), "LP": 0.3, "RP": 0.3, "SD": Vector3(-0.80, 0.60, 0.0), "SS": -0.20}],
		[0.50, {"yaw": -1.10, "T": -0.90, "HT": 0.25, "hip": Vector2(0.05, 0.0), "RA": Vector3(-0.30, 0.70, 0.60), "RF": Vector3(-0.50, 0.80, 0.40), "LA": Vector3(-0.30, 0.60, 0.60), "LF": Vector3(-0.20, 0.90, 0.30), "LK": Vector3(0.30, 0.20, 0.05), "RK": Vector3(0.24, 0.13, 0.05), "LP": 0.3, "RP": 0.3, "SD": Vector3(-0.85, 0.50, 0.0), "SS": 0.0}],
		[0.60, {"yaw": -1.05, "T": -0.15, "HT": 0.0, "LK": Vector3(0.12, 0.11, 0.05), "RK": Vector3(-0.08, 0.12, 0.05), "SD": Vector3(-0.30, 0.95, 0.0), "SS": 0.10}],
		[0.70, null]],
	"Spiral Lift": lift_carried(),
	"Hypno Eye": [[0.0, null],
		[0.14, {"yaw": -1.30, "twist": 0.0, "T": 0.10, "HT": 0.10, "hip": Vector2(0.02, -0.04), "LA": Vector3(0.80, 0.30, 0.30), "LF": Vector3(0.90, 0.50, 0.0), "LH": Vector3(1, 0.3, 0), "RA": Vector3(-0.50, -0.70, 0.40), "RF": Vector3(-0.60, 0.50, 0.50), "SD": Vector3(-0.30, 0.95, 0.0), "SS": 0.05, "LK": Vector3(0.13, G, 0.05), "RK": Vector3(-0.13, G, 0.05)}],
		[0.26, {"yaw": -1.30, "twist": 0.0, "T": 0.22, "HT": 0.16, "hip": Vector2(0.04, -0.05), "LA": Vector3(0.90, 0.20, 0.20), "LF": Vector3(0.95, 0.35, 0.0), "LH": Vector3(1, 0.5, 0), "RA": Vector3(-0.50, -0.70, 0.40), "RF": Vector3(-0.60, 0.50, 0.50), "SD": Vector3(-0.35, 0.93, 0.0), "SS": 0.05, "LK": Vector3(0.13, G, 0.05), "RK": Vector3(-0.13, G, 0.05)}],
		[0.50, {"yaw": -1.30, "twist": 0.0, "T": 0.20, "HT": 0.14, "hip": Vector2(0.04, -0.05), "LA": Vector3(0.90, 0.25, 0.20), "LF": Vector3(0.95, 0.40, 0.0), "LH": Vector3(1, 0.5, 0), "RA": Vector3(-0.50, -0.70, 0.40), "RF": Vector3(-0.60, 0.50, 0.50), "SD": Vector3(-0.35, 0.93, 0.0), "SS": 0.05, "LK": Vector3(0.13, G, 0.05), "RK": Vector3(-0.13, G, 0.05)}],
		[0.70, null]],
	}
