extends RefCounted
# Gille's stance and moves. Same pose vocabulary as quark/poses.gd: (forward, up, outward) for arms and
# hands, ankles from the ground point under him. Extra channels are in newcomers/gille/rig.gd:
# roll (whole body pitched forward), FW (ankles given in the world), LS RS (shoulders shrugged).
const G := 0.148   # planted ankle
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# The near hand keeps hold of his hoodie drawstring (his habit); the far arm hangs.
const HABIT := {"RA": Vector3(0.27, -0.64, 0.72), "RF": Vector3(0.96, 0.05, -0.27), "RH": Vector3(0.29, 0.45, -0.85)}
# The same arm measured against his own chest (his left, up, his front): newcomers/gille/rig.gd _hold_string.
const GRIP := {"RA": Vector3(-0.51, -0.62, 0.48), "RF": Vector3(0.64, 0.02, 0.77), "RH": Vector3(0.82, 0.42, -0.06), "palm": Vector3(0.00, 0.00, -1.00)}
# Short, stocky and settled: feet apart, belly forward, weight a little back.
const STAND := {
	"hip": Vector2(-0.02, -0.03), "lean": -0.03, "twist": 0.10, "yaw": -0.52, "roll": 0.0, "head": 0.03, "FW": 0.0, "LS": 0.0, "RS": 0.0,
	"LA": Vector3(0.12, -0.95, 0.28), "LF": Vector3(0.38, -0.92, 0.10), "LH": Vector3(0.45, -0.89, 0.00),
	"RA": Vector3(0.27, -0.64, 0.72), "RF": Vector3(0.96, 0.05, -0.27), "RH": Vector3(0.29, 0.45, -0.85),
	"LK": Vector3(-0.17, G, 0.17), "RK": Vector3(0.15, G, 0.16)}
# Down on his haunches the way he sets a parcel on a step: seat low, knees wide, a hand on each knee.
const CROUCH := {
	"hip": Vector2(-0.10, -0.40), "lean": 0.52, "twist": 0.06, "yaw": -0.50, "head": -0.30,
	"LA": Vector3(0.42, -0.72, 0.52), "LF": Vector3(0.80, -0.55, -0.20), "LH": Vector3(0.8, -0.6, -0.1),
	"RA": Vector3(0.42, -0.72, 0.52), "RF": Vector3(0.80, -0.55, -0.20), "RH": Vector3(0.8, -0.6, -0.1),
	"LK": Vector3(-0.10, G, 0.24), "RK": Vector3(0.20, G, 0.23), "LP": 0.0, "RP": 0.0, "GW": 1.0}
const LAND := {"hip": Vector2(-0.03, -0.22), "lean": 0.30, "twist": 0.0, "head": -0.12,
	"LK": Vector3(-0.20, G, 0.21), "RK": Vector3(0.18, G, 0.20)}
# Hit: the big head snaps back, both hands come up open, the front shoe leaves the floor.
const HURT := {
	"hip": Vector2(-0.14, -0.06), "lean": -0.46, "twist": -0.28, "yaw": -0.38, "head": -0.34,
	"LA": Vector3(0.40, -0.30, 0.85), "LF": Vector3(0.62, 0.66, 0.42), "LH": Vector3(0.5, 0.8, 0.3),
	"RA": Vector3(0.30, -0.45, 0.82), "RF": Vector3(0.70, 0.58, 0.40), "RH": Vector3(0.5, 0.8, 0.3),
	"LK": Vector3(-0.30, G, 0.18), "RK": Vector3(0.10, 0.22, 0.17)}
# Launched: he goes over backwards like a man who has slipped on a wet step. Back arched, arms flung
# up behind his head, one knee up and one leg trailing, everything waving. Off and On Again is his curl
# and his star, Marked as Resolved his sit, Bump and Escalate his straight lines, so the tumble is none of those.
const SLIP := {"hip": Vector2(0, 0), "lean": -0.42, "twist": 0.30, "yaw": -0.60, "head": -0.30,
	"LA": Vector3(-0.55, 0.70, 0.45), "LF": Vector3(-0.80, 0.50, 0.32), "LH": Vector3(-0.8, 0.4, 0.3),
	"RA": Vector3(0.35, 0.62, 0.70), "RF": Vector3(0.10, 0.92, 0.38), "RH": Vector3(0, 0.9, 0.3),
	"LK": Vector3(-0.34, 0.30, 0.16), "RK": Vector3(0.36, 0.40, 0.18)}
const THROWN := {"hip": Vector2(-0.06, 0.0), "lean": -0.55, "twist": 0.0, "yaw": -0.36, "head": -0.20,
	"LA": Vector3(0.70, 0.10, 0.70), "LF": Vector3(0.85, 0.40, 0.30), "LH": Vector3(0.8, 0.5, 0.2),
	"RA": Vector3(0.64, 0.00, 0.76), "RF": Vector3(0.84, 0.34, 0.40), "RH": Vector3(0.8, 0.4, 0.3),
	"LK": Vector3(0.24, 0.26, 0.13), "RK": Vector3(0.36, 0.34, 0.14)}
const OPEN_OUT := {"hip": Vector2(0, 0), "lean": -0.04, "twist": 0.0, "yaw": -0.42, "head": 0.06,
	"LA": Vector3(-0.20, 0.10, 0.96), "LF": Vector3(-0.10, 0.48, 0.86), "LH": Vector3(0, 0.7, 0.6),
	"RA": Vector3(0.20, 0.10, 0.96), "RF": Vector3(0.28, 0.48, 0.82), "RH": Vector3(0.2, 0.7, 0.6),
	"LK": Vector3(-0.16, 0.22, 0.17), "RK": Vector3(0.16, 0.28, 0.16)}
# The first jump: elbows out, fists by his ribs, shoes tucked under him. Falling: arms wide, shoes reaching down.
const RISE := {"hip": Vector2(0, 0), "lean": 0.12, "twist": 0.06, "yaw": -0.44, "head": -0.14,
	"LA": Vector3(-0.10, -0.50, 0.85), "LF": Vector3(0.66, 0.30, 0.55), "LH": Vector3(0.6, 0.6, 0.3),
	"RA": Vector3(-0.10, -0.50, 0.85), "RF": Vector3(0.66, 0.30, 0.55), "RH": Vector3(0.6, 0.6, 0.3),
	"LK": Vector3(-0.12, 0.30, 0.14), "RK": Vector3(0.14, 0.36, 0.14)}
const FALL := {"hip": Vector2(0, 0), "lean": 0.04, "twist": 0.06, "yaw": -0.44, "head": 0.14,
	"LA": Vector3(-0.12, 0.10, 0.98), "LF": Vector3(0.0, 0.46, 0.88), "LH": Vector3(0, 0.7, 0.7),
	"RA": Vector3(-0.12, 0.10, 0.98), "RF": Vector3(0.0, 0.46, 0.88), "RH": Vector3(0, 0.7, 0.7),
	"LK": Vector3(-0.12, 0.21, 0.16), "RK": Vector3(0.12, 0.26, 0.16)}
# The mid-air jump is a hop up a step: both arms swing down and back as the knees come up, then the arms
# are thrown forward and up as the shoes push off the cushion.
const HOP_UP := {"hip": Vector2(0, 0), "lean": 0.34, "twist": 0.0, "yaw": -0.44, "head": 0.10,
	"LA": Vector3(-0.62, -0.72, 0.40), "LF": Vector3(-0.72, -0.64, 0.30), "LH": Vector3(-0.7, -0.7, 0.1),
	"RA": Vector3(-0.62, -0.72, 0.40), "RF": Vector3(-0.72, -0.64, 0.30), "RH": Vector3(-0.7, -0.7, 0.1),
	"LK": Vector3(0.10, 0.42, 0.13), "RK": Vector3(0.18, 0.46, 0.13)}
const HOP_DOWN := {"hip": Vector2(0, 0.03), "lean": -0.10, "twist": 0.0, "yaw": -0.44, "head": -0.20,
	"LA": Vector3(0.62, 0.74, 0.26), "LF": Vector3(0.50, 0.85, 0.16), "LH": Vector3(0.4, 0.9, 0.1),
	"RA": Vector3(0.62, 0.74, 0.26), "RF": Vector3(0.50, 0.85, 0.16), "RH": Vector3(0.4, 0.9, 0.1),
	"LK": Vector3(-0.04, 0.150, 0.09), "RK": Vector3(0.05, 0.165, 0.09)}

const L_HANG := {"LA": Vector3(0.12, -0.93, 0.42), "LF": Vector3(0.38, -0.90, 0.22), "LH": Vector3(0.45, -0.89, 0.05)}
const L_BACK := {"LA": Vector3(-0.50, -0.80, 0.34), "LF": Vector3(-0.30, -0.90, 0.30), "LH": Vector3(-0.3, -0.9, 0.2)}
const STEP := {"LK": Vector3(-0.26, G, 0.16), "RK": Vector3(0.26, G, 0.15)}
const WIDE := {"LK": Vector3(-0.20, G, 0.24), "RK": Vector3(0.20, G, 0.23)}

# Off and On Again: the curl and the star.
const CURL := {"hip": Vector2(0, 0), "lean": 0.80, "twist": 0.0, "yaw": -0.60, "head": 0.55, "roll": 0.0,
	"LA": Vector3(0.45, -0.80, 0.25), "LF": Vector3(0.55, -0.20, -0.75), "LH": Vector3(0.4, -0.2, -0.8),
	"RA": Vector3(0.45, -0.80, 0.25), "RF": Vector3(0.55, -0.20, -0.75), "RH": Vector3(0.4, -0.2, -0.8), "RG": 1.0,
	"LK": Vector3(0.00, 0.47, 0.10), "RK": Vector3(0.04, 0.50, 0.10)}
const STAR := {"hip": Vector2(0, 0), "lean": -0.06, "twist": 0.0, "yaw": -1.50, "head": -0.10, "roll": 0.0,
	"LA": Vector3(0.80, 0.60, 0.0), "LF": Vector3(0.82, 0.57, 0.0), "LH": Vector3(0.8, 0.6, 0),
	"RA": Vector3(-0.80, 0.60, 0.0), "RF": Vector3(-0.82, 0.57, 0.0), "RH": Vector3(-0.8, 0.6, 0),
	"LK": Vector3(0.56, 0.23, 0.02), "RK": Vector3(-0.56, 0.23, 0.02)}
# Bump: a plank, beanie first, arms laid back along his sides.
const PLANK := {"hip": Vector2(0, 0), "lean": -0.04, "twist": 0.0, "yaw": -0.30, "head": 0.10, "roll": 1.47,
	"LA": Vector3(-0.22, -0.90, 0.40), "LF": Vector3(-0.26, -0.92, 0.28), "LH": Vector3(-0.3, -0.95, 0.0),
	"RA": Vector3(-0.22, -0.90, 0.40), "RF": Vector3(-0.26, -0.92, 0.28), "RH": Vector3(-0.3, -0.95, 0.0),
	"LK": Vector3(-0.04, 0.165, 0.08), "RK": Vector3(0.00, 0.160, 0.08)}
# Out of Office: chest to the floor, forearms braced in front of him, both shoes driven out behind.
const MULE := {"hip": Vector2(0, 0.10), "lean": 0.12, "twist": 0.0, "yaw": -0.30, "head": -0.70, "roll": 1.72,
	"LA": Vector3(0.94, 0.30, 0.18), "LF": Vector3(0.96, 0.24, 0.05), "LH": Vector3(0.9, 0.4, 0.0),
	"RA": Vector3(0.94, 0.30, 0.18), "RF": Vector3(0.96, 0.24, 0.05), "RH": Vector3(0.9, 0.4, 0.0),
	"LK": Vector3(-0.32, 0.25, 0.09), "RK": Vector3(-0.27, 0.23, 0.09)}
# Escalate: one straight line from shoes to palms.
const LINE := {"hip": Vector2(0, 0), "lean": -0.03, "twist": 0.0, "yaw": -0.50, "head": -0.32, "roll": 0.0,
	"LA": Vector3(0.04, 1.0, 0.03), "LF": Vector3(0.02, 1.0, -0.03), "LH": Vector3(-0.75, 0.65, 0),
	"RA": Vector3(0.04, 1.0, 0.03), "RF": Vector3(0.02, 1.0, -0.03), "RH": Vector3(-0.75, 0.65, 0),
	"LK": Vector3(-0.01, 0.155, 0.05), "RK": Vector3(0.03, 0.150, 0.05)}
# Marked as Resolved: sat on nothing, leaning back, both soles flat to the floor under his knees.
const SIT := {"hip": Vector2(0, 0), "lean": -0.18, "twist": 0.0, "yaw": -0.40, "head": 0.34, "roll": 0.0,
	"LA": Vector3(-0.15, 0.55, 0.82), "LF": Vector3(0.05, 0.92, 0.38), "LH": Vector3(0, 1, 0.2),
	"RA": Vector3(-0.15, 0.55, 0.82), "RF": Vector3(0.05, 0.92, 0.38), "RH": Vector3(0, 1, 0.2),
	"LK": Vector3(0.30, 0.47, 0.13), "RK": Vector3(0.34, 0.47, 0.13), "LP": 0.0, "RP": 0.0, "GW": 1.0}
# What Version Are You On: on one hip, feet first, a hand dragging on the floor behind him.
const SLIDE := {"hip": Vector2(-0.06, -0.60), "lean": 0.10, "twist": 0.20, "yaw": -0.42, "head": 0.30, "roll": -0.92, "FW": 1.0,
	"LA": Vector3(-0.90, -0.40, 0.30), "LF": Vector3(-0.95, -0.30, 0.10), "LH": Vector3(-0.9, -0.3, 0),
	"RA": Vector3(0.30, -0.60, 0.70), "RF": Vector3(0.85, 0.40, 0.30), "RH": Vector3(0.8, 0.5, 0.2),
	"LK": Vector3(0.66, 0.170, 0.09), "RK": Vector3(0.50, 0.215, 0.10), "LP": -0.9, "RP": -0.7, "GW": 1.0}
# Pinged: hung by the scruff. Head down, arms and legs dangling.
const DANGLE := {"hip": Vector2(0, 0), "lean": 0.30, "twist": 0.0, "yaw": -0.48, "head": 0.50, "roll": 0.0, "LS": 0.5, "RS": 0.5,
	"LA": Vector3(0.12, -0.90, 0.50), "LF": Vector3(0.18, -0.94, 0.32), "LH": Vector3(0.2, -0.98, 0),
	"RA": Vector3(0.12, -0.90, 0.50), "RF": Vector3(0.18, -0.94, 0.32), "RH": Vector3(0.2, -0.98, 0),
	"LK": Vector3(-0.06, 0.20, 0.10), "RK": Vector3(0.08, 0.25, 0.10)}
# Works On My Machine: the shrug.
# He turns to the camera for it, so his arms open along the stage: each forearm out to its own side, palms up.
const SHRUG := {"hip": Vector2(-0.02, -0.03), "lean": -0.08, "twist": 0.0, "yaw": -1.36, "head": -0.06, "LS": 0.60, "RS": 0.60,
	"LA": Vector3(0.48, -0.86, -0.10), "LF": Vector3(0.88, 0.30, -0.30), "LH": Vector3(0.95, 0.05, -0.2),
	"RA": Vector3(-0.48, -0.86, 0.10), "RF": Vector3(-0.88, 0.30, 0.30), "RH": Vector3(-0.95, 0.05, 0.2),
	"LK": Vector3(0.20, G, 0.03), "RK": Vector3(-0.20, G, 0.03)}

static func moves() -> Dictionary:
	var knock_up := {"RA": Vector3(0.62, -0.25, 0.30), "RF": Vector3(0.20, 0.98, -0.05), "RH": Vector3(0.3, 0.95, 0)}
	var lift := {"LA": Vector3(0.62, 0.70, -0.34), "LF": Vector3(0.60, 0.72, -0.36), "LH": Vector3(0.5, 0.8, -0.3),
		"RA": Vector3(0.74, 0.62, 0.20), "RF": Vector3(0.70, 0.68, 0.18), "RH": Vector3(0.5, 0.8, -0.3)}
	var kneel := {"hip": Vector2(0.02, -0.30), "lean": 0.62, "twist": 0.0, "yaw": -0.40, "head": -0.42,
		"LK": Vector3(-0.50, 0.19, 0.16), "RK": Vector3(0.24, G, 0.17), "LP": 0.75, "RP": 0.0, "GW": 1.0}
	var barge := {"hip": Vector2(0.08, -0.14), "lean": 0.74, "twist": -0.70, "yaw": -0.16, "head": 0.16,
		"LA": Vector3(0.88, 0.05, 0.25), "LF": Vector3(0.55, 0.78, -0.18), "LH": Vector3(0.5, 0.8, -0.3),
		"RA": Vector3(-0.38, -0.88, 0.28), "RF": Vector3(0.95, -0.28, -0.10), "RH": Vector3(0.95, -0.2, -0.2), "RG": 1.0}
	return {
	# 1 Knock Knock: the forearm does the knocking, the way a fist meets a door. Twice.
	"KNOCK KNOCK": [[0.0, null],
		[0.045, m([STEP, L_HANG, knock_up, {"hip": Vector2(0.02, -0.04), "lean": 0.02, "twist": 0.30, "yaw": -0.40}])],
		[0.095, m([STEP, L_HANG, {"hip": Vector2(0.08, -0.05), "lean": 0.12, "twist": 0.48, "yaw": -0.30, "RA": Vector3(0.88, 0.02, 0.18), "RF": Vector3(0.86, 0.50, -0.05), "RH": Vector3(1, 0.1, 0)}])],
		[0.17, m([STEP, L_HANG, knock_up, {"hip": Vector2(0.06, -0.04), "lean": 0.04, "twist": 0.34, "yaw": -0.36}])],
		[0.215, m([STEP, L_HANG, {"hip": Vector2(0.02, -0.04), "lean": -0.06, "twist": 0.20, "yaw": -0.40, "RA": Vector3(0.30, -0.35, 0.50), "RF": Vector3(-0.15, 0.98, 0.0), "RH": Vector3(0, 1, 0)}])],
		[0.265, m([STEP, L_BACK, {"hip": Vector2(0.15, -0.07), "lean": 0.26, "twist": 0.70, "yaw": -0.24, "head": -0.1, "RA": Vector3(0.97, 0.05, 0.10), "RF": Vector3(0.96, 0.26, -0.05), "RH": Vector3(1, 0, 0)}])],
		[0.34, m([STEP, L_BACK, {"hip": Vector2(0.15, -0.07), "lean": 0.24, "twist": 0.66, "yaw": -0.24, "head": -0.1, "RA": Vector3(0.96, 0.02, 0.10), "RF": Vector3(0.96, 0.22, -0.05), "RH": Vector3(1, 0, 0)}])],
		[0.46, null]],
	# 2 Thermos Pop: down with the flask at his chest, then both hands punch it up over the opponent and the lid goes.
	"THERMOS POP": [[0.0, null],
		[0.085, m([WIDE, {"hip": Vector2(0, -0.16), "lean": 0.22, "twist": 0.0, "yaw": -0.62, "head": 0.1, "RG": 1.0,
			"LA": Vector3(0.30, -0.80, 0.20), "LF": Vector3(0.60, 0.45, -0.66), "LH": Vector3(0.3, 0.8, -0.5),
			"RA": Vector3(0.30, -0.80, 0.20), "RF": Vector3(0.60, 0.45, -0.66), "RH": Vector3(0.3, 0.8, -0.5)}])],
		[0.15, m([WIDE, lift, {"hip": Vector2(0.08, 0.0), "lean": 0.06, "twist": 0.0, "yaw": -0.62, "head": -0.36}])],
		[0.30, m([WIDE, lift, {"hip": Vector2(0.08, -0.01), "lean": 0.08, "twist": 0.0, "yaw": -0.62, "head": -0.36}])],
		[0.54, null]],
	# 3 Left at the Door: one knee down, both hands shove the parcel along the floor.
	"LEFT AT THE DOOR": [[0.0, null],
		[0.07, m([kneel, {"LA": Vector3(0.50, -0.80, 0.22), "LF": Vector3(0.80, -0.55, -0.20), "LH": Vector3(0.9, -0.4, 0),
			"RA": Vector3(0.50, -0.80, 0.22), "RF": Vector3(0.80, -0.55, -0.20), "RH": Vector3(0.9, -0.4, 0)}])],
		[0.125, m([kneel, {"hip": Vector2(0.14, -0.305), "lean": 1.06, "head": -0.85,
			"LA": Vector3(0.76, -0.64, 0.10), "LF": Vector3(0.84, -0.54, -0.06), "LH": Vector3(1, -0.1, 0),
			"RA": Vector3(0.76, -0.64, 0.10), "RF": Vector3(0.84, -0.54, -0.06), "RH": Vector3(1, -0.1, 0)}])],
		[0.24, m([kneel, {"hip": Vector2(0.14, -0.305), "lean": 1.04, "head": -0.85,
			"LA": Vector3(0.76, -0.65, 0.10), "LF": Vector3(0.84, -0.55, -0.06), "LH": Vector3(1, -0.1, 0),
			"RA": Vector3(0.76, -0.65, 0.10), "RF": Vector3(0.84, -0.55, -0.06), "RH": Vector3(1, -0.1, 0)}])],
		[0.44, null]],
	# 4 Last Mile: far shoulder down and leading, the parcel clamped under the near arm, legs still sprinting.
	"LAST MILE": [[0.0, null],
		[0.06, m([barge, {"LK": Vector3(0.44, 0.24, 0.10), "RK": Vector3(-0.46, 0.30, 0.10), "LP": -0.1, "RP": 0.7, "GW": 1.0}])],
		[0.17, m([barge, {"hip": Vector2(0.06, -0.09), "LK": Vector3(-0.10, G, 0.10), "RK": Vector3(0.10, 0.42, 0.10), "LP": 0.0, "RP": 0.2, "GW": 1.0}])],
		[0.28, m([barge, {"LK": Vector3(-0.46, 0.30, 0.10), "RK": Vector3(0.44, 0.24, 0.10), "LP": 0.7, "RP": -0.1, "GW": 1.0}])],
		[0.38, m([barge, {"hip": Vector2(0.04, -0.10), "lean": 0.40, "LK": Vector3(-0.30, G, 0.12), "RK": Vector3(0.30, G, 0.12), "LP": 0.3, "RP": 0.0, "GW": 1.0}])],
		[0.54, null]],
	# 5 Off and On Again.
	"OFF AND ON AGAIN": [[0.0, null], [0.07, CURL], [0.095, CURL], [0.13, STAR], [0.28, m([STAR, {"lean": -0.04}])], [0.44, null]],
	# 6 Bump.
	"BUMP": [[0.0, null],
		[0.06, m([PLANK, {"roll": 0.55, "lean": 0.30, "head": 0.30, "LK": Vector3(-0.10, 0.30, 0.09), "RK": Vector3(0.02, 0.34, 0.09)}])],
		[0.115, PLANK], [0.27, m([PLANK, {"roll": 1.50}])], [0.44, null]],
	# 7 Out of Office.
	"OUT OF OFFICE": [[0.0, null],
		[0.07, m([MULE, {"roll": 1.05, "lean": 0.40, "head": -0.20, "hip": Vector2(0, 0.04), "LK": Vector3(0.06, 0.42, 0.09), "RK": Vector3(0.10, 0.44, 0.09)}])],
		[0.125, MULE], [0.25, m([MULE, {"roll": 1.76}])],
		[0.34, m([MULE, {"roll": 0.80, "lean": 0.30, "head": -0.20, "hip": Vector2(0, 0.02), "LK": Vector3(-0.06, 0.34, 0.09), "RK": Vector3(0.02, 0.38, 0.09)}])],
		[0.46, null]],
	# 8 Escalate.
	"ESCALATE": [[0.0, null],
		[0.06, m([LINE, {"lean": 0.14, "head": -0.10, "LA": Vector3(0.20, -0.40, 0.88), "LF": Vector3(0.10, 0.96, -0.20), "RA": Vector3(0.20, -0.40, 0.88), "RF": Vector3(0.10, 0.96, -0.20),
			"LK": Vector3(-0.04, 0.30, 0.08), "RK": Vector3(0.06, 0.34, 0.08)}])],
		[0.11, LINE], [0.25, m([LINE, {"lean": -0.05}])], [0.42, null]],
	# 9 Marked as Resolved.
	"MARKED AS RESOLVED": [[0.0, null],
		[0.11, m([SIT, {"lean": 0.10, "head": 0.20, "LA": Vector3(0.20, 0.30, 0.90), "LF": Vector3(0.30, 0.85, 0.40), "RA": Vector3(0.20, 0.30, 0.90), "RF": Vector3(0.30, 0.85, 0.40),
			"LK": Vector3(0.16, 0.50, 0.12), "RK": Vector3(0.20, 0.52, 0.12)}])],
		[0.17, SIT], [0.62, m([SIT, {"lean": -0.16}])], [0.64, SIT]],
	# ---- his own five ----
	# Send Logs: a flat backhand flick, like sliding a clipboard across a counter.
	"Send Logs": [[0.0, null],
		[0.075, m([STEP, L_HANG, {"hip": Vector2(-0.04, -0.05), "lean": 0.04, "twist": -0.62, "yaw": -0.50, "RG": 1.0,
			"RA": Vector3(0.35, -0.50, -0.45), "RF": Vector3(-0.20, 0.30, -0.93), "RH": Vector3(-0.3, 0.2, -0.9)}])],
		[0.14, m([STEP, L_BACK, {"hip": Vector2(0.12, -0.06), "lean": 0.20, "twist": 0.66, "yaw": -0.26, "head": -0.05,
			"RA": Vector3(0.96, 0.02, 0.24), "RF": Vector3(0.98, 0.06, 0.10), "RH": Vector3(1, 0, 0.2)}])],
		[0.26, m([STEP, L_BACK, {"hip": Vector2(0.12, -0.06), "lean": 0.18, "twist": 0.62, "yaw": -0.26, "head": -0.05,
			"RA": Vector3(0.95, -0.04, 0.26), "RF": Vector3(0.97, 0.0, 0.14), "RH": Vector3(1, 0, 0.2)}])],
		[0.44, null]],
	# What Version Are You On: the slide is held for as long as he travels (the length is set by the fighter).
	"What Version": [[0.0, null], [0.07, SLIDE], [0.36, m([SLIDE, {"roll": -0.96}])],
		[0.46, m([SLIDE, {"roll": -0.50, "hip": Vector2(-0.04, -0.42), "LK": Vector3(0.40, G, 0.12), "RK": Vector3(0.20, G, 0.14), "LP": 0.0, "RP": 0.0}])],
		[0.56, null]],
	"What Version Long": [[0.0, null], [0.07, SLIDE], [0.52, m([SLIDE, {"roll": -0.96}])],
		[0.62, m([SLIDE, {"roll": -0.50, "hip": Vector2(-0.04, -0.42), "LK": Vector3(0.40, G, 0.12), "RK": Vector3(0.20, G, 0.14), "LP": 0.0, "RP": 0.0}])],
		[0.72, null]],
	# Pinged On My Day Off.
	"Pinged On My Day Off": [[0.0, null],
		[0.05, {"hip": Vector2(0, -0.06), "lean": 0.16, "head": -0.30, "LS": 0.6, "RS": 0.6,
			"LA": Vector3(0.20, -0.70, 0.68), "LF": Vector3(0.50, -0.50, 0.70), "RA": Vector3(0.20, -0.70, 0.68), "RF": Vector3(0.50, -0.50, 0.70)}],
		[0.12, DANGLE],
		[0.30, m([DANGLE, {"lean": 0.22, "LK": Vector3(0.06, 0.24, 0.10), "RK": Vector3(-0.06, 0.20, 0.10)}])],
		[0.48, m([DANGLE, {"lean": 0.32}])],
		[0.64, null]],
	"Pinged Long": [[0.0, null],
		[0.05, {"hip": Vector2(0, -0.06), "lean": 0.16, "head": -0.30, "LS": 0.6, "RS": 0.6,
			"LA": Vector3(0.20, -0.70, 0.68), "LF": Vector3(0.50, -0.50, 0.70), "RA": Vector3(0.20, -0.70, 0.68), "RF": Vector3(0.50, -0.50, 0.70)}],
		[0.12, DANGLE],
		[0.34, m([DANGLE, {"lean": 0.22, "LK": Vector3(0.06, 0.24, 0.10), "RK": Vector3(-0.06, 0.20, 0.10)}])],
		[0.62, m([DANGLE, {"lean": 0.32}])],
		[0.78, null]],
	# Works On My Machine (the same shrug with or without the counter).
	"Works On My Machine": [[0.0, null], [0.07, SHRUG], [0.42, m([SHRUG, {"lean": -0.10, "head": -0.10}])], [0.62, null]],
	"Shrug": [[0.0, null], [0.08, m([SHRUG, {"LS": 0.35, "RS": 0.35, "head": 0.10}])], [0.40, m([SHRUG, {"LS": 0.30, "RS": 0.30, "head": 0.12, "lean": -0.02}])], [0.56, null]],
	# The answer to a blow that met the shrug: both palms turned out at it.
	"Closed": [[0.0, SHRUG],
		[0.06, m([STEP, {"hip": Vector2(0.10, -0.06), "lean": 0.16, "twist": 0.0, "yaw": -0.40, "head": -0.05,
			"LA": Vector3(0.90, -0.05, 0.34), "LF": Vector3(0.97, 0.10, 0.06), "LH": Vector3(0.2, 0.98, 0),
			"RA": Vector3(0.90, -0.05, 0.34), "RF": Vector3(0.97, 0.10, 0.06), "RH": Vector3(0.2, 0.98, 0)}])],
		[0.22, m([STEP, {"hip": Vector2(0.10, -0.06), "lean": 0.14, "twist": 0.0, "yaw": -0.40, "head": -0.05,
			"LA": Vector3(0.90, -0.08, 0.34), "LF": Vector3(0.97, 0.06, 0.06), "LH": Vector3(0.2, 0.98, 0),
			"RA": Vector3(0.90, -0.08, 0.34), "RF": Vector3(0.97, 0.06, 0.06), "RH": Vector3(0.2, 0.98, 0)}])],
		[0.40, null]],
	# Please Open Your Own Thread: the reach for the collar...
	"Please Open Your Own Thread": [[0.0, null],
		[0.05, m([STEP, L_BACK, {"hip": Vector2(0.02, -0.05), "lean": 0.06, "twist": -0.30, "yaw": -0.40, "RA": Vector3(0.30, -0.50, 0.55), "RF": Vector3(0.80, 0.50, 0.0), "RH": Vector3(0.9, 0.3, 0)}])],
		[0.11, m([STEP, L_BACK, {"hip": Vector2(0.17, -0.07), "lean": 0.30, "twist": 0.62, "yaw": -0.24, "head": -0.12, "RA": Vector3(0.96, 0.20, 0.10), "RF": Vector3(0.96, 0.26, -0.04), "RH": Vector3(0.9, 0.3, 0)}])],
		[0.26, m([STEP, L_BACK, {"hip": Vector2(0.17, -0.07), "lean": 0.28, "twist": 0.58, "yaw": -0.24, "head": -0.12, "RA": Vector3(0.96, 0.16, 0.10), "RF": Vector3(0.96, 0.22, -0.04), "RH": Vector3(0.9, 0.3, 0)}])],
		[0.40, m([STEP, L_HANG, {"hip": Vector2(0.10, -0.05), "lean": 0.12, "twist": 0.20, "yaw": -0.36, "RA": Vector3(0.50, -0.60, 0.40), "RF": Vector3(0.80, -0.30, 0.0), "RH": Vector3(0.9, -0.2, 0)}])],
		[0.58, null]],
	# ...and the toss: both fists in the collar, hauled back past his hip, then thrown.
	"Thread Toss": [[0.0, m([STEP, {"hip": Vector2(0.14, -0.07), "lean": 0.22, "twist": 0.40, "yaw": -0.30, "head": -0.10,
			"LA": Vector3(0.90, 0.22, -0.10), "LF": Vector3(0.95, 0.28, -0.12), "LH": Vector3(0.9, 0.3, 0),
			"RA": Vector3(0.93, 0.20, 0.06), "RF": Vector3(0.96, 0.25, -0.04), "RH": Vector3(0.9, 0.3, 0)}])],
		[0.22, m([WIDE, {"hip": Vector2(-0.14, -0.14), "lean": -0.22, "twist": -0.50, "yaw": -0.62, "head": 0.05,
			"LA": Vector3(0.50, 0.10, 0.10), "LF": Vector3(0.40, 0.75, -0.30), "LH": Vector3(0.3, 0.9, 0),
			"RA": Vector3(0.40, 0.00, 0.40), "RF": Vector3(0.30, 0.85, -0.10), "RH": Vector3(0.3, 0.9, 0)}])],
		[0.30, m([STEP, {"hip": Vector2(0.18, -0.08), "lean": 0.36, "twist": 0.50, "yaw": -0.22, "head": -0.15,
			"LA": Vector3(0.92, 0.32, 0.12), "LF": Vector3(0.94, 0.34, 0.05), "LH": Vector3(0.95, 0.2, 0),
			"RA": Vector3(0.92, 0.36, 0.14), "RF": Vector3(0.94, 0.38, 0.05), "RH": Vector3(0.95, 0.2, 0)}])],
		[0.44, m([STEP, {"hip": Vector2(0.18, -0.08), "lean": 0.32, "twist": 0.46, "yaw": -0.22, "head": -0.15,
			"LA": Vector3(0.92, 0.22, 0.14), "LF": Vector3(0.94, 0.20, 0.06), "LH": Vector3(0.95, 0.1, 0),
			"RA": Vector3(0.92, 0.26, 0.16), "RF": Vector3(0.94, 0.24, 0.06), "RH": Vector3(0.95, 0.1, 0)}])],
		[0.64, null]],
	}
