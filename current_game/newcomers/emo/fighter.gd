extends "res://newcomers/kit_fighter.gd"
## Emo, "The Emo Zilla": a small bored capsule who never takes his hands out of his pockets.
## ZILLA: he grows as he is hurt. Under 50 % of his own damage he is small (1.4 m), from 50 % one and a half
## times that, from 100 % twice (2.8 m, the biggest body in the game). Bigger, every attack reaches further and
## launches harder and his sigh is wider and longer, and he is a bigger target: the receiving capsules grow with
## him. Weight, speed, jump and recovery height do not change. The change is a short swell at the first moment
## he is free to act; it never interrupts hitstun, a launch or a move of his own. A new stock starts small.
## Nothing is shown over his head: his size is the state.
## LITTLE BROTHERS (down + G): small copies of him run in from behind, as many as his size (one, two, three),
## bonk the first opponent they reach and leave. He cannot call again until they have all gone and a few
## seconds have passed; called early he only whistles.

const MATH = preload("res://scripts/combat_math.gd")
const P := preload("res://newcomers/emo/poses.gd")
const BROTHER := preload("res://newcomers/emo/brother.gd")
const BREATH := Color(0.76, 0.84, 0.95, 0.50)
const STEEL := Color(0.82, 0.87, 0.95)
const MOUTH := Vector3(0.0, 0.67, 0.36)      # rest-pose points that ride the Head bone
const GOGGLE := Vector3(0.0, 1.03, 0.43)

var stage := 1               # 1 small, 2 one and a half times, 3 twice
var size := 1.0              # how big he is drawn and received right now
var grow_from := 1.0
var grow_clock := -1.0       # seconds into a change of size; -1 when he is not changing
var brothers: Array = []
var brothers_out := false    # somebody is still on the stage
var brother_rest := 0.0      # seconds before he may call again, counted from when the last one left
var called := false
var sigh_done := false
var breath_lock := 0.0       # out of breath: seconds before he can sigh again
var armour := 0              # hits Rampage can still shrug off
var shrugged := 0.0          # seconds the shrug-off flash has left
var ramp_done := false
var ramp_air := false
var rampage_spent := false   # one Rampage per airtime
var lean_spent := false      # Lean In carries him once per airtime
var lean_carry := false
var weight_bounce := false
var huffed := false
var rise_from := Vector3.ZERO
var g_held := false
var _variants := {}
var _pill: CollisionShape3D
var _pill_for := 0.0
var _puff := 0.0
var _bot_turn := 0
var _mood_t := 0.0
var _cone: MeshInstance3D      # the breath of the Heavy Sigh; only there while he blows
var _cone_power := 0.0

func _init() -> void:
	super()
	accent = Color(0.80, 0.88, 0.98)
	accent2 = Color(1.0, 0.86, 0.32)

func _setup_poses() -> void:
	poses = preload("res://newcomers/emo/rig.gd").new()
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
	poses.tumble_flail = 1.0
	poses.open_out = P.OPEN_OUT.duplicate()
	poses.hop_up = P.HOP_UP.duplicate()
	poses.hop_down = P.HOP_DOWN.duplicate()
	poses.moves = P.moves()
	poses.low_moves = ["FLOP"]
	poses.taunt_keys = P.TAUNT
	var run_speed := MOVE_SPEED * float(kit.speed)
	poses.gait = {"jog": run_speed, "sprint": minf(run_speed * 1.3, 12.0), "bounce": 1.0, "sway": 1.0, "arm": 1.0}

func _ready() -> void:
	super()
	# his own receiving capsules: they follow the top of him and grow with him
	var old := get_node("BodyHurtboxes")
	remove_child(old)
	old.free()
	var receivers := preload("res://newcomers/emo/hurtboxes.gd").new()
	receivers.name = "BodyHurtboxes"
	add_child(receivers)
	# his own ledge: hands in his pockets, he hangs by the rim of his goggle
	if ledge_grab:
		var was = ledge_grab
		remove_child(was)
		was.free()
		ledge_grab = preload("res://newcomers/emo/hang.gd").new()
		ledge_grab.name = "LedgeGrab"
		add_child(ledge_grab)
	_pill = _body_capsule(self)
	for i in int(kit.brothers.count):
		var b := BROTHER.new()
		b.name = "LittleBrother%d" % (i + 1)
		b.source = self
		b.index = i
		b.top_level = true
		add_child(b)
		brothers.append(b)

# ---------------- Zilla ----------------
func zilla(list: String) -> float:
	return float(kit.zilla[list][stage - 1])

func want_stage() -> int:
	if damage_percent >= float(kit.zilla.big_at): return 3
	return 2 if damage_percent >= float(kit.zilla.mid_at) else 1

func _free_to_change() -> bool:
	return controls_enabled and stocks > 0 and hitstun <= 0.0 and move_name == "" and attack_cooldown <= 0.0 and landing_lag <= 0.0 \
		and not (tumble and tumble.active) and not (ledge_grab and ledge_grab.active()) and freeze_remaining <= 0.0 and sleep_remaining <= 0.0 \
		and not magic_locked() and not is_instance_valid(caught_by)

func _tick_size(dt: float) -> void:
	var want := want_stage()
	if want != stage and _free_to_change():
		var bigger := want > stage
		stage = want
		grow_from = size
		grow_clock = 0.0
		if is_inside_tree():
			var goal := zilla("sizes")
			SOUND.play(self, "super_wind" if bigger else "quark_fizzle", -11.0)
			if bigger:
				SOUND.play(self, "fleety_stomp", -8.0, 0.22)
				for i in 3: fx.ring(global_position + Vector3(0, 0.05, 0), 0.3 * goal, (0.9 + 0.45 * i) * goal, 0.32, Color(0.85, 0.80, 0.70, 0.7), true, 0.08 * i)
				fx.dust(global_position, 0.0, 8)
	var goal := zilla("sizes")
	if grow_clock >= 0.0:
		grow_clock += dt
		var u := clampf(grow_clock / float(kit.zilla.grow), 0.0, 1.0)
		size = lerpf(grow_from, goal, smoothstep(0.0, 1.0, u)) * (1.0 + 0.09 * sin(PI * u) * signf(goal - grow_from))
		poses.swell = sin(PI * u)
		if u >= 1.0:
			grow_clock = -1.0
			size = goal
			poses.swell = 0.0
	poses.size = size
	_fit_pill()

# The solid body other fighters stand against grows with him, so nobody stands inside his belly.
func _fit_pill() -> void:
	if _pill == null or is_equal_approx(_pill_for, size): return
	_pill_for = size
	var sizes: Array = kit.zilla.sizes; var pills: Array = kit.zilla.pill
	var i := 0
	while i < sizes.size() - 2 and size > float(sizes[i + 1]): i += 1
	var u := clampf(inverse_lerp(float(sizes[i]), float(sizes[i + 1]), size), 0.0, 1.0)
	var cap := _pill.shape as CapsuleShape3D
	cap.radius = lerpf(float(pills[i][0]), float(pills[i + 1][0]), u)
	cap.height = lerpf(float(pills[i][1]), float(pills[i + 1][1]), u)
	_pill.position.y = cap.height * 0.5

func _kit_reset() -> void:
	stage = 1
	size = 1.0
	grow_clock = -1.0
	if poses:
		poses.size = 1.0
		poses.swell = 0.0
		poses.winded = 0.0
		poses.extra = {}
	_fit_pill()
	for b in brothers: b.send_home()
	brothers_out = false
	brother_rest = 0.0
	if _cone: _cone.hide()
	breath_lock = 0.0
	armour = 0
	shrugged = 0.0
	rampage_spent = false
	lean_spent = false
	lean_carry = false
	weight_bounce = false

# ---------------- moves ----------------
# Bigger, the same move reaches further (its strike point and radius grow with the body), launches harder and
# does a little more damage.
func normal() -> Dictionary:
	var d: Dictionary = kit.normals.get(move_name, {})
	if d.is_empty() or stage == 1: return d
	var key := "%s %d" % [move_name, stage]
	if not _variants.has(key):
		var s := zilla("sizes"); var launch := zilla("launch"); var harder := zilla("damage")
		var v := d.duplicate(true)
		v.offset = [float(d.offset[0]) * s, float(d.offset[1]) * s]
		v.radius = float(d.radius) * s
		if d.has("column"): v.column = float(d.column) * s
		var hits := []
		for h in d.hits: hits.append([h[0], h[1], float(h[2]) * harder, float(h[3]) * launch, h[4]])
		v.hits = hits
		_variants[key] = v
	return _variants[key]

func _strike_point(d: Dictionary) -> Vector3:
	var way := -move_heading if d.get("back", false) else move_heading
	var at: Vector3 = poses.spot(str(d.limb), Vector3(d.spot[0], d.spot[1], d.spot[2])) if d.has("spot") else bone_at(str(d.limb))
	return Vector3(at.x + way * float(d.offset[0]), at.y + float(d.offset[1]), 0.0)

func _strike(d: Dictionary, hit: Array) -> void:
	if move_name == "PILL ROLL":      # the whole barrel
		var point := _strike_point(d)
		hit_capsule(Vector3(point.x - move_heading * 0.8 * size, point.y, 0), point, float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading)
		return
	if d.has("root"):      # a body blow: everything between the root and the part that leads
		var way := -move_heading if d.get("back", false) else move_heading
		var r: Array = d.root
		var root: Vector3 = poses.spot(str(r[0]), Vector3(r[1], r[2], r[3]))
		hit_capsule(Vector3(root.x, root.y, 0), _strike_point(d), float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), way, d.get("around", false))
		return
	super(d, hit)

func _show_strike(d: Dictionary, at: Vector3) -> void:
	match move_name:
		"FLOP":
			fx.ring(Vector3(at.x, global_position.y + 0.05, 0), 0.2 * size, float(d.radius) * 1.5, 0.24, Color(0.85, 0.80, 0.70, 0.7), true)
			fx.dust(Vector3(at.x, global_position.y, 0), 0.0, 6)
		"PILL ROLL":
			fx.dust(global_position - Vector3(move_heading * 0.3, 0, 0), -move_heading, 6)
		"DEAD WEIGHT", "TUMBLE DRY":
			pass
		_:
			super(d, at)

func _on_move_started() -> void:
	lean_carry = false
	if move_name == "LEAN IN" and not lean_spent:
		lean_spent = true
		lean_carry = true

func _on_struck(_target: Node, _damage: float) -> void:
	if move_name == "DEAD WEIGHT": weight_bounce = true

# Lean In carries him forward, flat, once per airtime.
func _drive_normal() -> void:
	super()
	if move_name == "LEAN IN" and lean_carry and hitstun <= 0.0 and move_clock >= 0.06 and move_clock < 0.32:
		velocity.x = move_heading * (float(kit.lean.speed) + AIR_ACCELERATION / float(Engine.physics_ticks_per_second))
		velocity.y = maxf(velocity.y, float(kit.lean.hop) if move_clock < 0.12 else -1.5)

func _end_move() -> void:
	if move_name == "Heavy Sigh":
		SOUND.stop_loop(self)
		if not sigh_done: _out_of_breath()      # knocked out of it: the breath is spent all the same
	if poses: poses.extra = {}
	lean_carry = false
	super()

func read_controls(delta: float) -> Dictionary:
	var input: Dictionary = super(delta)
	g_held = input.special
	if move_name in ["Heavy Sigh", "Cough", "Little Brothers", "Whistle"] and is_grounded():
		input = input.duplicate()
		input.left = false
		input.right = false
	return input

func receive_hit(hit_damage: float, direction: Vector3, base_knockback: float) -> void:
	var open: bool = hit_damage > 0.0 and controls_enabled and stocks > 0 and not is_revival_protected() and not is_ledge_intangible()
	if open and move_name == "Rampage" and armour > 0 and not ramp_done and move_clock >= float(kit.rampage.armour_from):
		# Head down, he does not even notice the first one. The damage counts all the same.
		armour -= 1
		shrugged = 0.22
		last_damage_source = hit_source
		hit_source = null
		collateral_hit = false
		damage_percent = MATH.apply_damage(damage_percent, hit_damage)
		var at := global_position + Vector3(0, 0.75 * size, 0.35)
		fx.ring(at, 0.25 * size, 0.85 * size, 0.22, STEEL)
		fx.burst(at, 7, 0.7 * size, 0.2, accent2, Vector3(-direction.x, 0.4, 0), 2.2)
		SOUND.play(self, "steel", -9.0)
		state_changed.emit()
		return
	var before := damage_percent
	super(hit_damage, direction, base_knockback)
	if damage_percent > before:
		# Small Zilla rocks back without folding below a chest-high follow-up.
		# The head capsule still follows the drawn head; keep the full recoil when grown.
		poses.hurt.tip = -0.26 if stage == 1 else P.HURT.tip
		poses.hurt.head = -0.35 if stage == 1 else P.HURT.head
		poses.hurt.SY = 1.0 if stage == 1 else P.HURT.SY
		for b in brothers: b.leave()      # they lose heart when their big brother is hit

func _taunting() -> bool:
	for taunt in [summon_warmup, accepted_taunt]:
		if taunt and taunt.active and taunt.get("posed"): return true
	return false

func _fire_air_cushion() -> void:
	super()
	# the mid-air jump rides a puff of his own breath
	var under := global_position + Vector3(0, 0.1 * size, 0.2)
	for i in 5: fx._add("puff", 0.30, BREATH, under + Vector3(0.12 * (i - 2) * size, 0, 0), under + Vector3(0.30 * (i - 2) * size, -0.75 * size, 0), Vector3.ONE * 0.10 * size, Vector3.ONE * 0.26 * size, Basis.IDENTITY, 0.015 * i)

# Emblem and tattoo read normally when the fighter faces left.
var _print_mesh: MeshInstance3D
var _right_print: Material
var _left_print: ShaderMaterial
func _face_prints() -> void:
	if not _print_mesh:
		for m in model.find_children("*", "MeshInstance3D", true, false):
			if not m.mesh or not m.mesh.get_surface_count(): continue
			var mat = m.get_active_material(0)
			if not mat is BaseMaterial3D or not mat.albedo_texture: continue
			_print_mesh = m
			_right_print = mat
			_left_print = ShaderMaterial.new()
			_left_print.shader = preload("res://newcomers/emo/letters.gdshader")
			_left_print.set_shader_parameter("atlas", mat.albedo_texture)
			break
	if _print_mesh and (_print_mesh.get_surface_override_material(0) == _left_print) != (facing < 0):
		_print_mesh.set_surface_override_material(0, _left_print if facing < 0 else _right_print)

func _physics_process(dt: float) -> void:
	_face_prints()
	if counter_hitstop <= 0.0 and hitstun <= 0.0: _drive_special()
	super(dt)
	if _taunting(): poses.again()      # the shared taunt moves arms; his stay in his pockets
	var tag := get_node_or_null("PlayerLabel")
	if tag: tag.position.y = maxf(2.9, 1.4 * size + 1.15)
	var line := get_node_or_null("TauntLine")
	if line and line.visible: line.position.y = 3.5 + 0.62 * ((player_index - 1) % 4) + maxf(0.0, 1.4 * size - 1.75)

func _kit_tick(dt: float) -> void:
	if is_grounded():
		if move_name != "Rampage": rampage_spent = false
		if move_name != "LEAN IN": lean_spent = false
	breath_lock = maxf(0.0, breath_lock - dt)
	shrugged = maxf(0.0, shrugged - dt)
	poses.winded = clampf(breath_lock / 0.4, 0.0, 1.0) if move_name == "" else 0.0
	if weight_bounce and move_name == "DEAD WEIGHT":      # he bounces off whoever he sat on
		_end_move()
		attack_cooldown = 0.14
		velocity.y = float(kit.weight_bounce)
		fx.ring(global_position + Vector3(0, 0.1, 0.3), 0.2 * size, 0.8 * size, 0.2, accent)
	weight_bounce = false
	if _cone and _cone.visible:      # the breath thins out when he stops, and is gone
		if move_name != "Heavy Sigh" or sigh_done:
			_cone_power = maxf(0.0, _cone_power - dt * 6.0)
			(_cone.material_override as ShaderMaterial).set_shader_parameter("power", _cone_power)
			if _cone_power <= 0.0: _cone.hide()
	if _taunting():      # the taunt's sigh comes out of him too
		for taunt in [summon_warmup, accepted_taunt]:
			if taunt and taunt.active and taunt.get("posed") and taunt.elapsed > 1.0 and taunt.elapsed < 2.3:
				_puff += dt
				if _puff >= 0.07:
					_puff = 0.0
					var lips: Vector3 = poses.spot("Head", MOUTH)
					var k := fposmod(taunt.elapsed * 7.3, 1.0)
					fx._add("puff", 0.5, Color(BREATH, 0.40), lips + Vector3(facing * 0.06 * size, 0, 0.25), lips + Vector3(facing * (0.6 + 0.5 * k) * size, (-0.25 + 0.3 * k) * size, 0.25), Vector3.ONE * 0.06 * size, Vector3.ONE * (0.16 + 0.08 * k) * size)
	_tick_brothers(dt)
	_tick_size(dt)
	# Rampage: the stomp, and the shudder when a hit bounces off him
	poses.extra = {}
	if move_name == "Rampage" and not ramp_done and move_clock >= float(kit.rampage.start):
		var beat := move_clock * 17.0
		poses.extra = {"bank": 0.13 * sin(beat), "hip": Vector2(0, 0.05 * absf(sin(beat))) if not ramp_air else Vector2.ZERO, "SY": -0.05 * absf(cos(beat))}
		_puff += dt
		if _puff >= 0.092 and is_grounded():
			_puff = 0.0
			fx.dust(global_position - Vector3(move_heading * 0.2 * size, 0, 0), -move_heading, 3 + stage)
			SOUND.play(self, "fleety_stomp", -17.0 + 2.0 * stage)
	if shrugged > 0.0:
		var e: Dictionary = poses.extra
		e["SY"] = float(e.get("SY", 0.0)) - 0.10 * sin(shrugged * 50.0) * (shrugged / 0.22)
		poses.extra = e
	# bored: the little sigh of the idle
	var t := fposmod(frame_clock, 5.6)
	if _mood_t < 3.8 and t >= 3.8 and move_name == "" and is_grounded() and absf(velocity.x) < 0.4 and hitstun <= 0.0 and controls_enabled and not crouch_held:
		var mouth: Vector3 = poses.spot("Head", MOUTH)
		for i in 3: fx._add("puff", 0.55, Color(BREATH, 0.32), mouth + Vector3(facing * 0.05, 0, 0.25), mouth + Vector3(facing * (0.35 + 0.12 * i) * size, (-0.16 - 0.05 * i) * size, 0.25), Vector3.ONE * 0.04 * size, Vector3.ONE * (0.10 + 0.03 * i) * size, Basis.IDENTITY, 0.06 * i)
	_mood_t = t

# ---------------- specials ----------------
# The CPU only ever presses G with a direction held (scripts/bot_controller.gd), which would make every special
# of his a Rampage. So a CPU Emo takes turns: Rampage, then his brothers if they will come, then a sigh.
func _bot_pick(slot: String) -> String:
	if control_type != "bot" or slot != "side": return slot
	_bot_turn += 1
	match _bot_turn % 3:
		1: return "side"
		2: return "down" if brothers_ready() else "neutral"
	return "neutral"

func special(slot: String, _aim: Vector2) -> void:
	match _bot_pick(slot):
		"neutral":
			if breath_lock > 0.0:      # nothing left to sigh with
				begin_special("Cough", float(kit.sigh.cough))
				if is_grounded(): velocity.x = 0.0
				var mouth: Vector3 = poses.spot("Head", MOUTH)
				fx._add("puff", 0.25, Color(BREATH, 0.35), mouth + Vector3(facing * 0.05, 0, 0.25), mouth + Vector3(facing * 0.3 * size, -0.05, 0.25), Vector3.ONE * 0.04 * size, Vector3.ONE * 0.10 * size)
				SOUND.play(self, "quark_fizzle", -14.0)
				return
			begin_special("Heavy Sigh", float(kit.sigh.longest) + float(kit.sigh.recover))
			sigh_done = false
			_puff = 0.0
			poses.moves["Heavy Sigh"] = P.sigh(9.0, 9.2) if is_grounded() else P.sigh_air(9.0, 9.2)
			if is_grounded(): velocity.x = 0.0
			SOUND.play(self, "absorb", -16.0)
		"side":
			if rampage_spent: return
			var v: Dictionary = kit.rampage
			begin_special("Rampage", float(v.duration))
			ramp_air = not is_grounded()
			rampage_spent = ramp_air
			ramp_done = false
			armour = 1
			_puff = 0.0
			poses.moves["Rampage"] = P.rampage(float(v.run_end), float(v.duration), ramp_air)
			SOUND.play(self, "dash", -11.0, float(v.start))
		"up":
			begin_special("Big Huff", float(kit.huff.duration))
			recovery_spent = true
			jumps_used = 2
			huffed = false
			rise_from = global_position
			velocity = Vector3(facing * float(kit.huff.drift), float(kit.huff.rise), 0)
			fx.ring(global_position + Vector3.UP * 0.06, 0.2 * size, 1.0 * size, 0.28, accent, true)
			SOUND.play(self, "thruster", -10.0)
		"down":
			if not brothers_ready():
				begin_special("Whistle", float(kit.brothers.whistle))
				if is_grounded(): velocity.x = 0.0
				var mouth: Vector3 = poses.spot("Head", MOUTH)
				for i in 3: fx.ring(mouth + Vector3(facing * (0.16 + 0.06 * i) * size, (0.10 + 0.20 * i) * size, 0.3), 0.025 * size, 0.075 * size, 0.40, Color(0.8, 0.84, 0.9, 0.8), false, 0.12 + 0.11 * i)
				SOUND.play(self, "ui_move", -12.0, 0.12)
				return
			begin_special("Little Brothers", float(kit.brothers.duration))
			called = false
			if is_grounded(): velocity.x = 0.0

func _tick_special(dt: float) -> void:
	match move_name:
		"Heavy Sigh": _tick_sigh(dt)
		"Rampage": _tick_rampage()
		"Big Huff": _tick_huff(dt)
		"Little Brothers":
			if is_grounded(): velocity.x = 0.0
			if not called and move_clock >= float(kit.brothers.call_at):
				called = true
				_send_brothers()
		"Cough", "Whistle":
			if is_grounded(): velocity.x = 0.0

# ---- Heavy Sigh: a long bored breath that pushes whoever is in it, for as long as G is held (up to a second).
# Afterwards he is out of breath: he has to breathe in again before the next one, and the longer he blew the
# longer that takes. It shows on him: he is flatter and slumped until the breath is back.
func _tick_sigh(dt: float) -> void:
	var v: Dictionary = kit.sigh
	if is_grounded(): velocity.x = 0.0
	if sigh_done or move_clock < float(v.start): return
	var blown := move_clock - float(v.start)
	var held: bool = g_held if control_type == "human" else blown < float(v.bot_hold)
	var s := zilla("sizes")
	var reach := float(v.length) * s
	var mouth: Vector3 = poses.spot("Head", MOUTH)
	if move_beat < 0: SOUND.loop(self, "wing_gust", -12.0)
	_show_breath(mouth, reach, float(v.radius[2]) * s, minf(1.0, blown / 0.12))
	_puff += dt
	if _puff >= 0.04:
		_puff = 0.0
		var n := int(blown * 25.0)
		for k in 2:
			var spread := (fposmod((n * 2 + k) * 0.618, 1.0) - 0.5) * 2.0
			fx._add("puff", 0.34, BREATH, mouth + Vector3(move_heading * 0.08 * s, 0, 0.25), mouth + Vector3(move_heading * reach * (0.7 + 0.3 * fposmod((n * 2 + k) * 0.37, 1.0)), spread * float(v.radius[2]) * s * 0.8, 0.25), Vector3.ONE * 0.10 * s, Vector3(0.44, 0.32, 0.32) * s * (0.8 + 0.4 * fposmod(n * 0.27, 1.0)))
	var beat := int(blown / float(v.pulse))
	if beat != move_beat:
		move_beat = beat
		struck.clear()
		var radii: Array = v.radius
		for i in radii.size():
			var a := Vector3(mouth.x + move_heading * reach * i / float(radii.size()), mouth.y, 0)
			var b := Vector3(mouth.x + move_heading * reach * (i + 1) / float(radii.size()), mouth.y, 0)
			hit_capsule(a, b, float(radii[i]) * s, float(v.damage) * zilla("damage"), float(v.push) * zilla("launch"), float(v.lift), move_heading)
	if blown >= float(v.blow) or (not held and move_clock >= float(v.least)): _sigh_over()

# The cone itself: a mesh of his own, built the first time he sighs and hidden whenever he is not blowing.
func _show_breath(mouth: Vector3, reach: float, radius: float, power: float) -> void:
	if _cone == null:
		_cone = MeshInstance3D.new()
		_cone.name = "Breath"
		var shape := CylinderMesh.new()
		shape.top_radius = 0.2; shape.bottom_radius = 1.0; shape.height = 1.0
		shape.radial_segments = 20; shape.rings = 6; shape.cap_top = false; shape.cap_bottom = false
		_cone.mesh = shape
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://newcomers/emo/breath.gdshader")
		_cone.material_override = mat
		_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cone.top_level = true
		add_child(_cone)
	_cone.show()
	_cone_power = power
	(_cone.material_override as ShaderMaterial).set_shader_parameter("power", power)
	var far := reach * (0.55 + 0.45 * power)
	_cone.global_transform = Transform3D(Basis(Vector3(0, radius, 0), Vector3(-move_heading * far, 0, 0), Vector3(0, 0, radius * 0.7)), mouth + Vector3(move_heading * far * 0.5, 0, 0.1))

func _sigh_over() -> void:
	sigh_done = true
	SOUND.stop_loop(self)
	_out_of_breath()
	move_length = move_clock + float(kit.sigh.recover)
	attack_cooldown = float(kit.sigh.recover)
	poses.moves["Heavy Sigh"] = P.sigh(move_clock, move_length) if is_grounded() else P.sigh_air(move_clock, move_length)

func _out_of_breath() -> void:
	var blown := maxf(0.0, move_clock - float(kit.sigh.start))
	breath_lock = float(kit.sigh.recover) + float(kit.sigh.breathe) + blown * float(kit.sigh.breathe_per)

# ---- Rampage: head down, stomping. It takes ONE hit without flinching (receive_hit), and a miss ends in a skid.
func _drive_special() -> void:
	if move_name != "Rampage": return
	var v: Dictionary = kit.rampage
	facing = move_heading
	if move_clock < float(v.start): velocity.x = move_toward(velocity.x, 0.0, 1.5)
	elif not ramp_done and move_clock < float(v.run_end) and (not is_grounded() or _floor_ahead(move_heading)):
		var brake := ((130.0 if control_type == "human" else GROUND_ACCELERATION) if is_grounded() else AIR_ACCELERATION) / float(Engine.physics_ticks_per_second)
		velocity.x = move_heading * (float(v.speed) + brake)
	else:
		if not ramp_done: _ramp_stop(false)
		velocity.x = move_toward(velocity.x, 0.0, 1.2)

func _ramp_stop(landed: bool) -> void:
	var v: Dictionary = kit.rampage
	ramp_done = true
	armour = 0
	var rest := float(v.hit_recover if landed else v.whiff_recover)
	move_length = move_clock + rest
	attack_cooldown = rest
	poses.moves["Rampage"] = P.rampage(move_clock, move_length, ramp_air)
	if landed: velocity.x *= 0.15

func _tick_rampage() -> void:
	var v: Dictionary = kit.rampage
	if ramp_done or move_clock < float(v.start): return
	var s := zilla("sizes")
	var middle: Vector3 = poses.spot("Spine2", Vector3(0, 0.6, 0))
	var front: Vector3 = poses.spot("Head", Vector3(0, 1.15, 0.38))
	var landed := hit_capsule(Vector3(middle.x, middle.y, 0), Vector3(front.x + move_heading * 0.12 * s, front.y, 0), float(v.radius) * s, float(v.damage) * zilla("damage"), float(v.push) * zilla("launch"), float(v.lift), move_heading)
	if landed > 0: _ramp_stop(true)

# ---- Big Huff: he sighs straight down and rides it up. The same height at every size; one per airtime.
func _tick_huff(dt: float) -> void:
	var v: Dictionary = kit.huff
	var s := zilla("sizes")
	if move_clock < 0.34:
		_puff += dt
		if _puff >= 0.03:
			_puff = 0.0
			var mouth: Vector3 = poses.spot("Head", MOUTH)
			var sway := 0.25 * sin(move_clock * 60.0)
			fx._add("puff", 0.30, BREATH, mouth + Vector3(0, -0.05 * s, 0.2), mouth + Vector3(sway * s, -float(v.reach) * s, 0.2), Vector3.ONE * 0.09 * s, Vector3.ONE * 0.30 * s)
	if move_clock <= float(v.blast):
		var under := global_position + Vector3(0, 0.3 * s, 0)
		hit_capsule(under, Vector3(rise_from.x, minf(under.y, rise_from.y) - float(v.reach) * s + 0.6, 0), float(v.radius) * s, float(v.damage) * zilla("damage"), float(v.push) * zilla("launch"), float(v.lift), move_heading, true)

# ---- Little Brothers
func brothers_ready() -> bool:
	return not brothers_out and brother_rest <= 0.0

func brothers_live() -> int:
	var n := 0
	for b in brothers:
		if not b.home(): n += 1
	return n

func _tick_brothers(dt: float) -> void:
	var live := brothers_live()
	if brothers_out and live == 0:
		brothers_out = false
		brother_rest = float(kit.brothers.rest)
	elif not brothers_out: brother_rest = maxf(0.0, brother_rest - dt)

# As many answer as he is big: one, two, three. On the ground they run in from behind him; in the air they
# drop beside him, sitting.
func _send_brothers() -> void:
	var v: Dictionary = kit.brothers
	var flying := not is_grounded()
	var mouth: Vector3 = poses.spot("Head", MOUTH)
	fx.ring(mouth + Vector3(move_heading * 0.2 * size, 0, 0.3), 0.08 * size, 0.42 * size, 0.24, accent)
	SOUND.play(self, "ui_pick", -9.0)
	brothers_out = true
	for i in stage:
		var at: Vector3
		if flying: at = global_position + Vector3(move_heading * (float(v.behind) * size + 0.35 + float(v.spacing) * i), 0.95 * size + 0.3 * i, 0.12)
		else: at = global_position + Vector3(-move_heading * (float(v.behind) * size + 0.5 + float(v.spacing) * i), 0.0, 0.40)
		brothers[i].go("drop" if flying else "charge", at, move_heading, float(v.gap) * i)

# A brother's bonk counts as Emo's, but it does not stop Emo in his tracks.
func brother_strike(b, from: Vector3, to: Vector3, radius: float, damage: float, push: float, lift: float, way: float) -> int:
	var was := counter_hitstop
	var landed := 0
	for target in get_tree().get_nodes_in_group("fighters"):
		if landed > 0: break
		if target in b.struck or not can_hit(target): continue
		for shape in target.get_hurtbox_shapes():
			if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			var pair := Geometry3D.get_closest_points_between_segments(from, to, shape.to_global(-half), shape.to_global(half))
			if pair[0].distance_to(pair[1]) > radius + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
			b.struck.append(target)
			landed += 1
			BODY.deliver_capsule(target, damage, Vector3(way, lift, 0), push, shape, pair[1], pair[0], self)
			fx.burst(pair[0].lerp(pair[1], 0.5) + Vector3(0, 0, 0.4), 6, 0.45, 0.20, accent2)
			break
	if counter_hitstop > was:
		if was <= 0.0: clear_counter_hitstop()
		else: counter_hitstop = was
	return landed
