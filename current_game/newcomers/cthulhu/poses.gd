extends RefCounted
# Cthulhu's stance and moves. Pose vocabulary: quark/poses.gd, plus the channels in rig.gd.
# Arms and hands are (forward, up, outward). Ankles are real metres from the ground point under him.
const G := 0.046   # planted ankle
const Z := 0.147   # how far each foot stands from his midline
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# ---------------- pieces ----------------
const ARMS_DOWN := {"LA": Vector3(0.05, -0.80, 0.60), "LF": Vector3(0.25, -0.90, 0.30), "LH": Vector3(0.25, -0.9, 0.3),
	"RA": Vector3(0.05, -0.80, 0.60), "RF": Vector3(0.25, -0.90, 0.30), "RH": Vector3(0.25, -0.9, 0.3)}
const ARMS_BACK := {"LA": Vector3(-0.70, -0.45, 0.55), "LF": Vector3(-0.90, -0.30, 0.30), "LH": Vector3(-0.9, -0.3, 0.3),
	"RA": Vector3(-0.70, -0.45, 0.55), "RF": Vector3(-0.90, -0.30, 0.30), "RH": Vector3(-0.9, -0.3, 0.3)}
const ARMS_OUT := {"LA": Vector3(0.10, 0.10, 1.0), "LF": Vector3(0.15, 0.20, 0.96), "LH": Vector3(0.15, 0.2, 0.96),
	"RA": Vector3(0.10, 0.10, 1.0), "RF": Vector3(0.15, 0.20, 0.96), "RH": Vector3(0.15, 0.2, 0.96)}
const ARMS_UP := {"LA": Vector3(0.10, 0.80, 0.60), "LF": Vector3(0.10, 0.95, 0.30), "LH": Vector3(0.1, 0.95, 0.3),
	"RA": Vector3(0.10, 0.80, 0.60), "RF": Vector3(0.10, 0.95, 0.30), "RH": Vector3(0.1, 0.95, 0.3)}
const ARMS_PINNED := {"LA": Vector3(0.0, -0.98, 0.20), "LF": Vector3(0.05, -1.0, 0.05), "LH": Vector3(0.05, -1, 0.05),
	"RA": Vector3(0.0, -0.98, 0.20), "RF": Vector3(0.05, -1.0, 0.05), "RH": Vector3(0.05, -1, 0.05)}
const ARMS_AHEAD := {"LA": Vector3(0.80, -0.35, 0.50), "LF": Vector3(0.95, -0.10, 0.25), "LH": Vector3(0.95, -0.1, 0.25),
	"RA": Vector3(0.80, -0.35, 0.50), "RF": Vector3(0.95, -0.10, 0.25), "RH": Vector3(0.95, -0.1, 0.25)}
const FEET := {"LK": Vector3(-0.02, G, Z), "RK": Vector3(0.02, G, Z), "LP": 0.0, "RP": 0.0, "GW": 1.0}
const WINGS_REST := {"LW": Vector3(0.10, 0.0, 0.30), "RW": Vector3(0.10, 0.0, 0.30), "wspan": 0.0}
const WINGS_FOLDED := {"LW": Vector3(-0.75, -0.20, 0.95), "RW": Vector3(-0.75, -0.20, 0.95), "wspan": 0.0}
const WINGS_WIDE := {"LW": Vector3(0.30, 0.10, -0.15), "RW": Vector3(0.30, 0.10, -0.15), "wspan": 0.10}
const WINGS_UP := {"LW": Vector3(1.05, 0.05, -0.10), "RW": Vector3(1.05, 0.05, -0.10), "wspan": 0.05}
const WINGS_DOWN := {"LW": Vector3(-0.70, 0.15, 0.05), "RW": Vector3(-0.70, 0.15, 0.05), "wspan": 0.10}
const WINGS_SWEPT := {"LW": Vector3(0.25, -0.95, 0.35), "RW": Vector3(0.25, -0.95, 0.35), "wspan": 0.0}
const FEELERS_REST := {"TI": Vector3.ZERO, "TO": Vector3.ZERO, "TS": Vector3.ZERO, "reach": 0.0}

# ---------------- stances ----------------
# A small round creature, turned a little to the camera, one face tentacle held in his near hand.
const STAND := {
	"hip": Vector2(0, 0), "lean": 0.05, "twist": 0.0, "yaw": -0.55, "roll": 0.0, "head": 0.0,
	"barrel": 0.0, "top": 0.0, "body": 0.0, "neck": 0.0,
	"LA": Vector3(0.05, -0.80, 0.60), "LF": Vector3(0.25, -0.90, 0.30), "LH": Vector3(0.25, -0.9, 0.3),
	"RA": Vector3(0.66, -0.50, 0.56), "RF": Vector3(0.72, 0.62, -0.30), "RH": Vector3(0.7, 0.6, -0.3),
	"LK": Vector3(-0.02, G, Z), "RK": Vector3(0.02, G, Z),
	"LW": Vector3(0.10, 0.0, 0.30), "RW": Vector3(0.10, 0.0, 0.30), "wspan": 0.0,
	"TI": Vector3.ZERO, "TO": Vector3.ZERO, "TS": Vector3.ZERO, "reach": 0.0, "tail": Vector2.ZERO, "hab": 1.0, "tall": 0.0, "wtip": 0.0}
# Hold down: he flops onto his belly, chin on the floor, bottom up, wings flat.
const CROUCH := {"roll": 1.12, "lean": 0.16, "twist": 0.0, "yaw": -0.42, "hip": Vector2(-0.06, -0.035), "head": -0.78, "neck": -0.30, "body": 1.0,
	"LA": Vector3(0.80, -0.55, 0.45), "LF": Vector3(0.95, -0.25, 0.20), "LH": Vector3(0.95, -0.25, 0.2),
	"RA": Vector3(0.80, -0.55, 0.45), "RF": Vector3(0.95, -0.25, 0.20), "RH": Vector3(0.95, -0.25, 0.2),
	"LK": Vector3(0.10, 0.105, Z), "RK": Vector3(0.12, 0.105, Z),
	"LW": Vector3(-0.30, -0.55, 0.70), "RW": Vector3(-0.30, -0.55, 0.70), "TI": Vector3(0.9, 0.25, 0.3), "TO": Vector3(0.8, 0.5, 0.3), "TS": Vector3(0.3, 0, 0),
	"tail": Vector2(0.7, 0.0), "hab": 0.0}
const LAND := {"hip": Vector2(0, -0.045), "lean": 0.30, "head": 0.10, "tall": -0.14, "LK": Vector3(-0.04, G, Z + 0.03), "RK": Vector3(0.04, G, Z + 0.03),
	"LW": Vector3(0.55, 0.0, -0.10), "RW": Vector3(0.55, 0.0, -0.10), "TI": Vector3(0.5, 0.1, 0.0), "TO": Vector3(0.5, 0.3, 0.0), "hab": 0.0,
	"LA": Vector3(0.10, -0.30, 0.95), "LF": Vector3(0.20, -0.50, 0.85), "RA": Vector3(0.10, -0.30, 0.95), "RF": Vector3(0.20, -0.50, 0.85)}
# First jump: he springs up stretched, arms down, wings half raised.
const RISE := {"hip": Vector2(0, 0.02), "lean": -0.06, "twist": 0.0, "yaw": -0.50, "head": -0.18, "roll": 0.0, "body": 0.0,
	"LA": Vector3(-0.10, -0.90, 0.40), "LF": Vector3(-0.10, -0.98, 0.15), "LH": Vector3(-0.1, -1, 0.15),
	"RA": Vector3(-0.10, -0.90, 0.40), "RF": Vector3(-0.10, -0.98, 0.15), "RH": Vector3(-0.1, -1, 0.15),
	"LK": Vector3(-0.03, 0.075, Z - 0.02), "RK": Vector3(0.0, 0.085, Z - 0.02),
	"LW": Vector3(-0.35, -0.10, 0.45), "RW": Vector3(-0.35, -0.10, 0.45), "TI": Vector3(-0.2, 0, 0.1), "TO": Vector3(-0.2, 0.05, 0.1),
	"tail": Vector2(-0.3, 0), "hab": 0.0}
# Falling: wings up like a parachute, limbs and feelers floating.
const FALL := {"hip": Vector2(0, 0), "lean": 0.10, "twist": 0.0, "yaw": -0.50, "head": 0.12, "roll": 0.0, "body": 0.0,
	"LA": Vector3(0.10, 0.35, 0.93), "LF": Vector3(0.10, 0.60, 0.80), "LH": Vector3(0.1, 0.6, 0.8),
	"RA": Vector3(0.10, 0.35, 0.93), "RF": Vector3(0.10, 0.60, 0.80), "RH": Vector3(0.1, 0.6, 0.8),
	"LK": Vector3(-0.05, 0.10, Z + 0.03), "RK": Vector3(0.05, 0.12, Z + 0.03),
	"LW": Vector3(0.95, 0.0, -0.10), "RW": Vector3(0.95, 0.0, -0.10), "TI": Vector3(0.75, 0.15, -0.2), "TO": Vector3(0.7, 0.4, -0.2), "TS": Vector3(0.5, 0, -0.2),
	"tail": Vector2(0.8, 0), "hab": 0.0}
# Hit: the big head snaps back, wings and feelers fly up, arms thrown wide.
const HURT := {"hip": Vector2(-0.05, 0.0), "lean": -0.30, "twist": 0.25, "yaw": -0.45, "head": -0.34, "neck": -0.10, "roll": -0.10, "body": 0.0, "tall": -0.06,
	"LA": Vector3(0.40, 0.25, 0.88), "LF": Vector3(0.60, 0.50, 0.62), "LH": Vector3(0.6, 0.5, 0.6),
	"RA": Vector3(0.30, 0.10, 0.95), "RF": Vector3(0.55, 0.55, 0.62), "RH": Vector3(0.55, 0.55, 0.6),
	"LK": Vector3(0.03, G, Z), "RK": Vector3(-0.05, G, Z),
	"LW": Vector3(0.95, 0.30, -0.10), "RW": Vector3(0.80, 0.30, -0.10), "TI": Vector3(1.25, 0.25, -0.35), "TO": Vector3(1.1, 0.7, -0.35), "TS": Vector3(0.6, 0.2, -0.3),
	"tail": Vector2(0.7, 0.2), "hab": 0.0}
# Launched: thrown back spread out, then curled into a ball that goes head over heels
# (his own spins are about the vertical; this one is end over end), then wings out to right himself.
const THROWN := {"hip": Vector2(-0.04, 0.0), "lean": -0.55, "twist": 0.0, "yaw": -0.40, "head": -0.30, "roll": -0.20, "body": 0.0,
	"LA": Vector3(0.60, 0.30, 0.74), "LF": Vector3(0.75, 0.40, 0.52), "LH": Vector3(0.75, 0.4, 0.5),
	"RA": Vector3(0.60, 0.30, 0.74), "RF": Vector3(0.75, 0.40, 0.52), "RH": Vector3(0.75, 0.4, 0.5),
	"LK": Vector3(0.10, 0.12, Z), "RK": Vector3(0.12, 0.15, Z),
	"LW": Vector3(0.90, 0.40, -0.10), "RW": Vector3(0.90, 0.40, -0.10), "TI": Vector3(1.3, 0.2, -0.3), "TO": Vector3(1.2, 0.6, -0.3), "tail": Vector2(0.6, 0), "hab": 0.0}
const TUMBLE := {"hip": Vector2(0, 0), "lean": 0.62, "twist": 0.0, "yaw": -0.40, "head": 0.50, "neck": 0.25, "roll": 0.0, "body": 0.0,
	"LA": Vector3(0.70, -0.55, 0.45), "LF": Vector3(0.80, 0.30, -0.50), "LH": Vector3(0.8, 0.3, -0.5),
	"RA": Vector3(0.70, -0.55, 0.45), "RF": Vector3(0.80, 0.30, -0.50), "RH": Vector3(0.8, 0.3, -0.5),
	"LK": Vector3(0.11, 0.13, Z - 0.03), "RK": Vector3(0.12, 0.15, Z - 0.03),
	"LW": Vector3(-0.60, -0.30, 0.90), "RW": Vector3(-0.60, -0.30, 0.90), "TI": Vector3(0.3, 0.1, 0.5), "TO": Vector3(0.3, 0.2, 0.5), "TS": Vector3(-0.1, 0, 0.3),
	"tail": Vector2(-0.4, 0), "hab": 0.0}
const OPEN_OUT := {"hip": Vector2(0, 0), "lean": -0.04, "twist": 0.0, "yaw": -0.50, "head": 0.0, "roll": 0.0, "body": 0.0,
	"LA": Vector3(0.10, 0.20, 0.97), "LF": Vector3(0.10, 0.40, 0.90), "LH": Vector3(0.1, 0.4, 0.9),
	"RA": Vector3(0.10, 0.20, 0.97), "RF": Vector3(0.10, 0.40, 0.90), "RH": Vector3(0.1, 0.4, 0.9),
	"LK": Vector3(-0.04, 0.09, Z + 0.02), "RK": Vector3(0.04, 0.10, Z + 0.02),
	"LW": Vector3(0.55, 0.10, -0.20), "RW": Vector3(0.55, 0.10, -0.20), "wspan": 0.10, "TI": Vector3(0.4, 0.1, 0), "TO": Vector3(0.4, 0.3, 0), "tail": Vector2(0.3, 0), "hab": 0.0}
# The mid-air jump is a wing beat: wings thrown up as he scrunches, then driven down as he stretches.
const HOP_UP := {"hip": Vector2(0, -0.02), "lean": 0.38, "twist": 0.0, "yaw": -0.50, "head": 0.25, "roll": 0.0, "body": 0.0,
	"LA": Vector3(0.50, -0.30, 0.80), "LF": Vector3(0.70, 0.50, 0.50), "LH": Vector3(0.7, 0.5, 0.5),
	"RA": Vector3(0.50, -0.30, 0.80), "RF": Vector3(0.70, 0.50, 0.50), "RH": Vector3(0.7, 0.5, 0.5),
	"LK": Vector3(0.09, 0.16, Z), "RK": Vector3(0.10, 0.17, Z),
	"LW": Vector3(1.30, 0.10, -0.15), "RW": Vector3(1.30, 0.10, -0.15), "wspan": 0.15, "TI": Vector3(0.4, 0, 0.3), "TO": Vector3(0.4, 0.2, 0.3), "tail": Vector2(-0.3, 0), "hab": 0.0}
const HOP_DOWN := {"hip": Vector2(0, 0.03), "lean": -0.16, "twist": 0.0, "yaw": -0.50, "head": -0.25, "roll": 0.0, "body": 0.0,
	"LA": Vector3(0.0, 0.85, 0.52), "LF": Vector3(0.0, 0.97, 0.25), "LH": Vector3(0, 0.97, 0.25),
	"RA": Vector3(0.0, 0.85, 0.52), "RF": Vector3(0.0, 0.97, 0.25), "RH": Vector3(0, 0.97, 0.25),
	"LK": Vector3(-0.04, 0.06, Z - 0.03), "RK": Vector3(-0.02, 0.065, Z - 0.03),
	"LW": Vector3(-0.85, 0.20, 0.05), "RW": Vector3(-0.85, 0.20, 0.05), "wspan": 0.20, "TI": Vector3(-0.3, 0, 0), "TO": Vector3(-0.3, 0.1, 0), "tail": Vector2(0.6, 0), "hab": 0.0}

# The Figurine: exactly the little statue from the cupboard. Every channel is set, so nothing moves.
const FIGURINE := {
	"hip": Vector2(0, 0.075), "lean": 0.0, "twist": 0.0, "yaw": -0.62, "roll": 0.0, "head": 0.0, "barrel": 0.0, "top": 0.0, "body": 0.0, "neck": 0.0,
	"LA": Vector3(0.10, -0.80, 0.60), "LF": Vector3(0.30, -0.90, 0.30), "LH": Vector3(0.3, -0.9, 0.3),
	"RA": Vector3(0.10, -0.80, 0.60), "RF": Vector3(0.30, -0.90, 0.30), "RH": Vector3(0.3, -0.9, 0.3),
	"LK": Vector3(-0.01, G + 0.075, Z), "RK": Vector3(0.01, G + 0.075, Z), "LP": 0.0, "RP": 0.0, "GW": 1.0,
	"LW": Vector3(0.22, 0.0, 0.10), "RW": Vector3(0.22, 0.0, 0.10), "wspan": 0.0,
	"TI": Vector3(0.05, 0.0, 0.0), "TO": Vector3(0.05, 0.05, 0.0), "TS": Vector3.ZERO, "reach": 0.0, "tail": Vector2.ZERO, "hab": 0.0, "tall": 0.0, "wtip": 0.0}

static func moves() -> Dictionary:
	var off := {"hab": 0.0}
	# flat on his belly, limbs in his own frame
	var flat := m([off, {"body": 1.0, "roll": 1.50, "lean": -0.10, "twist": 0.0, "yaw": -0.20, "hip": Vector2(0, 0.0), "head": -0.62, "neck": -0.30,
		"LK": Vector3(-0.02, G + 0.02, Z), "RK": Vector3(0.02, G + 0.02, Z)}])
	# ---- FEELER FLICK: the inner pair lashes, then the outer pair ----
	var flick_set := m([off, FEET, ARMS_DOWN, {"hip": Vector2(-0.03, 0.0), "lean": -0.10, "twist": 0.0, "yaw": -0.42, "head": -0.22,
		"TI": Vector3(0.55, 0.0, 1.0), "TO": Vector3(0.45, 0.25, 1.0), "reach": 0.0, "LW": Vector3(0.35, -0.2, 0.2), "RW": Vector3(0.35, -0.2, 0.2)}])
	var flick_a := m([off, FEET, ARMS_DOWN, {"hip": Vector2(0.05, 0.0), "lean": 0.16, "twist": 0.0, "yaw": -0.36, "head": 0.06,
		"TI": Vector3(1.42, 0.02, 0.06), "TO": Vector3(0.50, 0.40, 0.9), "reach": 1.45, "LW": Vector3(0.0, -0.45, 0.4), "RW": Vector3(0.0, -0.45, 0.4)}])
	var flick_b := m([off, FEET, ARMS_DOWN, {"hip": Vector2(0.07, 0.0), "lean": 0.22, "twist": 0.0, "yaw": -0.36, "head": 0.10,
		"TI": Vector3(0.60, 0.0, 0.9), "TO": Vector3(1.40, 0.10, 0.06), "reach": 1.45, "LW": Vector3(-0.1, -0.55, 0.4), "RW": Vector3(-0.1, -0.55, 0.4)}])
	# ---- BIG HEAD ----
	var ram_back := m([off, FEET, ARMS_AHEAD, {"hip": Vector2(-0.07, -0.02), "lean": -0.38, "twist": 0.0, "yaw": -0.40, "head": -0.40, "roll": -0.18,
		"LW": Vector3(0.50, 0.50, 0.0), "RW": Vector3(0.50, 0.50, 0.0), "TI": Vector3(0.7, 0.1, 0.3), "TO": Vector3(0.7, 0.3, 0.3), "tail": Vector2(-0.3, 0)}])
	var ram := m([off, ARMS_BACK, {"hip": Vector2(0.22, 0.09), "lean": 0.12, "twist": 0.0, "yaw": -0.26, "head": 0.30, "neck": 0.12, "roll": 0.98,
		"LK": Vector3(-0.02, G + 0.13, Z), "RK": Vector3(0.05, G + 0.16, Z),
		"LW": Vector3(0.30, -1.0, 0.30), "RW": Vector3(0.30, -1.0, 0.30), "TI": Vector3(-0.5, 0, 0.2), "TO": Vector3(-0.5, 0.1, 0.2), "TS": Vector3(0.2, -0.5, 0), "tail": Vector2(0.8, 0)}])
	# ---- WING CLAP ----
	var clap_down := m([off, FEET, ARMS_DOWN, {"hip": Vector2(0, -0.035), "lean": 0.22, "twist": 0.0, "yaw": -0.60, "head": 0.15, "tall": -0.10,
		"LW": Vector3(-0.60, -0.10, 0.10), "RW": Vector3(-0.60, -0.10, 0.10), "wspan": 0.30}])
	var clap := m([off, ARMS_OUT, {"hip": Vector2(0.0, 0.055), "lean": 0.42, "twist": 0.0, "yaw": -0.66, "head": 0.50, "neck": 0.25,
		"LK": Vector3(-0.02, G + 0.035, Z - 0.02), "RK": Vector3(0.02, G + 0.035, Z - 0.02), "LP": 0.75, "RP": 0.75, "GW": 1.0,
		"LW": Vector3(1.50, 0.60, -0.25), "RW": Vector3(1.50, 0.60, -0.25), "wspan": 0.95, "tall": 0.06, "TI": Vector3(0.3, 0, 0.2), "TO": Vector3(0.3, 0.2, 0.2), "tail": Vector2(0.5, 0)}])
	# ---- TAIL SPIN ----
	var spin := m([flat, ARMS_OUT, {"hip": Vector2(0, -0.01), "yaw": 0.0, "LW": Vector3(0.05, -0.30, 0.0), "RW": Vector3(0.05, -0.30, 0.0), "wspan": 0.0,
		"TI": Vector3(1.2, 0.2, 0.3), "TO": Vector3(1.1, 0.7, 0.3), "TS": Vector3(0.6, 0, 0), "tail": Vector2(0.9, 0.0),
		"LK": Vector3(-0.02, G, Z + 0.05), "RK": Vector3(0.02, G, Z + 0.05)}])
	# ---- BELLY SLIDE ----
	var slide := m([flat, ARMS_PINNED, WINGS_SWEPT, {"hip": Vector2(0.0, -0.005), "head": -0.70, "TI": Vector3(0.9, 0.1, 0.4), "TO": Vector3(0.8, 0.4, 0.4), "TS": Vector3(0.2, -0.5, 0),
		"tail": Vector2(0.9, 0), "LA": Vector3(-0.10, -0.95, 0.30), "RA": Vector3(-0.10, -0.95, 0.30)}])
	# ---- WHIRL ----
	var whirl := m([off, ARMS_OUT, {"body": 1.0, "roll": 0.0, "lean": 0.0, "twist": 0.0, "yaw": 0.0, "hip": Vector2(0, 0), "head": -0.05,
		"LW": Vector3(0.22, 0.0, -0.20), "RW": Vector3(0.22, 0.0, -0.20), "wspan": 0.25, "TI": Vector3(0.7, 0.2, -0.2), "TO": Vector3(0.6, 0.9, -0.2), "TS": Vector3(0.9, 0, -0.2),
		"tail": Vector2(0.9, 0), "LK": Vector3(-0.02, 0.09, Z - 0.02), "RK": Vector3(0.02, 0.09, Z - 0.02)}])
	# ---- REACH ----
	var reach := m([flat, ARMS_AHEAD, {"roll": 1.42, "head": -0.85, "neck": -0.35, "LW": Vector3(0.20, -0.75, 0.20), "RW": Vector3(0.20, -0.75, 0.20),
		"TI": Vector3(1.75, 0.38, 0.22), "TO": Vector3(1.60, 1.0, 0.22), "TS": Vector3(0.9, 0.5, -0.2), "reach": 0.75, "tail": Vector2(0.9, 0),
		"LA": Vector3(0.20, -0.75, 0.62), "LF": Vector3(0.40, -0.80, 0.45), "RA": Vector3(0.20, -0.75, 0.62), "RF": Vector3(0.40, -0.80, 0.45)}])
	# ---- WING SLAP ----
	var slap_set := m([off, ARMS_AHEAD, {"lean": 0.36, "twist": 0.0, "yaw": -0.45, "head": 0.25, "hip": Vector2(0, 0), "roll": 0.25,
		"LW": Vector3(0.30, 0.85, 0.0), "RW": Vector3(0.30, 0.85, 0.0), "wspan": 0.1, "LK": Vector3(-0.08, 0.09, Z), "RK": Vector3(-0.06, 0.10, Z)}])
	var slap := m([off, ARMS_UP, {"lean": -0.42, "twist": 0.0, "yaw": -0.50, "head": -0.30, "hip": Vector2(0.03, 0), "roll": -0.12,
		"LW": Vector3(0.10, -1.30, -0.25), "RW": Vector3(0.10, -1.30, -0.25), "wspan": 1.0, "wtip": 1.25, "TI": Vector3(-0.35, 0.1, 0.4), "TO": Vector3(-0.35, 0.3, 0.4),
		"LK": Vector3(0.10, 0.12, Z), "RK": Vector3(0.12, 0.14, Z), "tail": Vector2(1.0, 0)}])
	# ---- DOME ----
	var dome_set := m([off, ARMS_PINNED, WINGS_FOLDED, {"lean": 0.30, "twist": 0.0, "yaw": -0.45, "head": 0.35, "hip": Vector2(0, -0.04), "tall": -0.16, "LK": Vector3(0.05, 0.13, Z), "RK": Vector3(0.06, 0.14, Z)}])
	var dome := m([off, ARMS_PINNED, WINGS_FOLDED, {"lean": -0.10, "twist": 0.0, "yaw": -0.45, "head": 0.28, "neck": 0.10, "hip": Vector2(0, 0.10), "tall": 0.24,
		"LK": Vector3(-0.02, 0.055, Z - 0.05), "RK": Vector3(0.0, 0.06, Z - 0.05), "TI": Vector3(-0.35, 0, 0), "TO": Vector3(-0.35, -0.1, 0), "TS": Vector3(-0.3, 0, 0), "tail": Vector2(-0.5, 0)}])
	# ---- PLOP ----
	var plop := m([off, ARMS_OUT, {"body": 0.0, "roll": -0.80, "lean": 0.40, "twist": 0.0, "yaw": -0.50, "head": 0.45, "hip": Vector2(0, -0.02), "tall": -0.20,
		"LK": Vector3(0.17, 0.26, Z + 0.06), "RK": Vector3(0.18, 0.28, Z + 0.06),
		"LW": Vector3(1.05, 0.0, -0.1), "RW": Vector3(1.05, 0.0, -0.1), "wspan": 0.6, "TI": Vector3(1.5, 0.2, 0.5), "TO": Vector3(1.4, 0.7, 0.5), "TS": Vector3(1.0, 0, 0), "tail": Vector2(1.0, 0)}])
	# ---- specials ----
	var spit_back := m([off, FEET, ARMS_DOWN, {"hip": Vector2(-0.04, -0.01), "lean": -0.26, "twist": 0.0, "yaw": -0.42, "head": -0.50,
		"TI": Vector3(0.3, 0.45, 0.2), "TO": Vector3(0.3, 0.7, 0.2), "LW": Vector3(0.45, 0.2, 0.0), "RW": Vector3(0.45, 0.2, 0.0)}])
	var spit := m([off, FEET, ARMS_BACK, {"hip": Vector2(0.05, 0.0), "lean": 0.22, "twist": 0.0, "yaw": -0.36, "head": -0.16,
		"TI": Vector3(1.15, 0.55, -0.3), "TO": Vector3(1.0, 1.0, -0.3), "TS": Vector3(0.6, 0.3, 0), "LW": Vector3(-0.2, -0.5, 0.2), "RW": Vector3(-0.2, -0.5, 0.2), "tail": Vector2(0.5, 0)}])
	var tug_back := m([off, FEET, ARMS_DOWN, {"hip": Vector2(-0.05, -0.01), "lean": -0.22, "twist": 0.0, "yaw": -0.40, "head": -0.30,
		"TI": Vector3(0.6, 0.0, 1.1), "TO": Vector3(0.5, 0.2, 1.1), "LW": Vector3(0.4, 0.3, 0.0), "RW": Vector3(0.4, 0.3, 0.0)}])
	var tug_out := m([off, FEET, ARMS_BACK, {"hip": Vector2(0.06, 0.0), "lean": 0.20, "twist": 0.0, "yaw": -0.30, "head": 0.02,
		"TI": Vector3(1.50, 0.03, 0.02), "TO": Vector3(1.47, 0.12, 0.02), "LW": Vector3(0.0, -0.6, 0.3), "RW": Vector3(0.0, -0.6, 0.3), "tail": Vector2(0.5, 0)}])
	var tug_pull := m([off, FEET, ARMS_AHEAD, {"hip": Vector2(-0.07, -0.02), "lean": -0.30, "twist": 0.0, "yaw": -0.34, "head": -0.18,
		"TI": Vector3(1.28, 0.03, 0.02), "TO": Vector3(1.25, 0.12, 0.02), "LW": Vector3(0.6, 0.4, -0.1), "RW": Vector3(0.6, 0.4, -0.1), "tail": Vector2(-0.3, 0)}])
	var flap_up := m([off, ARMS_OUT, {"lean": 0.22, "twist": 0.0, "yaw": -0.55, "head": 0.18, "hip": Vector2(0, -0.02), "roll": 0.0, "body": 0.0,
		"LW": Vector3(1.25, 0.05, -0.15), "RW": Vector3(1.25, 0.05, -0.15), "wspan": 0.30, "LK": Vector3(0.05, 0.13, Z), "RK": Vector3(0.06, 0.14, Z),
		"TI": Vector3(0.5, 0, 0.2), "TO": Vector3(0.5, 0.2, 0.2), "tail": Vector2(-0.3, 0)}])
	var flap_down := m([off, ARMS_UP, {"lean": -0.12, "twist": 0.0, "yaw": -0.55, "head": -0.22, "hip": Vector2(0, 0.03), "roll": 0.0, "body": 0.0,
		"LW": Vector3(-0.80, 0.15, 0.05), "RW": Vector3(-0.80, 0.15, 0.05), "wspan": 0.30, "LK": Vector3(-0.03, 0.06, Z - 0.03), "RK": Vector3(-0.01, 0.065, Z - 0.03),
		"TI": Vector3(-0.3, 0, 0), "TO": Vector3(-0.3, 0.1, 0), "tail": Vector2(0.7, 0)}])
	return {
	"FEELER FLICK": [[0.0, null], [0.055, flick_set], [0.095, flick_a], [0.135, m([flick_a, {"TI": Vector3(1.36, 0.02, -0.10)}])], [0.185, m([flick_set, {"hip": Vector2(0.03, 0), "lean": 0.05}])],
		[0.225, flick_b], [0.275, m([flick_b, {"TO": Vector3(1.34, 0.10, -0.10)}])], [0.42, null]],
	"BIG HEAD": [[0.0, null], [0.13, ram_back], [0.205, ram], [0.31, m([ram, {"hip": Vector2(0.26, 0.05), "roll": 1.05}])],
		[0.44, m([off, FEET, ARMS_OUT, {"hip": Vector2(0.10, -0.03), "lean": 0.30, "roll": 0.30, "head": 0.1, "yaw": -0.40, "twist": 0.0, "LW": Vector3(0.6, 0, -0.1), "RW": Vector3(0.6, 0, -0.1)}])], [0.58, null]],
	"WING CLAP": [[0.0, null], [0.10, clap_down], [0.165, clap], [0.26, m([clap, {"LW": Vector3(1.44, 0.60, -0.25), "RW": Vector3(1.44, 0.60, -0.25)}])], [0.50, null]],
	"TAIL SPIN": [[0.0, null], [0.09, m([spin, {"top": 0.0}])], [0.24, m([spin, {"top": TAU * 0.75}])], [0.40, m([spin, {"top": TAU * 1.5}])], [0.47, m([spin, {"top": TAU * 2.0}])],
		[0.52, m([CROUCH, {"top": TAU * 2.0, "body": 0.0}])], [0.60, {"top": TAU * 2.0}]],
	"BELLY SLIDE": [[0.0, null], [0.07, m([slide, {"roll": 1.15, "hip": Vector2(0.05, 0.10)}])], [0.14, slide], [0.40, m([slide, {"head": -0.66}])],
		[0.52, m([off, FEET, ARMS_AHEAD, {"roll": 0.75, "body": 0.0, "hip": Vector2(0, -0.03), "lean": 0.1, "yaw": -0.40, "twist": 0.0, "head": -0.5}])], [0.62, null]],
	"WHIRL": [[0.0, null], [0.07, m([whirl, {"top": 0.0}])], [0.21, m([whirl, {"top": TAU}])], [0.36, m([whirl, {"top": TAU * 2.0}])], [0.50, {"top": TAU * 2.0, "body": 0.0}]],
	"REACH": [[0.0, null], [0.07, m([flat, ARMS_AHEAD, {"roll": 0.9, "head": -0.3, "TI": Vector3(0.7, 0, 1.0), "TO": Vector3(0.6, 0.2, 1.0)}])], [0.125, reach],
		[0.27, m([reach, {"TI": Vector3(1.70, 0.45, 0.16), "TO": Vector3(1.55, 1.1, 0.16)}])], [0.38, m([flat, ARMS_AHEAD, {"roll": 0.8, "head": -0.4}])], [0.48, {"roll": 0.0, "body": 0.0}]],
	"WING SLAP": [[0.0, null], [0.075, slap_set], [0.125, slap], [0.23, m([slap, {"LW": Vector3(0.10, -1.20, -0.25), "RW": Vector3(0.10, -1.20, -0.25)}])], [0.46, null]],
	"DOME": [[0.0, null], [0.07, dome_set], [0.115, dome], [0.25, m([dome, {"hip": Vector2(0, 0.12)}])], [0.44, null]],
	"PLOP": [[0.0, null], [0.09, m([off, ARMS_UP, WINGS_UP, {"lean": 0.25, "yaw": -0.50, "twist": 0.0, "head": 0.1, "LK": Vector3(0.08, 0.16, Z), "RK": Vector3(0.09, 0.17, Z)}])],
		[0.15, plop], [0.66, m([plop, {"lean": 0.36}])]],
	"Ink Spit": [[0.0, null], [0.12, spit_back], [0.175, spit], [0.30, m([spit, {"head": -0.10, "TI": Vector3(1.0, 0.5, -0.2)}])], [0.50, null]],
	"Tentacle Tug": [[0.0, null], [0.10, tug_back], [0.16, tug_out], [0.34, tug_out], [0.44, tug_pull], [0.62, tug_pull], [0.86, null]],
	"Flap Flap Flap": [[0.0, flap_up], [0.07, flap_down], [0.20, m([flap_down, {"LW": Vector3(-0.6, 0.15, 0.05), "RW": Vector3(-0.6, 0.15, 0.05)}])],
		[0.27, flap_up], [0.34, flap_down], [0.47, m([flap_down, {"LW": Vector3(-0.6, 0.15, 0.05), "RW": Vector3(-0.6, 0.15, 0.05)}])],
		[0.54, flap_up], [0.61, flap_down], [0.76, m([flap_down, {"LW": Vector3(-0.5, 0.15, 0.05), "RW": Vector3(-0.5, 0.15, 0.05)}])], [0.90, null]],
	"Figurine": [[0.0, FIGURINE], [9.0, FIGURINE]],
	}
