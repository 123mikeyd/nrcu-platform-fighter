extends RefCounted
# CoffeeBlender's stance and moves, in the words of rig.gd: the whole body turned (yaw), pitched toward the
# opponent (tip) or toward the camera (bank); the jar rocked on its base (JT JB JY); the cream (CT CB CS CW);
# claws in the body's own frame (front, up, out), L on the spout side and R on the handle side.
const Y := -1.05          # the stance: face three-quarters to the camera, spout leading, handle behind
const SQ := -1.48         # square on: the spout points straight at the opponent
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# claw shapes
const L_FIST := {"LA": Vector3(0.30, -0.35, 0.90), "LF": Vector3(0.45, 0.80, 0.35), "LH": Vector3(0.3, 0.95, 0.1)}
const R_HANG := {"RA": Vector3(0.10, -0.62, 0.78), "RF": Vector3(0.15, -0.85, 0.50), "RH": Vector3(0.1, -0.95, 0.3)}
const OUT := {"LA": Vector3(0.0, 0.18, 1.0), "LF": Vector3(0.0, 0.12, 1.0), "LH": Vector3(0, 0.05, 1),
	"RA": Vector3(0.0, 0.18, 1.0), "RF": Vector3(0.0, 0.12, 1.0), "RH": Vector3(0, 0.05, 1)}
const UP := {"LA": Vector3(0.0, 0.80, 0.60), "LF": Vector3(0.0, 1.0, 0.12), "LH": Vector3(0, 1, 0),
	"RA": Vector3(0.0, 0.80, 0.60), "RF": Vector3(0.0, 1.0, 0.12), "RH": Vector3(0, 1, 0)}
const DOWN := {"LA": Vector3(0.0, -0.78, 0.62), "LF": Vector3(0.0, -0.92, 0.40), "LH": Vector3(0, -0.95, 0.3),
	"RA": Vector3(0.0, -0.78, 0.62), "RF": Vector3(0.0, -0.92, 0.40), "RH": Vector3(0, -0.95, 0.3)}
const TUCK := {"LA": Vector3(0.35, -0.30, 0.88), "LF": Vector3(0.80, 0.50, 0.30), "LH": Vector3(0.8, 0.6, 0),
	"RA": Vector3(0.35, -0.30, 0.88), "RF": Vector3(0.80, 0.50, 0.30), "RH": Vector3(0.8, 0.6, 0)}
const AIR := {"pv": 0.78, "floor": 0.0}

const STAND := {
	"hip": Vector2(0, 0), "lean": 0.0, "twist": 0.0, "yaw": Y, "roll": 0.0, "head": 0.0,
	"LA": Vector3(0.30, -0.35, 0.90), "LF": Vector3(0.45, 0.80, 0.35), "LH": Vector3(0.3, 0.95, 0.1),
	"RA": Vector3(0.10, -0.62, 0.78), "RF": Vector3(0.15, -0.85, 0.50), "RH": Vector3(0.1, -0.95, 0.3),
	"LK": Vector3.ZERO, "RK": Vector3.ZERO}
# The habit: the claw nearest the camera drums on the glass.
const HABIT := {"RA": Vector3(0.45, 0.50, 0.74), "RF": Vector3(0.30, 0.93, -0.20), "RH": Vector3(0.1, 0.8, -0.6),
	"tap": Vector3(0.30, 0.80, -0.52), "free": []}
const RISE := {"hip": Vector2(0, 0), "yaw": Y, "tip": -0.07, "bank": 0.0, "pv": 0.78, "floor": 0.0, "JT": -0.03, "CT": -0.10, "CS": 1.16, "CW": 0.96,
	"LA": Vector3(0.0, -0.92, 0.38), "LF": Vector3(0.0, -1.0, 0.10), "LH": Vector3(0, -1, 0),
	"RA": Vector3(0.0, -0.92, 0.38), "RF": Vector3(0.0, -1.0, 0.10), "RH": Vector3(0, -1, 0),
	"LK": Vector3(0, 0.0, 0), "RK": Vector3(0, 0.0, 0), "LP": -0.25, "RP": -0.25}
const FALL := {"hip": Vector2(0, 0), "yaw": Y, "tip": 0.06, "bank": 0.0, "pv": 0.78, "floor": 0.0, "JT": 0.03, "CT": 0.0, "CS": 1.10, "CW": 0.98,
	"LA": Vector3(0.0, 0.55, 0.84), "LF": Vector3(0.0, 0.90, 0.40), "LH": Vector3(0, 1, 0.2),
	"RA": Vector3(0.0, 0.55, 0.84), "RF": Vector3(0.0, 0.90, 0.40), "RH": Vector3(0, 1, 0.2),
	"LK": Vector3(0, 0.0, 0), "RK": Vector3(0, 0.0, 0), "LP": 0.2, "RP": 0.2}
# The landing: nothing in them can bend, so the cream takes it.
const LAND := {"tip": 0.10, "JT": 0.05, "CS": 0.62, "CW": 1.16, "CT": 0.12,
	"LA": Vector3(0.0, 0.18, 1.0), "LF": Vector3(0.0, 0.12, 1.0), "RA": Vector3(0.0, 0.18, 1.0), "RF": Vector3(0.0, 0.12, 1.0)}
# Hit: rocked back onto the rear edge of the base, cream slopping back, claws thrown up.
const HURT := {"hip": Vector2(-0.06, 0), "yaw": -0.92, "tip": -0.34, "bank": 0.06, "pv": 0.25, "JT": -0.13, "CT": -0.55, "CS": 1.12,
	"LA": Vector3(0.0, 0.80, 0.60), "LF": Vector3(0.0, 1.0, 0.12), "LH": Vector3(0, 1, 0),
	"RA": Vector3(0.0, 0.80, 0.60), "RF": Vector3(0.0, 1.0, 0.12), "RH": Vector3(0, 1, 0)}
# Launched (timing shared: scripts/tumble_turn.gd). A jar cannot tuck: it is knocked back, then turns end over
# end like a thrown bottle, claws out and flapping, cream flopping behind the turn, and rights itself.
const THROWN := {"hip": Vector2(-0.04, 0), "yaw": -0.92, "tip": -0.55, "pv": 0.78, "floor": 0.0, "JT": -0.14, "CT": -0.6, "CS": 1.15,
	"LA": Vector3(0.0, 0.80, 0.60), "LF": Vector3(0.0, 1.0, 0.12), "LH": Vector3(0, 1, 0),
	"RA": Vector3(0.0, 0.80, 0.60), "RF": Vector3(0.0, 1.0, 0.12), "RH": Vector3(0, 1, 0)}
const TUMBLE := {"hip": Vector2(0, 0), "yaw": -1.30, "tip": 0.0, "bank": 0.0, "pv": 0.78, "floor": 0.0, "JT": 0.0, "CT": 0.45, "CS": 1.22, "CW": 0.95,
	"LA": Vector3(0.0, -0.25, 1.0), "LF": Vector3(0.0, -0.45, 0.9), "LH": Vector3(0, -0.6, 0.8),
	"RA": Vector3(0.0, -0.25, 1.0), "RF": Vector3(0.0, -0.45, 0.9), "RH": Vector3(0, -0.6, 0.8)}
const OPEN_OUT := {"hip": Vector2(0, 0), "yaw": Y, "tip": 0.0, "bank": 0.0, "pv": 0.78, "floor": 0.0, "JT": 0.0, "CT": 0.0, "CS": 1.05,
	"LA": Vector3(0.0, 0.18, 1.0), "LF": Vector3(0.0, 0.40, 0.92), "LH": Vector3(0, 0.6, 0.8),
	"RA": Vector3(0.0, 0.18, 1.0), "RF": Vector3(0.0, 0.40, 0.92), "RH": Vector3(0, 0.6, 0.8)}
# The mid-air jump: claws snatched up, then punched straight down while the jar spins once on its base (rig.gd)
# and the cream pops up.
const HOP_UP := {"yaw": Y, "tip": 0.10, "pv": 0.78, "floor": 0.0, "CS": 0.70, "CW": 1.12,
	"LA": Vector3(0.0, 0.80, 0.60), "LF": Vector3(0.3, 0.9, 0.3), "LH": Vector3(0.3, 0.9, 0),
	"RA": Vector3(0.0, 0.80, 0.60), "RF": Vector3(0.3, 0.9, 0.3), "RH": Vector3(0.3, 0.9, 0)}
const HOP_DOWN := {"yaw": Y, "tip": -0.10, "pv": 0.78, "floor": 0.0, "CS": 1.55, "CW": 0.88,
	"LA": Vector3(0.0, -0.98, 0.20), "LF": Vector3(0.0, -1.0, 0.0), "LH": Vector3(0, -1, 0),
	"RA": Vector3(0.0, -0.98, 0.20), "RF": Vector3(0.0, -1.0, 0.0), "RH": Vector3(0, -1, 0)}
# The crouch: a deep bow toward the opponent, the lead claw folded up along the base so it clears the floor.
const CROUCH := {"hip": Vector2(-0.50, 0), "yaw": -1.36, "tip": 1.47, "bank": 0.0, "pv": 0.20, "floor": 1.0, "JT": 0.0, "CT": -0.25, "CS": 0.95,
	"LA": Vector3(0.25, 0.90, 0.35), "LF": Vector3(0.25, 0.95, 0.20), "LH": Vector3(0.2, 0.95, 0.2),
	"RA": Vector3(0.20, 0.30, 0.93), "RF": Vector3(0.30, 0.80, 0.50), "RH": Vector3(0.3, 0.9, 0.2), "LP": 0.0, "RP": 0.0, "GW": 1.0}
# Crash: all of it sags.
const DROOP := {"tip": 0.10, "bank": 0.05, "JT": 0.07, "JB": 0.05, "CT": 0.55, "CB": 0.45, "CS": 0.80, "CW": 1.08,
	"LA": Vector3(0.05, -0.80, 0.60), "LF": Vector3(0.05, -0.98, 0.20), "LH": Vector3(0, -1, 0.1),
	"RA": Vector3(0.05, -0.80, 0.60), "RF": Vector3(0.05, -0.98, 0.20), "RH": Vector3(0, -1, 0.1)}

# The spins are two keys each, so the turn speeds up and slows down once; "wob" makes them wobble like a top.
# PULSE: one whirl on the spot, claws flung out. Buzzed, it goes round twice and lasts longer.
static func pulse(turns: int, until: float, ends: float) -> Array:
	return [[0.0, null], [0.06, m([TUCK, {"yaw": Y + 0.55, "tip": -0.05, "CS": 0.85}])],
		[0.09, m([OUT, {"yaw": Y + 0.45, "CS": 1.1}])],
		[until, m([OUT, {"yaw": Y - TAU * turns, "wob": 0.08, "CS": 1.2}])],
		[ends, {"yaw": Y - TAU * turns}]]

# BLEND: the same whirl in the air, wobbling more.
static func blend_air(turns: int, until: float, ends: float) -> Array:
	return [[0.0, null], [0.045, m([TUCK, AIR, {"yaw": Y + 0.4, "tip": 0.10, "CS": 0.9}])],
		[0.065, m([OUT, AIR, {"yaw": Y + 0.3, "wob": 0.10, "CS": 1.1}])],
		[until, m([OUT, AIR, {"yaw": Y - TAU * turns, "wob": 0.17, "CS": 1.2}])],
		[ends, {"yaw": Y - TAU * turns}]]

# GRIND: base first, claws up, turning like a drill bit all the way down.
static func grind(turns: int) -> Array:
	return [[0.0, null], [0.09, m([UP, AIR, {"yaw": Y + 0.6, "tip": -0.12, "CS": 0.8, "CW": 1.1}])],
		[0.13, m([UP, AIR, {"yaw": Y + 0.5, "tip": 0.0, "CS": 1.3, "CW": 0.9, "LP": -0.3, "RP": -0.3}])],
		[0.56, m([UP, AIR, {"yaw": Y - TAU * turns, "tip": 0.0, "CS": 1.45, "CW": 0.85, "LP": -0.3, "RP": -0.3}])],
		[0.62, {"yaw": Y - TAU * turns}]]

# FRAPPE DASH: tipped forward and whirling across the floor.
static func frappe(turns: int, until: float, ends: float) -> Array:
	return [[0.0, null], [0.05, m([OUT, {"yaw": Y + 0.3, "tip": 0.50, "pv": 0.3, "CT": -0.35}])],
		[0.07, m([OUT, {"yaw": Y + 0.2, "tip": 0.55, "pv": 0.3, "wob": 0.05, "CT": -0.4, "CS": 1.15}])],
		[until, m([OUT, {"yaw": Y - TAU * turns, "tip": 0.55, "pv": 0.3, "wob": 0.07, "CT": -0.4, "CS": 1.15}])],
		[until + 0.10, {"yaw": Y - TAU * turns, "tip": 0.10}],
		[ends, {"yaw": Y - TAU * turns}]]

# TOP UP: leaned back under the thermos, both claws up for it. `until` is when G was let go.
static func top_up(until: float, ends: float) -> Array:
	var hold := m([UP, {"yaw": -1.30, "tip": -0.14, "JT": -0.05, "CT": -0.12, "CS": 1.05, "pv": 0.2}])
	return [[0.0, null], [0.14, hold], [maxf(until, 0.15), hold], [maxf(ends, 0.2), null]]

static func moves() -> Dictionary:
	return {
	"PULSE": pulse(1, 0.30, 0.40),
	# HANDLE HOOK: the handle is behind them. They wind away, then snap right round so it leads, hip first.
	"HANDLE HOOK": [[0.0, null],
		[0.08, m([TUCK, {"yaw": -1.55, "tip": -0.10, "hip": Vector2(-0.05, 0), "CT": 0.2}])],
		[0.17, m([OUT, {"yaw": 1.50, "tip": 0.20, "bank": -0.05, "hip": Vector2(0.20, 0.0), "pv": 0.3, "JT": 0.05, "CT": -0.3}])],
		[0.28, m([OUT, {"yaw": 1.58, "tip": 0.17, "bank": -0.05, "hip": Vector2(0.22, 0.0), "pv": 0.3, "JT": 0.04}])],
		[0.40, {"yaw": -0.40, "tip": 0.03, "hip": Vector2(0.08, 0)}],
		[0.50, null]],
	# WHIPPED PEAK: the cream is squashed flat, then shoots straight up into a spike.
	"WHIPPED PEAK": [[0.0, null],
		[0.07, m([DOWN, {"yaw": -1.20, "tip": -0.06, "CS": 0.45, "CW": 1.25, "JT": -0.03}])],
		[0.14, m([UP, {"yaw": -1.20, "tip": 0.13, "hip": Vector2(0.06, 0.05), "CS": 4.0, "CW": 0.80, "CT": 0.10, "JT": 0.04}])],
		[0.26, m([UP, {"yaw": -1.20, "tip": 0.12, "hip": Vector2(0.06, 0.0), "CS": 3.8, "CW": 0.80, "CT": 0.10, "JT": 0.04}])],
		[0.40, {"yaw": -1.15, "CS": 1.5, "CW": 1.05}],
		[0.52, null]],
	# SPILL: bowed right over until the spout is at the floor, pouring.
	"SPILL": [[0.0, null],
		[0.10, {"yaw": -1.42, "tip": 0.95, "hip": Vector2(-0.38, 0), "pv": 0.2, "CT": -0.3,
			"LA": Vector3(0.25, 0.90, 0.35), "LF": Vector3(0.25, 0.95, 0.20), "LH": Vector3(0.2, 0.95, 0.2), "RA": Vector3(0.0, 0.80, 0.60), "RF": Vector3(0.0, 1.0, 0.12)}],
		[0.20, {"yaw": SQ, "tip": 1.50, "hip": Vector2(-0.58, 0), "pv": 0.2, "CT": 0.25, "CS": 1.1,
			"LA": Vector3(0.25, 0.90, 0.35), "LF": Vector3(0.25, 0.95, 0.20), "LH": Vector3(0.2, 0.95, 0.2), "RA": Vector3(0.0, 0.80, 0.60), "RF": Vector3(0.0, 1.0, 0.12)}],
		[0.44, {"yaw": SQ, "tip": 1.53, "hip": Vector2(-0.58, 0), "pv": 0.2, "CT": 0.30, "CS": 1.1,
			"LA": Vector3(0.25, 0.90, 0.35), "LF": Vector3(0.25, 0.95, 0.20), "LH": Vector3(0.2, 0.95, 0.2), "RA": Vector3(0.0, 0.80, 0.60), "RF": Vector3(0.0, 1.0, 0.12)}],
		[0.62, null]],
	# ROLLING BOIL: down on its side, cream first, and over and over like a barrel. Rolling on a handle, a spout
	# and a square base, it bumps along (rig.gd keeps whatever is lowest on the floor).
	"ROLLING BOIL": [[0.0, null],
		[0.08, m([TUCK, {"yaw": SQ + 0.5, "tip": 1.42, "pv": 0.55, "hip": Vector2(0.12, 0), "CS": 1.1, "CT": -0.2}])],
		[0.38, m([TUCK, {"yaw": SQ + 0.5 - TAU * 2.0, "tip": 1.50, "pv": 0.55, "hip": Vector2(0.12, 0), "CS": 1.15}])],
		[0.50, {"yaw": Y - TAU * 2.0, "tip": 0.45, "pv": 0.5, "hip": Vector2(0.05, 0.10)}],
		[0.60, {"yaw": Y - TAU * 2.0}]],
	"BLEND": blend_air(2, 0.40, 0.52),
	# CREAM TOP: laid flat in the air, cream first.
	"CREAM TOP": [[0.0, null],
		[0.07, m([TUCK, AIR, {"yaw": -1.30, "tip": -0.40, "CT": 0.3}])],
		[0.125, m([DOWN, AIR, {"yaw": SQ, "tip": 1.50, "hip": Vector2(0.10, 0), "CS": 1.30, "CW": 0.92, "CT": 0.0}])],
		[0.28, m([DOWN, AIR, {"yaw": SQ, "tip": 1.52, "hip": Vector2(0.12, 0), "CS": 1.25, "CW": 0.92}])],
		[0.38, m([AIR, {"yaw": -1.20, "tip": 0.55}])],
		[0.46, null]],
	# BACKWASH: thrown half over backwards, claws flung wide, so the coffee leaves the open top in an arc behind.
	"BACKWASH": [[0.0, null],
		[0.08, m([TUCK, AIR, {"yaw": -1.25, "tip": 0.35, "CT": 0.3, "CS": 0.85}])],
		[0.135, m([OUT, AIR, {"yaw": SQ, "tip": -0.92, "hip": Vector2(-0.08, 0.04), "CT": -0.75, "CS": 1.5, "CW": 0.9, "JT": -0.10}])],
		[0.28, m([OUT, AIR, {"yaw": SQ, "tip": -0.84, "hip": Vector2(-0.08, 0.0), "CT": -0.45, "CS": 1.2, "JT": -0.06}])],
		[0.40, m([AIR, {"yaw": -1.20, "tip": -0.30}])],
		[0.48, null]],
	# SHAKEN: right over, so the steel base and both skids kick at the sky.
	"SHAKEN": [[0.0, null],
		[0.07, m([TUCK, AIR, {"yaw": -1.25, "tip": 0.9}])],
		[0.125, m([OUT, AIR, {"yaw": -1.30, "tip": PI, "hip": Vector2(0, 0.16), "CS": 1.30, "LK": Vector3(0, 0.05, 0), "RK": Vector3(0, 0.05, 0), "LP": -0.35, "RP": -0.35}])],
		[0.27, m([OUT, AIR, {"yaw": -1.30, "tip": PI + 0.12, "hip": Vector2(0, 0.20), "CS": 1.20, "LK": Vector3(0, 0.04, 0), "RK": Vector3(0, 0.04, 0), "LP": -0.3, "RP": -0.3}])],
		[0.41, m([AIR, {"yaw": -1.15, "tip": TAU - 0.55}])],
		[0.50, {"tip": TAU}]],
	"GRIND": grind(3),
	# ---- specials ----
	# ESPRESSO SHOT: rocked back, then snapped forward as the spout spits.
	"Espresso Shot": [[0.0, null],
		[0.13, m([TUCK, {"yaw": SQ, "tip": -0.42, "pv": 0.2, "JT": -0.08, "CT": -0.3, "CS": 0.9}])],
		[0.20, m([OUT, {"yaw": SQ, "tip": 0.26, "hip": Vector2(0.06, 0), "pv": 0.2, "JT": 0.06, "CT": 0.35, "CS": 1.15}])],
		[0.31, {"yaw": SQ, "tip": 0.12, "pv": 0.2}],
		[0.46, null]],
	"Frappe Dash": frappe(2, 0.36, 0.55),
	# FROTH UP: claws pushed down at the start, then thrown up as the foam lifts them.
	"Froth Up": [[0.0, null],
		[0.05, m([DOWN, {"yaw": -1.20, "tip": 0.0, "CS": 0.75, "CW": 1.12, "pv": 0.78, "floor": 0.0}])],
		[0.13, m([UP, {"yaw": -1.20, "tip": -0.08, "bank": 0.06, "CS": 1.35, "CW": 0.9, "pv": 0.78, "floor": 0.0}])],
		[0.30, m([UP, {"yaw": -1.20, "tip": 0.08, "bank": -0.06, "CS": 1.25, "pv": 0.78, "floor": 0.0}])],
		[0.46, m([UP, {"yaw": -1.20, "tip": -0.05, "bank": 0.04, "CS": 1.15, "pv": 0.78, "floor": 0.0}])],
		[0.60, null]],
	"Top Up": top_up(9.0, 9.2),
	}

# The whole-body half of the taunt (the claws are moved by taunt.gd): two hops, a wiggle and a little bow.
const TAUNT := [[0.0, null],
	[0.28, {"yaw": -1.48, "hip": Vector2(0, 0.16), "CS": 1.25, "tip": -0.05}],
	[0.46, {"yaw": -1.48, "hip": Vector2(0, 0.0), "CS": 0.70, "CW": 1.12}],
	[0.66, {"yaw": -1.48, "hip": Vector2(0, 0.13), "CS": 1.2, "bank": 0.0}],
	[0.84, {"yaw": -1.48, "hip": Vector2(0, 0.0), "CS": 0.75, "CW": 1.1}],
	[1.10, {"yaw": -1.48, "tip": 0.14, "JT": 0.05, "CT": 0.2}],
	[1.40, {"yaw": -1.48, "tip": -0.14, "JT": -0.05, "CT": -0.2}],
	[1.70, {"yaw": -1.48, "tip": 0.14, "JT": 0.05, "CT": 0.2}],
	[2.00, {"yaw": -1.48, "tip": -0.08, "CT": -0.1}],
	[2.30, {"yaw": -1.48, "tip": 0.0, "hip": Vector2(0, 0.10), "CS": 1.2}],
	[2.50, {"yaw": -1.48, "hip": Vector2(0, 0.0), "CS": 0.8}],
	[2.80, null]]
