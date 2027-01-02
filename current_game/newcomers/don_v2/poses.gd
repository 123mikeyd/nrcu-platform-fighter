extends RefCounted
# New Don Piedro's stance and moves. Same pose vocabulary as quark/poses.gd:
# (forward, up, outward) for arms and hands, ankles from the ground point under him.
# Extra channels (newcomers/don_v2/rig.gd): "roll" pitches the whole body about the hips,
# "clasp" + "grip" bring both wrists to one point in front of the chest.
# His right arm is the one nearest the camera. His arms are short and his head is huge:
# a hand straight up only just clears the top of his head, so raised arms go up beside it.
const G := 0.148   # planted ankle
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# Royal guard: high chest, folded forearms at different heights, weight on the rear boot.
const STAND := {
	"hip": Vector2(-0.03,-0.055), "lean": -0.075, "twist": -0.14, "yaw": -0.67, "roll": 0.0, "head": -0.105,
	"LA": Vector3(0.64,-0.74,0.23), "LF": Vector3(-0.43,0.27,-0.91), "LH": Vector3(-0.75,0.08,-0.67),
	"RA": Vector3(0.81,-0.54,0.24), "RF": Vector3(0.65,0.14,-0.79), "RH": Vector3(0.43,0.15,-0.89),
	"LK": Vector3(0.25,G,0.19), "RK": Vector3(-0.27,G,0.22)}
# A sumo squat: seat almost on his heels, knees wide, both paws open and low.
const CROUCH := {
	"hip": Vector2(-0.10, -0.46), "lean": 0.60, "twist": 0.0, "yaw": -0.50, "head": -0.38,
	"LA": Vector3(0.30, -0.45, 0.84), "LF": Vector3(0.70, -0.55, 0.45), "LH": Vector3(0.9, -0.3, 0.2),
	"RA": Vector3(0.30, -0.45, 0.84), "RF": Vector3(0.70, -0.55, 0.45), "RH": Vector3(0.9, -0.3, 0.2),
	"LK": Vector3(-0.03, G, 0.34), "RK": Vector3(0.20, G, 0.33), "LP": 0.0, "RP": 0.0, "GW": 1.0}
const LAND := {"hip": Vector2(-0.02, -0.25), "lean": 0.32, "twist": 0.0, "head": -0.15,
	"LK": Vector3(-0.21, G, 0.25), "RK": Vector3(0.19, G, 0.24)}
# Hit: head and chest snap back, both paws thrown out in front, the lead foot comes off the mat.
const HURT := {
	"hip": Vector2(-0.13, -0.07), "lean": -0.44, "twist": -0.32, "yaw": -0.36, "head": -0.30,
	"LA": Vector3(0.55, 0.05, 0.82), "LF": Vector3(0.80, 0.45, 0.38), "LH": Vector3(0.8, 0.5, 0.3),
	"RA": Vector3(0.38, -0.30, 0.86), "RF": Vector3(0.76, 0.32, 0.55), "RH": Vector3(0.8, 0.4, 0.4),
	"LK": Vector3(-0.30, G, 0.21), "RK": Vector3(0.12, 0.21, 0.20)}
# Launched: a spread-eagle sprawl. Burst is his curled-up move and Hip Attack his folded one,
# and his knees do not fit against the chest plate, so he does not tuck.
const SPRAWL := {"hip": Vector2(0, 0), "lean": -0.30, "twist": 0.25, "yaw": -0.55, "head": -0.20,
	"LA": Vector3(-0.45, 0.66, 0.60), "LF": Vector3(-0.66, 0.62, 0.42), "LH": Vector3(-0.7, 0.6, 0.3),
	"RA": Vector3(0.70, 0.42, 0.58), "RF": Vector3(0.85, 0.38, 0.36), "RH": Vector3(0.8, 0.5, 0.3),
	"LK": Vector3(-0.18, 0.34, 0.30), "RK": Vector3(0.40, 0.50, 0.26)}
# The first jump: fists pumped up to his shoulders, knees lifted. Falling: arms out, feet reaching down.
const RISE := {"hip": Vector2.ZERO, "lean": -0.10, "twist": 0.19, "yaw": -0.65, "head": -0.10,
	"LA": Vector3(-0.48,-0.74,0.48), "LF": Vector3(-0.42,-0.84,0.3), "LH": Vector3(-0.3,-0.94,0.15),
	"RA": Vector3(-0.22,-0.78,0.62), "RF": Vector3(0.88,0.42,-0.26), "RH": Vector3(0.89,0.43,-0.21),
	"LK": Vector3(-0.24,0.18,0.16), "RK": Vector3(0.17,0.58,0.23), "LP": 0.83, "RP": 0.57, "GW": 1.0}
const FALL := {"hip": Vector2.ZERO, "lean": -0.04, "twist": -0.10, "yaw": -0.72, "head": 0.16,
	"LA": Vector3(0.20,-0.73,0.68), "LF": Vector3(0.48,-0.8,0.31), "LH": Vector3(0.42,-0.85,0.32),
	"RA": Vector3(-0.49,-0.74,0.49), "RF": Vector3(-0.18,-0.87,0.44), "RH": Vector3(-0.16,-0.94,0.27),
	"LK": Vector3(-0.23,0.32,0.17), "RK": Vector3(0.13,0.17,0.19), "LP": 0.72, "RP": 0.38, "GW": 1.0}
# The mid-air jump is a small Blast Off: knees snap up, then both boots drive down on a pop of ki, fists down.
const HOP_UP := {"hip": Vector2(0, 0), "lean": 0.24, "twist": 0.0, "yaw": -0.42, "head": 0.05,
	"LA": Vector3(-0.20, -0.90, 0.40), "LF": Vector3(-0.10, -0.95, 0.30), "LH": Vector3(0, -1, 0.2),
	"RA": Vector3(-0.20, -0.90, 0.40), "RF": Vector3(-0.10, -0.95, 0.30), "RH": Vector3(0, -1, 0.2),
	"LK": Vector3(0.10, 0.56, 0.22), "RK": Vector3(0.16, 0.60, 0.22)}
const HOP_DOWN := {"hip": Vector2(0, 0.03), "lean": -0.16, "twist": 0.0, "yaw": -0.42, "head": -0.25,
	"LA": Vector3(-0.30, -0.80, 0.54), "LF": Vector3(-0.42, -0.85, 0.34), "LH": Vector3(-0.4, -0.9, 0.1),
	"RA": Vector3(-0.30, -0.80, 0.54), "RF": Vector3(-0.42, -0.85, 0.34), "RH": Vector3(-0.4, -0.9, 0.1),
	"LK": Vector3(-0.03, 0.150, 0.10), "RK": Vector3(0.05, 0.165, 0.10)}

const STEP := {"LK": Vector3(-0.26, G, 0.21), "RK": Vector3(0.28, G, 0.20)}
const STEP_L := {"LK": Vector3(0.28, G, 0.20), "RK": Vector3(-0.24, G, 0.21)}
const WIDE := {"LK": Vector3(-0.25, G, 0.27), "RK": Vector3(0.23, G, 0.26)}
const L_HIP := {"LA": Vector3(-0.20, -0.85, 0.46), "LF": Vector3(0.55, -0.45, 0.25), "LH": Vector3(0.7, -0.2, 0.2)}
const R_HIP := {"RA": Vector3(-0.20, -0.85, 0.46), "RF": Vector3(0.55, -0.45, 0.25), "RH": Vector3(0.7, -0.2, 0.2)}
const T_ARMS := {"LA": Vector3(0.0, 0.06, 1.0), "LF": Vector3(0.0, 0.04, 1.0), "LH": Vector3(0, 0, 1),
	"RA": Vector3(0.0, 0.06, 1.0), "RF": Vector3(0.0, 0.04, 1.0), "RH": Vector3(0, 0, 1)}
const FISTS_DOWN := {"LA": Vector3(-0.12, -0.93, 0.36), "LF": Vector3(-0.15, -0.95, 0.27), "LH": Vector3(0, -1, 0),
	"RA": Vector3(-0.12, -0.93, 0.36), "RF": Vector3(-0.15, -0.95, 0.27), "RH": Vector3(0, -1, 0)}
# Hold the idle boot placements through the charge. Open the chest, keep the gaze level.
const ROYAL_CHARGE := {"hip": Vector2(-0.03,-0.055), "lean": -0.085, "twist": -0.20, "yaw": -0.67, "head": -0.045,
	"LA": Vector3(0.16,-0.91,0.42), "LF": Vector3(0.58,-0.79,-0.15), "LH": Vector3(0.53,-0.84,-0.1),
	"RA": Vector3(-0.52,-0.83,0.20), "RF": Vector3(0.44,-0.89,0.12), "RH": Vector3(0.53,-0.84,0.04),
	"LK": Vector3(0.25,G,0.19), "RK": Vector3(-0.27,G,0.22)}
# The RKO. TURN is how far he has turned his back on the opponent (he still shows his front to the camera).
const TURN := -2.64
const HOOK := {"yaw": TURN, "twist": 0.0, "lean": -0.12, "head": -0.20, "hip": Vector2(0.05, 0.0),
	"LA": Vector3(0.62, 0.72, -0.25), "LF": Vector3(0.80, -0.20, 0.45), "LH": Vector3(0.3, -0.9, 0.3),
	"RA": Vector3(-0.50, 0.25, -0.80), "RF": Vector3(-0.60, 0.50, -0.60), "RH": Vector3(-0.6, 0.6, -0.5),
	"LK": Vector3(-0.30, 0.34, -0.18), "RK": Vector3(-0.05, 0.46, -0.18)}
const ON_BACK := {"yaw": TURN, "roll": 1.30, "twist": 0.0, "lean": 0.22, "head": 0.18, "hip": Vector2(0.0, -0.645),
	"LA": Vector3(0.45, 0.62, -0.50), "LF": Vector3(0.70, -0.45, 0.30), "LH": Vector3(0.5, -0.8, 0.2),
	"RA": Vector3(0.10, 0.05, -0.98), "RF": Vector3(0.35, 0.02, -0.92), "RH": Vector3(0.4, 0, -0.9),
	"LK": Vector3(-0.72, 0.30, -0.20), "RK": Vector3(-0.60, 0.20, -0.22), "LP": 0.0, "RP": 0.0, "GW": 1.0}

static func moves() -> Dictionary:
	return {
	# ---- F held or pressed: knife-edge chops swung flat across, near hand then far hand ----
	"WOO CHOP": [[0.0, null],
		[0.09, m([CROUCH, {"lean": 0.24, "yaw": -0.74, "twist": -0.51, "head": -0.24, "RA": Vector3(-0.84,0.35,0.6), "RF": Vector3(-0.65,0.68,0.38), "RH": Vector3(-0.7,0.6,0.15)}])],
		[0.155, m([CROUCH, {"lean": 0.17, "yaw": -0.78, "twist": -0.55, "head": -0.20, "RA": Vector3(-0.8,0.2,0.65), "RF": Vector3(-0.8,0.5,0.35), "RH": Vector3(-0.85,0.4,0.15)}])],
		[0.205, m([CROUCH,L_HIP,{"hip": Vector2(0.12,-0.34), "lean": 0.2, "twist": 0.73, "yaw": -0.36, "head": -0.18, "RA": Vector3(0.90,0.21,0.33), "RF": Vector3(1,0.18,0.05), "RH": Vector3(1,0.09,-0.1)}])],
		[0.27, m([CROUCH,L_HIP,{"hip": Vector2(0.12,-0.36), "lean": 0.21, "twist": 0.91, "yaw": -0.24, "RA": Vector3(0.94,0.15,-0.22), "RF": Vector3(0.8,0.08,-0.59), "RH": Vector3(0.76,0.05,-0.65)}])],
		[0.41, m([CROUCH,L_HIP,{"lean": 0.09, "head": -0.45, "twist": 0.62, "RA": Vector3(0.65,0.2,-0.74), "RF": Vector3(-0.2,0.44,-0.84), "RH": Vector3(-0.46,0.36,-0.75)}])],
		[0.63, null]],
	"CHEST CHOP": [[0.0, null],
		[0.045, m([STEP, L_HIP, {"hip": Vector2(0.02, -0.11), "lean": 0.08, "twist": -0.60, "yaw": -0.56, "RA": Vector3(0.28, 0.02, 0.95), "RF": Vector3(0.30, 0.22, -0.92), "RH": Vector3(0.2, 0.2, -0.95)}])],
		[0.085, m([STEP, L_HIP, {"hip": Vector2(0.13, -0.12), "lean": 0.20, "twist": 0.70, "yaw": -0.40, "head": -0.14, "RA": Vector3(0.86, 0.04, 0.50), "RF": Vector3(0.99, 0.0, 0.12), "RH": Vector3(1, 0, 0.3)}])],
		[0.15, m([STEP, L_HIP, {"hip": Vector2(0.13, -0.12), "lean": 0.19, "twist": 0.78, "yaw": -0.40, "head": -0.14, "RA": Vector3(0.90, 0.0, 0.42), "RF": Vector3(0.97, -0.03, -0.22), "RH": Vector3(0.9, 0, -0.3)}])],
		[0.34, null]],
	"CROSS CHOP": [[0.0, null],
		[0.045, m([STEP, {"hip": Vector2(0.06, -0.11), "lean": 0.10, "twist": 0.55, "yaw": -0.44, "LA": Vector3(0.28, 0.02, 0.95), "LF": Vector3(0.30, 0.22, -0.92), "LH": Vector3(0.2, 0.2, -0.95)}])],
		[0.085, m([STEP, {"hip": Vector2(0.14, -0.12), "lean": 0.20, "twist": -0.72, "yaw": -0.58, "head": -0.14, "LA": Vector3(0.86, 0.04, 0.50), "LF": Vector3(0.99, 0.0, 0.12), "LH": Vector3(1, 0, 0.3)}])],
		[0.15, m([STEP, {"hip": Vector2(0.14, -0.12), "lean": 0.19, "twist": -0.80, "yaw": -0.58, "head": -0.14, "LA": Vector3(0.90, 0.0, 0.42), "LF": Vector3(0.97, -0.03, -0.22), "LH": Vector3(0.9, 0, -0.3)}])],
		[0.34, null]],
	# the fifth chop of a chain: wound up from behind his ear and swung through
	"BIG CHOP": [[0.0, null],
		[0.10, m([STEP_L, L_HIP, {"hip": Vector2(-0.08, -0.12), "lean": -0.10, "twist": -0.90, "yaw": -0.66, "head": -0.05, "RA": Vector3(-0.35, 0.52, 0.78), "RF": Vector3(0.20, 0.85, -0.48), "RH": Vector3(0.3, 0.9, -0.3)}])],
		[0.165, m([STEP, L_HIP, {"hip": Vector2(0.21, -0.16), "lean": 0.32, "twist": 0.98, "yaw": -0.34, "head": -0.20, "RA": Vector3(0.92, 0.06, 0.32), "RF": Vector3(0.99, 0.02, -0.08), "RH": Vector3(1, 0, 0)}])],
		[0.26, m([STEP, L_HIP, {"hip": Vector2(0.21, -0.16), "lean": 0.32, "twist": 1.08, "yaw": -0.34, "head": -0.20, "RA": Vector3(0.88, 0.0, 0.10), "RF": Vector3(0.80, -0.05, -0.60), "RH": Vector3(0.7, 0, -0.7)}])],
		[0.50, null]],
	# ---- side: he steps in and shoves the open lead paw straight out; the chop hand stays loaded ----
	"KI PALM": [[0.0, null],
		[0.07, m([STEP_L, {"hip": Vector2(-0.04, -0.12), "twist": 0.40, "lean": 0.04, "yaw": -0.44, "LA": Vector3(-0.20, -0.50, 0.84), "LF": Vector3(0.60, 0.55, 0.20), "LH": Vector3(0.4, 0.9, 0)}])],
		[0.135, m([STEP, {"hip": Vector2(0.20, -0.15), "twist": -0.78, "lean": 0.26, "yaw": -0.62, "head": -0.16, "LA": Vector3(0.92, 0.06, 0.36), "LF": Vector3(1.0, 0.04, 0.04), "LH": Vector3(0.40, 0.92, 0)}])],
		[0.24, m([STEP, {"hip": Vector2(0.20, -0.15), "twist": -0.74, "lean": 0.24, "yaw": -0.62, "head": -0.16, "LA": Vector3(0.90, 0.02, 0.36), "LF": Vector3(1.0, 0.02, 0.04), "LH": Vector3(0.40, 0.92, 0)}])],
		[0.48, null]],
	# ---- up: a short hop, body straight as a ram, the crown of his head driven up ----
	"HEADBUTT": [[0.0, null],
		[0.07, m([WIDE, FISTS_DOWN, {"hip": Vector2(0.04, -0.26), "lean": 0.42, "twist": 0.0, "yaw": -0.50, "head": 0.22}])],
		[0.13, m([FISTS_DOWN, {"hip": Vector2(0.26, 0.34), "lean": 0.12, "twist": 0.0, "yaw": -0.44, "head": 0.16, "LK": Vector3(0.10, 0.50, 0.11), "RK": Vector3(0.20, 0.52, 0.11)}])],
		[0.23, m([FISTS_DOWN, {"hip": Vector2(0.28, 0.36), "lean": 0.10, "twist": 0.0, "yaw": -0.44, "head": 0.16, "LK": Vector3(0.12, 0.52, 0.11), "RK": Vector3(0.22, 0.54, 0.11)}])],
		[0.36, m([WIDE, {"hip": Vector2(0.14, -0.16), "lean": 0.26, "twist": 0.0, "yaw": -0.50, "head": -0.05}])],
		[0.50, null]],
	# ---- running: arms out stiff, the whole bear goes round once ----
	"LARIAT": [[0.0, null],
		[0.07, m([T_ARMS, {"hip": Vector2(0.04, -0.11), "lean": 0.12, "twist": 0.0, "yaw": 0.35, "head": -0.05, "LK": Vector3(-0.04, G, 0.13), "RK": Vector3(0.24, 0.30, 0.20)}])],
		[0.20, m([T_ARMS, {"hip": Vector2(0.06, -0.11), "lean": 0.12, "twist": 0.0, "yaw": -2.90, "head": -0.05, "LK": Vector3(-0.04, G, 0.13), "RK": Vector3(0.26, 0.34, 0.22)}])],
		[0.34, m([T_ARMS, {"hip": Vector2(0.06, -0.11), "lean": 0.12, "twist": 0.0, "yaw": -6.25, "head": -0.05, "LK": Vector3(-0.04, G, 0.13), "RK": Vector3(0.26, 0.34, 0.22)}])],
		[0.46, m([WIDE, {"hip": Vector2(0.04, -0.14), "lean": 0.18, "twist": 0.0, "yaw": -6.78, "head": -0.05}])],
		[0.56, {"yaw": -6.7832}]],
	# ---- down: from the squat, both paws clapped shut at the ankles ----
	"BEAR TRAP": [[0.0, null],
		[0.07, {"hip": Vector2(-0.12, -0.46), "lean": 0.62, "twist": 0.0, "yaw": -0.50, "head": -0.40, "grip": 0.0, "clasp": Vector3(0.44, -0.40, 0),
			"LA": Vector3(0.22, -0.22, 0.95), "LF": Vector3(0.40, -0.40, 0.82), "LH": Vector3(0.6, -0.4, 0.6), "RA": Vector3(0.22, -0.22, 0.95), "RF": Vector3(0.40, -0.40, 0.82), "RH": Vector3(0.6, -0.4, 0.6),
			"LK": Vector3(-0.03, G, 0.34), "RK": Vector3(0.20, G, 0.33), "LP": 0.0, "RP": 0.0, "GW": 1.0}],
		[0.13, {"hip": Vector2(0.16, -0.43), "lean": 1.02, "twist": 0.0, "yaw": -0.50, "head": -0.62, "grip": 1.0, "clasp": Vector3(0.44, -0.40, 0),
			"LA": Vector3(0.80, -0.55, 0.20), "LF": Vector3(0.85, -0.45, -0.30), "LH": Vector3(0.9, -0.4, -0.2), "RA": Vector3(0.80, -0.55, 0.20), "RF": Vector3(0.85, -0.45, -0.30), "RH": Vector3(0.9, -0.4, -0.2),
			"LK": Vector3(-0.03, G, 0.34), "RK": Vector3(0.20, G, 0.33), "LP": 0.0, "RP": 0.0, "GW": 1.0}],
		[0.24, {"hip": Vector2(0.16, -0.43), "lean": 1.00, "twist": 0.0, "yaw": -0.50, "head": -0.62, "grip": 1.0, "clasp": Vector3(0.44, -0.40, 0),
			"LA": Vector3(0.80, -0.55, 0.20), "LF": Vector3(0.85, -0.45, -0.30), "LH": Vector3(0.9, -0.4, -0.2), "RA": Vector3(0.80, -0.55, 0.20), "RF": Vector3(0.85, -0.45, -0.30), "RH": Vector3(0.9, -0.4, -0.2),
			"LK": Vector3(-0.03, G, 0.34), "RK": Vector3(0.20, G, 0.33), "LP": 0.0, "RP": 0.0, "GW": 1.0}],
		[0.42, null]],
	# ---- air ----
	# Single Hurricane: chamber, sweep the extended boot through one turn, recover.
	"SINGLE HURRICANE": [[0.0,null],
		[0.055,m([L_HIP,R_HIP,{"RK":Vector3(0.22,0.68,0.16),"LK":Vector3(-0.18,0.32,0.18),"yaw":-0.52}])],
		[0.10,m([L_HIP,R_HIP,{"yaw":-0.5,"lean":-0.32,"twist":0.19,"head":0.12,"LK":Vector3(-0.31,0.39,0.18),"RK":Vector3(0.94,1.04,0.17),"RP":0.65,"GW":1.0}])],
		[0.49,m([L_HIP,R_HIP,{"yaw":-0.5,"lean":-0.32,"twist":0.19,"head":0.12,"LK":Vector3(-0.31,0.39,0.18),"RK":Vector3(0.94,1.04,0.17),"RP":0.65,"GW":1.0}])],
		[0.60,null]],
	"DOUBLE AXE HANDLE": [[0.0, null],
		[0.07, {"lean": -0.50, "twist": 0.0, "yaw": -0.46, "head": -0.20, "grip": 1.0, "clasp": Vector3(0.20, 0.50, 0),
			"LA": Vector3(0.20, 0.90, 0.40), "LF": Vector3(0.30, 0.80, -0.50), "LH": Vector3(0.3, 0.9, -0.2), "RA": Vector3(0.20, 0.90, 0.40), "RF": Vector3(0.30, 0.80, -0.50), "RH": Vector3(0.3, 0.9, -0.2),
			"LK": Vector3(-0.38, 0.30, 0.16), "RK": Vector3(-0.22, 0.24, 0.16)}],
		[0.125, {"lean": 0.60, "twist": 0.0, "yaw": -0.40, "head": -0.05, "grip": 1.0, "clasp": Vector3(0.50, -0.30, 0),
			"LA": Vector3(0.80, -0.40, 0.30), "LF": Vector3(0.75, -0.45, -0.45), "LH": Vector3(0.8, -0.6, 0), "RA": Vector3(0.80, -0.40, 0.30), "RF": Vector3(0.75, -0.45, -0.45), "RH": Vector3(0.8, -0.6, 0),
			"LK": Vector3(0.22, 0.38, 0.16), "RK": Vector3(0.34, 0.44, 0.16)}],
		[0.25, {"lean": 0.66, "twist": 0.0, "yaw": -0.40, "head": -0.05, "grip": 1.0, "clasp": Vector3(0.42, -0.42, 0),
			"LA": Vector3(0.70, -0.55, 0.30), "LF": Vector3(0.65, -0.60, -0.45), "LH": Vector3(0.7, -0.7, 0), "RA": Vector3(0.70, -0.55, 0.30), "RF": Vector3(0.65, -0.60, -0.45), "RH": Vector3(0.7, -0.7, 0),
			"LK": Vector3(0.24, 0.38, 0.16), "RK": Vector3(0.36, 0.44, 0.16)}],
		[0.44, null]],
	# seat first, flying backward, arms and boots trailing in front
	"HIP ATTACK": [[0.0, null],
		[0.08, {"lean": 0.50, "roll": 0.0, "twist": 0.0, "yaw": -0.40, "head": -0.10, "LA": Vector3(0.60, -0.50, 0.60), "LF": Vector3(0.85, 0.30, 0.30), "LH": Vector3(0.8, 0.5, 0.2), "RA": Vector3(0.60, -0.50, 0.60), "RF": Vector3(0.85, 0.30, 0.30), "RH": Vector3(0.8, 0.5, 0.2), "LK": Vector3(0.22, 0.50, 0.15), "RK": Vector3(0.28, 0.56, 0.15)}],
		[0.13, {"hip": Vector2(-0.20, 0.02), "lean": 0.95, "roll": -0.30, "twist": 0.0, "yaw": -0.36, "head": -0.50, "LA": Vector3(0.86, -0.10, 0.50), "LF": Vector3(0.96, 0.18, 0.20), "LH": Vector3(0.9, 0.4, 0.1), "RA": Vector3(0.86, -0.10, 0.50), "RF": Vector3(0.96, 0.18, 0.20), "RH": Vector3(0.9, 0.4, 0.1), "LK": Vector3(0.56, 0.62, 0.17), "RK": Vector3(0.62, 0.70, 0.17)}],
		[0.27, {"hip": Vector2(-0.20, 0.02), "lean": 0.92, "roll": -0.28, "twist": 0.0, "yaw": -0.36, "head": -0.50, "LA": Vector3(0.86, -0.10, 0.50), "LF": Vector3(0.96, 0.18, 0.20), "LH": Vector3(0.9, 0.4, 0.1), "RA": Vector3(0.86, -0.10, 0.50), "RF": Vector3(0.96, 0.18, 0.20), "RH": Vector3(0.9, 0.4, 0.1), "LK": Vector3(0.56, 0.62, 0.17), "RK": Vector3(0.62, 0.70, 0.17)}],
		[0.46, null]],
	# both palms shoved straight up past his ears
	"PRESS": [[0.0, null],
		[0.07, {"lean": 0.28, "twist": 0.0, "yaw": -0.50, "head": 0.15, "LA": Vector3(0.15, -0.45, 0.88), "LF": Vector3(0.10, 0.92, 0.36), "LH": Vector3(0.3, 0.9, 0.2), "RA": Vector3(0.15, -0.45, 0.88), "RF": Vector3(0.10, 0.92, 0.36), "RH": Vector3(0.3, 0.9, 0.2), "LK": Vector3(0.0, 0.46, 0.20), "RK": Vector3(0.12, 0.52, 0.20)}],
		[0.12, {"hip": Vector2(0, 0.05), "lean": -0.12, "twist": 0.0, "yaw": -0.58, "head": -0.40, "LA": Vector3(0.03, 0.96, 0.28), "LF": Vector3(0.0, 1.0, 0.06), "LH": Vector3(0.5, 0.85, 0), "RA": Vector3(0.03, 0.96, 0.28), "RF": Vector3(0.0, 1.0, 0.06), "RH": Vector3(0.5, 0.85, 0), "LK": Vector3(-0.10, 0.17, 0.20), "RK": Vector3(0.08, 0.21, 0.20)}],
		[0.25, {"hip": Vector2(0, 0.05), "lean": -0.12, "twist": 0.0, "yaw": -0.58, "head": -0.40, "LA": Vector3(0.03, 0.96, 0.28), "LF": Vector3(0.0, 1.0, 0.06), "LH": Vector3(0.5, 0.85, 0), "RA": Vector3(0.03, 0.96, 0.28), "RF": Vector3(0.0, 1.0, 0.06), "RH": Vector3(0.5, 0.85, 0), "LK": Vector3(-0.10, 0.17, 0.20), "RK": Vector3(0.08, 0.21, 0.20)}],
		[0.44, null]],
	# an elbow drop: flat out in the air, the near elbow pointed at the mat
	"DIVING ELBOW": [[0.0, null],
		[0.11, {"hip": Vector2(0, -0.05), "lean": -0.22, "roll": 0.0, "twist": -0.50, "yaw": -0.60, "head": -0.10, "RA": Vector3(-0.30, 0.78, 0.55), "RF": Vector3(0.45, 0.85, -0.25), "RH": Vector3(0.4, 0.9, -0.2), "LA": Vector3(0.55, 0.25, 0.80), "LF": Vector3(0.80, 0.40, 0.45), "LH": Vector3(0.8, 0.5, 0.3), "LK": Vector3(0.05, 0.50, 0.20), "RK": Vector3(0.14, 0.56, 0.20)}],
		[0.18, {"hip": Vector2(0.06, -0.60), "lean": 0.10, "roll": 0.80, "twist": 0.30, "yaw": -0.95, "head": -0.35, "RA": Vector3(0.10, -0.98, 0.16), "RF": Vector3(0.30, 0.92, -0.22), "RH": Vector3(0.2, 0.95, -0.2), "LA": Vector3(-0.45, 0.75, 0.50), "LF": Vector3(-0.60, 0.70, 0.38), "LH": Vector3(-0.6, 0.7, 0.3), "LK": Vector3(-0.70, 0.46, 0.20), "RK": Vector3(-0.50, 0.28, 0.20)}],
		[0.66, {"hip": Vector2(0.06, -0.60), "lean": 0.10, "roll": 0.80, "twist": 0.30, "yaw": -0.95, "head": -0.35, "RA": Vector3(0.10, -0.98, 0.16), "RF": Vector3(0.30, 0.92, -0.22), "RH": Vector3(0.2, 0.95, -0.2), "LA": Vector3(-0.45, 0.75, 0.50), "LF": Vector3(-0.60, 0.70, 0.38), "LH": Vector3(-0.6, 0.7, 0.3), "LK": Vector3(-0.70, 0.46, 0.20), "RK": Vector3(-0.50, 0.28, 0.20)}]],
	# he lands on the elbow and pushes himself up
	"Mat": [[0.0, {"hip": Vector2(0.10, -0.66), "lean": 0.15, "roll": 1.15, "twist": 0.45, "yaw": -0.74, "head": -0.45, "RA": Vector3(0.25, -0.95, 0.20), "RF": Vector3(0.20, 0.88, -0.42), "RH": Vector3(0, 0.9, -0.4), "LA": Vector3(0.40, -0.30, 0.86), "LF": Vector3(0.92, -0.12, 0.36), "LH": Vector3(1, 0, 0), "LK": Vector3(-0.74, 0.24, 0.22), "RK": Vector3(-0.62, 0.20, 0.22)}],
		[0.12, {"hip": Vector2(0.10, -0.625), "lean": 0.15, "roll": 1.15, "twist": 0.45, "yaw": -0.74, "head": -0.45, "RA": Vector3(0.25, -0.95, 0.20), "RF": Vector3(0.20, 0.88, -0.42), "RH": Vector3(0, 0.9, -0.4), "LA": Vector3(0.40, -0.30, 0.86), "LF": Vector3(0.92, -0.12, 0.36), "LH": Vector3(1, 0, 0), "LK": Vector3(-0.74, 0.24, 0.22), "RK": Vector3(-0.62, 0.20, 0.22)}],
		[0.36, null]],
	# ---- side + G: the RKO ----
	"RKO": [[0.0, null],
		[0.05, m([WIDE, {"hip": Vector2(0.0, -0.26), "lean": 0.34, "twist": 0.0, "yaw": -0.50, "head": -0.20, "LA": Vector3(-0.40, -0.70, 0.56), "LF": Vector3(-0.20, -0.92, 0.34), "RA": Vector3(-0.40, -0.70, 0.56), "RF": Vector3(-0.20, -0.92, 0.34)}])],
		[0.16, HOOK],
		[0.34, m([HOOK, {"LK": Vector3(-0.32, 0.36, -0.18), "RK": Vector3(-0.08, 0.50, -0.18)}])],
		[0.50, ON_BACK],
		[0.72, m([ON_BACK, {"lean": 0.26}])],
		[0.88, {"yaw": -1.35, "roll": 0.42, "twist": 0.0, "lean": 0.55, "head": -0.10, "hip": Vector2(0.0, -0.34), "LK": Vector3(-0.22, G, 0.24), "RK": Vector3(0.20, G, 0.24), "LP": 0.0, "RP": 0.0, "GW": 1.0,
			"LA": Vector3(0.30, -0.60, 0.74), "LF": Vector3(0.60, -0.70, 0.36), "LH": Vector3(0.8, -0.5, 0.2), "RA": Vector3(0.30, -0.60, 0.74), "RF": Vector3(0.60, -0.70, 0.36), "RH": Vector3(0.8, -0.5, 0.2)}],
		[0.98, null]],
	# ---- specials ----
	# one arm straight up, the orb over his palm, then he throws it down the lane
	"Spirit Bomb": [[0.0, null],
		[0.08, m([WIDE, {"hip": Vector2(-0.04, -0.14), "lean": -0.08, "twist": 0.25, "yaw": -0.56, "head": -0.34, "RA": Vector3(0.34, 0.92, 0.18), "RF": Vector3(0.30, 0.95, 0.04), "RH": Vector3(0.6, 0.8, 0), "LA": Vector3(0.12, -0.84, 0.54), "LF": Vector3(0.62, -0.46, 0.34), "LH": Vector3(0.7, -0.2, 0.2)}])],
		[0.24, m([WIDE, {"hip": Vector2(-0.06, -0.17), "lean": -0.12, "twist": 0.25, "yaw": -0.56, "head": -0.36, "RA": Vector3(0.28, 0.94, 0.18), "RF": Vector3(0.22, 0.97, 0.04), "RH": Vector3(0.6, 0.8, 0), "LA": Vector3(0.12, -0.84, 0.54), "LF": Vector3(0.62, -0.46, 0.34), "LH": Vector3(0.7, -0.2, 0.2)}])],
		[0.31, m([STEP, {"hip": Vector2(0.15, -0.16), "lean": 0.42, "twist": 0.80, "yaw": -0.38, "head": -0.20, "RA": Vector3(0.88, -0.10, 0.36), "RF": Vector3(0.95, -0.28, 0.10), "RH": Vector3(0.9, -0.4, 0), "LA": Vector3(-0.30, -0.78, 0.50), "LF": Vector3(-0.10, -0.90, 0.36), "LH": Vector3(0, -1, 0.2)}])],
		[0.42, m([STEP, {"hip": Vector2(0.15, -0.16), "lean": 0.40, "twist": 0.76, "yaw": -0.38, "head": -0.20, "RA": Vector3(0.86, -0.16, 0.36), "RF": Vector3(0.93, -0.33, 0.10), "RH": Vector3(0.9, -0.4, 0), "LA": Vector3(-0.30, -0.78, 0.50), "LF": Vector3(-0.10, -0.90, 0.36), "LH": Vector3(0, -1, 0.2)}])],
		[0.58, null]],
	# knees braced, wrists together, fired down and forward
	"Final Flash": [[0.0, null],
		[0.08, {"lean": 0.05, "twist": 0.35, "yaw": -0.50, "head": 0.05, "grip": 1.0, "clasp": Vector3(0.10, -0.26, 0),
			"LA": Vector3(0.20, -0.80, 0.50), "LF": Vector3(0.50, -0.50, -0.30), "LH": Vector3(0.6, -0.6, 0), "RA": Vector3(0.20, -0.80, 0.50), "RF": Vector3(0.50, -0.50, -0.30), "RH": Vector3(0.6, -0.6, 0),
			"LK": Vector3(-0.24, 0.36, 0.27), "RK": Vector3(0.24, 0.42, 0.26)}],
		[0.17, {"lean": 0.36, "twist": 0.0, "yaw": -0.44, "head": -0.06, "grip": 1.0, "clasp": Vector3(0.49, -0.32, 0),
			"LA": Vector3(0.80, -0.50, 0.30), "LF": Vector3(0.80, -0.50, -0.30), "LH": Vector3(0.8, -0.55, 0), "RA": Vector3(0.80, -0.50, 0.30), "RF": Vector3(0.80, -0.50, -0.30), "RH": Vector3(0.8, -0.55, 0),
			"LK": Vector3(-0.26, 0.34, 0.28), "RK": Vector3(0.26, 0.40, 0.27)}],
		[0.50, {"lean": 0.32, "twist": 0.0, "yaw": -0.44, "head": -0.06, "grip": 1.0, "clasp": Vector3(0.47, -0.31, 0),
			"LA": Vector3(0.80, -0.50, 0.30), "LF": Vector3(0.80, -0.50, -0.30), "LH": Vector3(0.8, -0.55, 0), "RA": Vector3(0.80, -0.50, 0.30), "RF": Vector3(0.80, -0.50, -0.30), "RH": Vector3(0.8, -0.55, 0),
			"LK": Vector3(-0.28, 0.36, 0.28), "RK": Vector3(0.22, 0.42, 0.27)}],
		[0.64, null]],
	# straight up like a rocket, fists and boots pointed at the ground
	"Blast Off": [[0.0, null],
		[0.05, m([FISTS_DOWN, {"hip": Vector2(0, -0.22), "lean": 0.26, "twist": 0.0, "yaw": -0.50, "head": -0.20}])],
		[0.12, m([FISTS_DOWN, {"hip": Vector2(0, 0.03), "lean": -0.06, "twist": 0.0, "yaw": -0.56, "head": -0.34, "LK": Vector3(-0.04, 0.150, 0.10), "RK": Vector3(0.05, 0.165, 0.10)}])],
		[0.48, m([FISTS_DOWN, {"hip": Vector2(0, 0.03), "lean": -0.06, "twist": 0.0, "yaw": -0.56, "head": -0.34, "LK": Vector3(-0.04, 0.150, 0.10), "RK": Vector3(0.05, 0.165, 0.10)}])],
		[0.62, null]],
	# Unfold the arms, then gradually raise the chin. Return to crossed arms on release.
	"Power Up": [[0.0,null],
		[0.16,m([ROYAL_CHARGE,{"head":0.085,"lean":-0.025,"LS":0.04,"RS":0.04}])],
		[0.65,ROYAL_CHARGE],
		[2.30,m([ROYAL_CHARGE,{"head":-0.105,"lean":-0.11}])],
		[9.0,m([ROYAL_CHARGE,{"head":-0.105,"lean":-0.11}])]],
	"Power Down": [[0.0,ROYAL_CHARGE],[0.22,null]],
	}
