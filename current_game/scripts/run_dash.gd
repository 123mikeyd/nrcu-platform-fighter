extends RefCounted
## Double-tap left or right and keep holding to run. A single hold moves exactly as before.
## Players only: bots steer in short taps and would run by accident.
const WINDOW := 16        # ticks between the first press and the second (0.27 s)
const BOOST := 1.3
const TOP := 12.0         # m/s; keeps Fleety's run just under his Overdraft dash
const DUST_EVERY := 9
var direction := 0.0      # 0 = not running
var _clock := 0
var _last := {-1: -999, 1: -999}
var _was := {-1: false, 1: false}
var _asked := 0
var _dust := 0

## Every tick, before movement. Remembers presses even while he cannot act.
func watch(left: bool, right: bool) -> void:
	_clock += 1
	_asked = 0
	for side in [-1, 1]:
		var down: bool = left if side < 0 else right
		if down and not _was[side]:
			if _clock - int(_last[side]) <= WINDOW:
				_asked = side; _last[side] = -999
			else: _last[side] = _clock
			_last[-side] = -999
		_was[side] = down

## Movement tick. Returns the speed to aim for, given the ordinary top speed.
func speed(actor, axis: float, ordinary: float) -> float:
	if actor.control_type != "human": return ordinary
	if _asked != 0 and signf(axis) == float(_asked) and actor.is_grounded() and actor.attack_cooldown <= 0.0 and actor.landing_lag <= 0.0 and not actor.charging:
		direction = float(_asked); _dust = 0
		actor.velocity.x = direction * boosted(ordinary)
		_puff(actor, 7)
	if direction == 0.0: return ordinary
	if signf(axis) != direction or absf(axis) < 0.1:
		direction = 0.0
		return ordinary
	if actor.is_grounded():
		_dust += 1
		if _dust % DUST_EVERY == 0: _puff(actor, 2)
	return boosted(ordinary)

func boosted(ordinary: float) -> float: return maxf(ordinary, minf(ordinary * BOOST, TOP))
func stop() -> void: direction = 0.0
func _puff(actor, amount: int) -> void:
	preload("res://scripts/kit_fx.gd").of(actor).dust(actor.global_position - Vector3(direction * 0.35, 0, 0), -direction, amount)
