extends "res://newcomers/kit_fighter.gd"
## New Doge Man: a boxer who is also a very good dog. Every move is a punch or a dog trick.
## WOW: each DIFFERENT move that lands pops a Doge word over him and lights one of five pips.
## Landing the same move again adds nothing. With five pips his next special is the big
## version; it is spent when that special starts, hit or miss. Pips are lost with a stock.

const GOLD := Color(1.0, 0.80, 0.20)
const RED := Color(1.0, 0.24, 0.16)
const FIRE := Color(1.0, 0.46, 0.08)
const ICE := Color(0.72, 0.92, 1.0)
const WORD_COLORS := [Color(1.0, 0.25, 0.30), Color(0.35, 1.0, 0.35), Color(0.30, 0.85, 1.0), Color(1.0, 0.92, 0.25), Color(1.0, 0.40, 1.0)]
# The six punches are one move for WOW, so the string alone cannot fill the pips.
const WOW_KEY := {"JAB": "SIX PIECE", "CROSS": "SIX PIECE", "HOOK": "SIX PIECE", "BODY SHOT": "SIX PIECE", "UPPERCUT": "SIX PIECE", "LIGHTS OUT": "SIX PIECE",
	"Super Doge Punch": "SUPER DOGE PUNCH", "Flying Tackle": "FLYING TACKLE", "Flame Uppercut": "FLAME UPPERCUT", "Counter Hook": "TYSON COUNTER"}
const NOUN := {"SIX PIECE": "punch", "SHAKE": "shake", "BEG": "beg", "BARK": "bark", "SHOULDER CHECK": "shoulder", "ROLL OVER": "roll", "CATCH": "catch", "DIG": "dig",
	"SNAP": "snap", "SIT": "sit", "SUPER DOGE PUNCH": "pow", "FLYING TACKLE": "tackle", "FLAME UPPERCUT": "flame", "TYSON COUNTER": "counter"}
const BIG_NAME := {"Super Doge Punch": "MUCH PUNCH", "Flying Tackle": "SUCH TACKLE", "Flame Uppercut": "VERY FLAME", "Tyson Counter": "SO COUNTER"}

var wow_seen := {}          # moves that have landed since the pips were last empty
var pips := 0
var armed := false          # five pips: the next special is the big one
var big := false            # the special running now is the big one
var words_popped := 0       # for tests
var hook_damage := 0.0
var counters := 0           # hits slipped, for tests
var fired := false
var rise_from := Vector3.ZERO
var _sit_bounce := false
var _pow_hold := 0.0
var _flash := 0.0
var _pips: Array[MeshInstance3D] = []
var _words: Array = []      # [label, age, from]
var _armed_tag: Label3D
var _badge: Sprite3D
var _flame: Node3D
var _glow: ShaderMaterial   # lights the gold of his hood, belt and trim
var _shine: StandardMaterial3D
var _meshes: Array = []
var _bark: AudioStreamPlayer
# The end of the Flying Tackle, kept from the old Doge Man. Looks only: "fall" while he comes down from a
# tackle thrown in the air, "land" for the superhero landing. Any action, a hit or leaving the floor ends it.
var hero_phase := ""
var hero_clock := 0.0       # seconds into the landing
var hero_landings := 0      # for tests
var _hero_jumps := 0
var _hero_dusted := false
var _dust: Node3D

func _init() -> void:
	super()
	accent = GOLD
	accent2 = RED

func _setup_poses() -> void:
	var P = preload("res://newcomers/doge_v2/poses.gd")
	poses = preload("res://newcomers/doge_v2/rig.gd").new()
	poses.setup(self)
	poses.stand = P.STAND.duplicate()
	poses.moves = P.moves()
	poses.crouch.merge(P.ALL_FOURS, true)
	poses.land.merge(P.LAND, true)
	poses.hurt = P.HURT.duplicate()
	poses.tumble = P.TUMBLE.duplicate()
	poses.tumble_flail = 0.65
	poses.hop_up = P.HOP_UP.duplicate()
	poses.hop_down = P.HOP_DOWN.duplicate()
	poses.low_moves = ["BARK"]
	poses.bounce = 0.026
	poses.bounce_rate = 3.3
	var run_speed := MOVE_SPEED * float(kit.speed)
	poses.gait = {"jog": run_speed, "sprint": minf(run_speed * 1.3, 12.0), "bounce": 1.1, "sway": 1.1, "arm": 0.9}
	poses.guard = P.GUARD
	poses.gallop = {"from": run_speed + 0.9, "gather": P.GALLOP_GATHER, "stretch": P.GALLOP_STRETCH, "length": 3.3}
	poses.fill()
	poses.air = {"takeoff": _whole(P.TAKEOFF), "a": _whole(P.AIR_A), "b": _whole(P.AIR_B), "lead": 0.33, "period": 1.0}
	poses.hero = {"fall": _whole(P.TACKLE_FALL), "land": _whole(P.HERO_LAND)}

func _whole(pose: Dictionary) -> Dictionary:      # every channel present, so it can stand in for a base pose
	var out: Dictionary = poses.stand.duplicate()
	out.merge({"LP": 0.0, "RP": 0.0, "GW": 0.0})
	out.merge(pose, true)
	return out

func _ready() -> void:
	super()
	_shine = StandardMaterial3D.new()
	_shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shine.albedo_color = Color(ICE, 0.0)
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(mesh)
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if not mat is BaseMaterial3D or mat.albedo_texture == null: continue
			if not _glow:
				_glow = ShaderMaterial.new()
				_glow.shader = preload("res://newcomers/doge_v2/gold_glow.gdshader")
				_glow.set_shader_parameter("tex", mat.albedo_texture)
			mat.next_pass = _glow
	for i in int(kit.wow.max):
		var pip := MeshInstance3D.new()
		pip.name = "Wow%d" % (i + 1)
		pip.mesh = fx.meshes.ball
		pip.material_override = FX.material(GOLD, false)
		pip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pip.visible = false
		add_child(pip)
		_pips.append(pip)
	_armed_tag = _label("WOW", 30, GOLD)
	_armed_tag.name = "WowArmed"
	_armed_tag.visible = false
	_badge = preload("res://newcomers/doge_v2/pow.gd").new()
	_badge.name = "PowBadge"
	add_child(_badge)
	_flame = preload("res://newcomers/doge_v2/flame.gd").new()
	add_child(_flame)
	_bark = AudioStreamPlayer.new()
	_bark.name = "BarkVoice"
	_bark.bus = &"SFX"
	_bark.stream = load("res://assets/doge_man/bark/Shadow_ONE_BARK.wav")
	_bark.volume_db = -5.0
	add_child(_bark)
	_dust = preload("res://newcomers/doge_v2/land_dust.gd").new()
	add_child(_dust)

func _label(text: String, size: int, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0085
	l.outline_size = 12
	l.modulate = color
	l.outline_modulate = Color(0.08, 0.05, 0.12)
	l.no_depth_test = true
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.render_priority = 3
	add_child(l)
	return l

func _v(which: String) -> Dictionary:      # a special's numbers, with the big version's laid over them
	var v: Dictionary = kit[which]
	if not big: return v
	var out := v.duplicate()
	out.merge(v.big, true)
	return out

# ---------------- WOW ----------------
func _on_struck(_target: Node, _damage: float) -> void:
	if move_name == "SIT": _sit_bounce = true
	_wow(WOW_KEY.get(move_name, move_name))

func _wow(key: String) -> void:
	if key == "" or armed or wow_seen.has(key): return
	wow_seen[key] = true
	pips = wow_seen.size()
	var word: String = kit.wow.words[clampi(pips - 1, 0, kit.wow.words.size() - 1)]
	if pips >= int(kit.wow.max):
		armed = true
		_flash = 1.0
		_pop(word.to_upper(), 64, GOLD)
		SOUND.play(self, "quark_overload_full", -13.0)
		fx.ring(global_position + Vector3(0, 1.1, 0.3), 0.3, 1.5, 0.34, GOLD)
	else:
		_flash = maxf(_flash, 0.6)
		_pop("%s %s" % [word, NOUN.get(key, key.to_lower())], 40, WORD_COLORS[(pips - 1) % WORD_COLORS.size()])
		SOUND.play(self, "coin_earn", -14.0)

func _pop(text: String, size: int, color: Color) -> void:
	var l := _label(text, size, color)
	var from := Vector3(0.20 * sin(words_popped * 2.1), 2.86, 0.2)
	for w in _words:      # a new word starts above the ones still showing
		if is_instance_valid(w[0]): from.y = maxf(from.y, w[0].position.y + 0.40)
	l.position = from
	_words.append([l, 0.0, from])
	words_popped += 1

func _spend() -> void:      # the big special has started: the pips are gone, hit or miss
	armed = false
	wow_seen.clear()
	pips = 0
	_flash = 1.0
	_pop(BIG_NAME.get(move_name, "WOW"), 56, GOLD)
	SOUND.play(self, "quark_overload", -10.0)
	fx.ring(global_position + Vector3(0, 1.1, 0.3), 1.4, 0.3, 0.26, GOLD)

func _clear_words() -> void:
	for w in _words:
		if is_instance_valid(w[0]): w[0].queue_free()
	_words.clear()

func _kit_reset() -> void:
	wow_seen.clear()
	pips = 0
	armed = false
	big = false
	words_popped = 0
	_sit_bounce = false
	_pow_hold = 0.0
	_flash = 0.0
	_clear_words()
	_end_hero()
	if is_instance_valid(_dust): _dust.clear()
	if is_instance_valid(_badge): _badge.hide()
	if is_instance_valid(_flame): _flame.out()

func _on_move_started() -> void:
	big = false
	fired = false
	_sit_bounce = false
	if move_name == "CATCH":      # the leap carries him forward
		velocity.x = move_heading * maxf(absf(velocity.x), float(kit["catch"].carry))
		velocity.y = maxf(velocity.y, float(kit["catch"].lift))

func _end_move() -> void:
	super()
	if chain_grace > 0.0: chain_grace = 0.24      # a late press still carries the Six Piece on
	if is_instance_valid(_badge) and _pow_hold <= 0.0: _badge.hide()

# Side + F after a punch has finished is always Shake, never the next punch.
func basic_attack(aim: Vector2, air: bool) -> void:
	if move_name == "" and chain_grace > 0.0 and (absf(aim.x) > 0.1 or absf(aim.y) > 0.1): chain_grace = 0.0
	super(aim, air)

func _kit_tick(dt: float) -> void:
	_tick_hero(dt)
	_flash = maxf(0.0, _flash - dt * 2.2)
	_pow_hold = maxf(0.0, _pow_hold - dt)
	if _pow_hold <= 0.0 and move_name != "Super Doge Punch" and _badge.visible: _badge.hide()
	if _sit_bounce and move_name == "SIT":      # he bounces off whoever he sat on
		_end_move()
		attack_cooldown = 0.12
		velocity.y = float(kit.sit.bounce)
		fx.ring(global_position + Vector3(0, 0.1, 0.3), 0.2, 0.8, 0.2, GOLD)
	_sit_bounce = false
	var live: bool = controls_enabled and stocks > 0
	var slip := countering()
	_shine.albedo_color = Color(GOLD if big else ICE, (0.20 + 0.16 * sin(frame_clock * 56.0)) if slip else 0.0)
	for mesh in _meshes: mesh.material_overlay = _shine if slip else null
	if _glow: _glow.set_shader_parameter("power", 2.0 * _flash + (1.7 + 0.9 * sin(frame_clock * 12.0) if armed else 0.12 * pips) + (1.4 if big and move_name != "" else 0.0))
	# five pips over his head: dark until lit, all pulsing once the big special is ready
	var seen: bool = live and (pips > 0 or armed)
	for i in _pips.size():
		var lit: bool = armed or i < pips
		_pips[i].visible = seen
		var beat := 1.0 + (0.35 * absf(sin(frame_clock * 6.0 + i * 0.5)) if armed else 0.0) + (0.8 * _flash if i == pips - 1 else 0.0)
		_pips[i].position = Vector3((i - 2) * 0.20, 2.42 + (0.03 * sin(frame_clock * 6.0 + i) if armed else 0.0), 0.1)
		_pips[i].scale = Vector3.ONE * (0.062 if lit else 0.034) * beat
		_pips[i].material_override.albedo_color = (GOLD.lerp(Color.WHITE, 0.5 * _flash) if lit else Color(0.16, 0.14, 0.20, 0.75))
	_armed_tag.visible = live and armed
	_armed_tag.position = Vector3(0, 2.70 + 0.03 * sin(frame_clock * 6.0), 0.1)
	_armed_tag.scale = Vector3.ONE * (1.0 + 0.10 * sin(frame_clock * 12.0))
	for i in range(_words.size() - 1, -1, -1):
		var w: Array = _words[i]
		w[1] += dt
		var k: float = w[1] / 0.95
		if k >= 1.0 or not is_instance_valid(w[0]):
			if is_instance_valid(w[0]): w[0].queue_free()
			_words.remove_at(i)
			continue
		w[0].position = w[2] + Vector3(0, 0.30 * (1.0 - pow(1.0 - k, 2.0)), 0)
		w[0].scale = Vector3.ONE * (0.6 + 0.4 * smoothstep(0.0, 0.12, k))
		w[0].modulate.a = 1.0 - smoothstep(0.6, 1.0, k)
		w[0].outline_modulate.a = w[0].modulate.a

# ---------------- normals with their own shape ----------------
# The bark is a short cone of sound from his open mouth, not a point on a limb.
func _strike(d: Dictionary, hit: Array) -> void:
	if move_name == "ROLL OVER":      # his whole length is the hit, heels to nose, so it reaches as far behind as in front
		var nose := bone_at("Head"); var heels := bone_at("LeftFoot")
		nose.z = 0.0; heels.z = 0.0
		hit_capsule(heels, nose, float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading, true)
		return
	if move_name != "BARK": super(d, hit); return
	var mouth := bone_at("Head") + Vector3(move_heading * 0.30, 0.02, 0)
	mouth.z = 0.0
	hit_capsule(mouth, mouth + Vector3(move_heading * float(kit.bark.reach), 0.10, 0), float(kit.bark.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading)

func _show_strike(d: Dictionary, at: Vector3) -> void:
	match move_name:
		"BARK":
			_bark.pitch_scale = [1.0, 0.94, 1.06][int(frame_clock * 7.0) % 3]
			_bark.play()
			var mouth := bone_at("Head") + Vector3(move_heading * 0.34, 0.02, 0.3)
			for i in 3:      # three arcs leaving his mouth, seen edge-on
				var r0 := 0.10 + 0.06 * i; var r1 := 0.26 + 0.15 * i
				fx._add("ring", 0.24, Color(GOLD, 0.9), mouth + Vector3(move_heading * 0.10, 0, 0), mouth + Vector3(move_heading * (0.50 + 0.42 * i), 0.04 * i, 0),
					Vector3(r0 * 0.40, 0.30, r0), Vector3(r1 * 0.40, 0.10, r1), Basis(Vector3.RIGHT, PI * 0.5), 0.035 * i)
		"DIG":
			super(d, at)
			fx.dust(Vector3(at.x, at.y - 0.1, 0), -move_heading, 5)
		"SIT":
			fx.ring(at + Vector3(0, -0.1, 0.3), 0.15, float(d.radius), 0.18, accent, true)
		_: super(d, at)

# ---------------- TYSON COUNTER ----------------
func countering() -> bool:
	if move_name != "Tyson Counter" or hitstun > 0.0 or not controls_enabled or stocks <= 0: return false
	var v := _v("counter")
	return move_clock >= float(v.from) and move_clock <= float(v.to)

func receive_hit(hit_damage: float, direction: Vector3, base_knockback: float) -> void:
	if hit_damage > 0.0 and countering() and not is_revival_protected() and not is_ledge_intangible() and not is_knockdown_protected():
		var source = hit_source
		if not (is_instance_valid(source) and source.has_method("can_hit") and not source.can_hit(self)):
			hit_source = null
			collateral_hit = false
			if preload("res://scripts/ssb_clank.gd").blocks(self, source): return
			counter_blocked_hit = true
			_slip(hit_damage, direction, source)
			return
	super(hit_damage, direction, base_knockback)

func _slip(amount: float, direction: Vector3, source) -> void:
	var was_big := big
	var v := _v("counter")
	if is_instance_valid(source) and source is Node3D and absf(source.global_position.x - global_position.x) > 0.05: facing = signf(source.global_position.x - global_position.x)
	elif absf(direction.x) > 0.05: facing = -signf(direction.x)
	begin_special("Counter Hook", float(v.hook))
	big = was_big
	counters += 1
	hook_damage = maxf(float(v.least), amount * float(v.scale))
	velocity.x = 0.0
	_flash = maxf(_flash, 0.5)
	fx.ring(global_position + Vector3(0, 1.2, 0.35), 0.9, 0.25, 0.16, ICE)      # closing in: the blow is taken out of the air
	preload("res://scripts/match_cues.gd").play(self, preload("res://assets/match_cues/doge_counter.wav"), -10.0)
	begin_counter_hitstop(0.07)
	if is_instance_valid(source) and source.has_method("begin_counter_hitstop") and source.is_in_group("fighters"): source.begin_counter_hitstop(0.07)

# ---------------- specials ----------------
func special(slot: String, _aim: Vector2) -> void:
	var will_be_big := armed
	match slot:
		"neutral":
			begin_special("Super Doge Punch", float(kit.punch.duration))
			if is_grounded(): velocity.x = 0.0
			SOUND.play(self, "super_wind", -9.0)
		"side":
			if not is_grounded() and tackle_spent: return      # one tackle per airtime; nothing is spent
			begin_special("Flying Tackle", float(kit.tackle.duration))
			if not is_grounded(): tackle_spent = true
			SOUND.play(self, "dash", -10.0, float(kit.tackle.coil))
		"up":
			begin_special("Flame Uppercut", float(kit.flame.duration))
			recovery_spent = true
			rise_from = global_position
			jumps_used = 2
			velocity = Vector3(facing * float(kit.flame.drift), float(kit.flame.big.rise if will_be_big else kit.flame.rise), 0)
			fx.dust(global_position, 0.0, 6)
			SOUND.play(self, "flame_rise", -8.0)
		"down":
			begin_special("Tyson Counter", float(kit.counter.duration))
			if is_grounded(): velocity.x = 0.0
			SOUND.play(self, "fleety_check", -15.0)
	fired = false
	big = will_be_big
	if will_be_big: _spend()

func _tick_special(_dt: float) -> void:
	match move_name:
		"Super Doge Punch": _tick_punch()
		"Flying Tackle": _tick_tackle()
		"Flame Uppercut": _tick_flame()
		"Tyson Counter":
			if is_grounded(): velocity.x = 0.0
		"Counter Hook": _tick_hook()

func _tick_punch() -> void:
	var v := _v("punch")
	facing = move_heading
	var fist := bone_at("RightHand")
	if move_clock < float(v.step[0]):
		# the wind-up: he plants (or hangs in the air) and sparks gather on the cocked fist
		if is_grounded(): velocity.x = 0.0
		else: velocity = Vector3(velocity.x * 0.88, maxf(velocity.y, float(v.hang)), 0)
		var left := 1.0 - move_clock / float(v.wind)
		if Engine.get_physics_frames() % 2 == 0:
			var a := move_clock * 26.0
			fx.flash(fist + Vector3(cos(a), sin(a), 0) * (0.10 + 0.30 * left) + Vector3(0, 0, 0.3), 0.10 if big else 0.065, 0.12, GOLD)
	else:
		var driving: bool = move_clock < float(v.step[1])
		if is_grounded(): velocity.x = move_heading * float(v.step[2]) if driving and _floor_ahead(move_heading) else 0.0
		elif driving: velocity = Vector3(move_heading * float(v.air_speed), maxf(velocity.y, 0.0), 0)
	if move_clock >= float(v.hit_from) and move_clock <= float(v.hit_to):
		var tip := Vector3(fist.x + move_heading * float(v.reach), fist.y, 0)
		if move_beat != 0:
			move_beat = 0
			SOUND.play(self, "swing_heavy", -7.0)
		_badge.place(tip + Vector3(0, 0, 0.45), float(v.radius) * 0.95)
		var landed := hit_capsule(Vector3(global_position.x + move_heading * 0.25, fist.y, 0), tip, float(v.radius), float(v.damage), float(v.push), float(v.lift), move_heading)
		if landed > 0:
			_pow_hold = 0.26
			fx.burst(tip + Vector3(0, 0, 0.3), 12 if big else 8, 1.5 if big else 1.0, 0.28, GOLD)
			fx.ring(tip + Vector3(0, 0, 0.3), 0.2, 1.3 if big else 0.9, 0.22, RED)
			SOUND.play(self, "explosion" if big else "launch", -11.0)
			preload("res://scripts/ssb_presentation.gd").shake(self, 0.16 if big else 0.09, 0.22)
		fx.ribbon_point(fist + Vector3(0, -0.12, 0.3), tip + Vector3(0, 0.12, 0.3), GOLD if big else RED, 0.14)

func _tick_tackle() -> void:
	var v := _v("tackle")
	facing = move_heading
	if move_clock < float(v.coil):
		velocity = Vector3(0.0 if is_grounded() else velocity.x * 0.8, 0.0 if is_grounded() else maxf(velocity.y, 0.0), 0)
	elif move_clock < float(v.fly_to):
		velocity = Vector3(move_heading * float(v.speed), 0, 0)
		var lead := bone_at("RightHand"); var hips := bone_at("Hips")
		var nose := Vector3(lead.x + move_heading * float(v.lead), lead.y, 0)
		if move_beat != 0:
			move_beat = 0
			fx.dust(global_position - Vector3(move_heading * 0.3, 0, 0), -move_heading, 7)
			fx.ring(Vector3(hips.x, hips.y, 0.3), 0.2, 0.8, 0.2, GOLD)
		hit_capsule(Vector3(hips.x, hips.y, 0), nose, float(v.radius), float(v.damage), float(v.push), float(v.lift), move_heading)
		fx.ribbon_point(Vector3(hips.x, hips.y - 0.22, 0.3), Vector3(hips.x, hips.y + 0.22, 0.3), GOLD if big else RED, 0.16)
		if big and Engine.get_physics_frames() % 2 == 0: fx.flash(Vector3(hips.x - move_heading * 0.6, hips.y + 0.1 * sin(move_clock * 40.0), 0.3), 0.26, 0.24, FIRE)
	else:
		if not is_grounded(): tackle_spent = true
		velocity.x = move_toward(velocity.x, 0.0, 1.6)
		if hero_phase == "" and not fired:      # the flight is over: down he comes
			fired = true
			_hero_jumps = jumps_used
			_hero_dusted = false
			hero_clock = 0.0
			hero_phase = "land" if is_grounded() else "fall"
			if hero_phase == "land": hero_landings += 1

# ---------------- the superhero landing (looks only) ----------------
# It never holds him: control comes back when the tackle ends, exactly as before, and the first
# thing he does (walk, crouch, jump, attack, shield, taunt) or a hit cuts the pose short.
func _end_hero() -> void:
	hero_phase = ""
	hero_clock = 0.0

func _tick_hero(dt: float) -> void:
	if hero_phase == "": return
	var tackling := move_name == "Flying Tackle"
	var taunting: bool = accepted_taunt != null and accepted_taunt.active
	if hitstun > 0.0 or not controls_enabled or stocks <= 0 or (move_name != "" and not tackling) or (ledge_grab and ledge_grab.active()) or (tumble != null and tumble.active):
		_end_hero()
		return
	if hero_phase == "fall":
		if jumps_used != _hero_jumps: _end_hero()      # a mid-air jump: back to the air idle
		elif is_grounded() and velocity.y <= 0.0:
			hero_phase = "land"
			hero_clock = 0.0
			hero_landings += 1
		return
	hero_clock += dt
	if not _hero_dusted and (poses.hero_land > 0.7 or hero_clock > 0.10):      # knee, fist and foot reach the floor
		_hero_dusted = true
		_dust.burst(Vector3(global_position.x, global_position.y, 0))
		preload("res://scripts/local_audio_polish.gd").bank(self).cue("land", 0.25)
	if not is_grounded() or hero_clock >= 0.64: _end_hero()      # 0.38 s on one knee, 0.25 s getting up
	elif not tackling and (absf(velocity.x) > 0.8 or crouch_held or shielding or taunting): _end_hero()

func _tick_flame() -> void:
	var v := _v("flame")
	var beat := float(v.beat)
	var phase := int(move_clock / beat)
	var fist := bone_at("RightHand")
	if move_clock < 0.26: velocity.x = move_heading * float(v.drift)      # he steps into it as he leaves the ground
	if phase != move_beat and phase < 3:
		move_beat = phase
		struck.clear()
		fx.ring(Vector3(fist.x, fist.y, 0.3), 0.15, float(v.radius), 0.2, FIRE if phase < 2 else GOLD)
	if phase < 3:
		var last := phase == 2
		# From where he took off up to the fist, so a target he is leaving behind is still caught.
		hit_capsule(rise_from + Vector3(move_heading * 0.50, 0.7, 0), Vector3(fist.x + move_heading * 0.38, fist.y + 0.2, 0), float(v.radius),
			float(v.last_damage) if last else float(v.damage), float(v.last_push) if last else float(v.push), 2.2, move_heading)
	if move_clock < 0.52:
		_flame.burn(Vector3(fist.x, fist.y + 0.05, 0), 1.4 if big else 1.0)
		if Engine.get_physics_frames() % 2 == 0:
			if big: fx.flash(Vector3(rise_from.x + move_heading * 0.2 + 0.3 * sin(move_clock * 31.0), lerpf(rise_from.y + 0.3, fist.y, fposmod(move_clock * 9.0, 1.0)), 0.25), 0.34, 0.34, GOLD)

func _tick_hook() -> void:
	var v := _v("counter")
	facing = move_heading
	if is_grounded():      # the slip takes him in under the blow
		velocity.x = move_heading * float(v.slip) if move_clock < float(v.hit_from) and _floor_ahead(move_heading) and _gap_ahead() > 1.25 else 0.0
	if move_clock >= float(v.hit_from) and move_clock <= float(v.hit_to):
		var fist := bone_at("RightHand")
		var y := fist.y
		if move_beat != 0:
			move_beat = 0
			SOUND.play(self, "swing_heavy", -8.0)
		var landed := hit_capsule(Vector3(global_position.x + move_heading * 0.30, y, 0), Vector3(global_position.x + move_heading * float(v.reach), y, 0), float(v.radius), hook_damage, float(v.push), float(v.lift), move_heading)
		if landed > 0:
			fx.burst(Vector3(fist.x + move_heading * 0.2, y, 0.3), 9, 1.0, 0.24, GOLD if big else ICE)
			preload("res://scripts/ssb_presentation.gd").shake(self, 0.10, 0.18)
		fx.ribbon_point(Vector3(fist.x, y - 0.14, 0.3), Vector3(fist.x + move_heading * 0.26, y + 0.14, 0.3), GOLD if big else ICE, 0.14)

func _gap_ahead() -> float:      # to the nearest opponent in front of him
	var best := 99.0
	for target in get_tree().get_nodes_in_group("fighters"):
		if target == self or not can_hit(target): continue
		var gap: float = (target.global_position.x - global_position.x) * move_heading
		if gap > 0.0: best = minf(best, gap)
	return best
