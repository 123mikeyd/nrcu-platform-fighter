extends "res://newcomers/kit_fighter.gd"
## Adolan. His spear is a horn, and three brothers, small copies of him, answer it. Every call
## sends one out and he needs a while to get home, so the lights over Adolan's head are the
## calls he has left. With nobody home the horn only toots, and his lift is his own and lower.

const GOLD := Color(1.0, 0.84, 0.46)
const VIOLET := Color(0.74, 0.42, 1.0)
const BROTHER := preload("res://newcomers/adolan/brother.gd")
const P := preload("res://newcomers/adolan/poses.gd")
var brothers: Array = []
var called: Array = []          # brothers named by the blast he is blowing now
var blowing := false
var fired := false
var vault_spent := false        # one vault per airtime
var vault_planted := false
var vault_off := false
var carried := false            # a brother is under him on the way up
var rise_from := Vector3.ZERO
var _pips: Array = []
var _glow: MeshInstance3D

func _init() -> void:
	super()
	accent = GOLD
	accent2 = Color(1.0, 0.95, 0.78)

func _setup_poses() -> void:
	poses = preload("res://newcomers/adolan/body.gd").new()
	poses.setup(self)
	poses.stand = P.STAND.duplicate()
	poses.rise = P.RISE.duplicate()
	poses.fall = P.FALL.duplicate()
	poses.hurt = P.HURT.duplicate()
	poses.crouch = P.CROUCH.duplicate()
	poses.land = P.LAND.duplicate()
	poses.thrown = P.THROWN.duplicate()      # launched: his own poses, he has no knees to tuck
	poses.tumble = P.TUMBLE.duplicate()
	poses.tumble_flail = 0.8
	poses.open_out = P.OPEN_OUT.duplicate()
	poses.hop_up = P.HOP_UP.duplicate()      # the mid-air jump
	poses.hop_down = P.HOP_DOWN.duplicate()
	poses.moves = P.moves()
	poses.low_moves = ["ANKLE BITER"]

func _ready() -> void:
	super()
	for i in int(kit.brothers.count):
		var b := BROTHER.new()
		b.name = "Brother%d" % (i + 1)
		b.source = self
		b.index = i
		b.top_level = true
		add_child(b)
		brothers.append(b)
		# One light each: a gold bead while he is home, a ring that closes while he walks back.
		var bead := MeshInstance3D.new()
		bead.name = "Home%d" % (i + 1)
		bead.mesh = fx.meshes.ball
		bead.material_override = FX.material(GOLD)
		var ring := MeshInstance3D.new()
		ring.name = "Away%d" % (i + 1)
		ring.mesh = fx.meshes.ring
		ring.material_override = FX.material(Color(GOLD, 0.45))
		ring.rotation.x = PI * 0.5
		for node in [bead, ring]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
		_pips.append([bead, ring])
	# The rim of the bell is lit while anyone is home to hear it.
	var hold := BoneAttachment3D.new()
	hold.name = "Bell"
	skeleton.add_child(hold)
	hold.bone_name = H + "Spear"
	_glow = MeshInstance3D.new()
	_glow.name = "BellGlow"
	_glow.mesh = fx.meshes.ring
	_glow.material_override = FX.material(Color(GOLD, 0.5))
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.position = Vector3(0, poses.BELL - 0.01, 0)
	_glow.scale = Vector3(0.165, 0.10, 0.165)
	hold.add_child(_glow)

# ---------------- the brothers ----------------
func home_count() -> int:
	var n := 0
	for b in brothers:
		if b.home(): n += 1
	return n

func _next_home():
	for b in brothers:
		if b.home(): return b
	return null

# A brother's blow counts as Adolan's, but it does not stop Adolan in his tracks.
func brother_strike(b, from: Vector3, to: Vector3, radius: float, damage: float, push: float, lift: float, way: float) -> void:
	var was := counter_hitstop
	for target in get_tree().get_nodes_in_group("fighters"):
		if target in b.struck or not can_hit(target): continue
		for shape in target.get_hurtbox_shapes():
			if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			var pair := Geometry3D.get_closest_points_between_segments(from, to, shape.to_global(-half), shape.to_global(half))
			if pair[0].distance_to(pair[1]) > radius + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
			b.struck.append(target)
			BODY.deliver_capsule(target, damage, Vector3(way, lift, 0), push, shape, pair[1], pair[0], self)
			fx.burst(pair[0].lerp(pair[1], 0.5) + Vector3(0, 0, 0.4), 7, 0.5, 0.20, accent2)
			break
	if counter_hitstop > was:
		if was <= 0.0: clear_counter_hitstop()
		else: counter_hitstop = was

func _end_move() -> void:
	for b in called: b.let_go()
	called.clear()
	blowing = false
	if poses: poses.plant = null
	super()

func _kit_reset() -> void:
	for b in brothers: b.send_home(0.0)
	vault_spent = false
	carried = false

func _taunting() -> bool:
	for taunt in [summon_warmup, accepted_taunt]:
		if taunt and taunt.active and taunt.get("posed"): return true
	return false

func _physics_process(dt: float) -> void:
	super(dt)
	if ledge_grab and ledge_grab.active():
		# The two hands are fixed by the ledge solver. Slide the narrow tip up
		# to the grip so the bell stands above the lip rather than inside it.
		var pole: Transform3D = skeleton.get_bone_global_pose(poses.spear)
		var up: Vector3 = (skeleton.global_transform.basis.inverse() * Vector3.UP).normalized()
		pole.basis = Basis(Quaternion(pole.basis.y.normalized(), up)) * pole.basis
		pole.origin = skeleton.get_bone_global_pose(poses.bones.RightHand) * poses.grip_at + up * 0.72
		skeleton.set_bone_global_pose(poses.spear, pole)
	elif _taunting(): poses.carry_again()

func _kit_tick(dt: float) -> void:
	poses.spin += dt * (16.0 if move_name == "Hypno Eye" else (11.0 if _taunting() else (6.0 if blowing else 0.9)))
	if is_grounded(): vault_spent = false
	var live: bool = controls_enabled and stocks > 0
	var ready := 0
	for i in brothers.size():
		var b = brothers[i]
		var bead: MeshInstance3D = _pips[i][0]; var ring: MeshInstance3D = _pips[i][1]
		var at := Vector3((i - (brothers.size() - 1) * 0.5) * 0.24, 2.06 + 0.02 * sin(frame_clock * 3.0 + i), 0.1)
		bead.position = at; ring.position = at
		var is_home: bool = b.home()
		var named: bool = b.job == "called"
		if is_home: ready += 1
		bead.visible = live and (is_home or named)
		bead.scale = Vector3.ONE * (0.10 + 0.02 * sin(frame_clock * 22.0) if named else 0.075)
		bead.material_override.albedo_color = Color.WHITE if named else GOLD
		ring.visible = live and not is_home and not named
		var back := 1.0 - clampf(b.away / float(kit.brothers.home), 0.0, 1.0) if b.job == "" else 0.0
		ring.scale = Vector3.ONE * lerpf(0.10, 0.055, back)
		ring.material_override.albedo_color = Color(GOLD, lerpf(0.18, 0.55, back))
	_glow.visible = live and (ready > 0 or blowing)
	_glow.material_override.albedo_color = Color(GOLD.lerp(Color.WHITE, 0.6 if blowing else 0.0), (0.16 * ready + 0.10 * sin(frame_clock * 5.0)) if not blowing else 0.9)

# Horn strikes land where the horn is: along the shaft, out to whichever end is leading.
func _strike_point(d: Dictionary) -> Vector3:
	if not d.has("spear"): return super(d)
	var way := -move_heading if d.get("back", false) else move_heading
	var end: Vector3 = poses.horn_end(d.spear == "bell")
	return Vector3(end.x + way * float(d.offset[0]), end.y + float(d.offset[1]), 0.0)

func _strike(d: Dictionary, hit: Array) -> void:
	if not d.has("spear"): super(d, hit); return
	var way := -move_heading if d.get("back", false) else move_heading
	var grip: Vector3 = poses.horn_grip()
	hit_capsule(Vector3(grip.x, grip.y, 0), _strike_point(d), float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), way, d.get("around", false))

# ---------------- specials ----------------
func special(slot: String, _aim: Vector2) -> void:
	match slot:
		"neutral":
			begin_special("Horn Call", float(kit.horn.longest))
			blowing = true
			called.clear()
			poses.moves["Horn Call"] = P.horn_call(9.0, 9.0)
			if is_grounded(): velocity.x = 0.0
		"side":
			if vault_spent: return
			begin_special("Spear Vault", float(kit.vault.duration))
			vault_planted = is_grounded()
			vault_off = false
			if vault_planted:
				velocity.x = 0.0
				poses.plant = global_position + Vector3(facing * float(kit.vault.reach), 0.0, 0.12)
			else: vault_spent = true
			SOUND.play(self, "dash", -11.0)
		"up":
			begin_special("Spiral Lift", float(kit.lift.duration))
			recovery_spent = true
			jumps_used = 2
			rise_from = global_position
			var b = _next_home()
			carried = b != null
			if carried: b.go("lift", global_position + Vector3(0, -0.4, 0.02), facing, 0.0)
			poses.moves["Spiral Lift"] = P.lift_carried() if carried else P.lift_solo()
			velocity = Vector3(facing * float(kit.lift.drift), float(kit.lift.rise if carried else kit.lift.solo_rise), 0)
			fx.ring(global_position + Vector3.UP * 0.06, 0.2, 1.0, 0.28, GOLD, true)
			SOUND.play(self, "sound_wave" if carried else "spin_swing", -10.0)
		"down":
			begin_special("Hypno Eye", float(kit.hypno.duration))
			fired = false
			SOUND.play(self, "dream_barrier", -12.0)

func _tick_special(_dt: float) -> void:
	match move_name:
		"Horn Call": _tick_horn()
		"Spear Vault": _tick_vault()
		"Spiral Lift": _tick_lift()
		"Hypno Eye":
			if is_grounded(): velocity.x = 0.0
			if not fired and move_clock >= float(kit.hypno.fire_at):
				fired = true
				_hypnotise()

# One note names one brother. Holding G blows on, and another answers every beat of the horn.
func _tick_horn() -> void:
	var v: Dictionary = kit.horn
	if is_grounded(): velocity.x = 0.0
	if not blowing: return
	var held: bool = _read_raw_controls(0.0).special
	var due := float(v.blow_at) + called.size() * float(v.hold_step)
	if move_clock >= due and (called.is_empty() or held):
		var b = _next_home()
		if b != null:
			b.call_up()
			called.append(b)
			_note()
			return
		if called.is_empty(): _toot()
		_send()
	elif not called.is_empty() and not held and move_clock >= due - float(v.hold_step) + float(v.note): _send()

func _bell() -> Vector3:
	return poses.horn_end(true)

func _note() -> void:
	var at := _bell()
	for i in 2: fx.ring(at + Vector3(0, 0.05, 0.2), 0.16, 0.55 + 0.25 * i, 0.30, GOLD, false, 0.06 * i)
	SOUND.play(self, "sound_wave", -9.0 + called.size())

# Nobody is home. The horn still makes a noise, and the noise is all there is.
func _toot() -> void:
	var v: Dictionary = kit.horn
	var at := _bell()
	fx.ring(at + Vector3(0, 0.05, 0.2), 0.14, 0.34, 0.22, Color(0.8, 0.8, 0.8, 0.7))
	var c := global_position + Vector3(move_heading * 0.5, 0.95, 0)
	fx.ring(c + Vector3(move_heading * 0.4, 0, 0.3), 0.2, 0.6, 0.24, Color(0.8, 0.8, 0.8, 0.6))
	hit_capsule(c, c + Vector3(move_heading * (float(v.toot_range) - 0.5), 0, 0), 0.45, float(v.toot_damage), float(v.toot_push), 0.3, move_heading)
	SOUND.play(self, "quark_fizzle", -10.0)

func _send() -> void:
	var v: Dictionary = kit.horn
	blowing = false
	var flying := not is_grounded()
	for i in called.size():
		var at := global_position + Vector3(-move_heading * (1.5 + 0.12 * i), 0.45 if flying else 0.0, 0.45)
		called[i].go("fly" if flying else "charge", at, move_heading, float(v.gap) * i)
	called.clear()
	move_length = move_clock + float(v.recover)
	attack_cooldown = float(v.recover)
	poses.moves["Horn Call"] = P.horn_call(move_clock, move_length)

# He plants the narrow end and goes over the top of it, feet first.
func _tick_vault() -> void:
	var v: Dictionary = kit.vault
	facing = move_heading
	if vault_planted and not vault_off:
		velocity.x = 0.0
		if move_clock < float(v.plant): return
		vault_off = true
		velocity = Vector3(move_heading * float(v.speed), float(v.jump), 0)
		fx.dust(global_position, -move_heading)
		SOUND.play(self, "jump", -12.0)
	elif not vault_planted and not vault_off:
		vault_off = true
		velocity = Vector3(move_heading * float(v.air_speed), maxf(velocity.y, float(v.air_hop)), 0)
	if move_clock < float(v.travel):
		velocity.x = move_heading * float(v.speed if vault_planted else v.air_speed)
		var belly := bone_at("Spine2"); var feet := bone_at("LeftFoot")
		hit_capsule(Vector3(belly.x, belly.y, 0), Vector3(feet.x + move_heading * 0.45, feet.y, 0), float(v.radius), float(v.damage), float(v.push), 0.55, move_heading)
	else: velocity.x = move_toward(velocity.x, 0.0, 0.9)
	if poses.plant != null and (move_clock > 0.40 or (vault_off and poses.horn_grip().distance_to(poses.plant) > poses.TAIL + 0.86)): poses.plant = null
	if vault_off and move_clock > 0.30 and is_grounded() and velocity.y <= 0.0:
		landing_lag = maxf(landing_lag, 0.10)
		attack_cooldown = 0.0
		fx.dust(global_position, 0.0, 5)
		_end_move()

# A brother spins under his feet like a wheel and carries him up. Alone, he has to be the wheel.
func _tick_lift() -> void:
	var v: Dictionary = kit.lift
	var phase := int(move_clock / 0.12)
	if phase >= 3: return
	var last := phase == 2
	if phase != move_beat:
		move_beat = phase
		struck.clear()
		for k in 3: fx.ring(rise_from.lerp(global_position, k * 0.5) + Vector3(0, 0.15, 0), 0.25, float(v.radius), 0.24, accent2 if last else GOLD, true, 0.03 * k)
	var power := 1.0 if carried else float(v.solo)
	hit_capsule(rise_from + Vector3.UP * 0.4, global_position + Vector3.UP * 0.9, float(v.radius), float(v.last_damage if last else v.damage) * power, float(v.last_push if last else v.push), 2.2, move_heading, true)

# Anyone in front of him who is looking his way goes under. Looking away is the way out.
func _hypnotise() -> void:
	var v: Dictionary = kit.hypno
	var eye := bone_at("Head") + Vector3(0, 0.42, 0.3)
	for i in 5: fx.ring(eye + Vector3(move_heading * 0.42 * i, -0.08 * i, 0), 0.10 + 0.05 * i, 0.34 + 0.16 * i, 0.36 + 0.04 * i, VIOLET if i % 2 else GOLD, false, 0.05 * i)
	SOUND.play(self, "slumber", -9.0)
	for target in get_tree().get_nodes_in_group("fighters"):
		if not can_hit(target): continue
		var gap: float = target.global_position.x - global_position.x
		if gap * move_heading < 0.15 or absf(gap) > float(v.range) or absf(target.global_position.y - global_position.y) > float(v.height): continue
		var looking: bool = float(target.facing) * gap < 0.0
		if looking and target.apply_sleep(self, float(v.hold)):
			for i in 3: fx.ring(target.global_position + Vector3(0, 1.3, 0.3), 0.5 - 0.1 * i, 0.12, 0.40, VIOLET if i % 2 else GOLD, false, 0.08 * i)
		else:
			BODY.deliver(target, float(v.glance), Vector3(move_heading, 0.3, 0), float(v.push), {}, self)