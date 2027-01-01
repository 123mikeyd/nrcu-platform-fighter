extends RefCounted
# Emo's stance and moves, in the words of rig.gd: the whole capsule turned (yaw), pitched toward the opponent
# (tip) or toward the camera (bank), stretched (SY), and the top of him nodded (head), tilted (HB) or turned
# (HY). His arms are not in here at all: the hands never leave the pockets.
const S := -0.78          # the stance: three-quarters to the camera, so the one eye reads
const PROFILE := -0.15    # goggle straight at the opponent
const SQUARE := -1.45     # facing the camera, left shoulder to the opponent
const FLAT := 1.5708
const AIR := {"pv": 0.70, "PL": 0.0, "floor": 0.0}
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# Bored: belly out, rocked back on his heels, the top of him drooping.
const STAND := {"hip": Vector2(0, 0), "lean": 0.0, "twist": 0.0, "yaw": S, "roll": 0.0, "head": 0.10, "HB": 0.05, "tip": -0.05, "pv": 0.16, "PL": 1.0}
const RISE := {"hip": Vector2(0, 0), "yaw": S, "tip": 0.07, "bank": 0.0, "pv": 0.70, "PL": 0.0, "floor": 0.0, "SY": 1.09, "head": -0.16, "LS": -0.25, "RS": -0.10}
const FALL := {"hip": Vector2(0, 0), "yaw": S, "tip": -0.10, "bank": 0.0, "pv": 0.70, "PL": 0.0, "floor": 0.0, "SY": 0.97, "head": 0.14, "LS": 0.75, "RS": 0.55}
# The landing: he has no knees, so the whole capsule squashes.
const LAND := {"SY": 0.80, "head": 0.24, "tip": 0.06}
# Hit: knocked back on his heels, the top of him snapped away from the blow.
const HURT := {"hip": Vector2(-0.07, 0), "yaw": -0.95, "tip": -0.40, "head": -0.62, "HB": 0.20, "SY": 0.95, "pv": 0.16, "PL": 1.0}
# Launched (timing shared: scripts/tumble_turn.gd). He is thrown back, then goes over limp like a dropped sack,
# square to the camera (a cartwheel, feet kicking, the top of him lolling), and rights himself. His own
# Tumble Dry is a tight forward somersault seen from the side, so the two do not look alike.
const THROWN := {"hip": Vector2(-0.05, 0), "yaw": -0.95, "tip": -0.62, "head": -0.60, "HB": 0.2, "pv": 0.70, "PL": 0.0, "floor": 0.0, "LS": 0.7, "RS": 0.4}
const TUMBLE := {"hip": Vector2(0, 0), "yaw": -1.50, "tip": 0.0, "bank": 0.0, "head": 0.50, "HB": 0.0, "pv": 0.70, "PL": 0.0, "floor": 0.0, "SY": 1.03, "LS": 0.5, "RS": -0.3}
const OPEN_OUT := {"hip": Vector2(0, 0), "yaw": S, "tip": 0.0, "bank": 0.0, "head": -0.05, "HB": 0.0, "pv": 0.70, "PL": 0.0, "floor": 0.0, "SY": 1.0, "LS": 0.3, "RS": 0.3}
# The mid-air jump: he folds over a puff of his own breath, then it shoots him up, stretched.
const HOP_UP := {"yaw": -0.55, "tip": 0.34, "head": 0.62, "pv": 0.70, "PL": 0.0, "floor": 0.0, "SY": 0.84, "LS": 1.0, "RS": 1.0}
const HOP_DOWN := {"yaw": S, "tip": -0.06, "head": -0.30, "pv": 0.70, "PL": 0.0, "floor": 0.0, "SY": 1.16, "LS": -0.35, "RS": -0.35}
# The crouch: he lies down on the floor on his side, face to the camera, like a bored child.
const CROUCH := {"hip": Vector2(-0.45, 0), "yaw": -1.20, "tip": FLAT, "bank": 0.0, "pv": 0.0, "floor": 1.0, "PL": 0.0, "head": 0.06, "HB": 0.0, "SY": 1.0, "LS": 0.2, "RS": 0.0, "LP": 0.0, "RP": 0.0, "GW": 1.0}
const FACE_DOWN := {"hip": Vector2(-0.20, 0), "yaw": -0.28, "tip": FLAT, "bank": 0.0, "pv": 0.0, "floor": 1.0, "PL": 0.0, "head": -0.06, "SY": 1.0}

# The taunt (the shared taunt only shows the caption; the body is here): the longest sigh in the world.
const TAUNT := [[0.0, null],
	[0.45, {"yaw": -1.35, "tip": -0.10, "head": -0.34, "SY": 1.13, "HB": 0.0}],
	[0.95, {"yaw": -1.35, "tip": -0.12, "head": -0.40, "SY": 1.15, "HB": 0.0}],
	[1.50, {"yaw": -1.30, "tip": 0.10, "head": 0.40, "SY": 0.90, "HB": 0.10}],
	[2.25, {"yaw": -1.25, "tip": 0.14, "head": 0.58, "SY": 0.84, "HB": 0.16}],
	[2.65, {"yaw": -1.10, "tip": 0.06, "head": 0.40, "SY": 0.92, "HB": 0.12}],
	[3.00, null]]

# ---- moves built when they start ----
# Heavy Sigh: a deep breath in, then he blows for as long as G is held and deflates as he goes.
static func sigh(until: float, done: float) -> Array:
	var blow := {"yaw": -0.32, "tip": 0.16, "head": 0.10, "SY": 0.95, "hip": Vector2(0.03, 0), "HB": 0.0}
	return [[0.0, null], [0.11, {"yaw": -0.50, "tip": -0.16, "head": -0.30, "SY": 1.12, "HB": 0.0}], [0.19, blow],
		[maxf(until, 0.20), m([blow, {"tip": 0.26, "head": 0.22, "SY": 0.85}])], [maxf(done, 0.21), null]]
static func sigh_air(until: float, done: float) -> Array:
	var blow := m([AIR, {"yaw": -0.32, "tip": 0.16, "head": 0.10, "SY": 0.95, "LS": 0.4, "RS": 0.4}])
	return [[0.0, null], [0.11, m([AIR, {"yaw": -0.50, "tip": -0.16, "head": -0.30, "SY": 1.12}])], [0.19, blow],
		[maxf(until, 0.20), m([blow, {"tip": 0.26, "head": 0.22, "SY": 0.85}])], [maxf(done, 0.21), null]]
# Rampage: head down and charging; the stomp is laid over it by the fighter. It ends in a skid.
static func rampage(run_end: float, done: float, air: bool) -> Array:
	var down := {"yaw": PROFILE, "tip": 0.50, "head": 0.55, "hip": Vector2(0.05, 0), "SY": 0.96, "HB": 0.0}
	if air: down = m([AIR, down, {"LS": -0.3, "RS": 0.5}])
	var skid := {"yaw": -0.45, "tip": -0.22, "head": 0.10, "hip": Vector2(-0.04, 0), "SY": 0.93}
	if air: skid = m([AIR, skid])
	return [[0.0, null], [0.09, down], [maxf(run_end, 0.10), down], [maxf(run_end + 0.10, 0.11), skid], [maxf(done, run_end + 0.12), null]]

static func moves() -> Dictionary:
	var roll := {"yaw": S - 0.75, "tip": 0.0, "bank": 1.40, "swing": -0.62, "pv": 0.70, "floor": 1.0, "PL": 0.0, "hip": Vector2(0, 0), "head": 0.0, "HB": 0.0, "SY": 1.0}
	var spin := m([AIR, {"yaw": -0.20, "tip": 0.45, "head": 0.50, "LS": 0.9, "RS": 0.9, "SY": 0.95, "HB": 0.0}])
	var torpedo := m([AIR, {"yaw": -1.22, "tip": 1.50, "head": -0.16, "SY": 1.07, "LS": -0.25, "RS": -0.25, "HB": 0.0}])
	var bump := m([AIR, {"yaw": -0.95, "tip": 0.50, "hip": Vector2(-0.36, 0), "head": -0.42, "HY": 0.80, "HB": 0.12, "SY": 0.97, "LS": -0.4, "RS": -0.2}])
	var arch := m([AIR, {"yaw": -0.32, "tip": -0.55, "head": -0.78, "hip": Vector2(0, 0.25), "SY": 1.18, "LS": -0.2, "RS": 0.1, "HB": 0.0}])
	var sit := m([AIR, {"yaw": -0.50, "tip": -0.52, "head": 0.46, "SY": 0.95, "LS": 1.5, "RS": 1.5, "HB": 0.06}])
	var bonk := {"yaw": -0.12, "tip": 0.60, "head": 0.30, "hip": Vector2(0.26, 0), "SY": 1.03, "HB": 0.0}
	var bump_in := {"yaw": SQUARE, "tip": 0.42, "hip": Vector2(0.22, 0), "HB": -0.20, "head": 0.12, "SY": 0.98}
	var up := {"hip": Vector2(0.32, 0.36), "yaw": -0.45, "tip": -0.22, "head": -0.58, "SY": 1.10, "PL": 0.0, "LS": 0.2, "RS": 0.0, "HB": 0.0}
	var huff := m([AIR, {"yaw": -0.35, "tip": 0.50, "head": 0.52, "SY": 1.14, "LS": -0.15, "RS": -0.15, "HB": 0.0}])
	return {
	# ---- F: one bored shoulder bump. He does not even look at them.
	"WHATEVER": [[0.0, null],
		[0.06, {"yaw": -1.32, "tip": -0.14, "hip": Vector2(-0.04, 0), "HB": 0.10, "head": 0.05}],
		[0.11, bump_in],
		[0.20, m([bump_in, {"tip": 0.40}])],
		[0.34, null]],
	# ---- side + F: the whole of him thrown forward behind the steel rim of the goggle
	"GOGGLE BONK": [[0.0, null],
		[0.11, {"yaw": -0.32, "tip": -0.32, "head": -0.32, "hip": Vector2(-0.08, 0), "SY": 1.04, "HB": 0.0}],
		[0.20, bonk],
		[0.31, m([bonk, {"tip": 0.58}])],
		[0.43, {"yaw": -0.35, "tip": 0.30, "head": 0.12, "hip": Vector2(0.12, 0)}],
		[0.56, null]],
	# ---- up + F: a small hop, the top of him thrown back so the crown and the sprigs jab up
	"EYE ROLL": [[0.0, null],
		[0.07, {"SY": 0.84, "head": 0.28, "tip": 0.10, "yaw": -0.55}],
		[0.13, up],
		[0.25, m([up, {"hip": Vector2(0.34, 0.28), "head": -0.62, "SY": 1.05}])],
		[0.37, {"hip": Vector2(0.16, 0), "SY": 0.90, "head": 0.05, "tip": 0.0}],
		[0.50, null]],
	# ---- down + F: he goes over like a felled tree, flat on his face, and stays there while down is held
	"FLOP": [[0.0, null],
		[0.09, {"hip": Vector2(-0.15, 0.20), "yaw": -0.40, "tip": 0.95, "floor": 1.0, "pv": 0.0, "PL": 0.0, "head": -0.22, "SY": 1.03}],
		[0.17, m([FACE_DOWN, {"SY": 0.93, "head": 0.05}])],
		[0.30, FACE_DOWN],
		[0.50, m([FACE_DOWN, {"yaw": -0.60}])],
		[0.70, null]],
	# ---- running + F: down on his side and rolling like a barrel. The last key is a whole number of turns.
	"PILL ROLL": [[0.0, null],
		[0.10, roll],
		[0.42, m([roll, {"yaw": S - 0.75 - 2.0 * TAU}])],
		[0.52, {"yaw": S - 2.0 * TAU, "bank": 0.40, "pv": 0.16, "head": 0.1}],
		[0.60, {"yaw": S - 2.0 * TAU}]],
	# ---- air F: end over end, tucked tight
	"TUMBLE DRY": [[0.0, null],
		[0.06, spin],
		[0.40, m([spin, {"tip": 0.45 + 2.0 * TAU}])],
		[0.50, m([AIR, {"tip": 2.0 * TAU}])]],
	# ---- air forward + F: flat out, head first
	"LEAN IN": [[0.0, null],
		[0.06, m([AIR, {"yaw": -0.95, "tip": 0.70, "head": -0.20}])],
		[0.11, torpedo],
		[0.34, m([torpedo, {"tip": 1.46}])],
		[0.50, null]],
	# ---- air back + F: he does not turn round for them either
	"COLD SHOULDER": [[0.0, null],
		[0.06, m([AIR, {"yaw": -0.60, "tip": -0.18, "hip": Vector2(0.08, 0), "head": 0.0}])],
		[0.11, bump],
		[0.28, m([bump, {"tip": 0.46}])],
		[0.48, null]],
	# ---- air up + F: arched right back, the goggle aimed at the sky
	"NOT LISTENING": [[0.0, null],
		[0.06, m([AIR, {"tip": 0.22, "head": 0.32, "SY": 0.93, "yaw": -0.40}])],
		[0.11, arch],
		[0.28, m([arch, {"head": -0.74}])],
		[0.48, null]],
	# ---- air down + F: he sits down on nothing and lets himself fall
	"DEAD WEIGHT": [[0.0, null],
		[0.09, m([AIR, {"tip": -0.12, "head": 0.08, "LS": 0.5, "RS": 0.5, "SY": 1.06, "yaw": -0.70}])],
		[0.15, sit],
		[0.62, sit]],
	# ---- specials
	"Heavy Sigh": sigh(1.2, 1.5),
	"Cough": [[0.0, null], [0.08, {"head": 0.30, "SY": 0.92, "tip": 0.10}], [0.16, {"head": 0.10, "SY": 1.0, "tip": 0.0}], [0.24, {"head": 0.26, "SY": 0.94, "tip": 0.08}], [0.36, null]],
	"Rampage": rampage(0.56, 0.86, false),
	"Big Huff": [[0.0, null],
		[0.05, m([AIR, {"yaw": -0.35, "tip": 0.55, "head": 0.58, "SY": 0.88, "LS": 0.8, "RS": 0.8, "HB": 0.0}])],
		[0.12, huff],
		[0.40, m([huff, {"tip": 0.36, "head": 0.38, "SY": 1.07}])],
		[0.60, null]],
	# down + G: a look over his shoulder for them, then a jerk of the head: go on, then.
	"Little Brothers": [[0.0, null],
		[0.10, {"yaw": -1.05, "tip": -0.16, "head": -0.40, "HY": 0.55, "SY": 1.04}],
		[0.20, {"yaw": -0.45, "tip": 0.22, "head": 0.42, "HY": 0.0, "SY": 0.97}],
		[0.34, {"yaw": -0.45, "tip": 0.18, "head": 0.36, "HY": 0.0}],
		[0.50, null]],
	# nobody is coming: a slow whistle at the sky
	"Whistle": [[0.0, null],
		[0.12, {"yaw": -1.10, "tip": -0.10, "head": -0.30, "HB": 0.22, "HY": 0.35, "SY": 1.03}],
		[0.40, {"yaw": -1.10, "tip": -0.12, "head": -0.34, "HB": 0.26, "HY": 0.35, "SY": 0.99}],
		[0.55, null]],
	}

# ---- his little brothers
static func brother_charge() -> Array:
	var run := {"yaw": -0.40, "tip": 0.34, "head": 0.34, "hip": Vector2(0.03, 0), "SY": 0.98, "HB": 0.0}
	return [[0.0, null], [0.06, run], [99.0, run]]
static func brother_sit() -> Array:
	var sit := m([AIR, {"yaw": -0.62, "tip": -0.32, "head": 0.24, "SY": 0.95, "LS": 1.25, "RS": 1.25}])
	return [[0.0, sit], [99.0, sit]]
static func brother_flop() -> Array:
	return [[0.0, null], [0.10, m([FACE_DOWN, {"hip": Vector2(0.10, 0), "SY": 0.93}])], [99.0, m([FACE_DOWN, {"hip": Vector2(0.10, 0)}])]]
