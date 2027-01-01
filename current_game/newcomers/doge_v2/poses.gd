extends RefCounted
# New Doge Man's stance and moves. Same pose vocabulary as quark/poses.gd:
# (forward, up, outward) for arms and hands, ankles from the ground point under him.
# Extra channels (roll, barrel, body, neck, jaw, LS, RS) are explained in rig.gd.
const G := 0.148   # planted ankle
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# ---------------- pieces ----------------
# Gloves up by the chin: the far (left) hand leads, the near (right) one guards the cheek.
const L_UP := {"LA": Vector3(0.34, -0.80, 0.30), "LF": Vector3(0.52, 0.82, -0.18), "LH": Vector3(0.3, 0.95, -0.1)}
const R_UP := {"RA": Vector3(0.06, -0.90, 0.40), "RF": Vector3(0.46, 0.87, -0.14), "RH": Vector3(0.2, 0.95, -0.1)}
const L_BACK := {"LA": Vector3(-0.50, -0.78, 0.36), "LF": Vector3(-0.30, -0.90, 0.25), "LH": Vector3(-0.2, -0.95, 0.1)}
const R_BACK := {"RA": Vector3(-0.50, -0.78, 0.36), "RF": Vector3(-0.30, -0.90, 0.25), "RH": Vector3(-0.2, -0.95, 0.1)}
const BOX := {"LK": Vector3(0.21, G, 0.17), "RK": Vector3(-0.22, G, 0.19)}
const BOX_IN := {"LK": Vector3(0.30, G, 0.17), "RK": Vector3(-0.22, G, 0.19)}
const LUNGE := {"LK": Vector3(0.44, G, 0.17), "RK": Vector3(-0.40, G, 0.19)}
# Paws: wrists limp, the way a dog holds them up.
const PAWS_UP := {"LA": Vector3(0.10, 1.0, 0.12), "LF": Vector3(0.06, 1.0, 0.04), "LH": Vector3(0.85, 0.5, 0.0),
	"RA": Vector3(0.10, 1.0, 0.12), "RF": Vector3(0.06, 1.0, 0.04), "RH": Vector3(0.85, 0.5, 0.0)}
const PAWS_TUCKED := {"LA": Vector3(0.45, -0.72, 0.45), "LF": Vector3(0.42, 0.88, -0.20), "LH": Vector3(0.95, 0.1, 0.0),
	"RA": Vector3(0.45, -0.72, 0.45), "RF": Vector3(0.42, 0.88, -0.20), "RH": Vector3(0.95, 0.1, 0.0)}
const ARMS_AHEAD := {"LA": Vector3(1.0, 0.06, 0.10), "LF": Vector3(1.0, 0.04, 0.0), "LH": Vector3(1, 0, 0),
	"RA": Vector3(1.0, 0.06, 0.10), "RF": Vector3(1.0, 0.04, 0.0), "RH": Vector3(1, 0, 0)}

# ---------------- stances ----------------
# A boxer's crouch, chest open to the camera, weight on the balls of his feet, never quite still.
const STAND := {
	"hip": Vector2(0.0, -0.11), "lean": 0.26, "twist": -0.22, "yaw": -0.36, "roll": 0.0, "head": -0.06,
	"barrel": 0.0, "body": 0.0, "neck": -0.08, "jaw": 0.0, "LS": 0.10, "RS": 0.10,
	"LA": Vector3(0.34, -0.80, 0.30), "LF": Vector3(0.52, 0.82, -0.18), "LH": Vector3(0.3, 0.95, -0.1),
	"RA": Vector3(0.06, -0.90, 0.40), "RF": Vector3(0.46, 0.87, -0.14), "RH": Vector3(0.2, 0.95, -0.1),
	"LK": Vector3(0.21, G, 0.17), "RK": Vector3(-0.22, G, 0.19)}
# The near glove while he walks and runs (rig.gd lays it over the gait).
const GUARD := {"RA": Vector3(0.02, -0.92, 0.38), "RF": Vector3(0.42, 0.89, -0.16), "RH": Vector3(0.2, 0.95, -0.1), "RS": 0.12}
# Hold down: all fours, head up, weight on fists and toes.
const ALL_FOURS := {"roll": 1.25, "lean": 0.30, "twist": 0.0, "yaw": -0.22, "hip": Vector2(-0.10, -0.38), "head": -0.75, "neck": -0.60, "jaw": 0.0,
	"LA": Vector3(0.10, -1, 0.12), "LF": Vector3(0.04, -1, 0.05), "LH": Vector3(0.2, -1, 0), "RA": Vector3(0.10, -1, 0.12), "RF": Vector3(0.04, -1, 0.05), "RH": Vector3(0.2, -1, 0),
	"LK": Vector3(-0.30, 0.24, 0.20), "RK": Vector3(-0.42, 0.24, 0.20), "LP": 0.35, "RP": 0.35, "GW": 1.0, "LS": 0.0, "RS": 0.0}
const LAND := {"hip": Vector2(-0.02, -0.30), "lean": 0.46, "twist": -0.10, "head": -0.25,
	"LK": Vector3(0.22, G, 0.20), "RK": Vector3(-0.20, G, 0.21)}
# The sprint: he bounds on all fours. Gathered under himself, then stretched out in the air.
const GALLOP_GATHER := {"roll": 1.18, "lean": 0.62, "twist": 0.0, "yaw": -0.20, "hip": Vector2(-0.04, -0.34), "head": -0.85, "neck": -0.55,
	"LA": Vector3(-0.10, -1, 0.12), "LF": Vector3(-0.16, -1, 0.05), "LH": Vector3(0.2, -1, 0), "RA": Vector3(0.04, -1, 0.12), "RF": Vector3(-0.04, -1, 0.05), "RH": Vector3(0.2, -1, 0),
	"LK": Vector3(0.20, 0.22, 0.20), "RK": Vector3(0.06, 0.22, 0.20), "LP": 0.35, "RP": 0.35, "GW": 1.0, "LS": 0.0, "RS": 0.0}
const GALLOP_STRETCH := {"roll": 1.36, "lean": -0.06, "twist": 0.0, "yaw": -0.20, "hip": Vector2(0.06, -0.13), "head": -0.70, "neck": -0.50,
	"LA": Vector3(0.86, -0.50, 0.10), "LF": Vector3(0.92, -0.38, 0.02), "LH": Vector3(0.9, -0.4, 0), "RA": Vector3(0.78, -0.62, 0.10), "RF": Vector3(0.86, -0.50, 0.02), "RH": Vector3(0.9, -0.4, 0),
	"LK": Vector3(-0.78, 0.52, 0.16), "RK": Vector3(-0.90, 0.44, 0.16), "LP": 0.75, "RP": 0.75, "GW": 1.0, "LS": 0.0, "RS": 0.0}
# Hit: the head snaps back with a yelp, gloves fly open.
const HURT := {"hip": Vector2(-0.12, -0.07), "lean": -0.46, "twist": 0.30, "yaw": -0.30, "head": -0.42, "neck": -0.22, "jaw": 0.50, "LS": 0.25, "RS": 0.25,
	"LA": Vector3(0.50, 0.20, 0.82), "LF": Vector3(0.72, 0.62, 0.30), "LH": Vector3(0.9, 0.3, 0.2),
	"RA": Vector3(0.36, 0.05, 0.92), "RF": Vector3(0.66, 0.66, 0.34), "RH": Vector3(0.9, 0.3, 0.2),
	"LK": Vector3(0.24, G, 0.17), "RK": Vector3(-0.30, G, 0.19)}
# Launched: he goes over spread out like a dog thrown in a pool, limbs paddling. Not a tuck
# (Sit is a tuck) and not lying flat along his line of travel (Roll Over).
const TUMBLE := {"hip": Vector2(0, 0), "lean": -0.34, "twist": 0.15, "yaw": -0.55, "head": -0.30, "neck": -0.15, "jaw": 0.45,
	"LA": Vector3(0.30, 0.72, 0.62), "LF": Vector3(0.62, 0.62, 0.46), "LH": Vector3(0.9, 0.2, 0.2),
	"RA": Vector3(0.52, 0.40, 0.76), "RF": Vector3(0.80, 0.36, 0.48), "RH": Vector3(0.9, 0.2, 0.2),
	"LK": Vector3(-0.34, 0.36, 0.20), "RK": Vector3(0.44, 0.50, 0.20)}
# The mid-air jump: paws tuck under the chin, then he springs off his hind legs like a dog clearing a fence.
const HOP_UP := {"hip": Vector2(0, 0), "lean": 0.42, "roll": 0.10, "twist": 0.0, "yaw": -0.36, "head": -0.20, "neck": -0.10,
	"LA": Vector3(0.45, -0.72, 0.40), "LF": Vector3(0.42, 0.88, -0.20), "LH": Vector3(0.95, 0.1, 0.0),
	"RA": Vector3(0.45, -0.72, 0.40), "RF": Vector3(0.42, 0.88, -0.20), "RH": Vector3(0.95, 0.1, 0.0),
	"LK": Vector3(0.14, 0.66, 0.11), "RK": Vector3(0.20, 0.70, 0.11)}
const HOP_DOWN := {"hip": Vector2(0, 0.03), "lean": -0.12, "roll": 0.42, "twist": 0.0, "yaw": -0.36, "head": -0.55, "neck": -0.30,
	"LA": Vector3(0.80, 0.56, 0.16), "LF": Vector3(0.84, 0.52, 0.06), "LH": Vector3(0.9, 0.1, 0.0),
	"RA": Vector3(0.74, 0.64, 0.16), "RF": Vector3(0.80, 0.58, 0.06), "RH": Vector3(0.9, 0.1, 0.0),
	"LK": Vector3(-0.34, 0.20, 0.10), "RK": Vector3(-0.46, 0.24, 0.10)}

# ---------------- in the air, and the landing after the Flying Tackle ----------------
# Matched by eye to the old Doge Man (his clips JumpMoves2, MidairMoves2, Brake and Landing).
# Take-off: both arms thrown forward and up, body straight, legs together, toes pointed.
const TAKEOFF := {"hip": Vector2(0, 0), "lean": -0.22, "twist": -0.25, "yaw": -0.25, "roll": 0.0, "head": -0.20, "neck": -0.05, "jaw": 0.0, "LS": 0.40, "RS": 0.20,
	"LA": Vector3(0.78, 0.55, 0.30), "LF": Vector3(0.74, 0.66, 0.12), "LH": Vector3(0.75, 0.65, 0.1),
	"RA": Vector3(0.90, 0.36, 0.22), "RF": Vector3(0.80, 0.60, 0.05), "RH": Vector3(0.8, 0.6, 0.0),
	"LK": Vector3(-0.12, 0.195, 0.09), "RK": Vector3(-0.04, 0.200, 0.10), "LP": 1.0, "RP": 1.0, "GW": 1.0}
# Air idle: a hero hanging in mid-stride. Near knee up in front, far leg trailing, near hand by his hip,
# far arm back. He drifts between these two over one second, there and back.
const AIR_A := {"hip": Vector2(0, 0), "lean": 0.08, "twist": 0.10, "yaw": -0.25, "roll": 0.0, "head": 0.12, "neck": 0.0, "jaw": 0.0, "LS": 0.0, "RS": 0.0,
	"LA": Vector3(-0.55, -0.53, 0.65), "LF": Vector3(0.04, -0.29, 0.96), "LH": Vector3(0.1, -0.3, 0.95),
	"RA": Vector3(-0.61, -0.70, 0.37), "RF": Vector3(-0.53, -0.57, 0.63), "RH": Vector3(-0.5, -0.6, 0.6),
	"LK": Vector3(-0.36, 0.333, 0.04), "RK": Vector3(0.21, 0.635, 0.16), "LP": 0.9, "RP": 0.6, "GW": 1.0}
const AIR_B := {"hip": Vector2(0, 0), "lean": 0.20, "twist": 0.16, "yaw": -0.25, "roll": 0.0, "head": 0.12, "neck": 0.0, "jaw": 0.0, "LS": 0.0, "RS": 0.0,
	"LA": Vector3(-0.99, 0.10, 0.02), "LF": Vector3(-0.25, -0.12, 0.96), "LH": Vector3(-0.2, -0.1, 0.97),
	"RA": Vector3(-0.73, -0.58, 0.37), "RF": Vector3(0.55, -0.60, 0.58), "RH": Vector3(0.6, -0.6, 0.5),
	"LK": Vector3(-0.28, 0.267, 0.04), "RK": Vector3(0.12, 0.655, 0.18), "LP": 0.9, "RP": 0.7, "GW": 1.0}
# Coming down after the tackle: leaning in, far leg reaching for the floor, near leg trailing, near arm
# reaching ahead, far hand thrown up above his head.
const TACKLE_FALL := {"hip": Vector2(0, 0), "lean": 0.25, "twist": 0.10, "yaw": -0.20, "roll": 0.35, "head": -0.10, "neck": 0.0, "jaw": 0.0, "LS": 0.4, "RS": 0.0,
	"LA": Vector3(-0.05, 0.88, 0.47), "LF": Vector3(0.25, 0.93, 0.27), "LH": Vector3(0.4, 0.9, 0.2),
	"RA": Vector3(0.55, -0.80, 0.22), "RF": Vector3(0.75, -0.60, 0.28), "RH": Vector3(0.8, -0.55, 0.2),
	"LK": Vector3(-0.12, 0.243, 0.19), "RK": Vector3(-0.51, 0.490, 0.25), "LP": 0.1, "RP": 0.6, "GW": 1.0}
# The superhero landing: near knee and near fist on the floor, far foot planted in front, far arm thrown up behind him, head down.
const HERO_LAND := {"hip": Vector2(0.0, -0.44), "lean": 0.40, "twist": 0.60, "yaw": -0.15, "roll": 0.90, "head": 0.10, "neck": 0.05, "jaw": 0.0, "LS": 0.3, "RS": -0.1,
	"LA": Vector3(-0.86, 0.50, 0.10), "LF": Vector3(-0.80, 0.55, 0.25), "LH": Vector3(-0.8, 0.55, 0.25),
	"RA": Vector3(-0.30, -0.95, 0.04), "RF": Vector3(0.22, -0.97, -0.05), "RH": Vector3(0.1, -1.0, 0.0),
	"LK": Vector3(0.10, G, 0.20), "RK": Vector3(-0.46, 0.26, 0.30), "LP": 0.0, "RP": 0.6, "GW": 1.0}

# ---------------- shared by several moves ----------------
const SEATED := {"hip": Vector2(0, -0.56), "roll": -0.30, "lean": 0.30, "twist": 0.0, "yaw": -0.42, "head": 0.10, "neck": 0.0, "jaw": 0.0,
	"LA": Vector3(0.40, -0.80, 0.34), "LF": Vector3(0.80, -0.50, -0.10), "LH": Vector3(0.9, -0.3, 0.0),
	"RA": Vector3(0.40, -0.80, 0.34), "RF": Vector3(0.80, -0.50, -0.10), "RH": Vector3(0.9, -0.3, 0.0),
	"LK": Vector3(0.44, 0.20, 0.17), "RK": Vector3(0.50, 0.25, 0.17)}
const TORPEDO := {"roll": 1.45, "lean": 0.08, "twist": 0.0, "yaw": -0.12, "hip": Vector2(0, 0), "head": -0.12, "neck": -0.12, "jaw": 0.0,
	"LA": Vector3(-0.74, 0.68, 0.3), "LF": Vector3(-0.97, -0.08, 0.22), "LH": Vector3(-0.8, -0.38, 0), "RA": Vector3(1, 0.06, 0.06), "RF": Vector3(1, 0.04, -0.02), "RH": Vector3(1, 0, 0),
	"LK": Vector3(-0.70, 1.21, 0.18), "RK": Vector3(-0.70, 0.97, 0.15), "LS": 0.3, "RS": 0.3}
# Peek-a-boo: both gloves tight to the cheeks, eyes over the top, coiled.
const PEEK := {"hip": Vector2(-0.04, -0.36), "lean": 0.62, "twist": 0.0, "yaw": -0.50, "head": -0.36, "neck": -0.16, "LS": 0.45, "RS": 0.45,
	"LA": Vector3(0.36, -0.86, 0.12), "LF": Vector3(0.30, 0.95, -0.02), "LH": Vector3(0.1, 1, 0),
	"RA": Vector3(0.28, -0.92, 0.18), "RF": Vector3(0.30, 0.95, -0.02), "RH": Vector3(0.1, 1, 0),
	"LK": Vector3(0.20, G, 0.24), "RK": Vector3(-0.20, G, 0.25)}
# The Super Doge Punch wind-up: far hand takes aim, near fist drawn right back.
const WOUND := {"hip": Vector2(-0.20, -0.22), "lean": -0.04, "twist": -1.05, "yaw": -0.66, "head": 0.0, "neck": 0.0, "LS": 0.1, "RS": 0.35,
	"LA": Vector3(0.94, 0.12, 0.16), "LF": Vector3(1.0, 0.10, 0.0), "LH": Vector3(1, 0.1, 0),
	"RA": Vector3(-0.86, 0.02, 0.48), "RF": Vector3(-0.10, 0.80, 0.56), "RH": Vector3(0.3, 0.9, 0.2),
	"LK": Vector3(0.38, G, 0.17), "RK": Vector3(-0.40, G, 0.20)}

static func moves() -> Dictionary:
	var up_cut := m([BOX_IN, R_UP, {"hip": Vector2(0.14, 0.0), "lean": -0.16, "twist": -1.0, "yaw": -0.42, "head": -0.20, "LS": 0.5,
		"LA": Vector3(0.82, 0.40, 0.22), "LF": Vector3(0.34, 0.94, -0.06), "LH": Vector3(0, 1, 0)}])
	var lights := m([{"hip": Vector2(0.34, -0.19), "lean": 0.50, "twist": 1.15, "yaw": -0.10, "head": -0.10, "RS": 0.3,
		"RA": Vector3(1.0, -0.02, 0.04), "RF": Vector3(1.0, 0.0, -0.02), "RH": Vector3(1, 0, 0),
		"LK": Vector3(0.46, G, 0.17), "RK": Vector3(-0.44, 0.21, 0.20), "RP": 0.70, "LP": 0.0, "GW": 1.0}, L_BACK])
	var punch := m([{"hip": Vector2(0.36, -0.20), "lean": 0.52, "twist": 1.20, "yaw": -0.08, "head": -0.12, "RS": 0.35,
		"RA": Vector3(1.0, 0.0, 0.04), "RF": Vector3(1.0, 0.02, -0.02), "RH": Vector3(1, 0, 0),
		"LK": Vector3(0.48, G, 0.17), "RK": Vector3(-0.46, 0.22, 0.20), "RP": 0.75, "LP": 0.0, "GW": 1.0}, L_BACK])
	var beg_top := m([PAWS_UP, {"hip": Vector2(0.06, 0.07), "lean": -0.34, "twist": 0.0, "yaw": -0.40, "head": -0.34, "neck": -0.20, "jaw": 0.25, "LS": 0.5, "RS": 0.5,
		"LK": Vector3(0.06, 0.25, 0.15), "RK": Vector3(-0.08, 0.25, 0.16), "LP": 0.62, "RP": 0.62, "GW": 1.0}])
	var bark_out := m([ALL_FOURS, {"hip": Vector2(0.04, -0.32), "head": -0.98, "neck": -0.62, "jaw": 0.62, "lean": 0.20}])
	var charge := {"hip": Vector2(0.16, -0.17), "lean": 0.58, "twist": 0.78, "yaw": -0.14, "head": -0.20, "neck": 0.10, "RS": 0.50,
		"RA": Vector3(0.18, -0.90, 0.30), "RF": Vector3(0.55, 0.45, -0.70), "RH": Vector3(0.3, 0.6, -0.7),
		"LA": Vector3(-0.75, -0.55, 0.35), "LF": Vector3(-0.60, -0.75, 0.15), "LH": Vector3(-0.6, -0.7, 0),
		"LK": Vector3(-0.46, 0.22, 0.14), "RK": Vector3(0.34, G, 0.12)}
	# Rolling over: flat along his line of travel, paws tucked up, turning about his own length.
	var air_punch := m([R_BACK, {"roll":0.24, "lean":0.32, "twist":-0.53, "yaw":-0.24, "head":-0.24, "neck":-0.10,
		"LA":Vector3(1,0.04,0.13), "LF":Vector3(1,-0.08,0.03), "LH":Vector3(1,-0.06,0.0),
		"LK":Vector3(-0.48,0.38,0.14), "RK":Vector3(0.04,0.52,0.23)}])
	var reach := {"roll": 1.02, "lean": -0.12, "twist": 0.0, "yaw": -0.16, "hip": Vector2(0, 0), "head": -0.92, "neck": -0.52, "jaw": 0.72, "LS": 0.4, "RS": 0.4,
		"LA": Vector3(0.90, 0.40, 0.14), "LF": Vector3(0.92, 0.38, 0.04), "LH": Vector3(0.9, 0.4, 0),
		"RA": Vector3(0.84, 0.52, 0.14), "RF": Vector3(0.86, 0.50, 0.04), "RH": Vector3(0.9, 0.4, 0),
		"LK": Vector3(-0.70, 0.66, 0.12), "RK": Vector3(-0.84, 0.52, 0.12)}
	var dug := {"roll": 1.30, "lean": 0.46, "twist": 0.0, "yaw": -0.22, "hip": Vector2(0, 0), "head": -0.20, "neck": -0.10,
		"LA": Vector3(0.62, -0.76, 0.16), "LF": Vector3(0.10, -1.0, 0.04), "LH": Vector3(-0.4, -0.9, 0),
		"RA": Vector3(0.80, -0.56, 0.16), "RF": Vector3(0.50, -0.86, 0.04), "RH": Vector3(-0.2, -1, 0),
		"LK": Vector3(-0.80, 1.34, 0.12), "RK": Vector3(-0.90, 1.52, 0.12)}
	var snap := {"hip": Vector2(0, 0.05), "lean": -0.46, "twist": 0.0, "yaw": -0.30, "head": -0.74, "neck": -0.46, "jaw": 0.78,
		"LA": Vector3(-0.46, -0.72, 0.50), "LF": Vector3(-0.62, -0.66, 0.42), "LH": Vector3(-0.6, -0.7, 0.3),
		"RA": Vector3(-0.46, -0.72, 0.50), "RF": Vector3(-0.62, -0.66, 0.42), "RH": Vector3(-0.6, -0.7, 0.3),
		"LK": Vector3(-0.22, 0.24, 0.13), "RK": Vector3(-0.06, 0.19, 0.13)}
	var rise := {"lean": -0.18, "twist": 0.55, "yaw": -0.25, "hip": Vector2(0.05, 0.0), "head": -0.35, "neck": -0.10, "jaw": 0.3, "RS": 0.6,
		"RA": Vector3(0.10, 1, 0.06), "RF": Vector3(0.04, 1, 0), "RH": Vector3(0, 1, 0), "LA": Vector3(-0.45, -0.80, 0.35), "LF": Vector3(0.20, -0.60, 0.20), "LH": Vector3(0.4, -0.5, 0),
		"LK": Vector3(-0.16, 0.20, 0.10), "RK": Vector3(0.16, 0.46, 0.09)}
	return {
	# ---- F x6: SIX PIECE, one punch per press ----
	"JAB": [[0.0, null],
		[0.055, m([BOX_IN, R_UP, {"hip": Vector2(0.10, -0.11), "lean": 0.20, "twist": -0.62, "yaw": -0.30, "LS": 0.30, "LA": Vector3(0.98, 0.06, 0.08), "LF": Vector3(1.0, 0.04, 0.0), "LH": Vector3(1, 0, 0)}])],
		[0.12, m([BOX_IN, R_UP, {"hip": Vector2(0.10, -0.11), "lean": 0.19, "twist": -0.58, "yaw": -0.30, "LS": 0.30, "LA": Vector3(0.97, 0.04, 0.08), "LF": Vector3(1.0, 0.02, 0.0), "LH": Vector3(1, 0, 0)}])],
		[0.26, null]],
	"CROSS": [[0.0, null],
		[0.065, m([BOX_IN, L_UP, {"hip": Vector2(0.18, -0.13), "lean": 0.32, "twist": 0.92, "yaw": -0.14, "RS": 0.30, "RA": Vector3(1.0, 0.02, 0.04), "RF": Vector3(1.0, 0.03, -0.02), "RH": Vector3(1, 0, 0), "RK": Vector3(-0.24, 0.19, 0.19), "RP": 0.55, "LP": 0.0, "GW": 1.0}])],
		[0.13, m([BOX_IN, L_UP, {"hip": Vector2(0.18, -0.13), "lean": 0.31, "twist": 0.88, "yaw": -0.14, "RS": 0.30, "RA": Vector3(1.0, 0.0, 0.04), "RF": Vector3(1.0, 0.01, -0.02), "RH": Vector3(1, 0, 0), "RK": Vector3(-0.24, 0.19, 0.19), "RP": 0.55, "LP": 0.0, "GW": 1.0}])],
		[0.28, null]],
	"HOOK": [[0.0, null],
		[0.05, m([BOX_IN, R_UP, {"hip": Vector2(0.06, -0.14), "lean": 0.16, "twist": 0.35, "yaw": -0.30, "LS": 0.35, "LA": Vector3(-0.10, -0.10, 0.99), "LF": Vector3(0.75, 0.10, 0.65)}])],
		[0.095, m([BOX_IN, R_UP, {"hip": Vector2(0.14, -0.14), "lean": 0.14, "twist": -1.05, "yaw": -0.56, "LS": 0.40, "LA": Vector3(0.80, 0.06, 0.60), "LF": Vector3(0.50, 0.05, -0.86), "LH": Vector3(0.2, 0, -1)}])],
		[0.16, m([BOX_IN, R_UP, {"hip": Vector2(0.14, -0.14), "lean": 0.14, "twist": -1.20, "yaw": -0.60, "LS": 0.40, "LA": Vector3(0.86, 0.04, 0.30), "LF": Vector3(0.20, 0.05, -0.98), "LH": Vector3(0, 0, -1)}])],
		[0.32, null]],
	"BODY SHOT": [[0.0, null],
		[0.05, m([BOX_IN, L_UP, {"hip": Vector2(0.06, -0.30), "lean": 0.52, "twist": -0.50, "yaw": -0.40, "RA": Vector3(-0.30, -0.80, 0.50), "RF": Vector3(0.70, -0.60, 0.30), "RH": Vector3(1, 0, 0)}])],
		[0.10, m([BOX_IN, L_UP, {"hip": Vector2(0.20, -0.32), "lean": 0.56, "twist": 0.80, "yaw": -0.16, "head": -0.30, "RA": Vector3(0.80, -0.56, 0.20), "RF": Vector3(0.98, 0.16, -0.06), "RH": Vector3(1, 0.2, 0)}])],
		[0.16, m([BOX_IN, L_UP, {"hip": Vector2(0.20, -0.32), "lean": 0.55, "twist": 0.78, "yaw": -0.16, "head": -0.30, "RA": Vector3(0.80, -0.56, 0.20), "RF": Vector3(0.98, 0.18, -0.06), "RH": Vector3(1, 0.2, 0)}])],
		[0.32, null]],
	"UPPERCUT": [[0.0, null],
		[0.055, m([BOX_IN, R_UP, {"hip": Vector2(0.08, -0.32), "lean": 0.42, "twist": 0.20, "yaw": -0.32, "LA": Vector3(0.10, -0.98, 0.20), "LF": Vector3(0.80, -0.56, 0.10), "LH": Vector3(0.6, 0.8, 0)}])],
		[0.105, up_cut],
		[0.17, m([up_cut, {"hip": Vector2(0.14, 0.02), "lean": -0.20}])],
		[0.36, null]],
	"LIGHTS OUT": [[0.0, null],
		[0.10, m([BOX, {"hip": Vector2(-0.14, -0.18), "lean": 0.0, "twist": -0.95, "yaw": -0.60, "head": 0.0, "RS": 0.35, "LA": Vector3(0.70, -0.30, 0.40), "LF": Vector3(0.80, 0.56, 0.0), "LH": Vector3(0.5, 0.9, 0),
			"RA": Vector3(-0.80, 0.20, 0.52), "RF": Vector3(-0.20, 0.86, 0.46), "RH": Vector3(0.3, 0.9, 0.2)}])],
		[0.165, lights],
		[0.26, m([lights, {"lean": 0.52, "twist": 1.22}])],
		[0.56, null]],
	# ---- side: SHAKE. He offers a paw, hard, with a little bow. Then he shakes it. ----
	"SHAKE": [[0.0, null],
		[0.09, m([BOX, {"hip": Vector2(-0.04, -0.14), "lean": 0.10, "twist": -0.55, "yaw": -0.46, "LA": Vector3(-0.36, -0.90, 0.24), "LF": Vector3(-0.30, -0.25, -0.92), "LH": Vector3(-0.2, 0, -1),
			"RA": Vector3(-0.50, -0.70, 0.50), "RF": Vector3(0.60, -0.50, 0.50), "RH": Vector3(0.9, 0.3, 0)}])],
		[0.145, m([LUNGE, {"hip": Vector2(0.30, -0.21), "lean": 0.44, "twist": 0.95, "yaw": -0.16, "head": -0.34, "neck": -0.12, "RS": 0.3, "LA": Vector3(-0.36, -0.90, 0.24), "LF": Vector3(-0.30, -0.25, -0.92), "LH": Vector3(-0.2, 0, -1),
			"RA": Vector3(0.95, -0.30, 0.06), "RF": Vector3(0.98, -0.20, -0.02), "RH": Vector3(0.9, 0.45, 0)}])],
		[0.23, m([LUNGE, {"hip": Vector2(0.30, -0.21), "lean": 0.44, "twist": 0.92, "yaw": -0.16, "head": -0.34, "neck": -0.12, "RS": 0.3, "LA": Vector3(-0.36, -0.90, 0.24), "LF": Vector3(-0.30, -0.25, -0.92), "LH": Vector3(-0.2, 0, -1),
			"RA": Vector3(0.96, -0.20, 0.06), "RF": Vector3(0.99, -0.06, -0.02), "RH": Vector3(0.9, 0.45, 0)}])],
		[0.30, m([LUNGE, {"hip": Vector2(0.28, -0.21), "lean": 0.42, "twist": 0.90, "yaw": -0.16, "head": -0.30, "neck": -0.12, "RS": 0.3, "LA": Vector3(-0.36, -0.90, 0.24), "LF": Vector3(-0.30, -0.25, -0.92), "LH": Vector3(-0.2, 0, -1),
			"RA": Vector3(0.93, -0.38, 0.06), "RF": Vector3(0.95, -0.32, -0.02), "RH": Vector3(0.9, 0.45, 0)}])],
		[0.48, null]],
	# ---- up: BEG. Up on his toes, back arched, both paws swat straight up. ----
	"BEG": [[0.0, null],
		[0.07, m([BOX, {"hip": Vector2(0.0, -0.26), "lean": 0.34, "twist": 0.0, "yaw": -0.40, "head": -0.20, "LA": Vector3(-0.10, -0.98, 0.20), "LF": Vector3(0.50, -0.86, 0.10), "LH": Vector3(0.9, 0.3, 0),
			"RA": Vector3(-0.10, -0.98, 0.20), "RF": Vector3(0.50, -0.86, 0.10), "RH": Vector3(0.9, 0.3, 0)}])],
		[0.125, m([BOX, {"hip": Vector2(0.06, -0.02), "lean": -0.12, "twist": 0.0, "yaw": -0.40, "head": -0.30, "neck": -0.1, "jaw": 0.2, "LS": 0.3, "RS": 0.3, "LA": Vector3(0.76, 0.60, 0.14), "LF": Vector3(0.66, 0.74, 0.04), "LH": Vector3(0.9, 0.4, 0),
			"RA": Vector3(0.76, 0.60, 0.14), "RF": Vector3(0.66, 0.74, 0.04), "RH": Vector3(0.9, 0.4, 0)}])],
		[0.185, beg_top],
		[0.32, m([beg_top, {"hip": Vector2(0.06, 0.08), "lean": -0.36}])],
		[0.52, null]],
	# ---- down: BARK, from all fours ----
	"BARK": [[0.0, null],
		[0.07, m([ALL_FOURS, {"hip": Vector2(-0.17, -0.37), "head": -0.50, "neck": -0.45, "jaw": 0.0, "lean": 0.38}])],
		[0.115, bark_out],
		[0.22, m([bark_out, {"jaw": 0.50}])],
		[0.33, ALL_FOURS],
		[0.44, null]],
	# ---- running: SHOULDER CHECK, behind one raised shoulder ----
	"SHOULDER CHECK": [[0.0, null],
		[0.06, charge],
		[0.30, m([charge, {"hip": Vector2(0.18, -0.18), "lean": 0.62, "LK": Vector3(-0.42, 0.18, 0.14)}])],
		[0.42, m([LUNGE, {"hip": Vector2(0.06, -0.15), "lean": 0.30, "twist": 0.35, "yaw": -0.30, "head": -0.10}])],
		[0.56, null]],
	# ---- air ----
	"AIR PUNCH": [[0.0,null],
		[0.04,m([R_BACK,L_UP,{"yaw":-0.18,"twist":0.74,"lean":-0.12,"head":-0.13,"LK":Vector3(-0.25,0.35,0.2),"RK":Vector3(0.16,0.63,0.22)}])],
		[0.085,m([R_UP,{"twist":0.53,"yaw":-0.2,"LA":Vector3(-0.89,0.25,0.54),"LF":Vector3(0.43,0.85,-0.2),"LH":Vector3(0.67,0.64,0),"LK":Vector3(-0.28,0.41,0.15),"RK":Vector3(0.22,0.54,0.2)}])],
		[0.12,air_punch],[0.25,air_punch],[0.416667,null]],
	"CATCH": [[0.0, null],
		[0.06, m([PAWS_TUCKED, {"roll": 0.40, "lean": 0.50, "twist": 0.0, "yaw": -0.25, "head": -0.40, "neck": -0.2, "LK": Vector3(0.10, 0.52, 0.12), "RK": Vector3(0.16, 0.58, 0.12)}])],
		[0.12, reach],
		[0.19, reach],
		[0.225, m([reach, {"jaw": 0.0, "head": -0.80}])],
		[0.34, m([reach, {"jaw": 0.0, "roll": 0.72, "LK": Vector3(-0.50, 0.50, 0.12), "RK": Vector3(-0.60, 0.42, 0.12)}])],
		[0.46, null]],
	"DIG": [[0.0, null],
		[0.07, m([PAWS_TUCKED, {"roll": 0.50, "lean": 0.55, "twist": 0.0, "yaw": -0.25, "head": -0.30, "LK": Vector3(0.16, 0.58, 0.12), "RK": Vector3(0.24, 0.66, 0.12)}])],
		[0.125, dug],
		[0.25, m([dug, {"LK": Vector3(-0.78, 1.30, 0.12), "RK": Vector3(-0.88, 1.48, 0.12), "LA": Vector3(0.30, -0.94, 0.16), "LF": Vector3(-0.30, -0.94, 0.04), "RA": Vector3(0.50, -0.84, 0.16), "RF": Vector3(-0.10, -0.98, 0.04)}])],
		[0.36, m([PAWS_TUCKED, {"roll": 0.50, "lean": 0.45, "twist": 0.0, "yaw": -0.25, "head": -0.30, "LK": Vector3(0.10, 0.50, 0.12), "RK": Vector3(0.18, 0.56, 0.12)}])],
		[0.46, null]],
	"SNAP": [[0.0, null],
		[0.07, m([PAWS_TUCKED, {"lean": 0.36, "twist": 0.0, "yaw": -0.30, "head": 0.25, "neck": 0.10, "jaw": 0.0, "LK": Vector3(0.04, 0.42, 0.12), "RK": Vector3(0.12, 0.48, 0.12)}])],
		[0.125, snap],
		[0.175, m([snap, {"jaw": 0.0, "hip": Vector2(0, 0.07)}])],
		[0.27, m([snap, {"jaw": 0.0, "hip": Vector2(0, 0.07)}])],
		[0.44, null]],
	"SIT": [[0.0, null],
		[0.10, m([PAWS_UP, {"lean": 0.20, "twist": 0.0, "yaw": -0.42, "head": -0.20, "LK": Vector3(0.14, 0.60, 0.14), "RK": Vector3(0.20, 0.66, 0.14)}])],
		[0.17, SEATED],
		[0.66, m([SEATED, {"lean": 0.36}])]],
	# ---- G: SUPER DOGE PUNCH ----
	"Super Doge Punch": [[0.0, null],
		[0.11, WOUND],
		[0.40, m([WOUND, {"hip": Vector2(-0.24, -0.25), "twist": -1.15, "RA": Vector3(-0.90, -0.04, 0.42), "RF": Vector3(-0.22, 0.78, 0.58)}])],
		[0.47, punch],
		[0.62, m([punch, {"lean": 0.54, "twist": 1.26}])],
		[0.92, null]],
	# ---- side + G: FLYING TACKLE ----
	"Flying Tackle": [[0.0, null],
		[0.09, m([R_BACK, L_BACK, {"hip": Vector2(-0.14, -0.36), "lean": 0.66, "twist": 0.0, "yaw": -0.20, "head": -0.50, "neck": -0.2, "LK": Vector3(0.20, G, 0.18), "RK": Vector3(-0.24, G, 0.19)}])],
		[0.15, TORPEDO],
		[0.42, m([TORPEDO, {"roll": 1.48}])],
		# From here his body is the base pose: coming down (in the air) or the superhero landing (on the floor). See rig.gd.
		[0.50, null],
		[0.64, null]],
	# ---- up + G: FLAME UPPERCUT ----
	"Flame Uppercut": [[0.0, null],
		[0.05, m([BOX, L_UP, {"hip": Vector2(0.0, -0.30), "lean": 0.42, "twist": -0.55, "yaw": -0.35, "RA": Vector3(-0.20, -0.96, 0.20), "RF": Vector3(0.50, -0.84, 0.10), "RH": Vector3(0.6, 0.8, 0)}])],
		[0.12, rise],
		[0.50, m([rise, {"twist": 0.70}])],
		[0.70, null]],
	# ---- down + G: TYSON COUNTER ----
	"Tyson Counter": [[0.0, null],
		[0.05, PEEK],
		[0.22, m([PEEK, {"hip": Vector2(0.0, -0.40), "twist": 0.22}])],
		[0.40, m([PEEK, {"hip": Vector2(-0.07, -0.34), "twist": -0.22}])],
		[0.58, null]],
	# He slips under it to the outside, then comes up with the near hook.
	"Counter Hook": [[0.0, m([PEEK, {"hip": Vector2(-0.10, -0.40), "lean": 0.78, "twist": -0.75, "head": 0.10}])],
		[0.09, m([PEEK, {"hip": Vector2(0.04, -0.42), "lean": 0.70, "twist": -1.05, "yaw": -0.60, "head": -0.10, "RS": 0.3, "RA": Vector3(-0.50, -0.20, 0.84), "RF": Vector3(0.50, 0.30, 0.80), "RH": Vector3(0.9, 0.3, 0)}])],
		[0.15, m([LUNGE, L_UP, {"hip": Vector2(0.24, -0.10), "lean": 0.10, "twist": 1.05, "yaw": -0.14, "head": -0.16, "RS": 0.5, "RA": Vector3(0.80, -0.06, 0.60), "RF": Vector3(0.58, 0.76, -0.30), "RH": Vector3(0.3, 0.9, -0.3)}])],
		[0.24, m([LUNGE, L_UP, {"hip": Vector2(0.27, -0.04), "lean": -0.04, "twist": 1.38, "yaw": -0.08, "head": -0.20, "RS": 0.55, "RA": Vector3(0.84, 0.36, 0.30), "RF": Vector3(0.30, 0.88, -0.36), "RH": Vector3(0, 1, -0.2)}])],
		[0.52, null]],
	}

const CLASSIC := {
	"hip":Vector2(0,-0.12),"yaw":-1.16,"twist":0.28,"lean":0.05,"head":-0.02,"neck":0.0,
	"LA":Vector3(0.58,-0.78,-0.10),"LF":Vector3(-0.58,-0.46,-0.65),"LH":Vector3(-0.65,-0.1,-0.7),
	"RA":Vector3(-0.62,-0.78,0.07),"RF":Vector3(0.8,-0.46,0.32),"RH":Vector3(0.9,-0.25,0.1),
	"LK":Vector3(0.46,G,0.12),"RK":Vector3(-0.46,G,0.12)}
