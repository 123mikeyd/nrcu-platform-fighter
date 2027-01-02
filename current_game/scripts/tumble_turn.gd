extends RefCounted
# The timing behind two shared body animations: the tumble of a launched fighter and the
# mid-air jump. It poses nothing and changes nothing in the fighter. It reads the launch
# (scripts/launch_tumble.gd owns the flight) and is told when the second jump fires; the
# fighter's own pose code asks it how far the body has turned and how far each pose is in.
#   tumble   thrown back -> tuck -> roll about the hips, away from the hit (one turn, two on
#            a reel) -> open out, upright again before he lands or control returns
#   hop      knees snap up -> legs drive down and arms go up -> settles into the rise
# Used by quark/poses.gd (Quark and every newcomer on the shared body), fleet/reactions.gd
# (Fleety and RealtimeUK) and scripts/bobo_player.gd (Hermes Crab's curled ball).
const THROWN := 0.10        # seconds thrown back before the tuck (a fifth of a short flight)
const TUCK_IN := 0.12       # seconds to fold into the tuck
const OPEN := 0.17          # the body starts to open this long before the end (a third of a short flight)
const UPRIGHT := 0.04       # and has finished turning this long before it
const PLAN_RATE := 36.5     # rad/s: a flight too short for a turn at this rate gets one turn fewer
const MAX_RATE := 40.0      # rad/s: never spins faster, even if the flight is cut short
const SPIN_UP := 500.0      # rad/s per second
const EASE_OUT := 30.0      # rad/s back to upright the short way, if the flight ends mid-turn
const HOP_UP := 0.07
const HOP_DOWN := 0.12
const HOP_SETTLE := 0.11

var actor
var on := false
var clock := 0.0            # seconds since the launch
var turns := 0
var angle := 0.0            # radians turned so far
var rate := 0.0
var way := -1.0             # which way he was sent, in the world; the head leads that way
var left := 0.0             # estimated seconds until he lands or control returns
var thrown := 0.0           # pose weights, 0-1: each is laid over the one before
var tuck := 0.0
var open := 0.0
var hop := -1.0             # seconds since the second jump, -1 when it is not playing
var hold := 0.0             # a fighter whose own launch reaction plays first: the turn waits this long (Hermes Crab)
var floor_y := -1.0e6       # world height of the ground under him while he is launched (far below if there is none)
var thrown_for := THROWN    # this flight's own timing
var open_for := OPEN
var _seen := 0

func setup(a) -> void:
	actor = a

# Radians the body is turned, in his own frame: forward is +. He rolls backward, away from the hit.
func spin() -> float:
	return angle * way * float(actor.facing)

func update(dt: float) -> void:
	var t = actor.get("tumble")
	var now: bool = t != null and t.active
	var tick := Engine.get_physics_frames()
	if now:
		if not on: _begin(t)
		var step: float = maxf(0.0, float(t.clock) - clock)
		clock = t.clock
		left = _time_left(t)
		thrown = clampf(clock / 0.04, 0.0, 1.0)
		tuck = smoothstep(0.0, minf(TUCK_IN, thrown_for * 1.2), clock - thrown_for)
		open = 1.0 - smoothstep(0.02, open_for, left)      # fully open on the last tick of the flight
		if clock >= thrown_for and step > 0.0:
			var goal := turns * TAU
			var need: float = (goal - angle) / maxf(left - UPRIGHT, step)
			rate = minf(move_toward(rate, need, SPIN_UP * step), MAX_RATE)
			angle = minf(goal, angle + rate * step)
	else:
		if on:
			# Ended mid-turn (a floor he did not see coming): finish the short way round, fast, never a snap.
			angle = fposmod(angle, TAU)
			if angle > PI: angle -= TAU
			clock = 0.0; rate = 0.0
			if open >= 0.999: thrown = 0.0; tuck = 0.0      # already hidden under the open pose
		if dt > 0.0:
			angle = move_toward(angle, 0.0, EASE_OUT * dt)
			thrown = move_toward(thrown, 0.0, dt * 14.0)
			tuck = move_toward(tuck, 0.0, dt * 10.0)
			open = move_toward(open, 0.0, dt * 6.5)
	on = now
	if hop >= 0.0:
		hop += dt
		# Any action, a hit, a landing or a ledge ends it at once: it is never in the way of a move.
		if hop > HOP_UP + HOP_DOWN + HOP_SETTLE or now or actor.hitstun > 0.0 or actor.is_grounded() or str(actor.get("move_name")) != "" or tick - _seen > 8:
			hop = -1.0
	_seen = tick

func _begin(t) -> void:
	clock = 0.0; angle = 0.0; rate = 0.0; thrown = 0.0; tuck = 0.0; open = 0.0; hop = -1.0
	way = signf(actor.velocity.x) if absf(actor.velocity.x) > 0.5 else -float(actor.facing)
	var whole: float = float(t.clock) + _time_left(t)
	thrown_for = maxf(clampf(whole * 0.2, 0.04, THROWN), hold)
	open_for = clampf(whole * 0.3, 0.06, OPEN)
	turns = 2 if t.reeling else 1
	while turns > 0 and turns * TAU > (whole - thrown_for - UPRIGHT) * PLAN_RATE: turns -= 1

# Seconds until he reaches the ground, hitstun runs out or the flight is capped, whichever is first.
# It runs the launch's own arithmetic forward (scripts/launch_tumble.gd, scripts/ssb_hit_feel.gd)
# over the floor that is under him now. It only reads; nothing in the flight is changed.
func _time_left(t) -> float:
	var feel = actor.get("hit_feel")
	var limit: float = minf(float(actor.hitstun), (float(feel.max_flight()) if feel != null else float(t.MAX_TIME)) - float(t.clock))
	if limit <= 0.0 or not actor.is_inside_tree(): return 0.0
	var from: Vector3 = actor.global_position + Vector3(0, 0.25, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40.0, actor.collision_mask)
	ray.exclude = [actor.get_rid()]
	var hit: Dictionary = actor.get_world_3d().direct_space_state.intersect_ray(ray)
	floor_y = -1.0e6
	if hit.is_empty() or hit.collider.is_in_group("fighters"): return limit
	floor_y = hit.position.y
	var drop: float = maxf(0.0, actor.global_position.y - floor_y)
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var decay: bool = feel != null and feel.decay_active()
	var knock: Vector3 = feel.knock if decay else Vector3.ZERO
	var vy: float = actor.velocity.y
	var own: float = vy - knock.y
	var fall := 0.0
	var time := 0.0
	while time < limit:
		if decay:
			var speed := knock.length()
			if speed > 0.0: knock *= maxf(0.0, speed - float(feel.DECAY_MPS2) * dt) / speed
			own = maxf(own - float(actor.GRAVITY) * dt, -float(actor.MAX_FALL_SPEED))
			vy = own + knock.y
		else:
			vy = maxf(vy * exp(-float(t.DRAG) * dt) - float(actor.GRAVITY) * dt, -float(actor.MAX_FALL_SPEED))
		fall -= vy * dt
		time += dt
		if fall >= drop and vy <= 0.0: break
	return time

# ---------------- the mid-air jump ----------------
func second_jump() -> void:
	hop = 0.0
	_seen = Engine.get_physics_frames()

# (knees up, legs driven down): lay the first pose over the body by x, then the second by y.
func hop_weights() -> Vector2:
	if hop < 0.0: return Vector2.ZERO
	if hop < HOP_UP: return Vector2(1.0 - pow(1.0 - hop / HOP_UP, 2.0), 0.0)
	if hop < HOP_UP + HOP_DOWN: return Vector2(1.0, 1.0 - pow(1.0 - (hop - HOP_UP) / HOP_DOWN, 2.0))
	return Vector2(0.0, 1.0 - smoothstep(0.0, 1.0, (hop - HOP_UP - HOP_DOWN) / HOP_SETTLE))
