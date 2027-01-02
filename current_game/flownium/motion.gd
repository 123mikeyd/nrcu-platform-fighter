extends "res://flownium/poses.gd"
## Flownium's own motion: three bearings (light and bouncing, ready, planted and heavy), the run, jump, crouch,
## flinch and tumble of each, and the key poses of every move. Channels are explained in poses.gd.
## Right arm and right leg are the camera side (z > 0). The big gauntlet of stage 1 is on the right arm.
const MOVES = preload("res://flownium/moves.gd")
const K := 1.19               # his leg over the 0.70 m leg the stride numbers were written for

const STAND := {
	1: {"turn": 0.55, "lean": 0.12, "hip": Vector3(0, 0.0, 0), "LK": Vector3(0.20, 0, -0.10), "RK": Vector3(-0.20, 0, 0.13), "LP": 0.10, "RP": 0.30,
		"LA": Vector3(0.40, -0.85, -0.22), "LF": Vector3(0.50, 0.82, 0.15), "RA": Vector3(-0.28, -0.93, 0.22), "RF": Vector3(0.72, -0.62, 0.05), "head": Vector3(0.06, 0.1, 0)},
	2: {"turn": 0.42, "lean": 0.10, "hip": Vector3(0, -0.03, 0), "LK": Vector3(0.24, 0, -0.14), "RK": Vector3(-0.22, 0, 0.16), "RP": 0.12,
		"LA": Vector3(0.10, -0.96, -0.28), "LF": Vector3(0.62, -0.74, -0.02), "RA": Vector3(-0.18, -0.95, 0.32), "RF": Vector3(0.58, -0.80, 0.08), "head": Vector3(0.03, 0.1, 0)},
	3: {"turn": 0.62, "lean": 0.12, "hip": Vector3(0.04, -0.17, 0), "LK": Vector3(0.36, 0, -0.24), "RK": Vector3(-0.34, 0, 0.26),
		"LA": Vector3(-0.10, -0.85, -0.50), "LF": Vector3(0.70, -0.55, -0.05), "RA": Vector3(0.10, -0.85, 0.50), "RF": Vector3(0.86, -0.22, 0.05), "head": Vector3(0.04, 0.16, 0)}}
# bounce of the hips, lean, arm swing [left, right], elbow bend [left, right], stride length
const GAIT := {
	1: {"bounce": 1.35, "lean": 1.05, "arm": [1.0, 0.55], "bend": [1.0, 0.62], "stride": 1.0, "drop": 0.0},
	2: {"bounce": 1.0, "lean": 1.0, "arm": [0.85, 0.85], "bend": [0.86, 0.86], "stride": 1.0, "drop": -0.01},
	3: {"bounce": 0.55, "lean": 1.25, "arm": [0.85, 0.85], "bend": [0.72, 0.72], "stride": 0.90, "drop": -0.04}}
const RISE := {
	1: {"turn": 0.5, "lean": 0.10, "LK": Vector3(0.22, 0.44, -0.10), "RK": Vector3(-0.14, 0.16, 0.12), "RP": 0.5, "LA": Vector3(0.35, -0.80, -0.30), "LF": Vector3(0.45, 0.85, 0.15), "RA": Vector3(-0.20, -0.95, 0.25), "RF": Vector3(0.35, -0.92, 0.10), "air": 1.0},
	2: {"turn": 0.4, "lean": 0.08, "LK": Vector3(0.26, 0.40, -0.12), "RK": Vector3(-0.08, 0.14, 0.14), "RP": 0.5, "LA": Vector3(0.30, -0.82, -0.40), "LF": Vector3(0.62, 0.60, 0.10), "RA": Vector3(0.10, -0.90, 0.36), "RF": Vector3(0.72, 0.40, 0.05), "head": Vector3(-0.10, 0.1, 0), "air": 1.0},
	3: {"turn": 0.3, "lean": -0.06, "LK": Vector3(0.10, 0.10, -0.12), "RK": Vector3(-0.06, 0.03, 0.14), "LP": 0.5, "RP": 0.5, "LA": Vector3(-0.10, -0.92, -0.42), "LF": Vector3(0.0, -0.98, -0.30), "RA": Vector3(-0.10, -0.92, 0.46), "RF": Vector3(0.0, -0.98, 0.32), "head": Vector3(-0.12, 0.1, 0), "air": 1.0}}
const FALL := {
	1: {"turn": 0.5, "lean": 0.16, "LK": Vector3(0.12, 0.12, -0.15), "RK": Vector3(-0.22, 0.32, 0.15), "LA": Vector3(0.15, 0.10, -0.95), "LF": Vector3(0.30, 0.70, -0.60), "RA": Vector3(-0.15, -0.85, 0.50), "RF": Vector3(0.10, -0.95, 0.35), "head": Vector3(0.2, 0.1, 0), "air": 1.0},
	2: {"turn": 0.4, "lean": 0.12, "LK": Vector3(0.16, 0.10, -0.17), "RK": Vector3(-0.20, 0.26, 0.17), "LA": Vector3(0.10, -0.30, -0.95), "LF": Vector3(0.30, 0.30, -0.90), "RA": Vector3(0.10, -0.30, 0.95), "RF": Vector3(0.30, 0.30, 0.90), "head": Vector3(0.2, 0.1, 0), "air": 1.0},
	3: {"turn": 0.3, "lean": 0.05, "LK": Vector3(0.20, 0.20, -0.22), "RK": Vector3(-0.16, 0.10, 0.24), "LA": Vector3(0.0, -0.72, -0.72), "LF": Vector3(0.22, -0.75, -0.60), "RA": Vector3(0.0, -0.72, 0.72), "RF": Vector3(0.22, -0.75, 0.60), "head": Vector3(0.18, 0.1, 0), "air": 1.0}}
# The mid-air jump: a blast from what he wears. Gauntlet punched down; both gauntlets down; boots.
const SECOND := {
	1: {"lean": -0.05, "side": 0.22, "LK": Vector3(0.22, 0.56, -0.10), "RK": Vector3(0.10, 0.48, 0.12), "LA": Vector3(0.2, 0.85, -0.4), "LF": Vector3(0.1, 0.95, -0.2), "RA": Vector3(0.08, -1, 0.12), "RF": Vector3(0.04, -1, 0.06), "head": Vector3(0.25, 0.1, 0), "air": 1.0},
	2: {"lean": -0.18, "LK": Vector3(0.05, 0.0, -0.10), "RK": Vector3(-0.05, 0.02, 0.12), "LP": 0.8, "RP": 0.8, "LA": Vector3(0.05, -1, -0.24), "LF": Vector3(0.02, -1, -0.12), "RA": Vector3(0.05, -1, 0.28), "RF": Vector3(0.02, -1, 0.14), "head": Vector3(-0.3, 0.1, 0), "air": 1.0},
	3: {"lean": -0.22, "LK": Vector3(0.02, 0.0, -0.07), "RK": Vector3(-0.02, 0.0, 0.09), "LP": 0.9, "RP": 0.9, "LA": Vector3(0.0, 0.12, -1), "LF": Vector3(0.05, 0.05, -1), "RA": Vector3(0.0, 0.12, 1), "RF": Vector3(0.05, 0.05, 1), "head": Vector3(-0.25, 0.1, 0), "air": 1.0}}
const HOVER := {"lean": -0.04, "LK": Vector3(0.05, 0.05, -0.10), "RK": Vector3(-0.05, 0.0, 0.12), "LP": 0.7, "RP": 0.7, "LA": Vector3(0.0, -0.72, -0.70), "LF": Vector3(0.05, -0.80, -0.60), "RA": Vector3(0.0, -0.72, 0.70), "RF": Vector3(0.05, -0.80, 0.60), "air": 1.0}
const CROUCH := {
	1: {"turn": 0.5, "lean": 0.50, "hip": Vector3(0.02, -0.34, 0), "LK": Vector3(0.26, 0, -0.14), "RK": Vector3(-0.28, 0, 0.17), "RP": 0.75, "head": Vector3(-0.30, 0.1, 0),
		"LA": Vector3(0.45, -0.70, -0.25), "LF": Vector3(0.40, 0.88, 0.20), "RA": Vector3(0.10, -0.96, 0.24), "RF": Vector3(0.78, -0.55, 0.05)},
	2: {"turn": 0.4, "lean": 0.46, "hip": Vector3(0.0, -0.36, 0), "LK": Vector3(0.30, 0, -0.17), "RK": Vector3(-0.30, 0, 0.19), "RP": 0.75, "head": Vector3(-0.28, 0.1, 0),
		"LA": Vector3(0.40, -0.86, -0.22), "LF": Vector3(0.88, -0.10, 0.10), "RA": Vector3(0.22, -0.92, 0.30), "RF": Vector3(0.90, -0.22, 0.0)},
	3: {"turn": 0.3, "lean": 0.42, "hip": Vector3(0.04, -0.52, 0), "LK": Vector3(0.30, 0, -0.20), "RK": Vector3(-0.42, 0, 0.22), "RP": 1.0, "head": Vector3(-0.20, 0.1, 0),
		"LA": Vector3(0.50, -0.80, -0.20), "LF": Vector3(0.72, -0.25, 0.30), "RA": Vector3(0.34, -0.92, 0.22), "RF": Vector3(0.26, -0.96, 0.05)}}
# Hit from in front: head and chest snap back, the arms are thrown open, a knee gives.
const HURT_FRONT := {"lean": -0.42, "twist": 0.28, "hip": Vector3(-0.07, -0.09, 0), "head": Vector3(-0.42, 0.25, 0.15),
	"LA": Vector3(0.25, -0.55, -0.80), "LF": Vector3(0.60, 0.30, -0.55), "RA": Vector3(0.05, -0.60, 0.80), "RF": Vector3(0.55, 0.20, 0.65)}
const HURT_BACK := {"lean": 0.48, "twist": -0.2, "hip": Vector3(0.08, -0.10, 0), "head": Vector3(0.45, 0.0, -0.1),
	"LA": Vector3(0.45, -0.45, -0.75), "LF": Vector3(0.75, 0.10, -0.40), "RA": Vector3(0.40, -0.50, 0.75), "RF": Vector3(0.70, 0.05, 0.50)}
const SHRUG := {"lean": -0.07, "twist": 0.10, "head": Vector3(-0.08, 0.12, 0.06)}       # the heavy suit taking a light hit
# Launched: thrown off his feet, he rolls backwards with knees up and arms loose; stage 3 sprawls in its armour.
const TUCK := {
	1: {"lean": 0.70, "head": Vector3(0.45, 0, 0), "hip": Vector3(0, 0.25, 0), "LK": Vector3(0.30, 0.62, -0.11), "RK": Vector3(0.22, 0.52, 0.13), "LA": Vector3(0.55, -0.55, -0.55), "LF": Vector3(0.35, 0.45, 0.55), "RA": Vector3(0.30, -0.85, 0.45), "RF": Vector3(0.70, -0.30, 0.20), "air": 1.0},
	2: {"lean": 0.62, "head": Vector3(0.40, 0, 0), "hip": Vector3(0, 0.25, 0), "LK": Vector3(0.32, 0.58, -0.13), "RK": Vector3(0.20, 0.48, 0.15), "LA": Vector3(0.50, -0.50, -0.70), "LF": Vector3(0.60, 0.35, 0.10), "RA": Vector3(0.50, -0.50, 0.70), "RF": Vector3(0.60, 0.35, -0.10), "air": 1.0},
	3: {"lean": 0.25, "head": Vector3(0.30, 0, 0), "hip": Vector3(0, 0.20, 0), "LK": Vector3(0.36, 0.34, -0.24), "RK": Vector3(-0.10, 0.22, 0.26), "LA": Vector3(0.10, 0.25, -0.95), "LF": Vector3(0.35, 0.45, -0.80), "RA": Vector3(-0.10, -0.20, 0.95), "RF": Vector3(0.20, -0.10, 0.95), "air": 1.0}}

var clock := 0.0
var stride := 0.0
var pace := 0.0
var airy := 0.0
var squat := 0.0
var dip := 0.0
var ouch := 0.0
var idle_time := 0.0
var habit := 0.0           # 0-1 through the idle gesture, 0 when he is not doing it
var habit_fired := false
var roll_on := false
var roll_span := 0.6
var roll_turns := 1.0
var roll_way := -1.0
var roll_angle := 0.0
var roll_fade := 0.0

func base_pose(dt: float) -> Dictionary:
	var st: int = actor.stage
	var grounded: bool = actor.is_grounded()
	var speed := absf(actor.velocity.x)
	clock += dt
	pace = move_toward(pace, clampf(speed / 6.0, 0, 1) if grounded else 0.0, dt * 9.0)
	airy = move_toward(airy, 0.0 if grounded else 1.0, dt * 12.0)
	var ducking: bool = grounded and actor.crouch_held and actor.hitstun <= 0.0 and (actor.normal().get("low", false) or (speed < 0.5 and actor.move_name == ""))
	squat = move_toward(squat, 1.0 if ducking else 0.0, dt * 9.0)
	var land_time := float(actor.tier().land)
	dip = clampf(1.0 - actor.land_clock / land_time, 0.0, 1.0) if grounded else 0.0
	ouch = move_toward(ouch, 1.0 if actor.hitstun > 0 else 0.0, dt * (30.0 if actor.hitstun > 0 else 7.0))
	var pose := full(STAND[st])
	var still: bool = grounded and speed < 0.3 and actor.move_name == "" and actor.hitstun <= 0.0 and squat <= 0.0 and not actor.charging
	idle_time = idle_time + dt if still else 0.0
	_idle(pose, st)
	if grounded and speed > 0.15:
		pose = blend(pose, _gait(dt, speed, st), smoothstep(0.1, 1.6, speed))
	if dip > 0.0: pose = blend(pose, CROUCH[st], sin(dip * PI * 0.5) * (0.75 if st == 3 else 0.5) * (1.0 - smoothstep(2.0, 6.0, speed) * 0.7))
	if squat > 0.0: pose = blend(pose, CROUCH[st], smoothstep(0.0, 1.0, squat))
	if airy > 0.0:
		var air := blend(full(RISE[st], pose), FALL[st], smoothstep(2.5, -5.0, actor.velocity.y))
		if actor.hovering: air = blend(air, HOVER, 1.0); air.hip = Vector3(0, 0.03 * sin(clock * 9.0), 0)
		var second := 1.0 - smoothstep(0.16, 0.42, actor.dj_clock)
		if second > 0.0: air = blend(air, SECOND[st], smoothstep(0.0, 0.06, actor.dj_clock) * second)
		pose = blend(pose, air, airy)
	if ouch > 0.0: pose = blend(pose, HURT_FRONT if actor.hurt_side > 0.0 else HURT_BACK, ouch)
	if actor.armour_flash > 0.0: pose = blend(pose, SHRUG, sin(actor.armour_flash / 0.18 * PI))
	return _tumble(pose, dt, st)

## Each bearing has its own life while he stands, and one gesture that is his habit in that stage.
func _idle(pose: Dictionary, st: int) -> void:
	var beat := 0.0
	match st:
		1:      # light on his toes, the heavy gauntlet riding the bounce
			beat = absf(sin(clock * 5.4))
			pose.hip += Vector3(0.012 * sin(clock * 2.7), 0.035 * beat - 0.012, 0)
			pose.LP = 0.10 + 0.22 * beat; pose.RP = 0.30 + 0.22 * beat
			pose.RF += Vector3(0, -0.10 * beat, 0)
			pose.LF += Vector3(0.05 * sin(clock * 2.7), 0, 0)
		2:      # ready: weight shifting, gauntlets breathing
			beat = sin(clock * 2.3)
			pose.lean += 0.018 * beat
			pose.hip += Vector3(0.010 * sin(clock * 1.15), 0.008 * beat, 0)
			pose.LF += Vector3(0, 0.05 * beat, 0); pose.RF += Vector3(0, 0.04 * beat, 0)
		3:      # planted: only the chest moves
			beat = sin(clock * 1.5)
			pose.lean += 0.010 * beat
			pose.RA += Vector3(0, 0, 0.02 * beat); pose.LA += Vector3(0, 0, -0.02 * beat)
	var period: float = [0.0, 3.2, 3.8, 4.6][st]; var length: float = [0.0, 0.9, 1.1, 1.5][st]
	var t := fposmod(idle_time, period) - (period - length)
	habit = clampf(t / length, 0.0, 1.0) if idle_time > period - length and t > 0.0 else 0.0
	if habit <= 0.0:
		habit_fired = false
		return
	var w := sin(habit * PI)
	match st:
		1:      # revs the rocket fist: elbow pulled back, a pump, a puff from the cuff
			var pump := smoothstep(0.35, 0.50, habit) * (1.0 - smoothstep(0.55, 0.80, habit))
			blend_into(pose, {"RA": Vector3(-0.75, -0.55, 0.35), "RF": Vector3(0.85, 0.30, 0.15), "twist": 0.30}, smoothstep(0.0, 0.3, habit) * (1.0 - smoothstep(0.75, 1.0, habit)))
			blend_into(pose, {"RA": Vector3(-0.35, -0.80, 0.30), "RF": Vector3(0.95, 0.10, 0.05), "twist": 0.05}, pump)
			if habit > 0.42 and not habit_fired:
				habit_fired = true; actor.habit_fx(1)
		2:      # knocks the two gauntlets together in front of his chest
			var meet := smoothstep(0.15, 0.42, habit) * (1.0 - smoothstep(0.62, 0.95, habit))
			blend_into(pose, {"LA": Vector3(0.42, -0.72, -0.52), "LF": Vector3(0.42, 0.42, 0.80), "RA": Vector3(0.30, -0.78, 0.55), "RF": Vector3(0.45, 0.45, -0.77), "lean": 0.06, "head": Vector3(0.12, 0.1, 0)}, meet)
			if habit > 0.42 and not habit_fired:
				habit_fired = true; actor.habit_fx(2)
		3:      # rolls his head and squares the shoulders; the plates settle
			pose.head += Vector3(0.10 * w, 0, 0.42 * sin(habit * TAU))
			pose.twist += 0.14 * sin(habit * TAU)
			pose.hip += Vector3(0, -0.02 * w, 0)
			blend_into(pose, {"LA": Vector3(0.0, -0.85, -0.52), "RA": Vector3(-0.05, -0.85, 0.54)}, w)
			if habit > 0.5 and not habit_fired:
				habit_fired = true; actor.habit_fx(3)

static func blend_into(pose: Dictionary, over: Dictionary, w: float) -> void:
	var mixed := blend(pose, over, w)
	for k in over: pose[k] = mixed[k]

# One full pair of steps. A planted foot moves back at exactly ground speed. Speed is gained with longer
# strides and time in the air, not by pedalling faster.
func _gait(dt: float, speed: float, st: int) -> Dictionary:
	var g: Dictionary = GAIT[st]
	var top: float = 8.5 * float(actor.tier().speed)
	var jog := smoothstep(1.6, 6.0, speed)
	var sprint := smoothstep(top + 0.3, top * 1.28, speed)
	var length := lerpf(lerpf(0.95, 1.35, clampf(speed / 1.6, 0, 1)), lerpf(3.25, 3.95, sprint), jog) * K * float(g.stride)
	var front := lerpf(0.27, lerpf(0.27, 0.32, sprint), jog) * K
	var behind := lerpf(0.33, lerpf(0.42, 0.47, sprint), jog) * K
	var down := clampf((front + behind) / length, 0.12, 0.62)
	stride = fposmod(stride + speed * dt / length, 1.0)
	var rise := lerpf(0.055, 0.12, jog) * K
	var kick := lerpf(0.06, lerpf(0.27, 0.36, sprint), jog) * K
	var out := {}
	for side in ["L", "R"]:
		var p := fposmod(stride + (0.5 if side == "R" else 0.0), 1.0)
		var x: float; var y: float; var pitch: float
		if p < down:
			var u := p / down
			x = lerpf(front, -behind, u)
			y = rise * smoothstep(0.5, 1.0, u)
			pitch = lerpf(lerpf(-0.30, -0.08, jog) * (1.0 - smoothstep(0.0, 0.18, u)), 0.75, smoothstep(0.5, 1.0, u))
		else:
			var u := (p - down) / (1.0 - down)
			var pull := -(front + behind) / down * (1.0 - down) * lerpf(0.45, 0.24, jog)
			var u2 := u * u; var u3 := u2 * u
			x = -behind * (2 * u3 - 3 * u2 + 1) + front * (3 * u2 - 2 * u3) + pull * (u3 - 2 * u2 + u) + pull * (u3 - u2)
			y = rise * (1.0 - smoothstep(0.0, 0.8, u)) + kick * sin(PI * pow(u, 0.72))
			pitch = lerpf(0.75, lerpf(-0.30, -0.08, jog), smoothstep(0.15, 0.85, u))
		out[side + "K"] = Vector3(x, y, (-1.0 if side == "L" else 1.0) * lerpf(0.10, 0.085, jog))
		out[side + "P"] = pitch
	var swing := cos(TAU * stride)                        # 1 as the left foot lands in front
	var beat := cos(2.0 * TAU * (stride - down * 0.5))    # 1 with a leg straight under him
	var lift := lerpf(0.012 * beat, -0.036 * float(g.bounce) * beat, jog)
	out.hip = Vector3(lerpf(0.0, 0.05, jog), lerpf(-0.035, -0.060, jog) + lift + float(g.drop) * jog, 0) * K
	out.lean = (lerpf(0.04, lerpf(0.22, 0.38, sprint), jog) + 0.025 * beat * jog) * float(g.lean)
	out.turn = lerpf(float(STAND[st].turn), lerpf(0.30, 0.18, sprint), jog)
	out.head = Vector3(lerpf(0.0, lerpf(-0.06, -0.16, sprint), jog) + 0.05 * beat, 0.08, 0)
	var pelvis := lerpf(0.13, 0.20, jog) * swing
	out.hipr = Vector3(0, pelvis, lerpf(0.055, 0.035, jog) * sin(TAU * stride))
	out.twist = -lerpf(0.10, 0.26, jog) * swing - pelvis
	# Arms answer the opposite leg. A gauntlet is heavy: it hangs lower and swings less.
	for n in 2:
		var side: String = ["L", "R"][n]
		var s := swing if side == "R" else -swing
		var amount: float = g.arm[n]; var fold: float = g.bend[n]
		var a := (lerpf(0.0, -0.18, jog) + lerpf(0.38, lerpf(0.72, 0.95, sprint), jog) * s) * amount
		var bend := lerpf(0.35 + 0.15 * s, 1.55 + 0.28 * s, jog) * fold
		var z := -1.0 if side == "L" else 1.0
		out[side + "A"] = Vector3(sin(a), -cos(a), z * lerpf(0.20, 0.30, jog))
		out[side + "F"] = Vector3(sin(a + bend), -cos(a + bend), -z * lerpf(-0.04, 0.16, jog))
		out[side + "H"] = Vector3.ZERO
	return out

## Launched: one backward roll (two when he is sent reeling), opening out before control returns.
func _tumble(pose: Dictionary, dt: float, st: int) -> Dictionary:
	var launched: bool = actor.tumble != null and actor.tumble.active
	if launched and not roll_on:
		roll_on = true
		roll_span = clampf(actor.hitstun + actor.tumble.clock, 0.30, 1.6) * (0.92 if st != 3 else 1.0)
		roll_turns = 2.0 if actor.tumble.reeling else 1.0
		var back: float = -signf(actor.velocity.x * actor.facing) if absf(actor.velocity.x) > 0.3 else 1.0
		roll_way = -back          # thrown backwards he rolls backwards
	if roll_on:
		var t: float = actor.tumble.clock if launched else roll_span
		var u := clampf(t / roll_span, 0.0, 1.0)
		roll_angle = roll_way * TAU * roll_turns * smoothstep(0.0, 1.0, u)
		var tuck := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.72, 1.0, u))
		pose = blend(pose, TUCK[st], tuck)
		pose.air = 1.0
		if not launched:
			roll_on = false
			roll_fade = wrapf(roll_angle, -PI, PI)
			roll_angle = 0.0
	if not roll_on and absf(roll_fade) > 0.001:
		roll_fade = move_toward(roll_fade, 0.0, dt * 14.0)
	pose.flip = float(pose.flip) + roll_angle + roll_fade
	return pose

func apply(dt: float, move: String, move_clock: float) -> void:
	var pose := base_pose(dt)
	var keys: Array = MOVES.keys_for(actor, move)
	if not keys.is_empty(): pose = keyed(pose, keys, move_clock)
	for taunt in [actor.summon_warmup, actor.accepted_taunt]:
		if taunt and taunt.active:
			pose = keyed(pose, MOVES.TAUNT, taunt.elapsed)
			break
	write(pose)

func reset() -> void:
	roll_on = false; roll_angle = 0.0; roll_fade = 0.0
	ouch = 0.0; squat = 0.0; airy = 0.0; dip = 0.0; idle_time = 0.0
