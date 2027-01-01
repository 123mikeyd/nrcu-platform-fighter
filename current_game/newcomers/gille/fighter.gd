extends "res://newcomers/kit_fighter.gd"
## Gille: the night-shift delivery man who answers the support threads.
## STATUS: the folded cuff of his beanie is his status light (newcomers/gille/status_light.gd). It is grey
## while he moves, attacks, jumps or is hit; the green comes round it as he stands still, and it is lit green
## once he has stood still on the ground for a second, when he also settles back on his heels
## (newcomers/gille/rig.gd). A special started on green is its full version (Send Logs stuns longer, What
## Version slides further, Works On My Machine answers harder, Pinged from the ground rises higher). Starting
## any special turns the cuff grey again, hit or miss. Nothing is drawn over his head.

const AMBER := Color(1.0, 0.72, 0.30)
const STEAM := Color(0.93, 0.96, 1.0)
const GREEN := Color(0.25, 0.88, 0.44)
const GREY := Color(0.36, 0.38, 0.43)
const RED := Color(0.93, 0.20, 0.22)
const PROPS = preload("res://newcomers/gille/props.gd")
const STUN = preload("res://newcomers/gille/logs_stun.gd")
const HOLD = preload("res://newcomers/gille/thread_hold.gd")
const LIGHT = preload("res://newcomers/gille/status_light.gd")
const LOGS := "Send Logs"
const VERSION := "What Version Are You On?"
const PINGED := "Pinged On My Day Off"
const MACHINE := "Works On My Machine"
const THREAD := "Please Open Your Own Thread"
const PLANTED := [THREAD, MACHINE, LOGS]      # the stick does not walk him during these

var still := 0.0            # seconds he has stood still, up to the time it takes to go green
var full := false           # the special now playing was started on green
var fired := false
var walk_held := false
var slide_spent := false    # one slide started in the air per airtime
var rise_from := Vector3.ZERO
var rise_clock := 0.0
var hold                    # his grip on whoever he has by the collar
var tossing := false        # he caught someone: the toss is playing
var machine_live := false   # this shrug has a counter window (he was standing still when it was pressed)
var answering := false      # the shrug met a blow: the answer is playing
var answer_damage := 0.0
var answer_target
var stuns: Array = []       # opponents finding logs
var logs_immune := {}       # instance id -> seconds before Send Logs can stun that opponent again
# counted for the tests
var greens := 0             # times he has turned green
var full_specials := 0      # specials started on green
var counters := 0           # blows the shrug has met
var stun_count := 0
var light                   # the cuff of his beanie and the green that runs up and down him
var _sparks := []           # [effect, hand]: the two flashes of a spent green, kept on his hands while they last
var _clip: Node3D
var _thermos: Node3D
var _parcel: Node3D
var _badge: Node3D
var _aura: MeshInstance3D
var _note: Label3D
var _note_time := 0.0
var _lid := Vector3.ZERO     # how far the thermos lid has flown
var _bot_wait := 0.0
var _bot_still := 0.0

func _init() -> void:
	super()
	accent = AMBER
	accent2 = STEAM

func _setup_poses() -> void:
	var P = preload("res://newcomers/gille/poses.gd")
	poses = preload("res://newcomers/gille/rig.gd").new()
	poses.setup(self)
	poses.stand = P.STAND.duplicate()
	poses.defaults()
	poses.habit = P.HABIT
	poses.grip = P.GRIP
	poses.crouch = P.CROUCH.duplicate()
	poses.land.merge(P.LAND, true)
	poses.hurt = P.HURT.duplicate()
	poses.rise = P.RISE.duplicate()
	poses.fall = P.FALL.duplicate()
	poses.thrown = P.THROWN.duplicate()
	poses.tumble = P.SLIP.duplicate()        # launched: over backwards with everything waving, never a curl, a star, a sit or a plank
	poses.tumble_flail = 0.6
	poses.open_out = P.OPEN_OUT.duplicate()
	poses.hop_up = P.HOP_UP.duplicate()
	poses.hop_down = P.HOP_DOWN.duplicate()
	poses.moves = P.moves()
	for clip in poses.moves.values():      # a key that poses the near arm takes the hand off the drawstring, unless it says RG 1 (rig.gd _hold_string)
		for k in clip:
			if k[1] == null or not k[1].has("RA"): continue
			var on: bool = float(k[1].get("RG", 0.0)) > 0.5
			k[1] = (k[1] as Dictionary).merged({"RG": 1.0 if on else 0.0, "GA": k[1].RA if on else Vector3.ZERO, "GF": k[1].RF if on else Vector3.ZERO, "GH": k[1].RH if on else Vector3.ZERO}, true)
	poses.low_moves = ["LEFT AT THE DOOR"]
	poses.bounce_rate = 2.0
	var run_speed := MOVE_SPEED * float(kit.speed)
	poses.gait = {"jog": run_speed, "sprint": minf(run_speed * 1.3, 12.0), "bounce": 1.5, "sway": 1.3, "arm": 1.0}

func _ready() -> void:
	super()
	# He is 1.50 m. The body that floors, walls and other fighters meet is his size, not the standard
	# 0.55 x 1.80 m: under that one an attacker coming down on him landed 0.27 m above his head and slid
	# off without touching him. Its top sits a little inside the top of his hit area (1.52 m).
	for child in get_children():
		if child is CollisionShape3D and child.shape is CapsuleShape3D:
			var cap := child.shape as CapsuleShape3D
			cap.radius = float(kit.pill[0]); cap.height = float(kit.pill[1])
			child.position.y = cap.height * 0.5
			break
	light = LIGHT.new()
	if not light.build(self, GREEN): push_warning("Gille: his body mesh could not be read, so his beanie has no status light")
	_clip = _prop(PROPS.clipboard())
	_thermos = _prop(PROPS.thermos())
	_parcel = _prop(PROPS.parcel())
	_badge = _prop(PROPS.badge())
	_aura = PROPS.part(PROPS.ball(1.0), FX.material(Color(GREEN, 0.16)), Vector3.ZERO, self, "ShrugAura")
	_aura.top_level = true
	_aura.hide()
	_note = PROPS.label("", 44, GREEN, self)
	_note.top_level = true
	_note.hide()

func _prop(node: Node3D) -> Node3D:
	node.top_level = true
	node.hide()
	add_child(node)
	return node

# ---------------- STATUS ----------------
func is_green() -> bool:
	return still >= float(kit.status.time)

func standing_still() -> bool:
	return is_grounded() and absf(velocity.x) <= float(kit.status.still_speed)

func _tick_status(dt: float) -> void:
	var calm: bool = standing_still() and move_name == "" and hitstun <= 0.0 and not walk_held and controls_enabled and stocks > 0 \
		and not (tumble != null and tumble.active) and freeze_remaining <= 0.0 and sleep_remaining <= 0.0 and not magic_locked()
	var was := is_green()
	still = minf(still + dt, float(kit.status.time)) if calm else 0.0
	if is_green() and not was:
		greens += 1
		light.kick()
		fx.ring(global_position + Vector3(0, 0.05, 0), 0.22, 0.78, 0.30, GREEN, true)      # one ring on the floor at his shoes
		SOUND.play(self, "ui_pick", -17.0)

# What is drawn: the cuff, and the posture in rig.gd (which asks settled()). Nothing here changes `still`.
func _show_status(dt: float) -> void:
	var live: bool = controls_enabled and stocks > 0
	light.show_state(clampf(still / float(kit.status.time), 0.0, 1.0) if live else 0.0, live and is_green(), dt)
	for i in range(_sparks.size() - 1, -1, -1):      # the flashes of a spent green stay on his hands as he goes into the move
		var spark: Dictionary = _sparks[i][0]
		if spark.age >= spark.life: _sparks.remove_at(i); continue
		spark.at = bone_at(_sparks[i][1]) + Vector3(0, 0, 0.25); spark.to = spark.at

# The green posture may show: he is green and idle (standing or crouching) and nothing else has started.
func settled() -> bool:
	if not is_green() or move_name != "" or hitstun > 0.0 or not controls_enabled or stocks <= 0 or is_instance_valid(caught_by): return false
	for taunt in [summon_warmup, accepted_taunt]:
		if taunt and taunt.active: return false
	return true

# ---------------- input ----------------
func read_controls(delta: float) -> Dictionary:
	var input: Dictionary = super(delta)
	if control_type == "bot": input = _bot_status(input, delta)
	walk_held = input.left or input.right
	if move_name in PLANTED and is_grounded():
		input = input.duplicate()
		input.left = false
		input.right = false
	return input

# The CPU knows one thing about his status: with room to spare it stops, waits for green and sends logs.
func _bot_status(input: Dictionary, delta: float) -> Dictionary:
	_bot_wait = maxf(0.0, _bot_wait - delta)
	var gap := 99.0
	for other in get_tree().get_nodes_in_group("fighters"):
		if can_hit(other): gap = minf(gap, absf(other.global_position.x - global_position.x))
	var room: bool = gap > 3.4 and gap < 9.0 and is_grounded() and absf(global_position.x) < 7.0 and hitstun <= 0.0
	if not room or _bot_wait > 0.0:
		_bot_still = 0.0
		return input
	_bot_still += delta
	input = input.duplicate()
	input.left = false; input.right = false; input.up = false; input.down = false; input.jump = false; input.attack = false
	input.special = is_green() and fposmod(_bot_still, 0.2) < 0.1
	if _bot_still > float(kit.status.time) + 0.8:
		_bot_still = 0.0
		_bot_wait = 2.5
	return input

# Side + F on the ground is not a strike: it is the grab.
func _begin_normal(label: String) -> void:
	if label == THREAD:
		_start_thread()
		return
	super(label)

func _on_move_started() -> void:
	full = false
	fired = false
	tossing = false
	answering = false
	machine_live = false
	still = 0.0      # any attack or special: he is grey again
	if move_name == "BUMP": velocity.x = move_heading * maxf(velocity.x * move_heading, float(kit.bump.carry))      # he throws himself at them

# The two bodies some moves have (newcomers/gille/rig.gd asks).
func pose_clip(move: String, clock: float) -> Array:
	match move:
		VERSION: return ["What Version Long" if full else "What Version", clock]
		MACHINE: return ["Closed" if answering else (MACHINE if machine_live else "Shrug"), clock]
		THREAD: return ["Thread Toss" if tossing else THREAD, clock]
		PINGED: return ["Pinged Long" if full else PINGED, clock]
	return [move, clock]

# ---------------- what each strike looks like ----------------
func _steam(at: Vector3, amount: int, reach: float) -> void:
	for i in amount:
		var x := (fposmod(i * 0.618, 1.0) - 0.5) * 0.5 + move_heading * 0.32      # it leans the way the flask is tipped
		fx._add("puff", 0.30 + 0.05 * (i % 4), Color(STEAM, 0.55), at + Vector3(x * 0.3, 0.02 * i, 0.25), at + Vector3(x * (1.0 + reach), reach * (0.45 + 0.13 * (i % 5)), 0.25),
			Vector3.ONE * 0.07, Vector3.ONE * (0.16 + 0.03 * (i % 3)))

# The fight is on a flat plane, but bodies have depth: a fighter standing square to the camera has his feet
# half a metre either side of it, and a low strike drawn on the plane would pass between them. Every strike
# of his is swept at three depths, so what the side view shows touching does touch.
func hit_capsule(from: Vector3, to: Vector3, radius: float, damage: float, push: float, lift: float, way: float, around := false) -> int:
	var landed := super(from, to, radius, damage, push, lift, way, around)
	for depth in [0.4, -0.4]:
		var z := Vector3(0, 0, depth)
		landed += super(from + z, to + z, radius, damage, push, lift, way, around)
	return landed

# A strike with "long" reaches back along the floor from its point: a parcel is as wide as it is, and a
# fighter in a wide stance has nothing between his shins for a single point to touch.
func _strike(d: Dictionary, hit: Array) -> void:
	if not d.has("long"):
		super(d, hit)
		return
	var way := -move_heading if d.get("back", false) else move_heading
	var point := _strike_point(d)
	hit_capsule(point - Vector3(way * float(d.long), 0, 0), point, float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), way, d.get("around", false))

func _show_strike(d: Dictionary, at: Vector3) -> void:
	match move_name:
		"KNOCK KNOCK":
			var r := 0.16 if move_beat == 0 else 0.30
			fx.ring(at + Vector3(0, 0, 0.30), r * 0.4, r, 0.15, accent)
			if move_beat == 1: SOUND.play(self, "swing_light", -9.0)
		"THERMOS POP":
			var top := _thermos.global_position + Vector3(move_heading * 0.10, 0.18, 0)      # the mouth of the flask, tipped at them
			_steam(top, 14, 1.0)
			fx.ring(Vector3(at.x, at.y - 0.15, 0.3), 0.12, float(d.radius), 0.20, STEAM)
			fx.streak(top, top + Vector3(move_heading * 0.42, 0.85, 0.0), 0.16, 0.18, Color(STEAM, 0.8))
			SOUND.play(self, "wing_gust", -10.0)
			SOUND.play(self, "quark_spark_up", -15.0)
		"LEFT AT THE DOOR":
			fx.dust(Vector3(at.x, global_position.y, 0), move_heading, 5)
			fx.streak(Vector3(at.x - move_heading * 0.5, global_position.y + 0.06, 0.3), Vector3(at.x + move_heading * 0.1, global_position.y + 0.06, 0.3), 0.05, 0.16, Color(CARD_LINE, 0.7))
		"OFF AND ON AGAIN":
			var c := bone_at("Spine1") + Vector3(0, 0, 0.3)
			fx.ring(c, 0.2, float(d.radius), 0.22, accent)
			fx.burst(c, 10, float(d.radius) * 1.15, 0.22, STEAM)
		"MARKED AS RESOLVED": pass      # the landing draws its own ring
		_: super(d, at)

const CARD_LINE := Color(0.86, 0.74, 0.52)

# ---------------- cleanup ----------------
func _kit_reset() -> void:
	still = 0.0
	full = false
	slide_spent = false
	tossing = false
	answering = false
	machine_live = false
	answer_target = null
	_note_time = 0.0
	_bot_still = 0.0
	_bot_wait = 0.0
	if light: light.clear()
	if poses: poses.settle = 0.0
	for s in stuns.duplicate():
		if is_instance_valid(s): s.release()
	stuns.clear()
	logs_immune.clear()
	for node in [_clip, _thermos, _parcel, _badge, _aura, _note]:
		if is_instance_valid(node): node.hide()

func _end_move() -> void:
	if hold: hold.release()
	hold = null
	tossing = false
	answering = false
	machine_live = false
	answer_target = null
	super()

func logs_done(stun) -> void:
	stuns.erase(stun)
	if is_instance_valid(stun.victim): logs_immune[stun.victim.get_instance_id()] = float(kit.send_logs.immune)

func _kit_tick(dt: float) -> void:
	if is_grounded(): slide_spent = false
	for id in logs_immune.keys():
		logs_immune[id] -= dt
		if logs_immune[id] <= 0.0: logs_immune.erase(id)
	_tick_status(dt)

func _physics_process(dt: float) -> void:
	super(dt)
	_show_status(dt)
	_place_props(dt)

# ---------------- specials ----------------
func special(slot: String, _aim: Vector2) -> void:
	var green := is_green()
	match slot:
		"neutral":
			begin_special(LOGS, float(kit.send_logs.duration))
			if is_grounded(): velocity.x = 0.0
			SOUND.play(self, "swing_light", -12.0, 0.08)
		"side":
			if not is_grounded():
				if slide_spent: return
				slide_spent = true
			begin_special(VERSION, float(kit.version.green_duration if green else kit.version.duration))
			fx.dust(global_position - Vector3(facing * 0.2, 0, 0), -facing)
			SOUND.play(self, "dash", -10.0)
		"up":
			var from_ground := is_grounded()
			green = green and from_ground      # in the air it is always the normal rise
			begin_special(PINGED, float(kit.pinged.green_duration if green else kit.pinged.duration))
			recovery_spent = true
			jumps_used = 2
			rise_from = global_position
			if from_ground: velocity.x = 0.0
			SOUND.play(self, "coin_earn", -9.0)
		"down":
			var planted := standing_still() and not walk_held      # Gille's rule: it only works if he is standing still when it is pressed
			begin_special(MACHINE, float(kit.machine.duration if planted else kit.machine.shrug))
			machine_live = planted
			green = green and planted
			if planted:
				velocity.x = 0.0
				fx.ring(global_position + Vector3(0, 0.06, 0), 0.9 if green else 0.6, 0.35, 0.24, GREEN, true)
				SOUND.play(self, "dream_barrier", -12.0 if green else -15.0)
			else:
				fx.ring(global_position + Vector3(0, 0.9, 0.3), 0.30, 0.42, 0.20, Color(GREY, 0.5))
				SOUND.play(self, "quark_fizzle", -14.0)
	full = green
	if green:
		full_specials += 1
		light.spend()      # the green is spent on this one: it leaves the cuff and runs down him into the move
		for hand in ["LeftHand", "RightHand"]:
			fx.flash(bone_at(hand) + Vector3(0, 0, 0.25), 0.19, 0.20, GREEN)
			_sparks.append([fx.live[-1], hand])
		SOUND.play(self, "quark_ring", -15.0)

func _tick_special(dt: float) -> void:
	match move_name:
		LOGS: _tick_logs()
		VERSION: _tick_version()
		PINGED: _tick_pinged()
		MACHINE: _tick_machine()
		THREAD: _tick_thread()

# ---- Send Logs: G ----
func _tick_logs() -> void:
	var v: Dictionary = kit.send_logs
	facing = move_heading
	if is_grounded(): velocity.x = 0.0
	if fired or move_clock < float(v.fire_at): return
	fired = true
	var hand := bone_at("RightHand")
	var at := Vector3(hand.x + facing * 0.25, clampf(hand.y, global_position.y + 0.95, global_position.y + 1.05), 0)      # shoulder height: it meets a body, not the gap between two legs
	var seconds := float(v.green_stun if full else v.stun)
	var green := full
	# Someone standing right against him: the board is already past their front when it leaves his hand, and a
	# shot that starts inside a body flies through it. So the throw itself is checked first, chest to hand.
	struck.clear()
	if hit_capsule(Vector3(global_position.x + facing * 0.15, at.y, 0), at, 0.14, float(v.damage), float(v.push), 0.2, facing) > 0:
		for target in struck.duplicate(): _logs_landed(target, seconds, green)
		fx.ring(at + Vector3(0, 0, 0.3), 0.10, 0.36, 0.16, GREEN if green else AMBER)
		SOUND.play(self, "lob", -10.0)
		return
	var board := Node3D.new()
	var look := PROPS.clipboard()
	look.set_script(preload("res://newcomers/gille/spin.gd"))
	look.rate = -facing * 13.0
	board.add_child(look)
	var shot := shoot(at, v, board)
	shot.color = GREEN if green else AMBER
	shot.on_hit = func(target): _logs_landed(target, seconds, green)
	fx.ring(at + Vector3(0, 0, 0.3), 0.10, 0.36, 0.16, GREEN if green else AMBER)
	SOUND.play(self, "lob", -10.0)

func _logs_landed(target, seconds: float, green: bool) -> void:
	if not is_instance_valid(target) or target.stocks <= 0 or not target.controls_enabled or not can_hit(target): return
	if logs_immune.get(target.get_instance_id(), 0.0) > 0.0 or is_instance_valid(target.caught_by): return      # it still hurts; they have just found some
	var stun = STUN.new()
	stun.name = "FindingLogs"
	add_child(stun)
	stun.begin(self, target, seconds, green)
	stuns.append(stun)
	stun_count += 1
	SOUND.play(self, "quark_fizzle", -12.0)

# ---- What Version Are You On?: side + G ----
func _tick_version() -> void:
	var v: Dictionary = kit.version
	facing = move_heading
	var travel := float(v.green_travel if full else v.travel)
	if move_clock < travel:
		var on_floor := is_grounded()
		velocity.x = move_heading * float(v.green_speed if full else v.speed) if (not on_floor or _floor_ahead(move_heading)) else 0.0
		if move_clock >= float(v.hit_from):      # his shoes, along the floor
			var feet := Vector3(global_position.x + move_heading * 0.22, global_position.y + 0.20, 0)
			hit_capsule(feet, feet + Vector3(move_heading * float(v.reach), 0.04, 0), float(v.radius), float(v.damage), float(v.push), float(v.lift), move_heading)
		if on_floor and fposmod(move_clock, 0.06) < 0.017:
			fx.dust(global_position - Vector3(move_heading * 0.3, 0, 0), -move_heading, 3)
			if full: fx.streak(global_position + Vector3(-move_heading * 0.9, 0.08, 0.3), global_position + Vector3(-move_heading * 0.2, 0.08, 0.3), 0.05, 0.18, Color(GREEN, 0.7))
	else:
		velocity.x = move_toward(velocity.x, 0.0, 1.5)

# ---- Pinged On My Day Off: up + G ----
func _tick_pinged() -> void:
	var v: Dictionary = kit.pinged
	facing = move_heading
	if not fired:
		if is_grounded(): velocity.x = 0.0
		else: velocity = Vector3(velocity.x * 0.8, maxf(velocity.y, -1.0), 0)
		if move_clock < float(v.rise_at): return
		fired = true
		velocity = Vector3(0, float(v.green_rise if full else v.rise), 0)      # straight up
		rise_clock = 0.0
		recovery_spent = true      # standing on the floor had given these back
		jumps_used = 2
		fx.ring(global_position + Vector3.UP * 0.06, 0.2, 0.9, 0.26, GREEN if full else RED, true)
		fx.dust(global_position, 0.0, 5)
		SOUND.play(self, "fleety_rise", -10.0)
	# He is hauled, not jumping: the pull fades at one steady rate whatever he left the ground from, so the
	# height is the same from the floor and from the air.
	rise_clock += get_physics_process_delta_time()
	var pull := float(v.green_rise if full else v.rise) - float(v.slack) * rise_clock
	if pull > 0.0: velocity.y = pull
	if move_clock < 0.30: velocity.x = 0.0
	if move_clock <= float(v.hit_to):      # whoever is standing over him goes up with him
		hit_capsule(rise_from + Vector3.UP * 0.4, global_position + Vector3.UP * 1.45, float(v.radius), float(v.damage), float(v.push), 2.0, move_heading, true)

# ---- Works On My Machine: down + G ----
func countering() -> bool:
	if move_name != MACHINE or not machine_live or answering or hitstun > 0.0 or not controls_enabled or stocks <= 0: return false
	return move_clock >= float(kit.machine.from) and move_clock <= float(kit.machine.to)

func receive_hit(hit_damage: float, direction: Vector3, base_knockback: float) -> void:
	var shielded: bool = countering() or (answering and move_name == MACHINE and not fired)      # nothing lands between the shrug and the answer
	if hit_damage > 0.0 and shielded and not is_revival_protected() and not is_ledge_intangible() and not is_knockdown_protected():
		var source = hit_source
		if not (is_instance_valid(source) and source.has_method("can_hit") and not source.can_hit(self)):
			hit_source = null
			collateral_hit = false
			if preload("res://scripts/ssb_clank.gd").blocks(self, source): return
			counter_blocked_hit = true
			if not answering: _answer(hit_damage, direction, source)
			return
	var before := damage_percent
	super(hit_damage, direction, base_knockback)
	if damage_percent > before:      # hit: he is grey at once, even while the blow's freeze holds him
		still = 0.0
		if light: light.clear()
		if poses: poses.unsettle()

func _answer(amount: float, direction: Vector3, source) -> void:
	var v: Dictionary = kit.machine
	if is_instance_valid(source) and source is Node3D and absf(source.global_position.x - global_position.x) > 0.05: facing = signf(source.global_position.x - global_position.x)
	elif absf(direction.x) > 0.05: facing = -signf(direction.x)
	move_heading = facing
	answering = true
	fired = false
	counters += 1
	move_clock = 0.0
	move_length = float(v.answer)
	attack_cooldown = move_length
	answer_damage = maxf(float(v.green_least if full else v.least), amount * float(v.green_scale if full else v.scale))
	answer_target = source if is_instance_valid(source) and source is Node3D and source.is_in_group("fighters") else null
	velocity.x = 0.0
	_say(MACHINE.to_upper(), GREEN)
	fx.ring(global_position + Vector3(0, 0.9, 0.35), 1.0 if full else 0.75, 0.25, 0.16, GREEN)      # closing in: the blow is taken out of the air
	SOUND.play(self, "coin_earn", -10.0)
	begin_counter_hitstop(0.07)
	if answer_target != null and answer_target.has_method("begin_counter_hitstop"): answer_target.begin_counter_hitstop(0.07)

func _tick_machine() -> void:
	if is_grounded(): velocity.x = 0.0 if machine_live or answering else move_toward(velocity.x, 0.0, 0.6)      # pressed on the move, he skids to a stop
	if not answering or fired or move_clock < 0.05: return
	fired = true      # the answer: both palms turned out at whoever swung
	var v: Dictionary = kit.machine
	var palms := bone_at("LeftHand").lerp(bone_at("RightHand"), 0.5)
	var c := Vector3(palms.x + move_heading * 0.2, palms.y, 0.3)
	fx.ring(c, 0.15, 0.95 if full else 0.65, 0.22, GREEN)
	fx.burst(c, 12 if full else 8, 1.3 if full else 0.9, 0.24, GREEN, Vector3(move_heading, 0.1, 0), 1.8)
	SOUND.play(self, "force_push", -8.0 if full else -11.0)
	var target = answer_target
	answer_target = null
	if not is_instance_valid(target) or not can_hit(target): return
	if absf(target.global_position.x - global_position.x) > float(v.reach) or absf(target.global_position.y - global_position.y) > 2.2: return      # too far away to answer
	var before: float = target.damage_percent
	BODY.deliver(target, answer_damage, Vector3(move_heading, 0.35, 0), float(v.green_push if full else v.push), {"position": target.global_position + Vector3(0, 0.9, 0)}, self)
	if target.damage_percent > before:
		move_connected = true
		_on_struck(target, answer_damage)
		if full: preload("res://scripts/ssb_presentation.gd").shake(self, 0.10, 0.18)

func _say(text: String, color: Color) -> void:
	_note.text = text
	_note.modulate = color
	_note_time = 0.9
	_note.show()

# ---- Please Open Your Own Thread: side + F on the ground ----
func _start_thread() -> void:
	begin_special(THREAD, float(kit.thread.duration))
	velocity.x = 0.0
	SOUND.play(self, "swing_light", -11.0, 0.05)

func _tick_thread() -> void:
	var v: Dictionary = kit.thread
	facing = move_heading
	if is_grounded(): velocity.x = 0.0
	elif not hold:
		attack_cooldown = 0.0
		_end_move()
		return
	if not tossing:
		if move_clock >= float(v.catch_from) and move_clock <= float(v.catch_to): _thread_try_catch()
	elif hold and move_clock >= float(v.throw_at): _thread_throw()

func _thread_try_catch() -> void:
	var v: Dictionary = kit.thread
	var chest := bone_at("Spine2")
	var a := Vector3(global_position.x, chest.y, 0)
	var b := a + Vector3(move_heading * float(v.reach), 0.10, 0)
	for target in get_tree().get_nodes_in_group("fighters"):
		if not can_hit(target) or target.stocks <= 0 or target.grab_immunity > 0.0 or target.freeze_remaining > 0.0: continue
		if is_instance_valid(target.caught_by) and not target.caught_by in stuns: continue      # someone else has them
		if (target.global_position.x - global_position.x) * move_heading < -0.25: continue      # behind him
		for shape in target.get_hurtbox_shapes():
			if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			var pair := Geometry3D.get_closest_points_between_segments(a, b, shape.to_global(-half), shape.to_global(half))
			if pair[0].distance_to(pair[1]) > float(v.radius) + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
			if is_instance_valid(target.caught_by): target.caught_by.release()      # they were finding logs: he takes them as they stand
			tossing = true
			move_connected = true
			move_clock = 0.0
			move_length = float(v.toss)
			attack_cooldown = move_length
			hold = HOLD.new()
			hold.name = "ThreadHold"
			add_child(hold)
			hold.begin(self, target)
			fx.ring(hold.gripped_point() + Vector3(0, 0, 0.3), 0.45, 0.14, 0.14, accent)      # closing on the collar
			SOUND.play(self, "fleety_check", -10.0)
			return

func _thread_throw() -> void:
	var v: Dictionary = kit.thread
	var victim = hold.victim
	var at: Vector3 = hold.gripped_point()
	hold.release()
	hold = null
	if not is_instance_valid(victim) or not can_hit(victim): return
	var before: float = victim.damage_percent
	BODY.deliver(victim, float(v.damage), Vector3(move_heading, float(v.lift), 0), float(v.push), {"position": at}, self)
	if victim.damage_percent > before:
		_on_struck(victim, float(v.damage))
		# A blow this size only nudges a fresh opponent. This is a throw: they leave his hands at his speed at least,
		# and stay thrown until they come down. A worn-down opponent flies further on the blow alone.
		if absf(victim.velocity.x) < float(v.throw[0]):
			victim.velocity = Vector3(move_heading * float(v.throw[0]), maxf(victim.velocity.y, float(v.throw[1])), 0)
			victim.hitstun = maxf(victim.hitstun, float(v.throw[2]))
	for i in 3: fx.streak(at + Vector3(move_heading * 0.2, 0.25 - 0.25 * i, 0.3), at + Vector3(move_heading * 1.5, 0.30 - 0.25 * i, 0.3), 0.06, 0.20, Color(accent, 0.8))
	fx.dust(global_position + Vector3(move_heading * 0.3, 0, 0), -move_heading, 5)
	SOUND.play(self, "swing_heavy", -8.0)
	SOUND.play(self, "launch", -11.0)

# ---------------- the things he handles ----------------
func _grow(node: Node3D, t: float, length: float, base := 1.0) -> void:      # in over 0.05 s, out over the last 0.06 s
	node.scale = Vector3.ONE * base * clampf(minf(t / 0.05, (length - t) / 0.06), 0.02, 1.0)

func _place_props(dt: float) -> void:
	var live: bool = controls_enabled and stocks > 0 and hitstun <= 0.0
	var move: String = move_name if live else ""
	# clipboard: in his hand until it leaves
	_clip.visible = move == LOGS and not fired
	if _clip.visible:
		var hand := bone_at("RightHand")
		var fore := bone_at("RightForeArm")
		var along := Vector3(hand.x - fore.x, hand.y - fore.y, 0).normalized()
		_clip.global_transform = Transform3D(Basis(Vector3.BACK, atan2(along.y, along.x) - PI * 0.5), Vector3(hand.x, hand.y, 0.0) + along * 0.20 + Vector3(0, 0, hand.z + 0.05))
	# thermos: between his fists, the lid leaving when it pops
	_thermos.visible = move == "THERMOS POP" and move_clock > 0.03 and move_clock < 0.48
	if _thermos.visible:
		var fists := bone_at("LeftHand").lerp(bone_at("RightHand"), 0.5)
		var tilt := -move_heading * 0.46
		_thermos.global_transform = Transform3D(Basis(Vector3.BACK, tilt), fists + Vector3(move_heading * 0.03, 0.09, 0.04))
		_grow(_thermos, move_clock - 0.03, 0.45)
		var lid := _thermos.get_node("Lid") as Node3D
		var since := move_clock - float(kit.normals["THERMOS POP"].hits[0][0])
		lid.position = Vector3(0, 0.17, 0) if since < 0.0 else Vector3(0.55 * since, 0.17 + 4.4 * since - 7.0 * since * since, 0)
		lid.rotation.z = 0.0 if since < 0.0 else -9.0 * since
		lid.visible = since < 0.30
	# parcel: on the floor in front of his hands, or clamped under his arm
	var shove: bool = move == "LEFT AT THE DOOR" and move_clock > 0.03
	var carry: bool = move == "LAST MILE"
	_parcel.visible = shove or carry
	if shove:
		var hands := bone_at("LeftHand").lerp(bone_at("RightHand"), 0.5)
		_parcel.global_transform = Transform3D(Basis.IDENTITY, Vector3(hands.x + move_heading * 0.26, global_position.y + 0.17, 0.02))
		_grow(_parcel, move_clock - 0.03, move_length - 0.03)
	elif carry:
		var elbow := bone_at("RightForeArm")
		var wrist := bone_at("RightHand")
		var along := Vector3(wrist.x - elbow.x, wrist.y - elbow.y, 0)      # it lies along his forearm, under it, against his ribs
		_parcel.global_transform = Transform3D(Basis(Vector3.BACK, atan2(along.y, along.x) if move_heading > 0.0 else atan2(along.y, along.x) - PI), elbow.lerp(wrist, 0.5) + Vector3(0, -0.13, -0.13))
		_grow(_parcel, move_clock, move_length, 0.66)
	# badge: it pops over his head, then hauls him up by the scruff
	_badge.visible = move == PINGED
	if _badge.visible:
		var v: Dictionary = kit.pinged
		var scruff := bone_at("Spine2") + Vector3(-move_heading * 0.10, 0.20, 0)
		var lift := 0.62 + 0.40 * smoothstep(float(v.rise_at) - 0.03, float(v.rise_at) + 0.08, move_clock)
		var at := Vector3(global_position.x, bone_at("Head").y + 0.42 + lift, 0.35)
		_badge.global_transform = Transform3D(Basis.IDENTITY, at)
		_grow(_badge, move_clock, move_length, 1.15 if full else 1.0)
		var bob := 1.0 + 0.25 * maxf(0.0, 1.0 - move_clock / 0.10)
		_badge.scale *= bob
		(_badge.get_node("Disc").material_override as StandardMaterial3D).albedo_color = RED
		var line := _badge.get_node("Line") as MeshInstance3D      # the thread he hangs by
		line.visible = move_clock >= float(v.rise_at) - 0.03
		if line.visible:
			var top := at + Vector3(0, -0.20, -0.02)
			var span := top - Vector3(scruff.x, scruff.y, top.z)
			line.global_transform = Transform3D(Basis(Vector3.BACK, atan2(-span.x, span.y)) * Basis.from_scale(Vector3(1, maxf(span.length(), 0.05), 1)), top - span * 0.5)
	# the shrug's counter window, and what he says when it works
	_aura.visible = live and countering()
	if _aura.visible:
		_aura.global_transform = Transform3D(Basis.from_scale(Vector3(0.62, 0.92, 0.25) * (1.18 if full else 1.0) * (1.0 + 0.04 * sin(frame_clock * 30.0))), global_position + Vector3(0, 0.80, -0.25))
		(_aura.material_override as StandardMaterial3D).albedo_color = Color(GREEN, 0.26 if full else 0.11)
	if _note_time > 0.0:
		_note_time -= dt
		_note.global_position = global_position + Vector3(0, 2.25 + 0.5 * (0.9 - _note_time), 0.5)
		_note.modulate.a = clampf(_note_time / 0.25, 0.0, 1.0)
		if _note_time <= 0.0: _note.hide()
