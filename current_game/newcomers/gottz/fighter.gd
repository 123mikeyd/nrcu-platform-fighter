extends "res://newcomers/kit_fighter.gd"
## GottZ fights with one hand in his jacket pocket. His padded jacket soaks hits: while he
## Braces (and for one hit during a Shoulder Check) a hit does half damage, does not move him
## and lights one X over his head, up to three. The next Haymaker spends every X for extra damage.

const MAGENTA := Color(1.0, 0.16, 0.55)
const CYAN := Color(0.30, 0.90, 1.0)
const AMBER := Color(1.0, 0.60, 0.10)       # the Street Rider's visor
const EMBER := Color(1.0, 0.86, 0.55)
const PIPING_COSTUME := "02"                # the earlier outfit: its magenta piping lights. Every other costume lights the visor.
const VISOR := Vector3(0.0, 1.70, 0.20)     # just in front of the visor, in the skeleton's rest space
const RIM := 0.32                           # a thin cool edge on the black helmet and leather, so he keeps an outline on dark stages
var glow := MAGENTA         # the colour of his marks and effects: magenta piping (02) or the amber visor (01)
var spark := CYAN
const WIND := "Haymaker (wind-up)"
var marks := 0              # X marks stored by soaked hits
var spent_marks := 0        # how many the current Haymaker is spending
var swing_power := 0.0      # 0-1, how long the Haymaker was held
var soaked := false         # this Shoulder Check has already taken its one hit
var fired := false
var rise_from := Vector3.ZERO
var _trim: ShaderMaterial   # costume 02: lights the magenta piping. Costume 01: lights the visor, the helmet discs and the collar piping
var _passes: Array[ShaderMaterial] = []
var _halo: MeshInstance3D   # costume 01: the visor's light, so it reads at match distance
var _halo_mat: StandardMaterial3D
var _flash := 0.0
var _pips: Array[Node3D] = []

func _init() -> void:
	super()
	accent = MAGENTA
	accent2 = CYAN

func _setup_poses() -> void:
	var P = preload("res://newcomers/gottz/poses.gd")
	poses = preload("res://newcomers/gottz/rig.gd").new()
	poses.setup(self)
	poses.stand = P.STAND.duplicate()
	poses.moves = P.moves()
	poses.crouch.merge(P.CROUCH, true)
	poses.land.merge(P.LAND, true)
	poses.low_moves = ["DOORSTOP", "Brace"]
	poses.tumble_moves = {"CANNONBALL": true}
	poses.tumble = P.SPRAWL.duplicate()      # launched: a flailing sprawl, not the Cannonball's tuck
	poses.tumble_flail = 1.0
	poses.bounce_rate = 1.7
	var run_speed := MOVE_SPEED * float(kit.speed)
	poses.gait = {"jog": run_speed, "sprint": minf(run_speed * 1.3, 12.0), "bounce": 1.25, "sway": 1.35, "arm": 0.8}
	# The hand nearer the camera stays in his jacket pocket unless a move needs it.
	poses.pocket = {"at": Vector3(-0.232, 1.125, 0.070), "point": Vector3(-0.105, 1.055, 0.105), "elbow": Vector3(-0.45, -0.15, -0.88),
		"free": [WIND, "Haymaker", "Brace", "Rising Knee", "CANNONBALL", "BOTH BOOTS", "TRUST FALL", "HEADER", "DEAD WEIGHT", "Sit"]}

func _ready() -> void:
	super()
	var rider := costume_id != PIPING_COSTUME
	glow = AMBER if rider else MAGENTA
	spark = EMBER if rider else CYAN
	accent = glow
	accent2 = spark
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if not mat is BaseMaterial3D or mat.albedo_texture == null: continue
			if rider:      # one pass per surface: the helmet's edges take more of the visor's light than the leather does
				var pass_ := ShaderMaterial.new()
				pass_.shader = preload("res://newcomers/gottz/visor_glow.gdshader")
				pass_.set_shader_parameter("tex", mat.albedo_texture)
				pass_.set_shader_parameter("rim", RIM)
				pass_.set_shader_parameter("helmet", 1.0 if mat.resource_name.begins_with("helmet") else 0.0)
				mat.next_pass = pass_
				_passes.append(pass_)
				if not _trim: _trim = pass_
				continue
			if not _trim:
				_trim = ShaderMaterial.new()
				_trim.shader = preload("res://newcomers/gottz/trim_glow.gdshader")
				_trim.set_shader_parameter("tex", mat.albedo_texture)
				_passes.append(_trim)
			mat.next_pass = _trim
	if rider: _build_halo()
	for i in int(kit.marks.max):
		var pip := Node3D.new()
		pip.name = "Mark%d" % (i + 1)
		for turn in [0.785, -0.785]:
			var bar := MeshInstance3D.new()
			bar.mesh = fx.meshes.shard
			bar.material_override = FX.material(glow, false)
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bar.scale = Vector3(0.20, 0.045, 0.03)
			bar.rotation.z = turn
			pip.add_child(bar)
		pip.visible = false
		add_child(pip)
		_pips.append(pip)

# A soft amber light that rides the Head bone in front of the visor. It is always on a little and grows with his mechanic.
func _build_halo() -> void:
	var hold := BoneAttachment3D.new()
	hold.name = "VisorLight"
	skeleton.add_child(hold)
	hold.bone_name = H + "Head"
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1)); fade.set_color(1, Color(0, 0, 0, 1))
	fade.add_point(0.35, Color(0.32, 0.32, 0.32, 1))
	var disc := GradientTexture2D.new()
	disc.gradient = fade; disc.width = 64; disc.height = 64
	disc.fill = GradientTexture2D.FILL_RADIAL; disc.fill_from = Vector2(0.5, 0.5); disc.fill_to = Vector2(1.0, 0.5)
	_halo_mat = StandardMaterial3D.new()
	_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_halo_mat.billboard_keep_scale = true
	_halo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_halo_mat.albedo_texture = disc
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 0.62)
	_halo = MeshInstance3D.new()
	_halo.mesh = quad
	_halo.material_override = _halo_mat
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hold.add_child(_halo)
	_halo.position = skeleton.get_bone_global_rest(skeleton.find_bone(H + "Head")).affine_inverse() * VISOR

# ---------------- the padding ----------------
func armoured() -> bool:
	if hitstun > 0.0 or not controls_enabled or stocks <= 0: return false
	if move_name == "Brace": return move_clock >= float(kit.brace.from) and move_clock <= float(kit.brace.to)
	if move_name == "Shoulder Check": return not soaked and move_clock <= float(kit.shoulder.travel)
	return false

func receive_hit(hit_damage: float, direction: Vector3, base_knockback: float) -> void:
	if hit_damage > 0.0 and armoured() and not is_revival_protected() and not is_ledge_intangible() and not is_knockdown_protected():
		var source = hit_source
		hit_source = null
		collateral_hit = false
		if preload("res://scripts/ssb_clank.gd").blocks(self, source): return
		last_damage_source = source
		damage_percent = CombatMathScript.apply_damage(damage_percent, hit_damage * float(kit.marks.soak))
		_soak(direction)
		state_changed.emit()
		return
	super(hit_damage, direction, base_knockback * float(kit.weight))   # a heavy man is harder to move

func _soak(direction: Vector3) -> void:
	if move_name == "Shoulder Check": soaked = true
	if marks < int(kit.marks.max): marks += 1
	_flash = 1.0
	var side := -signf(direction.x) if absf(direction.x) > 0.05 else facing
	var at := global_position + Vector3(side * 0.42, 1.15, 0.35)
	fx.ring(at, 0.85, 0.30, 0.20, glow)          # closing in: taken, not given
	fx.burst(at, 6, 0.5, 0.18, spark)
	SOUND.play(self, "steel", -12.0)
	SOUND.play(self, "quark_ring", -15.0, 0.05)

func _kit_reset() -> void:
	marks = 0
	spent_marks = 0
	soaked = false
	_flash = 0.0

func _end_move() -> void:
	var was := move_name
	var sat: bool = was == "DEAD WEIGHT" and move_clock > 0.12 and is_grounded() and velocity.y <= 0.0 and hitstun <= 0.0 and controls_enabled
	if was == WIND:
		charging = false
		charge_time = 0.0
		SOUND.stop_loop(self)
	super()
	if sat:      # he lands sitting and has to get up again
		move_name = "Sit"
		move_clock = 0.0
		move_length = float(poses.moves.Sit[-1][0])
		attack_cooldown = move_length

func _kit_tick(dt: float) -> void:
	_flash = maxf(0.0, _flash - dt * 2.6)
	var live: bool = controls_enabled and stocks > 0
	var guard := 1.0 if armoured() else 0.0
	var power := 0.35 * marks + 2.4 * _flash + guard * (1.1 + 0.5 * sin(frame_clock * 26.0))
	for pass_ in _passes: pass_.set_shader_parameter("power", power)
	if _halo:
		_halo.visible = live
		_halo.scale = Vector3.ONE * (0.42 + 0.34 * minf(power, 3.0))
		_halo_mat.albedo_color = AMBER * (0.05 + 0.55 * minf(power, 3.0))
	for i in _pips.size():
		_pips[i].visible = live and i < marks
		_pips[i].position = Vector3((i - 1) * 0.27, 2.10 + 0.025 * sin(frame_clock * 3.0 + i), 0.0)
		_pips[i].scale = Vector3.ONE * (1.0 + 0.6 * _flash)

# Doorstop is a heel along the floor, so its flash is drawn on the floor and not cut by it.
func _show_strike(d: Dictionary, at: Vector3) -> void:
	if move_name != "DOORSTOP": super(d, at); return
	var c := Vector3(at.x, global_position.y + 0.05, 0.0)
	fx.ring(c, 0.18, 0.55, 0.22, accent, true)
	fx.dust(c - Vector3(move_heading * 0.2, 0, 0), move_heading, 5)

# ---------------- specials ----------------
func special(slot: String, _aim: Vector2) -> void:
	fired = false
	match slot:
		"neutral":
			begin_special(WIND, 9.0)
			last_move = "Haymaker"
			charging = true
			charge_time = 0.0
			if is_grounded(): velocity.x = 0.0
			SOUND.loop(self, "chord_charge", -17.0)
		"side":
			begin_special("Shoulder Check", float(kit.shoulder.duration))
			soaked = false
			fx.dust(global_position - Vector3(facing * 0.2, 0, 0), -facing, 6)
			SOUND.play(self, "dash", -10.0)
		"up":
			begin_special("Rising Knee", float(kit.knee.duration))
			recovery_spent = true
			rise_from = global_position
			jumps_used = 2
			velocity = Vector3(facing * float(kit.knee.drift), float(kit.knee.rise), 0)
			fx.dust(global_position, 0.0, 6)
			SOUND.play(self, "swing_heavy", -10.0)
		"down":
			begin_special("Brace", float(kit.brace.duration))
			if is_grounded(): velocity.x = 0.0
			fx.ring(global_position + Vector3(0, 1.0, 0.35), 1.0, 0.62, 0.22, glow)
			SOUND.play(self, "fleety_check", -13.0)

# Called every tick once G is up. A tap still winds up for a moment before it lets go.
func release_special() -> void:
	if not charging or move_name != WIND: return
	if charge_time < float(kit.haymaker.min_charge): return
	_swing()

func _swing() -> void:
	var v: Dictionary = kit.haymaker
	swing_power = clampf((charge_time - float(v.min_charge)) / (float(v.full_charge) - float(v.min_charge)), 0.0, 1.0)
	charging = false
	charge_time = 0.0
	SOUND.stop_loop(self)
	spent_marks = marks
	marks = 0
	move_name = "Haymaker"
	last_move = "Haymaker"
	move_clock = 0.0
	move_length = float(v.duration)
	attack_cooldown = move_length
	move_beat = -1
	struck.clear()
	if spent_marks > 0: _flash = 1.0
	SOUND.play(self, "swing_heavy", -8.0 + swing_power * 2.0, 0.03)

func haymaker_damage() -> float:
	var v: Dictionary = kit.haymaker
	return lerpf(float(v.damage[0]), float(v.damage[1]), swing_power) + spent_marks * float(v.per_mark)

func _tick_special(_dt: float) -> void:
	match move_name:
		WIND:
			if not charging: _end_move(); return
			if not fired and charge_time >= float(kit.haymaker.full_charge):
				fired = true
				_flash = 1.0
				fx.ring(bone_at("RightHand") + Vector3(0, 0, 0.3), 0.50, 0.16, 0.22, glow)
				SOUND.play(self, "quark_ring", -12.0)
			if charge_time >= float(kit.haymaker.hold_max): _swing()
		"Haymaker":
			var v: Dictionary = kit.haymaker
			facing = move_heading
			if is_grounded():
				velocity.x = move_heading * float(v.step[2]) if move_clock >= float(v.step[0]) and move_clock < float(v.step[1]) and _floor_ahead(move_heading) else 0.0
			var fist := bone_at("RightHand")
			var at := Vector3(fist.x + move_heading * float(v.reach), fist.y, 0)
			if move_clock >= float(v.hit_from) and move_clock <= float(v.hit_to):
				if move_beat != 0:
					move_beat = 0
					fx.ring(at + Vector3(0, 0, 0.3), 0.20, float(v.radius) * (1.0 + 0.5 * swing_power + 0.2 * spent_marks), 0.20, glow)
				var landed := hit_capsule(Vector3(global_position.x + move_heading * 0.35, fist.y, 0), at, float(v.radius), haymaker_damage(),
					lerpf(float(v.push[0]), float(v.push[1]), swing_power) + spent_marks * float(v.push_per_mark), 0.45, move_heading)
				if landed > 0 and (swing_power >= 1.0 or spent_marks > 0):
					fx.burst(at + Vector3(0, 0, 0.3), 8 + 3 * spent_marks, 1.1 + 0.3 * spent_marks, 0.28, glow)
					preload("res://scripts/ssb_presentation.gd").shake(self, 0.08 + 0.03 * spent_marks, 0.20)
			if move_clock >= float(v.hit_from) - 0.05 and move_clock <= float(v.hit_to) + 0.03:
				fx.ribbon_point(fist + Vector3(0, 0, 0.3), at + Vector3(move_heading * 0.12, 0, 0.3), glow if spent_marks > 0 else spark, 0.14)
		"Shoulder Check":
			var v: Dictionary = kit.shoulder
			facing = move_heading
			if move_clock < float(v.travel):
				velocity.x = move_heading * float(v.speed)
				velocity.y = maxf(velocity.y, -0.5)
				var c := global_position + Vector3(move_heading * float(v.reach), 1.05, 0)
				hit_capsule(c - Vector3.UP * 0.40, c + Vector3.UP * 0.25, float(v.radius), float(v.damage), float(v.push), 0.35, move_heading)
				fx.ribbon_point(global_position + Vector3(move_heading * 0.2, 0.75, 0.3), global_position + Vector3(move_heading * 0.2, 1.45, 0.3), glow, 0.14)
			else: velocity.x = move_toward(velocity.x, 0.0, 1.5)
		"Rising Knee":
			var v: Dictionary = kit.knee
			var phase := int(move_clock / 0.12)
			var knee := bone_at("RightLeg")
			if phase != move_beat and phase < 3:
				move_beat = phase
				struck.clear()
				fx.ring(Vector3(knee.x + move_heading * 0.15, knee.y, 0.3), 0.15, 0.55, 0.18, glow if phase == 2 else spark)
			if phase < 3:
				var last := phase == 2
				# From where he took off up to the knee, so a target he is leaving behind is still caught.
				hit_capsule(rise_from + Vector3(move_heading * 0.35, 0.7, 0), Vector3(knee.x + move_heading * 0.2, knee.y, 0), float(v.radius),
					float(v.last_damage) if last else float(v.damage), float(v.last_push) if last else float(v.push), 2.2, move_heading)
		"Brace", "Sit":
			if is_grounded(): velocity.x = 0.0
