extends "res://newcomers/kit_fighter.gd"
## CoffeeBlender: a living kitchen blender who likes coffee.
## CAFFEINE: a bar over them (and the glow of their two bean dials) fills from every hit they land and, fast,
## from Top Up (hold down + G, wide open). When it fills they are BUZZED for about six seconds: wide LED eyes,
## orange dials, shaking; they move and attack faster and the four spinning moves (Pulse, Blend, Frappe Dash,
## Grind) hit more times. Then they CRASH for about three seconds: spiral eyes, cream drooping, dark dials, slow.
## Nothing fills the bar while Buzzed or in the Crash, and it is empty afterwards, so Buzzed cannot be chained.

const CREAM := Color(0.97, 0.88, 0.70)
const FOAM := Color(1.0, 0.96, 0.86)
const COFFEE := Color(0.40, 0.23, 0.11)
const ESPRESSO := Color(0.17, 0.085, 0.04)
const LED := Color(0.32, 0.90, 1.0)
const ORANGE := Color(1.0, 0.56, 0.12)
const P := preload("res://newcomers/coffeeblender/poses.gd")
const SPOUT := Vector3(0.44, 1.19, 0.0)      # rest-pose points that ride the jar
const MIDDLE := Vector3(0.0, 0.75, 0.0)
const DIAL := 0.052

var caffeine := 0.0          # the bar, 0-1
var state := ""              # "", "buzzed", "crash"
var state_left := 0.0
var buzz := 0.0              # 0-1, how Buzzed they look (read by rig.gd)
var sag := 0.0               # 0-1, how far the Crash has them drooping
var hot := false             # the move now running was started Buzzed
var rate := 1.0              # how fast the move now running plays
var froth_free := false      # from Froth Up until the next landing the Crash does not slow them
var frappe_spent := false    # one Frappe Dash per airtime
var fired := false
var dry := false             # Top Up pressed while Buzzed or in the Crash: nothing comes out
var topped := false          # Top Up has been let go
var g_held := false
var rise_from := Vector3.ZERO
var passing: Array = []      # bodies the Frappe Dash is carrying through
var dash_from := 0.0
var dash_done := false
var _variants := {}
var _swirl := 0.0
var _drill := 0.0
var _jitter := 0.0
var _thermos: Node3D
var _stream: MeshInstance3D
var _thermos_out := 0.0
var _face: MeshInstance3D
var _face_mat: ShaderMaterial
var _dials: Array = []       # [glow, shade] per dial
var _bar: Node3D
var _bar_fill: MeshInstance3D
var _bar_rim: MeshInstance3D
var _bar_text: Label3D
var _flash := 0.0

func _init() -> void:
	super()
	accent = CREAM
	accent2 = ORANGE

func _setup_poses() -> void:
	poses = preload("res://newcomers/coffeeblender/rig.gd").new()
	poses.setup(self)
	poses.stand = P.STAND.duplicate()
	poses.defaults()
	poses.rise = P.RISE.duplicate()
	poses.fall = P.FALL.duplicate()
	poses.hurt = P.HURT.duplicate()
	poses.crouch = P.CROUCH.duplicate()
	poses.land = P.LAND.duplicate()
	poses.thrown = P.THROWN.duplicate()
	poses.tumble = P.TUMBLE.duplicate()
	poses.tumble_flail = 0.8
	poses.open_out = P.OPEN_OUT.duplicate()
	poses.hop_up = P.HOP_UP.duplicate()
	poses.hop_down = P.HOP_DOWN.duplicate()
	poses.moves = P.moves()
	poses.low_moves = ["SPILL"]
	poses.droop = P.DROOP
	poses.taunt_keys = P.TAUNT
	poses.habit = P.HABIT.duplicate()
	poses.habit.free = poses.moves.keys()
	var run_speed := MOVE_SPEED * float(kit.speed)
	poses.gait = {"jog": run_speed, "sprint": minf(run_speed * 1.3, 12.0), "bounce": 1.0, "sway": 1.0, "arm": 1.0}

func _ready() -> void:
	super()
	_build_face()
	_build_dials()
	_build_bar()
	_build_thermos()

# ---------------- Caffeine ----------------
func add_caffeine(amount: float) -> void:
	if state != "" or amount <= 0.0 or stocks <= 0: return
	caffeine = minf(1.0, caffeine + amount)
	if caffeine >= 1.0: _set_state("buzzed")

func _set_state(next: String) -> void:
	state = next
	_flash = 1.0
	match next:
		"buzzed":
			state_left = float(kit.caffeine.buzz)
			caffeine = 1.0
			if is_inside_tree():
				SOUND.play(self, "electric", -12.0)
				for i in 3: fx.ring(global_position + Vector3(0, 0.8, 0.3), 0.3, 1.1 + 0.25 * i, 0.30, ORANGE, false, 0.05 * i)
		"crash":
			state_left = float(kit.caffeine.crash)
			caffeine = 0.0
			if is_inside_tree(): SOUND.play(self, "quark_fizzle", -10.0)
		_:
			state_left = 0.0
			caffeine = 0.0

# The clocks run in real time, through hitlag as well, so being hit or hitting never stretches a state.
func _tick_state(dt: float) -> void:
	if state == "": return
	state_left -= dt
	if state_left <= 0.0: _set_state("crash" if state == "buzzed" else "")

func _pace() -> float:       # movement
	if state == "buzzed": return float(kit.caffeine.buzz_speed)
	if state == "crash" and not froth_free: return float(kit.caffeine.crash_speed)
	return 1.0

func _tempo() -> float:      # attacks
	if state == "buzzed": return float(kit.caffeine.buzz_rate)
	if state == "crash" and not froth_free: return float(kit.caffeine.crash_rate)
	return 1.0

func ground_speed_multiplier() -> float:
	return super() * _pace()

func _on_struck(_target: Node, damage: float) -> void:
	add_caffeine(damage * float(kit.caffeine.per_damage))

# ---------------- moves ----------------
# Buzzed, a spinning normal uses its longer list of hits; every move runs at the state's tempo.
func normal() -> Dictionary:
	var d: Dictionary = kit.normals.get(move_name, {})
	if d.is_empty() or (not hot and rate == 1.0): return d
	var key := "%s %s %.2f" % [move_name, hot, rate]
	if not _variants.has(key):
		var v := d.duplicate()
		if hot and kit.buzzed.has(move_name): v.merge(kit.buzzed[move_name], true)
		if v.has("dash"): v.dash = float(d.dash) * rate
		_variants[key] = v
	return _variants[key]

func _begin_normal(label: String) -> void:
	hot = state == "buzzed"
	rate = _tempo()
	if kit.buzzed.has(label):
		var b: Dictionary = kit.buzzed[label]
		match label:
			"PULSE": poses.moves[label] = P.pulse(int(b.turns), float(b.spin_until), float(b.duration)) if hot else P.pulse(1, 0.30, 0.40)
			"BLEND": poses.moves[label] = P.blend_air(int(b.turns), float(b.spin_until), float(b.duration)) if hot else P.blend_air(2, 0.40, 0.52)
	super(label)

func begin_special(label: String, duration: float) -> void:
	hot = state == "buzzed"
	rate = 1.0 if label == "Froth Up" else _tempo()
	fired = false
	super(label, duration)

func _end_move() -> void:
	if move_name == "Top Up":
		SOUND.stop_loop(self)
		if not topped: attack_cooldown = 0.0      # knocked out of it: they are not stuck waiting for the pour to end
	hot = false
	rate = 1.0
	super()

func _kit_reset() -> void:
	caffeine = 0.0
	state = ""
	state_left = 0.0
	buzz = 0.0
	sag = 0.0
	froth_free = false
	frappe_spent = false
	_thermos_out = 0.0
	if _thermos: _thermos.hide()
	_stop_passing(true)

func read_controls(delta: float) -> Dictionary:
	var input: Dictionary = super(delta)
	g_held = input.special
	if move_name in ["Top Up", "Espresso Shot"] and is_grounded():
		input = input.duplicate()
		input.left = false
		input.right = false
	return input

func _physics_process(dt: float) -> void:
	_tick_state(dt)
	if counter_hitstop <= 0.0 and hitstun <= 0.0: _drive_special()
	super(dt)

func _kit_tick(dt: float) -> void:
	if is_grounded() and move_name != "Froth Up":
		froth_free = false
		if move_name != "Frappe Dash": frappe_spent = false
	if move_name != "" and rate != 1.0:      # the tempo of Buzzed and of the Crash
		move_clock += dt * (rate - 1.0)
		attack_cooldown = maxf(0.0, attack_cooldown - dt * (rate - 1.0))
	buzz = move_toward(buzz, 1.0 if state == "buzzed" else 0.0, dt * 6.0)
	sag = move_toward(sag, 1.0 if state == "crash" else 0.0, dt * 3.5)
	_stop_passing(false)
	_spin_trail()
	if move_name == "GRIND" and move_clock > 0.13 and move_clock < 0.56:      # the drill: swarf thrown down and out from under the base
		_drill += dt
		if _drill >= 0.05:
			_drill = 0.0
			var tip: Vector3 = poses.spot("Hips", Vector3(0, 0.0, 0))
			fx.burst(tip + Vector3(0, 0.05, 0.3), 4, 0.75, 0.13, FOAM if hot else CREAM, Vector3.DOWN, 1.5)
	_tick_looks(dt)

# A ribbon of foam follows the handle round while they whirl.
func _spin_trail() -> void:
	var spinning: bool = move_name in ["PULSE", "BLEND", "Frappe Dash"] and move_clock > 0.08 and move_clock < move_length - 0.08
	if not spinning: return
	var handle: Vector3 = poses.spot("Spine2", Vector3(-0.56, 0.86, 0.0))
	var mid: Vector3 = poses.spot("Spine2", Vector3(0.0, 0.86, 0.0))
	var out := (handle - mid) * Vector3(1, 0, 1)
	var rim := mid + out.normalized() * 0.92
	fx.ribbon_point(rim + Vector3(0, -0.16, 0), rim + Vector3(0, 0.10, 0), FOAM if hot else CREAM, 0.16)

# ---- where the normals land ----
func _strike_point(d: Dictionary) -> Vector3:
	if not d.has("spot"): return super(d)
	var way := -move_heading if d.get("back", false) else move_heading
	var at: Vector3 = poses.spot(str(d.limb), Vector3(d.spot[0], d.spot[1], d.spot[2]))
	return Vector3(at.x + way * float(d.offset[0]), at.y + float(d.offset[1]), 0.0)

func _strike(d: Dictionary, hit: Array) -> void:
	if d.has("puddle"):      # Spill: the puddle runs out along the floor from under the spout
		var y := global_position.y + 0.28      # the wave is low: it passes under anyone off the floor
		hit_capsule(Vector3(global_position.x + move_heading * 0.40, y, 0), Vector3(global_position.x + move_heading * _puddle_reach(d), y, 0), float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading)
		return
	if move_name == "ROLLING BOIL":      # the whole barrel, rim to rim
		var c := global_position + Vector3(0, 0.42, 0)
		hit_capsule(c - Vector3(move_heading * 0.30, 0, 0), c + Vector3(move_heading * float(d.offset[0]), 0.0, 0), float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading)
		return
	super(d, hit)

func _puddle_reach(d: Dictionary) -> float:
	return lerpf(float(d.puddle[0]), float(d.puddle[1]), smoothstep(0.0, 0.14, move_clock - float(d.hits[0][0])))

func _show_strike(d: Dictionary, at: Vector3) -> void:
	var mid: Vector3 = poses.spot("Spine2", MIDDLE)
	match move_name:
		"PULSE", "BLEND":
			fx.ring(mid + Vector3(0, 0.0, 0.3), 0.45, float(d.radius), 0.20, FOAM if hot else CREAM)
			if is_grounded(): fx.dust(global_position, 0.0, 4)
		"WHIPPED PEAK":
			fx.ring(at + Vector3(-move_heading * 0.28, -0.1, 0.3), 0.10, 0.42, 0.18, FOAM)
			fx.burst(at + Vector3(-move_heading * 0.28, 0.05, 0.3), 5, 0.5, 0.18, FOAM, Vector3.UP, 1.4)
		"SPILL":
			_pour()
		"ROLLING BOIL":
			fx.dust(global_position - Vector3(move_heading * 0.3, 0, 0), -move_heading, 6)
		"BACKWASH":
			_splash(poses.spot("Head", Vector3(0, 1.38, 0)), -move_heading)
		"GRIND":
			for i in 3: fx.ring(at + Vector3(0, -0.12 - 0.16 * i, 0), 0.34 - 0.08 * i, 0.12, 0.22, FOAM if hot else CREAM, true, 0.03 * i)
		_:
			super(d, at)

# Spill: coffee runs from the spout to the floor and rolls away from them in a low wave (the camera sees the
# floor edge on, so a flat puddle would not show).
func _pour() -> void:
	var spout: Vector3 = poses.spot("Spine2", SPOUT)
	var ground := global_position.y
	var from := Vector3(spout.x + move_heading * 0.06, ground + 0.07, 0.15)
	for i in 5: fx._add("puff", 0.26, COFFEE, Vector3(spout.x, maxf(spout.y, ground + 0.12), 0.15), from, Vector3(0.07, 0.10, 0.07), Vector3(0.10, 0.14, 0.09), Basis.IDENTITY, 0.04 * i)
	var reach := float(kit.normals.SPILL.puddle[1]) - 0.1
	for i in 6:
		var u := i / 5.0
		var to := Vector3(global_position.x + move_heading * lerpf(0.75, reach, u), ground + 0.06, 0.15)
		fx._add("puff", 0.46 + 0.10 * u, COFFEE.lerp(ESPRESSO, 0.35 * (i % 2)), from, to, Vector3(0.16, 0.09, 0.16), Vector3(0.34 - 0.10 * u, 0.15 - 0.05 * u, 0.26), Basis.IDENTITY, 0.025 * i)
		if i % 2 == 0: fx._add("puff", 0.40 + 0.10 * u, FOAM, from + Vector3(0, 0.08, 0.05), to + Vector3(move_heading * 0.12, 0.14 - 0.04 * u, 0.05), Vector3.ONE * 0.05, Vector3(0.13, 0.08, 0.10), Basis.IDENTITY, 0.05 + 0.025 * i)

# Backwash: coffee and foam thrown out of the open top in a fan behind them.
func _splash(from: Vector3, way: float) -> void:
	for i in 12:
		var a := lerpf(-0.35, 1.15, i / 11.0)
		var dir := Vector3(way * cos(a), sin(a), 0)
		var reach := 0.85 + 0.45 * fposmod(i * 0.37, 1.0)
		var big := 0.12 + 0.07 * fposmod(i * 0.61, 1.0)
		fx._add("puff", 0.30 + 0.05 * (i % 3), FOAM if i % 3 == 2 else COFFEE.lerp(ESPRESSO, 0.4 * (i % 2)), from + dir * 0.12 + Vector3(0, 0, 0.2), from + dir * reach + Vector3(0, -0.15, 0.2), Vector3.ONE * big, Vector3.ONE * big * 1.8, Basis.IDENTITY, 0.010 * i)
	fx.burst(from + Vector3(way * 0.5, 0.2, 0.3), 6, 0.9, 0.20, FOAM, Vector3(way, 0.35, 0), 1.5)

# ---------------- specials ----------------
func special(slot: String, _aim: Vector2) -> void:
	match slot:
		"neutral":
			begin_special("Espresso Shot", float(kit.espresso.duration))
			if is_grounded(): velocity.x = 0.0
			SOUND.play(self, "swing_light", -13.0, 0.10)
		"side":
			if frappe_spent: return
			begin_special("Frappe Dash", float(kit.frappe.buzzed.duration) if state == "buzzed" else float(kit.frappe.duration))
			frappe_spent = not is_grounded()
			dash_from = global_position.x
			dash_done = false
			var turns := int(kit.frappe.buzzed.turns) if hot else 2
			poses.moves["Frappe Dash"] = P.frappe(turns, move_length - 0.18, move_length)
			fx.dust(global_position - Vector3(facing * 0.2, 0, 0), -facing)
			SOUND.play(self, "cyclone", -11.0)
		"up":
			begin_special("Froth Up", float(kit.froth.duration))
			recovery_spent = true
			froth_free = true
			jumps_used = 2
			rise_from = global_position
			velocity = Vector3(facing * float(kit.froth.drift), float(kit.froth.rise), 0)
			fx.ring(global_position + Vector3.UP * 0.06, 0.2, 1.0, 0.28, FOAM, true)
			SOUND.play(self, "thruster", -9.0)
		"down":
			begin_special("Top Up", float(kit.top_up.longest))
			dry = state != ""
			topped = false
			poses.moves["Top Up"] = P.top_up(9.0, 9.2)
			if is_grounded(): velocity.x = 0.0
			if not dry: SOUND.loop(self, "absorb", -16.0)

func _frappe() -> Dictionary:
	if not hot: return kit.frappe
	var v: Dictionary = kit.frappe.duplicate()
	v.merge(kit.frappe.buzzed, true)
	return v

# Velocity for the specials that travel, set before the body moves this tick.
# Frappe Dash covers a set distance. With someone in the blades they grind forward slowly until the last
# hit throws that fighter clear, then finish the distance, so they always come out the far side.
func _drive_special() -> void:
	if move_name != "Frappe Dash": return
	var v := _frappe()
	facing = move_heading
	var gone := absf(global_position.x - dash_from)
	if move_clock < float(v.start): velocity.x = move_toward(velocity.x, 0.0, 2.0)
	elif not dash_done and gone < float(v.distance) and move_clock < move_length - 0.10:
		var grinding: bool = move_connected and move_beat < (v.hits as Array).size() - 1
		# the shared movement code brakes anyone who is not holding a direction; this is what it takes off
		var brake := ((130.0 if control_type == "human" else GROUND_ACCELERATION) if is_grounded() else AIR_ACCELERATION) / float(Engine.physics_ticks_per_second)
		velocity.x = move_heading * (float(v.grind if grinding else v.speed) + brake)
		velocity.y = maxf(velocity.y, -0.5)
		for other in get_tree().get_nodes_in_group("fighters"):
			if other != self and other is CharacterBody3D and not other in passing:
				passing.append(other)
				add_collision_exception_with(other); other.add_collision_exception_with(self)
	else:
		dash_done = true
		velocity.x = move_toward(velocity.x, 0.0, 1.6)

# Buzzed Grind: with someone under the bit they bore down through that fighter slowly, hit after hit, and
# the last hit knocks the fighter away. (Solid bodies would shove the drill off sideways.)
func _drive_normal() -> void:
	super()
	if not _drilling(): return
	velocity = Vector3(0, -1.6, 0)
	for other in get_tree().get_nodes_in_group("fighters"):
		if other != self and other is CharacterBody3D and not other in passing:
			passing.append(other)
			add_collision_exception_with(other); other.add_collision_exception_with(self)

func _drilling() -> bool:
	return move_name == "GRIND" and hot and move_connected and hitstun <= 0.0 and move_clock >= 0.12 and move_beat < (normal().hits as Array).size() - 1

# Bodies stay passable until they are clear of them, then are solid again.
func _stop_passing(now: bool) -> void:
	if passing.is_empty(): return
	if not now and ((move_name == "Frappe Dash" and not dash_done) or _drilling()): return
	for i in range(passing.size() - 1, -1, -1):
		var other = passing[i]
		if not now and is_instance_valid(other) and _sunk_into(other): continue
		if is_instance_valid(other):
			remove_collision_exception_with(other); other.remove_collision_exception_with(self)
		passing.remove_at(i)

func _tick_special(dt: float) -> void:
	match move_name:
		"Espresso Shot":
			if is_grounded(): velocity.x = 0.0
			if not fired and move_clock >= float(kit.espresso.fire_at):
				fired = true
				_spit()
		"Frappe Dash": _tick_frappe()
		"Froth Up": _tick_froth()
		"Top Up": _tick_top_up(dt)

# One small, fast bead from the spout.
func _spit() -> void:
	var spout: Vector3 = poses.spot("Spine2", SPOUT)
	var at := Vector3(spout.x + facing * 0.16, spout.y + 0.02, 0)
	var bead := Node3D.new()
	for part in [[ESPRESSO, Vector3.ZERO, 0.085], [Color(0.55, 0.32, 0.16), Vector3(0.022, 0.028, 0.05), 0.034], [ESPRESSO, Vector3(-0.13, 0.0, 0), 0.05], [COFFEE, Vector3(-0.23, 0.01, 0), 0.032]]:
		var node := MeshInstance3D.new()
		node.mesh = fx.meshes.ball
		node.material_override = FX.material(part[0], false)
		node.position = (part[1] as Vector3) * Vector3(facing, 1, 1)
		node.scale = Vector3.ONE * float(part[2])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bead.add_child(node)
	var shot := shoot(at, kit.espresso, bead)
	shot.color = COFFEE
	shot.on_hit = func(_t): add_caffeine(float(kit.espresso.damage) * float(kit.caffeine.per_damage))
	fx.ring(at + Vector3(0, 0, 0.3), 0.08, 0.30, 0.16, CREAM)
	for i in 3: fx._add("puff", 0.16, COFFEE, at, at + Vector3(facing * (0.25 + 0.1 * i), 0.12 - 0.12 * i, 0.1), Vector3.ONE * 0.035, Vector3.ONE * 0.02)
	SOUND.play(self, "goo_shot", -11.0)

# Whirling across the floor: small hits that hold the opponent in the spin, then one that throws them on ahead.
func _tick_frappe() -> void:
	var v := _frappe()
	var mid: Vector3 = poses.spot("Spine2", MIDDLE)
	var hits: Array = v.hits
	for i in hits.size():
		var hit: Array = hits[i]
		if move_clock < float(hit[0]) or move_clock > float(hit[1]): continue
		if i != move_beat:
			move_beat = i
			struck.clear()
			fx.ring(mid + Vector3(0, 0, 0.3), 0.35, float(v.radius) + 0.2, 0.18, FOAM if hot else CREAM)
			if is_grounded(): fx.dust(global_position - Vector3(move_heading * 0.3, 0, 0), -move_heading, 3)
		_carry(Vector3(mid.x, mid.y - 0.3, 0), Vector3(mid.x, mid.y + 0.3, 0), float(v.radius), float(hit[2]), float(hit[3]), float(hit[4]))

# Like hit_capsule, but whoever it touches, in front or behind, is sent the way they are travelling.
func _carry(from: Vector3, to: Vector3, radius: float, damage: float, push: float, lift: float) -> void:
	for target in get_tree().get_nodes_in_group("fighters"):
		if target in struck or not can_hit(target): continue
		for shape in target.get_hurtbox_shapes():
			if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			var pair := Geometry3D.get_closest_points_between_segments(from, to, shape.to_global(-half), shape.to_global(half))
			if pair[0].distance_to(pair[1]) > radius + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
			struck.append(target)
			move_connected = true
			var before: float = target.damage_percent
			BODY.deliver_capsule(target, damage, Vector3(move_heading, lift, 0), push, shape, pair[1], pair[0], self)
			fx.burst(pair[0].lerp(pair[1], 0.5) + Vector3(0, 0, 0.4), 7, 0.55, 0.20, accent2)
			if target.damage_percent > before: _on_struck(target, damage)
			break

# Lifted on a column of foam from under the base.
func _tick_froth() -> void:
	var v: Dictionary = kit.froth
	if move_clock < 0.42:
		_jitter += 1.0
		var base: Vector3 = poses.spot("Hips", Vector3(0, 0.02, 0))
		for i in 2:
			var sway := 0.32 * sin(_jitter * 1.9 + i * 2.4)
			fx._add("puff", 0.34, FOAM if i == 0 else CREAM, base + Vector3(sway * 0.3, 0, 0.1), base + Vector3(sway * 1.6, -1.15, 0.1), Vector3.ONE * 0.12, Vector3.ONE * 0.30)
	var phase := int(move_clock / 0.12)
	if phase >= 3: return
	var last := phase == 2
	if phase != move_beat:
		move_beat = phase
		struck.clear()
		fx.ring(rise_from.lerp(global_position, 0.5) + Vector3(0, 0.2, 0), 0.25, float(v.radius), 0.24, FOAM, true)
	hit_capsule(rise_from + Vector3.UP * 0.4, global_position + Vector3.UP * 1.1, float(v.radius), float(v.last_damage if last else v.damage), float(v.last_push if last else v.push), 2.2, move_heading, true)

# Hold down + G: Gille's thermos is tipped into the cream. It fills the bar while G is held and leaves them wide open.
func _tick_top_up(dt: float) -> void:
	var v: Dictionary = kit.top_up
	if is_grounded(): velocity.x = 0.0
	if topped: return
	var held: bool = g_held if control_type == "human" else move_clock < float(v.bot_hold)
	if dry:
		if move_clock >= float(v.dry): _top_up_done()
		return
	if move_clock >= float(v.start):
		add_caffeine(float(v.fill) * dt)
		if state != "" or (not held and move_clock >= float(v.least)): _top_up_done()
	elif not held and move_clock >= float(v.least): _top_up_done()

func _top_up_done() -> void:
	topped = true
	SOUND.stop_loop(self)
	move_length = move_clock + float(kit.top_up.recover)
	attack_cooldown = float(kit.top_up.recover)
	poses.moves["Top Up"] = P.top_up(move_clock, move_length)

func pouring() -> bool:
	return move_name == "Top Up" and not topped and not dry and move_clock >= float(kit.top_up.start)

# ---------------- what shows ----------------
func _tick_looks(dt: float) -> void:
	_flash = maxf(0.0, _flash - dt * 2.5)
	var live: bool = controls_enabled and stocks > 0
	# the LED face
	if _face_mat:
		var shown := maxf(buzz, sag) if live else 0.0
		_face.visible = shown > 0.01
		_face_mat.set_shader_parameter("show", smoothstep(0.0, 0.6, shown))
		_face_mat.set_shader_parameter("mood", 1 if state == "buzzed" or (state == "" and buzz > sag) else 2)
		_face_mat.set_shader_parameter("clock", frame_clock)
	# the two bean dials: their glow is the bar, they burn orange while Buzzed and go dark in the Crash
	var pulse := 0.5 + 0.5 * sin(frame_clock * 17.0)
	for pair in _dials:
		var glow: MeshInstance3D = pair[0]; var shade: MeshInstance3D = pair[1]
		var level := 1.0 if state == "buzzed" else (0.0 if state == "crash" else caffeine)
		glow.visible = live and level > 0.02
		(glow.material_override as StandardMaterial3D).albedo_color = Color(ORANGE.lerp(Color(1.0, 0.80, 0.30), pulse if state == "buzzed" else 0.0), 0.25 + 0.7 * level)
		glow.scale = Vector3(DIAL, DIAL, 0.012) * (1.0 + (0.25 * pulse if state == "buzzed" else 0.0))
		shade.visible = live and sag > 0.05
		shade.scale = Vector3(DIAL, DIAL, 0.012) * 1.1
		(shade.material_override as StandardMaterial3D).albedo_color = Color(0.02, 0.02, 0.025, 0.85 * sag)
	# Buzzed: they crackle
	if state == "buzzed" and live:
		_jitter += dt
		if _jitter >= 0.075:
			_jitter = 0.0
			var n := int(frame_clock * 13.0)
			var mid: Vector3 = poses.spot("Spine2", MIDDLE)
			for k in 2:
				var side := 1.0 if (n + k) % 2 == 0 else -1.0
				var from := mid + Vector3(side * (0.50 + 0.06 * (n % 3)), -0.45 + 0.32 * ((n + 2 * k) % 4), 0.35)
				fx.bolt(from, from + Vector3(side * 0.36, 0.26 - 0.13 * (n % 3), 0), 0.16, Color(1.0, 0.70, 0.18), n + k)
	# the bar
	if _bar:
		_bar.visible = live
		_bar.position = Vector3(0, 2.28, 0.6)
		_bar.scale = Vector3.ONE * (1.0 + 0.3 * _flash)
		var shown: float = caffeine
		var color := COFFEE.lerp(ORANGE, smoothstep(0.35, 1.0, caffeine)).lightened(0.15)
		if state == "buzzed":
			shown = state_left / float(kit.caffeine.buzz)
			color = ORANGE.lerp(Color(1, 0.95, 0.6), pulse)
		elif state == "crash":
			shown = state_left / float(kit.caffeine.crash)
			color = Color(0.45, 0.50, 0.62)
		_bar_fill.scale.x = maxf(shown, 0.001)
		_bar_fill.position.x = -0.40 * (1.0 - shown)
		(_bar_fill.material_override as StandardMaterial3D).albedo_color = color
		(_bar_rim.material_override as StandardMaterial3D).albedo_color = Color(ORANGE, 0.95) if state == "buzzed" else (Color(0.5, 0.55, 0.7, 0.9) if state == "crash" else Color(1, 1, 1, 0.6))
		_bar_text.visible = state != ""
		_bar_text.text = "BUZZED!" if state == "buzzed" else "CRASH"
		_bar_text.modulate = Color(1.0, 0.78, 0.30) if state == "buzzed" else Color(0.70, 0.76, 0.90)
	_tick_thermos(dt)

func _quad(w: float, h: float, color: Color, order: int) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.albedo_color = color
	mat.render_priority = order
	var node := MeshInstance3D.new()
	node.mesh = q
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar.add_child(node)
	return node

func _build_bar() -> void:
	_bar = Node3D.new()
	_bar.name = "Caffeine"
	add_child(_bar)
	_bar_rim = _quad(0.88, 0.15, Color(1, 1, 1, 0.6), 5)
	var plate := _quad(0.84, 0.11, Color(0.07, 0.04, 0.03, 0.95), 6)
	plate.position.z = 0.001
	_bar_fill = _quad(0.80, 0.07, COFFEE, 7)
	_bar_fill.position.z = 0.002
	_bar_text = Label3D.new()
	_bar_text.name = "State"
	_bar_text.font_size = 40
	_bar_text.pixel_size = 0.0042
	_bar_text.outline_size = 12
	_bar_text.no_depth_test = true
	_bar_text.render_priority = 9
	_bar_text.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_bar_text.position = Vector3(0, 0.18, 0.003)
	_bar.add_child(_bar_text)

# A patch of the glass itself, lifted a few millimetres, on which the other two faces are drawn.
func _build_face() -> void:
	var body: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var data: Array = body.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var box := Rect2(-0.25, 0.64, 0.50, 0.29)      # the face on the front of the jar: x, height
	var out_v := PackedVector3Array(); var out_n := PackedVector3Array(); var out_uv := PackedVector2Array()
	for t in range(0, index.size(), 3):
		var tri := [index[t], index[t + 1], index[t + 2]]
		var lo := Vector2(9, 9); var hi := Vector2(-9, -9); var front := true
		for i in tri:
			var v: Vector3 = verts[i]
			lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y)); hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
			if v.z < 0.10 or normals[i].z < 0.35 or v.y < 0.36 or v.y > 1.27: front = false
		if not front or not Rect2(lo, hi - lo).intersects(box): continue
		for i in tri:
			var v: Vector3 = verts[i]
			out_v.append(v + normals[i] * 0.004)
			out_n.append(normals[i])
			out_uv.append(Vector2(v.x / 0.46 + 0.5, (v.y - 0.785) / 0.27 + 0.5))
	if out_v.is_empty(): return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out_v; arrays[Mesh.ARRAY_NORMAL] = out_n; arrays[Mesh.ARRAY_TEX_UV] = out_uv
	var patch := ArrayMesh.new()
	patch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_face_mat = ShaderMaterial.new()
	_face_mat.shader = preload("res://newcomers/coffeeblender/face.gdshader")
	_face_mat.render_priority = 2
	var hold := BoneAttachment3D.new()
	hold.name = "Glass"
	skeleton.add_child(hold)
	hold.bone_name = H + "Spine2"
	_face = MeshInstance3D.new()
	_face.name = "LedFace"
	_face.mesh = patch
	_face.material_override = _face_mat
	_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_face.transform = skeleton.get_bone_global_rest(skeleton.find_bone(H + "Spine2")).affine_inverse() * (skeleton.global_transform.affine_inverse() * body.global_transform)
	_face.visible = false
	hold.add_child(_face)

func _build_dials() -> void:
	var hold := BoneAttachment3D.new()
	hold.name = "Base"
	skeleton.add_child(hold)
	hold.bone_name = H + "Hips"
	var back := skeleton.get_bone_global_rest(skeleton.find_bone(H + "Hips")).affine_inverse()
	for x in [0.213, -0.213]:
		var pair := []
		for kind in 2:
			var node := MeshInstance3D.new()
			node.name = "Dial%s%d" % ["Glow" if kind == 0 else "Shade", _dials.size()]
			node.mesh = fx.meshes.ball
			node.material_override = FX.material(ORANGE if kind == 0 else Color(0.02, 0.02, 0.02, 0.8), false)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var out := Vector3(0.436 * signf(x), 0.318, 0.842)      # the dials are domes on the chamfered corners of the base
			node.transform = back * Transform3D(Basis(Quaternion(Vector3.BACK, out)) * Basis.from_scale(Vector3(DIAL, DIAL, 0.012)), Vector3(x, 0.225, 0.236) + out * 0.022)
			node.visible = false
			hold.add_child(node)
			pair.append(node)
		_dials.append(pair)

# Gille's red thermos. It exists only while Top Up runs.
func _build_thermos() -> void:
	_thermos = Node3D.new()
	_thermos.name = "Thermos"
	_visual_root.add_child(_thermos)
	var parts := [[0.078, 0.27, 0.0, Color(0.80, 0.07, 0.07), 0.35], [0.081, 0.035, -0.135, Color(0.12, 0.12, 0.13), 0.5], [0.066, 0.05, 0.155, Color(0.72, 0.73, 0.76), 0.3], [0.050, 0.05, 0.20, Color(0.10, 0.10, 0.11), 0.5]]
	for part in parts:
		var tube := CylinderMesh.new()
		tube.top_radius = float(part[0]); tube.bottom_radius = float(part[0]); tube.height = float(part[1]); tube.radial_segments = 14; tube.rings = 1
		var mat := StandardMaterial3D.new()
		mat.albedo_color = part[3]
		mat.roughness = float(part[4])
		mat.metallic = 0.3 if float(part[4]) < 0.4 else 0.0
		var node := MeshInstance3D.new()
		node.mesh = tube
		node.material_override = mat
		node.position = Vector3(0, float(part[2]), 0)
		_thermos.add_child(node)
	var pipe := CylinderMesh.new()
	pipe.top_radius = 0.022; pipe.bottom_radius = 0.030; pipe.height = 1.0; pipe.radial_segments = 8; pipe.rings = 1
	_stream = MeshInstance3D.new()
	_stream.name = "Pour"
	_stream.mesh = pipe
	_stream.material_override = FX.material(COFFEE, false)
	_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(_stream)
	_thermos.hide(); _stream.hide()

func _tick_thermos(dt: float) -> void:
	if _thermos == null: return
	var want: bool = move_name == "Top Up" and not topped
	_thermos_out = move_toward(_thermos_out, 1.0 if want else 0.0, dt * (5.5 if want else 9.0))
	_thermos.visible = _thermos_out > 0.01 and controls_enabled
	_stream.visible = false
	if not _thermos.visible: return
	var here := _visual_root.global_transform.affine_inverse()
	var claw: Vector3 = here * bone_at("LeftHand")
	var top: Vector3 = here * (poses.spot("Cream", Vector3(0, 1.50, 0)) as Vector3)
	var u := smoothstep(0.0, 1.0, _thermos_out)
	var hang := top + Vector3(-0.34, 0.42, 0.10)
	var tilt := lerpf(0.0, -2.10, smoothstep(0.55, 1.0, u)) + (0.16 * sin(frame_clock * 26.0) if dry and want else 0.0)
	_thermos.position = claw.lerp(hang, u) + Vector3(0, 0.25 * sin(PI * u), 0)
	_thermos.rotation = Vector3(0, 0, tilt)
	_thermos.scale = Vector3.ONE * 1.35 * smoothstep(0.0, 0.35, _thermos_out)
	if pouring():
		var mouth := _thermos.position + Basis(Vector3.BACK, tilt) * Vector3(0, 0.23 * 1.35, 0)
		var into := top + Vector3(0.0, -0.06, 0.06)
		var run := into - mouth
		_stream.visible = true
		_stream.position = (mouth + into) * 0.5
		_stream.basis = Basis(Quaternion(Vector3.UP, run.normalized())) * Basis.from_scale(Vector3(1.0 + 0.25 * sin(frame_clock * 31.0), run.length(), 1.0))
		_swirl += dt
		if _swirl >= 0.09:
			_swirl = 0.0
			var splash: Vector3 = poses.spot("Cream", Vector3(0, 1.46, 0))
			fx._add("puff", 0.22, FOAM, splash + Vector3(0, 0, 0.2), splash + Vector3(0.22 * sin(frame_clock * 40.0), 0.22, 0.2), Vector3.ONE * 0.04, Vector3.ONE * 0.07)
