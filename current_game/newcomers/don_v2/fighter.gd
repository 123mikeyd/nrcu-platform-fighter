extends "res://newcomers/kit_fighter.gd"
## New Don Piedro: a wrestler with one ki bar.
## POWER LEVEL is filled by Power Up (hold down+G, wide open) and a little by every chop that lands. It shows as
## light across his armor and in the red eyepiece. G fires at once and takes its size from the bar:
## Spirit Bomb on the ground, Final Flash in the air. Firing empties the bar. No move has a charge of its own.

const KI := Color(0.42, 0.86, 1.0)
const GOLD := Color(1.0, 0.80, 0.26)
const CHOPS := ["CHEST CHOP", "CROSS CHOP"]
const PLANTED := ["RKO", "Spirit Bomb", "Power Up", "Power Down", "Mat"]   # the stick does not walk him during these
const HOLD = preload("res://newcomers/don_v2/rko_hold.gd")
const ORB = preload("res://newcomers/don_v2/orb.gd")
const ORB_LOOK = preload("res://scripts/don_trial_energy.gd")       # the old fighter's orb, reused as it is
const BEAM_LOOK = preload("res://scripts/don_beam_path_fx.gd")      # and his beam

var ki := 0.0               # POWER LEVEL, 0-1
var shot_level := 0.0       # the bar at the moment the current G was pressed
var chop_count := 0         # chops so far in this chain
var f_held := false
var g_held := false
var fired := false
var flash_spent := false    # one Final Flash per airtime
var rko_spent := false      # one RKO started in the air per airtime
var rise_from := Vector3.ZERO
var hold                    # the RKO's grip on its victim, while he has one
var rko_caught := false
var rko_leapt := false
var rko_air := false        # this RKO was started in the air
var rko_wait := 0.0         # how long he has kept the hook out on the way down
var _orb: MeshInstance3D    # the Spirit Bomb while it is still over his palm
var _beam: Node3D
var _beam_clock := -1.0
var _beam_way := Vector3.RIGHT
var _crown: MeshInstance3D
var _eye: ShaderMaterial    # lights the red lens of his eyepiece
var _flash := 0.0
const ARENA_WOO = preload("res://newcomers/don_v2/woo_b.wav")
var woo_landed := false
var diagonal := false
var _woo: AudioStreamPlayer
var _slap: AudioStreamPlayer
var _aura := 0.0

func _init() -> void:
	super()
	accent = KI
	accent2 = GOLD

func _setup_poses() -> void:
	var P = preload("res://newcomers/don_v2/poses.gd")
	poses = preload("res://newcomers/don_v2/rig.gd").new()
	poses.setup(self)
	poses.stand = P.STAND.duplicate()
	poses.defaults()
	poses.crouch = P.CROUCH.duplicate()
	poses.land.merge(P.LAND, true)
	poses.hurt = P.HURT.duplicate()
	poses.rise = P.RISE.duplicate()
	poses.fall = P.FALL.duplicate()
	poses.tumble = P.SPRAWL.duplicate()      # launched: spread out and flailing, never curled (that is Burst)
	poses.tumble_flail = 0.5
	poses.spin_centre = 0.55                 # the big head leads: he turns about his chest
	poses.hop_up = P.HOP_UP.duplicate()
	poses.hop_down = P.HOP_DOWN.duplicate()
	poses.moves = P.moves()
	poses.low_moves = ["BEAR TRAP"]
	poses.body_feet = {"LARIAT": true}
	poses.bounce_rate = 2.0
	var run_speed := MOVE_SPEED * float(kit.speed)
	poses.gait = {"jog": run_speed, "sprint": minf(run_speed * 1.3, 12.0), "bounce": 0.65, "sway": 0.72, "arm": 0.85}

func _ready() -> void:
	super()
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if not mat is BaseMaterial3D or mat.albedo_texture == null: continue
			if not _eye:
				_eye = ShaderMaterial.new()
				_eye.shader = preload("res://newcomers/don_v2/eye_glow.gdshader")
				_eye.set_shader_parameter("tex", mat.albedo_texture)
			mat.next_pass = _eye
	if _eye: _eye.set_shader_parameter("marks", preload("res://newcomers/don_v2/royal_marks.png"))
	_crown = MeshInstance3D.new()
	_crown.name = "RoyalFlame"
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.59,1.80)
	_crown.mesh = sheet
	var flame := ShaderMaterial.new()
	flame.shader = preload("res://newcomers/don_v2/crown.gdshader")
	flame.set_shader_parameter("flame",preload("res://newcomers/don_v2/crown.png"))
	_crown.material_override = flame
	_crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crown.hide()
	_visual_root.add_child(_crown)
	_orb = ORB_LOOK.new()
	_orb.name = "SpiritBombForming"
	_orb.top_level = true
	add_child(_orb)
	_orb.hide()
	_beam = BEAM_LOOK.new()
	_beam.name = "FinalFlashBeam"
	add_child(_beam)
	_beam.stop()
	_slap = AudioStreamPlayer.new()
	_slap.name = "ChopSlap"
	_slap.bus = "SFX"
	_slap.volume_db = -7.0
	add_child(_slap)
	_woo = AudioStreamPlayer.new()
	_woo.name = "ChopWoo"
	_woo.bus = "SFX"
	_woo.volume_db = -7.0
	add_child(_woo)

# ---------------- POWER LEVEL ----------------
func add_ki(amount: float) -> void:
	var was := ki
	ki = clampf(ki + amount, 0.0, 1.0)
	if ki >= 1.0 and was < 1.0:
		_flash = 1.0
		SOUND.play(self, "quark_ring", -13.0)

func spend_ki() -> void:
	ki = 0.0

func _tick_power_level(dt: float) -> void:
	_flash = maxf(0.0, _flash - dt * 2.4)
	var live: bool = controls_enabled and stocks > 0
	var full := ki >= 1.0
	var pulse := 0.5 + 0.5 * sin(frame_clock * 14.0)
	if _eye: _eye.set_shader_parameter("power", (0.25 + 2.6 * ki + (1.2 * pulse if full else 0.0) + 2.0 * _flash) if live else 0.0)
	if _eye:
		_eye.set_shader_parameter("charge", ki if live else 0.0)
		_eye.set_shader_parameter("pulse", pulse)
	_crown.visible = live and full
	if _crown.visible:
		_crown.material_override.set_shader_parameter("clock",frame_clock)
		_crown.material_override.set_shader_parameter("surge",_flash)
		_crown.scale = Vector3(1.0+0.16*_flash+0.035*sin(frame_clock*8.7),1.0+0.10*pulse+0.17*_flash,1.0)

# ---------------- input ----------------
func read_controls(delta: float) -> Dictionary:
	var input: Dictionary = super(delta)
	f_held = input.attack
	g_held = input.special
	if move_name in PLANTED:
		input = input.duplicate()
		input.left = false
		input.right = false
	return input

func basic_attack(aim: Vector2, air: bool) -> void:
	diagonal = not air and aim.y > 0.1 and absf(aim.x) > 0.1
	super(aim, air)
	diagonal = false

func _begin_normal(label: String) -> void:
	if label == "WOO CHOP" and diagonal: label = "BEAR TRAP"
	if label in CHOPS:
		var chaining: bool = move_name in CHOPS or chain_grace > 0.0
		chop_count = chop_count + 1 if chaining else 1
		if chop_count >= int(kit.chops.max): label = "BIG CHOP"   # the chain ends on a heavy one
	super(label)

func _on_move_started() -> void:
	fired = false
	woo_landed = false
	if move_name == "HIP ATTACK": velocity.x = -move_heading * maxf(4.2, -velocity.x * move_heading)   # he throws himself backward

func _on_struck(_target: Node, _damage: float) -> void:
	if move_name == "KI PALM": _ki_palm_landed()
	elif move_name == "WOO CHOP" and not woo_landed:
		woo_landed = true
		add_ki(float(kit.ki.chop))
		_slap.stream = preload("res://assets/don_chop_audio/slap_3.wav")
		_slap.play()
		_woo.stream = ARENA_WOO
		_woo.play()
	elif move_name in CHOPS or move_name == "BIG CHOP":
		add_ki(float(kit.ki.big_chop if move_name == "BIG CHOP" else kit.ki.chop))
		_slap.stream = load("res://assets/don_chop_audio/slap_%d.wav" % (3 if move_name == "BIG CHOP" else 1 + chop_count % 2))
		_slap.play()

# Lariat: both arms, both sides. Bear Trap: a clap on the floor, drawn on the floor.
func _strike(d: Dictionary, hit: Array) -> void:
	if move_name == "SINGLE HURRICANE":
		# Follow the whole spinning boot in the fight plane, not just its ankle.
		var toe := bone_at("RightToeBase")
		toe.z = 0.0
		hit_capsule(_strike_point(d), toe, float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading, d.around)
		return
	if not d.has("wide"):
		super(d, hit)
		return
	var c := bone_at(str(d.limb))
	var y := global_position.y + float(d.height)
	hit_capsule(Vector3(c.x - float(d.wide), y, 0), Vector3(c.x + float(d.wide), y, 0), float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading, true)

func _show_strike(d: Dictionary, at: Vector3) -> void:
	match move_name:
		"BEAR TRAP":
			var c := Vector3(at.x, global_position.y + 0.05, 0.0)
			fx.ring(c, 0.50, 0.14, 0.16, accent, true)       # closing, like the paws
			fx.dust(c, 0.0, 6)
		"KI PALM": _ki_palm_pop(at)
		"LARIAT":
			fx.ring(Vector3(global_position.x, global_position.y + 0.05, 0.0), 0.5, 1.25, 0.26, accent, true)      # on the floor: it must not cover him
		_: super(d, at)

# ---------------- cleanup ----------------
func _kit_reset() -> void:
	ki = 0.0
	chop_count = 0
	flash_spent = false
	rko_spent = false
	rko_caught = false
	_flash = 0.0

func _end_move() -> void:
	var was := move_name
	var landed_dive: bool = was == "DIVING ELBOW" and move_clock > 0.12 and is_inside_tree() and is_grounded() and velocity.y <= 0.0 and hitstun <= 0.0 and controls_enabled
	if hold: hold.release()
	hold = null
	if was == "Power Up": SOUND.stop_loop(self)
	if _orb: _orb.hide()
	if was == "Final Flash" and _beam:
		_beam_clock = -1.0
		_beam.stop()
	super()
	if landed_dive:      # he lands on the elbow and has to push himself up
		move_name = "Mat"
		move_clock = 0.0
		move_length = float(poses.moves.Mat[-1][0])
		attack_cooldown = move_length
		fx.dust(global_position, 0.0, 6)

func _kit_tick(dt: float) -> void:
	if is_grounded():
		flash_spent = false
		if move_name != "RKO": rko_spent = false
	# F held keeps the chops coming
	if move_name in CHOPS and f_held and move_clock >= float(normal().next_at) - dt: chain_presses = maxi(chain_presses, 1)
	_tick_power_level(dt)

func _physics_process(dt: float) -> void:
	super(dt)
	if _crown and _crown.visible:
		_crown.position = _visual_root.to_local(bone_at("Head")) + Vector3(0,0.76,-0.40)
	if accepted_taunt and accepted_taunt.active and poses: poses.refit_pads()   # the taunt raises his arms after his own pose

# ---------------- specials ----------------
func special(slot: String, _aim: Vector2) -> void:
	match slot:
		"neutral":
			if is_grounded(): _start_spirit_bomb()
			else: _start_final_flash()
		"side": _start_rko()
		"up":
			begin_special("Blast Off", float(kit.blast_off.duration))
			recovery_spent = true
			jumps_used = 2
			rise_from = global_position
			if is_grounded(): velocity.x = 0.0
		"down":
			if not is_grounded():
				_start_final_flash()      # it fires downward anyway
				return
			begin_special("Power Up", 9.0)
			velocity.x = 0.0
			_aura = 0.0
			SOUND.loop(self, "quark_charge", -17.0)

func _tick_special(dt: float) -> void:
	match move_name:
		"RKO": _tick_rko()
		"Spirit Bomb": _tick_spirit_bomb()
		"Final Flash": _tick_final_flash(dt)
		"Blast Off": _tick_blast_off()
		"Power Up": _tick_power_up(dt)
		"Power Down", "Mat":
			if is_grounded(): velocity.x = 0.0

# ---- Power Up: hold down + G ----
func _tick_power_up(dt: float) -> void:
	velocity.x = 0.0
	if not is_grounded():
		_end_move()
		return
	var v: Dictionary = kit.ki
	if move_clock >= float(v.fill_delay):
		add_ki(dt / float(v.fill_time))
		_aura += dt
		if _aura >= 0.05:      # ki rising off him
			_aura = 0.0
			var x := global_position.x + 0.55 * sin(frame_clock * 37.0)
			var y := global_position.y + 0.2 + 1.5 * fposmod(frame_clock * 3.1, 1.0)
			fx.streak(Vector3(x, y, 0.35), Vector3(x, y + 0.55, 0.35), 0.035, 0.26, KI.lerp(GOLD, ki))
		if fposmod(move_clock, 0.4) < dt: fx.ring(global_position + Vector3.UP * 0.05, 0.9, 0.45, 0.30, KI.lerp(GOLD, ki), true)
	if (not g_held and move_clock >= float(v.min_hold)) or (ki >= 1.0 and move_clock >= float(v.fill_delay) + 0.15):
		SOUND.stop_loop(self)
		move_name = "Power Down"
		move_clock = 0.0
		move_length = float(v.power_end)
		attack_cooldown = move_length

# ---- Spirit Bomb: G on the ground ----
func _start_spirit_bomb() -> void:
	begin_special("Spirit Bomb", float(kit.spirit_bomb.duration))
	shot_level = ki
	velocity.x = 0.0
	SOUND.play(self, "spirit_gather", -12.0)

func sized(pair: Array) -> float:      # a kit number between its empty-bar and full-bar value
	return lerpf(float(pair[0]), float(pair[1]), shot_level)

func _orb_point(r: float) -> Vector3:
	var palm := bone_at("RightHand")
	return Vector3(palm.x, palm.y + 0.16 + r, 0.0)

func _tick_spirit_bomb() -> void:
	var v: Dictionary = kit.spirit_bomb
	facing = move_heading
	if is_grounded(): velocity.x = 0.0
	if fired: return
	var r := sized(v.radius) * smoothstep(0.02, float(v.throw_at) * 0.85, move_clock)
	if r > 0.01: _orb.display(_orb_point(r), r * 1.32, move_clock)
	if move_clock < float(v.throw_at): return
	fired = true      # the commit point: from here the bar is spent
	_orb.hide()
	var ball = ORB.new()
	ball.source = self
	ball.direction = facing
	ball.color = KI
	ball.radius = sized(v.radius)
	ball.full = shot_level >= 1.0
	ball.speed = sized(v.speed)
	ball.damage = sized(v.damage)
	ball.push = sized(v.push)
	ball.lift = 0.35
	ball.lifetime = sized(v.lifetime)
	ball.dive = float(v.dive)
	ball.level = global_position.y + maxf(1.0, ball.radius + 0.14)
	ball.drawing = ORB_LOOK.new()
	get_parent().add_child(ball)
	ball.global_position = _orb_point(ball.radius)
	spend_ki()
	fx.ring(ball.global_position + Vector3(0, 0, 0.3), ball.radius * 0.6, ball.radius * 1.5, 0.20, KI)
	SOUND.play(self, "ki_blast", -9.0 + 4.0 * shot_level)

# ---- Final Flash: G in the air ----
func _start_final_flash() -> void:
	if flash_spent: return
	begin_special("Final Flash", float(kit.final_flash.duration))
	shot_level = ki
	flash_spent = true
	SOUND.play(self, "optic_charge", -13.0)

func _beam_from() -> Vector3:
	var hands := bone_at("LeftHand").lerp(bone_at("RightHand"), 0.5)
	return Vector3(hands.x, hands.y, 0.0) + _beam_way * 0.22

func _beam_to(from: Vector3) -> Vector3:
	var to := from + _beam_way * sized(kit.final_flash.length)
	var ray := PhysicsRayQueryParameters3D.create(from, to, collision_mask)      # the first wall or floor stops it
	var skip: Array[RID] = []
	for f in get_tree().get_nodes_in_group("fighters"): skip.append(f.get_rid())
	ray.exclude = skip
	var met: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	return to if met.is_empty() else met.position

func _tick_final_flash(dt: float) -> void:
	var v: Dictionary = kit.final_flash
	facing = move_heading
	var busy: bool = move_clock < float(v.fire_at) + float(v.beam_time)
	if busy:      # he hangs in the air while he fires
		velocity.x = move_toward(velocity.x, 0.0, 40.0 * dt)
		velocity.y = clampf(velocity.y, -1.2, 3.0)
	if not fired:
		var gather := bone_at("LeftHand").lerp(bone_at("RightHand"), 0.5)
		if fposmod(move_clock, 0.05) < dt: fx.ring(Vector3(gather.x, gather.y, 0.35), 0.45, 0.10, 0.10, KI)
		if move_clock < float(v.fire_at): return
		fired = true      # the commit point: from here the bar is spent
		_beam_way = Vector3(move_heading * cos(float(v.angle)), -sin(float(v.angle)), 0)
		_beam_clock = 0.0
		spend_ki()
		velocity = Vector3(-move_heading * sized(v.recoil) * 0.6, sized(v.recoil), 0)      # the recoil lifts him
		SOUND.play(self, "optic_fire", -10.0 + 4.0 * shot_level)
		if shot_level >= 0.99: preload("res://scripts/ssb_presentation.gd").shake(self, 0.12, 0.22)
	if _beam_clock < 0.0: return
	_beam_clock += dt
	var life := _beam_clock / float(v.beam_time)
	if life >= 1.0:
		_beam_clock = -1.0
		_beam.stop()
		return
	var from := _beam_from()
	var to := _beam_to(from)
	var r := sized(v.radius)
	if life < 0.6: hit_capsule(from, to, r, sized(v.damage), sized(v.push), 0.3, move_heading)
	var w := r * (0.35 + 0.75 * sin(PI * minf(1.0, life * 1.6 + 0.2))) * (1.0 - smoothstep(0.7, 1.0, life))
	var points := PackedVector3Array(); var widths := PackedFloat32Array()
	for i in 7:
		var u := i / 6.0
		points.append(from.lerp(to, u) + Vector3(0, 0, 0.25))
		widths.append(w * (0.45 + 0.55 * smoothstep(0.0, 0.25, u)) * (1.0 + 0.10 * sin(frame_clock * 60.0 + i * 1.7)))
	_beam.draw_path(points, widths)
	_beam.draw_endpoint(to + Vector3(0, 0, 0.25), _beam_clock)

# ---- Ki Palm: side + F on the ground. The strike itself is data (moves.json "KI PALM", poses.gd "KI PALM");
# these two functions are everything else it has, so the slot is easy to swap. ----
func _ki_palm_pop(at: Vector3) -> void:      # a short pop of ki at the open palm
	var c := at + Vector3(0, 0, 0.3)
	fx.flash(c, 0.30, 0.12, Color(KI, 0.6))
	fx.ring(c, 0.10, 0.46, 0.16, KI)

func _ki_palm_landed() -> void:
	add_ki(float(kit.ki.palm))
	fx.burst(bone_at("LeftHand") + Vector3(move_heading * 0.25, 0, 0.35), 7, 0.8, 0.20, GOLD, Vector3(move_heading, 0, 0), 1.6)
	SOUND.play(self, "ki_blast", -14.0)

# ---- Blast Off: up + G ----
func _tick_blast_off() -> void:
	var v: Dictionary = kit.blast_off
	facing = move_heading
	if not fired:
		if is_grounded(): velocity.x = 0.0
		else: velocity.y = maxf(velocity.y, -1.0)
		if move_clock < float(v.rise_at): return
		fired = true
		velocity = Vector3(0, float(v.rise), 0)
		fx.ring(global_position + Vector3.UP * 0.06, 0.2, 1.1, 0.30, KI, true)
		fx.dust(global_position, 0.0, 6)
		SOUND.play(self, "thruster", -9.0)
	if move_clock <= float(v.hit_to):      # whoever is standing on the launch pad goes up with him
		hit_capsule(rise_from + Vector3.UP * 0.4, global_position + Vector3.UP * 1.7, float(v.radius), float(v.damage), float(v.push), 2.0, move_heading, true)
	if velocity.y > 1.5:      # the jet under his boots
		var feet := global_position + Vector3(0, -0.05, 0.3)
		fx.ribbon_point(feet + Vector3(-0.16, 0, 0), feet + Vector3(0.16, 0, 0), KI, 0.16)
		if fposmod(move_clock, 0.06) < 0.017: fx.streak(feet, feet + Vector3(0, -0.7, 0), 0.10, 0.16, GOLD)

# ---- the RKO: side + G, on the ground or in the air ----
func _start_rko() -> void:
	if not is_grounded():
		if rko_spent: return
		rko_spent = true
	rko_air = not is_grounded()
	rko_wait = 0.0
	begin_special("RKO", float(kit.rko.duration))
	rko_caught = false
	rko_leapt = false
	velocity.x = 0.0
	SOUND.play(self, "swing_heavy", -11.0, 0.06)

func _mat_ahead() -> bool:      # he never leaps off the stage
	var from := global_position + Vector3(move_heading * 0.7, 0.3, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.2, collision_mask)
	var skip: Array[RID] = []
	for f in get_tree().get_nodes_in_group("fighters"): skip.append(f.get_rid())
	ray.exclude = skip
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _tick_rko() -> void:
	var v: Dictionary = kit.rko
	facing = move_heading
	if not rko_leapt:
		if is_grounded(): velocity.x = 0.0
		if move_clock >= float(v.leap_at):
			rko_leapt = true
			velocity = Vector3(move_heading * float(v.leap[0]), float(v.leap[1]) if is_grounded() else maxf(velocity.y, float(v.air_hop)), 0)
			fx.dust(global_position - Vector3(move_heading * 0.2, 0, 0), -move_heading, 5)
	elif not rko_caught and move_clock < float(v.catch_to):
		velocity.x = move_heading * float(v.leap[0]) if _mat_ahead() else 0.0
		if move_clock >= float(v.catch_from): _rko_try_catch()
		# Started in the air he is above them: he keeps the hook out while he comes down, for a little longer.
		if not rko_caught and rko_air and not is_grounded() and rko_wait < float(v.air_wait) and move_clock + get_physics_process_delta_time() >= float(v.catch_to):
			rko_wait += get_physics_process_delta_time()
			move_clock = float(v.catch_to) - get_physics_process_delta_time() * 1.5
			attack_cooldown = maxf(attack_cooldown, move_length - move_clock)
			velocity.y = minf(velocity.y, -7.0)
	else:      # down to the mat, with or without a head under his arm
		velocity.x = 0.0
		if not is_grounded(): velocity.y = minf(velocity.y, -8.0)
		elif not fired and move_clock >= float(v.impact_at) and not hold:
			fired = true
			fx.dust(global_position + Vector3(move_heading * 0.4, 0, 0), 0.0, 5)
	if hold and ((move_clock >= float(v.impact_at) and is_grounded()) or move_clock >= float(v.impact_late)): _rko_impact()

func _rko_try_catch() -> void:
	var v: Dictionary = kit.rko
	var chest := bone_at("Spine2")
	var a := Vector3(global_position.x, chest.y - 0.25, 0)
	var b := a + Vector3(move_heading * float(v.reach), 0.30, 0)
	if not is_grounded(): b.y = global_position.y + 0.3      # from the air he comes down on them
	for target in get_tree().get_nodes_in_group("fighters"):
		if not can_hit(target) or target.stocks <= 0 or is_instance_valid(target.caught_by) or target.grab_immunity > 0.0 or target.freeze_remaining > 0.0: continue
		if (target.global_position.x - global_position.x) * move_heading < -0.25: continue      # behind him
		for shape in target.get_hurtbox_shapes():
			if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			var pair := Geometry3D.get_closest_points_between_segments(a, b, shape.to_global(-half), shape.to_global(half))
			if pair[0].distance_to(pair[1]) > float(v.radius) + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
			rko_caught = true
			move_connected = true
			move_clock = float(v.catch_to)      # straight to the drop: the pose is the same hooked pose
			hold = HOLD.new()
			hold.name = "RkoHold"
			add_child(hold)
			hold.begin(self, target)
			fx.ring(hold.hooked_point() + Vector3(0, 0, 0.3), 0.5, 0.18, 0.14, GOLD)      # closing on the head he has hooked
			SOUND.play(self, "fleety_check", -10.0)
			return

func _rko_impact() -> void:
	var v: Dictionary = kit.rko
	var victim = hold.victim
	var at: Vector3 = hold.hooked_point()
	hold.release()
	hold = null
	fired = true
	if not is_instance_valid(victim) or not can_hit(victim): return
	var before: float = victim.damage_percent
	BODY.deliver(victim, float(v.damage), Vector3(move_heading, float(v.lift), 0), float(v.push), {"position": at}, self)
	if victim.damage_percent > before: _on_struck(victim, float(v.damage))
	var floor_at := Vector3(at.x, global_position.y + 0.05, 0)
	fx.ring(floor_at, 0.3, 1.5, 0.34, GOLD, true)
	fx.ring(floor_at, 0.2, 1.0, 0.28, KI, true, 0.05)
	fx.burst(Vector3(at.x, global_position.y + 0.3, 0.4), 10, 1.2, 0.26, GOLD)
	fx.dust(floor_at, 0.0, 8)
	SOUND.play(self, "fleety_stomp", -6.0)
	SOUND.play(self, "launch", -10.0)
	preload("res://scripts/ssb_presentation.gd").shake(self, 0.14, 0.24)
