extends RefCounted
# Sidbin's stance and moves. Same pose vocabulary as quark/poses.gd: (forward, up, outward) for arms
# and hands, ankles from the ground point under him. His own keys (rig.gd): CF and CX throw the coat,
# HY turns the head toward the camera, spin turns the whole body over.
const G := 0.148   # planted ankle
static func m(parts: Array) -> Dictionary:
	var out := {}
	for p in parts: out.merge(p, true)
	return out

# The near hand rests in the coat pocket; the far arm hangs loose.
const POCKET := {"RA": Vector3(-0.36, -0.90, 0.16), "RF": Vector3(0.34, -0.93, -0.06), "RH": Vector3(0.45, -0.88, -0.15)}
const HANG := {"LA": Vector3(-0.12, -0.97, 0.20), "LF": Vector3(0.10, -0.99, 0.08), "LH": Vector3(0.15, -0.98, 0.0)}
const L_POCKET := {"LA": Vector3(-0.36, -0.90, 0.16), "LF": Vector3(0.34, -0.93, -0.06), "LH": Vector3(0.45, -0.88, -0.15)}
# Weight on the back leg, shoulders loose, chin a little down: he is watching, not posing.
const STAND := {
	"hip": Vector2(-0.025, -0.03), "lean": -0.03, "twist": 0.10, "yaw": -0.50, "roll": 0.0, "head": 0.10,
	"LA": Vector3(-0.12, -0.97, 0.20), "LF": Vector3(0.10, -0.99, 0.08), "LH": Vector3(0.15, -0.98, 0.0),
	"RA": Vector3(-0.36, -0.90, 0.16), "RF": Vector3(0.34, -0.93, -0.06), "RH": Vector3(0.45, -0.88, -0.15),
	"LK": Vector3(-0.11, G, 0.10), "RK": Vector3(0.13, G, 0.11), "CF": 0.0, "CX": 0.0, "HY": 0.0}
const RUN := {
	"hip": Vector2(0.05, -0.08), "lean": 0.34, "twist": 0.0, "yaw": -0.22, "head": -0.20}
const RISE := {
	"lean": 0.10, "twist": 0.08, "yaw": -0.40, "head": -0.10,
	"LA": Vector3(-0.30, -0.80, 0.52), "LF": Vector3(-0.10, -0.90, 0.42), "LH": Vector3(0, -0.8, 0.5),
	"RA": Vector3(-0.30, -0.86, 0.40), "RF": Vector3(0.30, -0.90, 0.20), "RH": Vector3(0.3, -0.8, 0.3),
	"LK": Vector3(-0.14, 0.28, 0.10), "RK": Vector3(0.18, 0.44, 0.11)}
const FALL := {
	"lean": 0.0, "twist": 0.08, "yaw": -0.40, "head": 0.20,
	"LA": Vector3(-0.25, -0.45, 0.85), "LF": Vector3(-0.10, -0.25, 0.95), "LH": Vector3(0, 0.0, 1.0),
	"RA": Vector3(-0.20, -0.50, 0.84), "RF": Vector3(0.05, -0.30, 0.95), "RH": Vector3(0.1, 0.0, 1.0),
	"LK": Vector3(-0.10, 0.22, 0.12), "RK": Vector3(0.12, 0.30, 0.12)}
# Hit: the head snaps back and away, the pocket hand is jerked out, the far hand comes up to his glasses.
const HURT := {
	"hip": Vector2(-0.10, -0.06), "lean": -0.50, "twist": -0.35, "yaw": -0.32, "head": -0.40, "HY": 0.45,
	"LA": Vector3(0.40, 0.30, 0.55), "LF": Vector3(0.10, 0.92, -0.30), "LH": Vector3(0.0, 0.9, -0.4),
	"RA": Vector3(-0.30, -0.55, 0.75), "RF": Vector3(0.10, -0.50, 0.85), "RH": Vector3(0.2, -0.3, 0.9),
	"LK": Vector3(-0.22, G, 0.12), "RK": Vector3(0.10, G, 0.13)}
# Down on his heels, one forearm across his knee, the other hand still in his pocket.
const CROUCH := {
	"hip": Vector2(-0.10, -0.50), "lean": 0.52, "twist": 0.10, "yaw": -0.52, "head": -0.18,
	"LA": Vector3(0.50, -0.80, 0.25), "LF": Vector3(0.80, -0.30, -0.50), "LH": Vector3(0.8, -0.3, -0.5),
	"RA": Vector3(-0.20, -0.95, 0.20), "RF": Vector3(0.55, -0.80, -0.10), "RH": Vector3(0.6, -0.75, -0.2),
	"LK": Vector3(0.16, G, 0.12), "RK": Vector3(-0.13, 0.235, 0.11), "LP": 0.0, "RP": 0.62, "GW": 1.0}
const LAND := {
	"hip": Vector2(-0.02, -0.22), "lean": 0.30, "head": 0.1,
	"LK": Vector3(-0.16, G, 0.13), "RK": Vector3(0.16, G, 0.13)}
# Launched: thrown back with the coat flung open, then rolled up tight with his arms round his knees.
const TUMBLE := {
	"hip": Vector2(0, 0), "lean": 1.15, "twist": 0.0, "yaw": -0.25, "head": 0.85, "CF": 0.5,
	"LA": Vector3(0.50, -0.80, 0.30), "LF": Vector3(0.60, -0.40, -0.65), "LH": Vector3(0.4, -0.3, -0.85),
	"RA": Vector3(0.50, -0.80, 0.30), "RF": Vector3(0.60, -0.40, -0.65), "RH": Vector3(0.4, -0.3, -0.85),
	"LK": Vector3(0.20, 0.66, 0.10), "RK": Vector3(0.24, 0.70, 0.11)}
# The mid-air jump: one knee driven up, then both boots stamp down and the coat is thrown out round him.
const HOP_UP := {
	"hip": Vector2(0, 0), "lean": 0.28, "twist": 0.25, "yaw": -0.40, "head": 0.05, "CF": 0.3,
	"LA": Vector3(-0.50, -0.80, 0.30), "LF": Vector3(-0.45, -0.85, 0.25), "LH": Vector3(-0.4, -0.9, 0.2),
	"RA": Vector3(-0.30, -0.90, 0.30), "RF": Vector3(0.10, -0.96, 0.24), "RH": Vector3(0.2, -0.95, 0.2),
	"LK": Vector3(0.02, 0.34, 0.10), "RK": Vector3(0.24, 0.74, 0.10)}
const HOP_DOWN := {
	"hip": Vector2(0, 0.03), "lean": -0.12, "twist": 0.0, "yaw": -0.40, "head": -0.15, "CF": 1.35,
	"LA": Vector3(-0.30, -0.35, 0.88), "LF": Vector3(-0.25, -0.60, 0.76), "LH": Vector3(-0.2, -0.7, 0.7),
	"RA": Vector3(-0.25, -0.35, 0.88), "RF": Vector3(-0.15, -0.60, 0.78), "RH": Vector3(-0.1, -0.7, 0.7),
	"LK": Vector3(-0.03, 0.150, 0.07), "RK": Vector3(0.06, 0.165, 0.07)}

const STEP := {"LK": Vector3(-0.22, G, 0.12), "RK": Vector3(0.24, G, 0.11)}
const STEP_L := {"LK": Vector3(0.24, G, 0.11), "RK": Vector3(-0.20, G, 0.12)}
const PLANT := {"LK": Vector3(-0.04, G, 0.08)}
# Both hands to the collar, elbows out.
const COLLAR := {"LA": Vector3(0.20, -0.25, 0.94), "LF": Vector3(0.25, 0.80, -0.55), "LH": Vector3(0.1, 0.9, -0.4),
	"RA": Vector3(0.20, -0.25, 0.94), "RF": Vector3(0.25, 0.80, -0.55), "RH": Vector3(0.1, 0.9, -0.4)}
const WIDE := {"LA": Vector3(-0.15, 0.05, 0.98), "LF": Vector3(-0.05, 0.0, 1.0), "LH": Vector3(0, -0.1, 1.0),
	"RA": Vector3(-0.10, 0.05, 0.98), "RF": Vector3(0.0, 0.0, 1.0), "RH": Vector3(0, -0.1, 1.0)}
const LOW := {"hip": Vector2(-0.10, -0.455), "lean": 0.52, "yaw": -0.52, "head": -0.18,
	"LK": Vector3(0.16, G, 0.12), "RK": Vector3(-0.13, 0.26, 0.11), "LP": 0.0, "RP": 0.70, "GW": 1.0,
	"LA": Vector3(0.50, -0.80, 0.25), "LF": Vector3(0.80, -0.30, -0.50), "LH": Vector3(0.8, -0.3, -0.5)}
# Laid back flat, feet first, hands still in his pockets.
const SLIDE := {"hip": Vector2(-0.05, -0.665), "lean": -1.18, "twist": 0.10, "yaw": -0.30, "head": 0.62,
	"LA": Vector3(0.78, -0.28, 0.50), "LF": Vector3(0.86, -0.06, -0.35), "LH": Vector3(0.9, -0.1, -0.3),
	"RA": Vector3(0.78, -0.28, 0.50), "RF": Vector3(0.86, -0.06, -0.35), "RH": Vector3(0.9, -0.1, -0.3),
	"LK": Vector3(0.50, 0.185, 0.10), "RK": Vector3(0.74, 0.215, 0.07), "CX": 0.0}
const UPSIDE := {"spin": PI, "hip": Vector2(0, 0.14), "lean": 0.0, "twist": 0.0, "yaw": -0.40, "head": 0.55,
	"LA": Vector3(0.10, 0.80, 0.55), "LF": Vector3(0.20, 0.95, 0.20), "LH": Vector3(0.2, 1.0, 0.1),
	"RA": Vector3(0.05, 0.80, 0.55), "RF": Vector3(0.15, 0.95, 0.20), "RH": Vector3(0.2, 1.0, 0.1)}

static func moves() -> Dictionary:
	return {
	# A lazy backhand with the far hand, face half turned away, the other hand still in his pocket.
	"BRUSH OFF": [[0.0, null],
		[0.045, m([STEP_L, POCKET, {"hip": Vector2(0.0, -0.04), "twist": 0.25, "yaw": -0.45, "HY": 0.45, "LA": Vector3(0.40, -0.55, -0.45), "LF": Vector3(-0.15, 0.45, -0.85), "LH": Vector3(-0.3, 0.5, -0.8)}])],
		[0.095, m([STEP_L, POCKET, {"hip": Vector2(0.07, -0.05), "lean": -0.06, "twist": -0.60, "yaw": -0.28, "HY": 0.85, "head": -0.05, "LA": Vector3(0.93, -0.14, 0.28), "LF": Vector3(0.98, 0.10, 0.18), "LH": Vector3(0.85, 0.25, 0.45)}])],
		[0.165, m([STEP_L, POCKET, {"hip": Vector2(0.07, -0.05), "lean": -0.06, "twist": -0.55, "yaw": -0.28, "HY": 0.85, "head": -0.05, "LA": Vector3(0.90, -0.20, 0.32), "LF": Vector3(0.96, 0.04, 0.26), "LH": Vector3(0.8, 0.2, 0.5)}])],
		[0.30, null]],
	# He turns his back on them and the long hem cracks out behind him, at them, like a towel; he watches over his shoulder.
	"COAT SNAP": [[0.0, null],
		[0.06, m([STEP_L, POCKET, L_POCKET, {"hip": Vector2(-0.03, -0.07), "lean": 0.05, "twist": 0.25, "yaw": 0.25, "HY": -0.3, "CX": 0.0}])],
		[0.13, m([STEP, POCKET, L_POCKET, {"hip": Vector2(0.14, -0.05), "lean": 0.16, "twist": -0.20, "yaw": -2.75, "HY": 1.1, "head": -0.1, "CX": 1.70}])],
		[0.22, m([STEP, POCKET, L_POCKET, {"hip": Vector2(0.14, -0.05), "lean": 0.14, "twist": -0.20, "yaw": -2.85, "HY": 1.1, "head": -0.1, "CX": 1.55}])],
		[0.33, m([STEP, POCKET, L_POCKET, {"hip": Vector2(0.05, -0.04), "lean": 0.04, "yaw": -1.30, "HY": 0.4, "CX": 0.25}])],
		[0.44, null]],
	# A long stepping front kick, the boot driven straight out at chest height, leaning well back.
	"ALLEY BOOT": [[0.0, null],
		[0.075, m([PLANT, {"hip": Vector2(0.03, -0.03), "lean": -0.10, "twist": 0.15, "yaw": -0.28, "RK": Vector3(0.32, 0.56, 0.08), "LA": Vector3(0.30, -0.80, 0.50), "LF": Vector3(0.55, -0.30, 0.20), "RA": Vector3(-0.40, -0.80, 0.42), "RF": Vector3(-0.10, -0.90, 0.40)}])],
		[0.15, m([PLANT, {"hip": Vector2(0.17, -0.02), "lean": -0.52, "twist": 0.10, "yaw": -0.16, "head": 0.30, "RK": Vector3(0.80, 1.04, 0.05), "LA": Vector3(-0.55, -0.45, 0.70), "LF": Vector3(-0.60, -0.55, 0.58), "LH": Vector3(-0.6, -0.6, 0.5), "RA": Vector3(-0.60, -0.62, 0.50), "RF": Vector3(-0.50, -0.78, 0.38), "RH": Vector3(-0.4, -0.8, 0.4)}])],
		[0.27, m([PLANT, {"hip": Vector2(0.17, -0.02), "lean": -0.50, "twist": 0.10, "yaw": -0.16, "head": 0.30, "RK": Vector3(0.78, 1.00, 0.05), "LA": Vector3(-0.55, -0.45, 0.70), "LF": Vector3(-0.60, -0.55, 0.58), "LH": Vector3(-0.6, -0.6, 0.5), "RA": Vector3(-0.60, -0.62, 0.50), "RF": Vector3(-0.50, -0.78, 0.38), "RH": Vector3(-0.4, -0.8, 0.4)}])],
		[0.38, m([STEP, {"hip": Vector2(0.07, -0.05), "lean": -0.05, "yaw": -0.30, "RK": Vector3(0.32, 0.46, 0.09)}])],
		[0.52, null]],
	# Both hands pop his collar while he spins on the spot; the hem flies up round him.
	"COLLAR UP": [[0.0, null],
		[0.06, m([COLLAR, {"hip": Vector2(0, -0.12), "lean": 0.12, "twist": 0.0, "yaw": 0.35, "head": 0.25, "CF": 0.0}])],
		[0.14, m([COLLAR, {"hip": Vector2(0, 0.0), "lean": -0.05, "twist": 0.0, "yaw": -2.30, "head": 0.0, "CF": 1.75, "LK": Vector3(-0.07, 0.17, 0.07), "RK": Vector3(0.07, 0.16, 0.07), "LP": 0.45, "RP": 0.45, "GW": 1.0}])],
		[0.23, m([COLLAR, {"hip": Vector2(0, 0.02), "lean": -0.08, "twist": 0.0, "yaw": -4.70, "head": -0.10, "CF": 2.45, "LK": Vector3(-0.07, 0.17, 0.07), "RK": Vector3(0.07, 0.16, 0.07), "LP": 0.45, "RP": 0.45, "GW": 1.0}])],
		[0.33, m([COLLAR, {"hip": Vector2(0, -0.03), "lean": 0.0, "twist": 0.0, "yaw": -6.45, "head": 0.1, "CF": 1.30}])],
		[0.48, {"yaw": -6.783}]],
	# From his crouch, the belt chain swung low round the floor.
	"LOOSE CHAIN": [[0.0, null],
		[0.07, m([LOW, {"twist": -0.60, "lean": 0.45, "RA": Vector3(-0.72, -0.60, 0.35), "RF": Vector3(-0.80, -0.55, 0.22), "RH": Vector3(-0.8, -0.5, 0.2)}])],
		[0.16, m([LOW, {"twist": 0.05, "lean": 0.55, "RA": Vector3(0.05, -0.72, 0.69), "RF": Vector3(0.20, -0.62, 0.76), "RH": Vector3(0.3, -0.5, 0.8)}])],
		[0.25, m([LOW, {"twist": 0.70, "lean": 0.62, "hip": Vector2(-0.04, -0.455), "RA": Vector3(0.74, -0.64, 0.18), "RF": Vector3(0.86, -0.50, -0.08), "RH": Vector3(0.9, -0.4, -0.1)}])],
		[0.36, m([LOW, {"twist": 0.80, "lean": 0.60, "hip": Vector2(-0.04, -0.455), "RA": Vector3(0.66, -0.66, -0.20), "RF": Vector3(0.70, -0.52, -0.48), "RH": Vector3(0.7, -0.4, -0.5)}])],
		[0.50, null]],
	# Flat on his back, feet first, under and through them.
	"SLIP PAST": [[0.0, null],
		[0.07, SLIDE],
		[0.32, m([SLIDE, {"lean": -1.14, "RK": Vector3(0.72, 0.20, 0.07)}])],
		[0.44, m([STEP, POCKET, HANG, {"hip": Vector2(-0.04, -0.30), "lean": 0.34, "yaw": -0.40, "head": 0.0}])],
		[0.56, null]],
	# Arms wide, he turns once in the air with the coat spread out flat.
	"SWIRL": [[0.0, null],
		[0.07, m([WIDE, {"hip": Vector2(0, 0), "lean": 0.05, "twist": 0.0, "yaw": 0.75, "head": 0.0, "CF": 0.9, "LK": Vector3(-0.10, 0.34, 0.10), "RK": Vector3(0.12, 0.40, 0.10)}])],
		[0.20, m([WIDE, {"hip": Vector2(0, 0), "lean": 0.0, "twist": 0.0, "yaw": -2.10, "head": 0.0, "CF": 1.62, "LK": Vector3(-0.06, 0.26, 0.09), "RK": Vector3(0.10, 0.36, 0.09)}])],
		[0.32, m([WIDE, {"hip": Vector2(0, 0), "lean": 0.0, "twist": 0.0, "yaw": -4.90, "head": 0.0, "CF": 1.62, "LK": Vector3(-0.06, 0.26, 0.09), "RK": Vector3(0.10, 0.36, 0.09)}])],
		[0.46, {"yaw": -6.783, "hip": Vector2(0, 0)}]],
	# The near leg swung up over his head and chopped down in front of him.
	"HEEL DOWN": [[0.0, null],
		[0.075, m([POCKET, {"lean": -0.30, "twist": 0.10, "yaw": -0.28, "head": 0.1, "LA": Vector3(-0.35, -0.40, 0.84), "LF": Vector3(-0.30, -0.10, 0.95), "LK": Vector3(-0.06, 0.40, 0.10), "RK": Vector3(0.42, 1.30, 0.06)}])],
		[0.14, m([POCKET, {"lean": -0.42, "twist": 0.10, "yaw": -0.24, "head": 0.1, "LA": Vector3(-0.35, -0.30, 0.88), "LF": Vector3(-0.30, 0.0, 0.95), "LK": Vector3(-0.06, 0.40, 0.10), "RK": Vector3(0.40, 1.60, 0.06)}])],
		[0.21, m([POCKET, {"lean": 0.28, "twist": 0.25, "yaw": -0.22, "head": 0.25, "LA": Vector3(-0.60, -0.30, 0.74), "LF": Vector3(-0.70, -0.20, 0.68), "LK": Vector3(-0.16, 0.44, 0.10), "RK": Vector3(0.80, 0.50, 0.06)}])],
		[0.29, m([POCKET, {"lean": 0.32, "twist": 0.25, "yaw": -0.22, "head": 0.25, "LA": Vector3(-0.60, -0.30, 0.74), "LF": Vector3(-0.70, -0.20, 0.68), "LK": Vector3(-0.16, 0.44, 0.10), "RK": Vector3(0.74, 0.36, 0.06)}])],
		[0.44, null]],
	# A look back over his shoulder, and one boot driven straight out behind him.
	"OVER THE SHOULDER": [[0.0, null],
		[0.07, m([POCKET, {"lean": 0.30, "twist": 0.30, "yaw": -0.20, "HY": 0.9, "head": -0.1, "LA": Vector3(0.35, -0.70, 0.62), "LF": Vector3(0.70, -0.10, 0.30), "LK": Vector3(0.10, 0.50, 0.10), "RK": Vector3(0.10, 0.52, 0.09)}])],
		[0.125, m([POCKET, {"lean": 0.72, "twist": 0.45, "yaw": -0.14, "HY": 1.25, "head": -0.45, "LA": Vector3(0.55, -0.50, 0.66), "LF": Vector3(0.80, 0.10, 0.40), "LK": Vector3(0.16, 0.46, 0.10), "RK": Vector3(-0.80, 0.80, 0.06)}])],
		[0.23, m([POCKET, {"lean": 0.70, "twist": 0.45, "yaw": -0.14, "HY": 1.25, "head": -0.45, "LA": Vector3(0.55, -0.50, 0.66), "LF": Vector3(0.80, 0.10, 0.40), "LK": Vector3(0.16, 0.46, 0.10), "RK": Vector3(-0.78, 0.77, 0.06)}])],
		[0.44, null]],
	# Head down, one boot straight up, the coat hanging over his shoulders.
	"LOOKING UP": [[0.0, null],
		[0.10, m([UPSIDE, {"LK": Vector3(0.16, 0.62, 0.10), "RK": Vector3(0.02, 0.20, 0.06)}])],
		[0.15, m([UPSIDE, {"LK": Vector3(0.18, 0.66, 0.10), "RK": Vector3(0.0, -0.30, 0.05), "hip": Vector2(0, 0.16)}])],
		[0.27, m([UPSIDE, {"LK": Vector3(0.18, 0.66, 0.10), "RK": Vector3(0.0, -0.30, 0.05), "hip": Vector2(0, 0.16)}])],
		[0.46, {"spin": TAU, "hip": Vector2(0, 0)}]],
	# Upright, both boots together, chin down, hands in his pockets, the coat streaming up.
	"LOOKING DOWN": [[0.0, null],
		[0.10, m([POCKET, L_POCKET, {"lean": 0.20, "twist": 0.0, "yaw": -0.38, "head": 0.30, "CF": 0.6, "LK": Vector3(0.04, 0.50, 0.09), "RK": Vector3(0.10, 0.54, 0.09)}])],
		[0.16, m([POCKET, L_POCKET, {"lean": 0.04, "twist": 0.0, "yaw": -0.38, "head": 0.60, "CF": 2.1, "LK": Vector3(0.0, 0.146, 0.05), "RK": Vector3(0.055, 0.146, 0.05), "LP": 0.0, "RP": 0.0, "GW": 1.0}])],
		[0.62, m([POCKET, L_POCKET, {"lean": 0.04, "twist": 0.0, "yaw": -0.38, "head": 0.60, "CF": 2.1, "LK": Vector3(0.0, 0.146, 0.05), "RK": Vector3(0.055, 0.146, 0.05), "LP": 0.0, "RP": 0.0, "GW": 1.0}])],
		[0.70, null]],
	# ---- specials ----
	# The shard held up beside his face in the near hand; the other hand stays out of sight.
	"Glint": [[0.0, null],
		[0.09, m([L_POCKET, {"hip": Vector2(-0.03, -0.04), "lean": -0.06, "twist": 0.30, "yaw": -0.45, "head": 0.0, "RA": Vector3(0.45, -0.20, 0.55), "RF": Vector3(0.40, 0.88, -0.10), "RH": Vector3(0.3, 0.95, 0.0)}])],
		[0.16, m([STEP, L_POCKET, {"hip": Vector2(0.04, -0.04), "lean": 0.02, "twist": 0.45, "yaw": -0.32, "head": 0.05, "RA": Vector3(0.78, 0.10, 0.45), "RF": Vector3(0.62, 0.76, 0.0), "RH": Vector3(0.5, 0.85, 0.1)}])],
		[0.34, m([STEP, L_POCKET, {"hip": Vector2(0.04, -0.04), "lean": 0.02, "twist": 0.42, "yaw": -0.32, "head": 0.05, "RA": Vector3(0.76, 0.08, 0.45), "RF": Vector3(0.62, 0.76, 0.0), "RH": Vector3(0.5, 0.85, 0.1)}])],
		[0.50, null]],
	# Leaning into it as he goes to smoke, and stepping out of it with the coat still settling.
	"Smoke Drift": [[0.0, null],
		[0.07, m([{"hip": Vector2(0.06, -0.12), "lean": 0.50, "twist": -0.20, "yaw": -0.20, "head": -0.30, "LA": Vector3(-0.70, -0.55, 0.40), "LF": Vector3(-0.80, -0.45, 0.30), "RA": Vector3(-0.60, -0.65, 0.42), "RF": Vector3(-0.72, -0.55, 0.36), "LK": Vector3(0.30, 0.20, 0.09), "RK": Vector3(-0.38, 0.30, 0.10), "CX": -0.8}])],
		[0.36, m([{"hip": Vector2(0.06, -0.12), "lean": 0.50, "twist": -0.20, "yaw": -0.20, "head": -0.30, "LA": Vector3(-0.70, -0.55, 0.40), "LF": Vector3(-0.80, -0.45, 0.30), "RA": Vector3(-0.60, -0.65, 0.42), "RF": Vector3(-0.72, -0.55, 0.36), "LK": Vector3(0.30, 0.20, 0.09), "RK": Vector3(-0.38, 0.30, 0.10), "CX": -0.8}])],
		[0.43, m([WIDE, STEP, {"hip": Vector2(-0.02, -0.08), "lean": -0.12, "twist": 0.0, "yaw": -0.55, "head": 0.1, "CF": 1.30}])],
		[0.52, m([WIDE, STEP, {"hip": Vector2(-0.02, -0.06), "lean": -0.10, "twist": 0.0, "yaw": -0.55, "head": 0.1, "CF": 0.9}])],
		[0.66, null]],
	# Rising on the smoke: arms a little out, palms down, the coat spread, one knee up.
	"Updraft": [[0.0, null],
		[0.06, m([{"hip": Vector2(0, -0.16), "lean": 0.25, "twist": 0.0, "yaw": -0.42, "head": 0.2, "CF": 0.0, "LA": Vector3(-0.10, -0.90, 0.42), "LF": Vector3(0.10, -0.90, 0.42), "RA": Vector3(-0.10, -0.90, 0.42), "RF": Vector3(0.10, -0.90, 0.42)}])],
		[0.14, m([{"hip": Vector2(0, 0), "lean": -0.10, "twist": 0.10, "yaw": -0.42, "head": -0.25, "CF": 1.25, "LA": Vector3(-0.15, -0.55, 0.82), "LF": Vector3(-0.05, -0.75, 0.66), "LH": Vector3(0, -0.9, 0.4), "RA": Vector3(-0.10, -0.55, 0.82), "RF": Vector3(0.0, -0.75, 0.66), "RH": Vector3(0, -0.9, 0.4), "LK": Vector3(-0.10, 0.18, 0.09), "RK": Vector3(0.16, 0.50, 0.10)}])],
		[0.46, m([{"hip": Vector2(0, 0), "lean": -0.10, "twist": 0.10, "yaw": -0.42, "head": -0.25, "CF": 1.10, "LA": Vector3(-0.15, -0.55, 0.82), "LF": Vector3(-0.05, -0.75, 0.66), "LH": Vector3(0, -0.9, 0.4), "RA": Vector3(-0.10, -0.55, 0.82), "RF": Vector3(0.0, -0.75, 0.66), "RH": Vector3(0, -0.9, 0.4), "LK": Vector3(-0.10, 0.18, 0.09), "RK": Vector3(0.16, 0.50, 0.10)}])],
		[0.64, null]],
	# He leans in, chin down, one finger on the frame of his glasses.
	"About Face": [[0.0, null],
		[0.09, m([STEP, L_POCKET, {"hip": Vector2(0.06, -0.06), "lean": 0.26, "twist": 0.20, "yaw": -0.40, "head": 0.18, "RA": Vector3(0.50, -0.30, 0.55), "RF": Vector3(0.30, 0.92, -0.25), "RH": Vector3(0.1, 0.9, -0.4)}])],
		[0.15, m([STEP, L_POCKET, {"hip": Vector2(0.13, -0.07), "lean": 0.40, "twist": 0.25, "yaw": -0.34, "head": 0.05, "RA": Vector3(0.55, -0.22, 0.55), "RF": Vector3(0.28, 0.93, -0.25), "RH": Vector3(0.1, 0.9, -0.4)}])],
		[0.34, m([STEP, L_POCKET, {"hip": Vector2(0.13, -0.07), "lean": 0.38, "twist": 0.25, "yaw": -0.34, "head": 0.05, "RA": Vector3(0.55, -0.22, 0.55), "RF": Vector3(0.28, 0.93, -0.25), "RH": Vector3(0.1, 0.9, -0.4)}])],
		[0.50, null],
		[0.80, null]],
	# Too soon: he only touches the frame and lets his hand drop.
	"Lenses Dim": [[0.0, null],
		[0.10, m([L_POCKET, {"head": 0.2, "RA": Vector3(0.45, -0.35, 0.55), "RF": Vector3(0.30, 0.90, -0.25), "RH": Vector3(0.1, 0.9, -0.4)}])],
		[0.20, m([L_POCKET, {"head": 0.2, "RA": Vector3(0.45, -0.35, 0.55), "RF": Vector3(0.30, 0.90, -0.25), "RH": Vector3(0.1, 0.9, -0.4)}])],
		[0.34, null]],
	}
