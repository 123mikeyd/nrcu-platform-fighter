extends "res://newcomers/kit_fighter.gd"
## Nous Girl plays to her own track. A ring at her feet closes on every beat; a move started
## on the beat hits harder and, if it lands, stores Groove. Drop the Beat spends all of it.

const MINT := Color(0.36, 0.95, 1.0)
const PINK := Color(1.0, 0.45, 0.78)
var beat_clock := 0.0
var on_beat := false       # the current move was started on the beat
var groove := 0
var step_links := 0
var step_queued := false
var fired := false
var rise_from := Vector3.ZERO   # the foot of the Volume Up column
var _metronome: MeshInstance3D
var _sweep: ShaderMaterial              # light that crosses her headband on every beat
var _glow: Array[BaseMaterial3D] = []   # lit seams of her mecha hips
var _pips: Array[MeshInstance3D] = []
# Costume 05, the Hermes armour: another body on the same skeleton, with a caduceus (staff.gd, hermes_poses.gd).
const GOLD := Color(1.0, 0.84, 0.36)
var hermes := false
var _wings: ShaderMaterial              # light on her cap wings, boot wings and the caduceus, in place of band and hips
var _staff_out := false

func _init() -> void:
	super()
	accent = MINT
	accent2 = PINK

func _setup_poses() -> void:
	var P = preload("res://newcomers/nous_girl/poses.gd")
	hermes = skeleton.find_bone(H + "Staff") >= 0
	if hermes:
		poses = preload("res://newcomers/nous_girl/hermes_poses.gd").new()
		poses.setup(self)
		model.set("driven", true)
	poses.stand = P.STAND.duplicate()
	poses.run.merge(P.RUN, true)
	poses.moves = P.moves()
	poses.crouch.merge(P.CROUCH, true)
	poses.low_moves = ["BREAKBEAT", "Drop the Beat"]
	poses.body_feet = {"FEEDBACK": true, "BREAKBEAT": true}
	poses.bounce = 0.022
	# The hand nearer the camera stays on her headphones unless a move needs it.
	poses.ear = {"side": "Right", "tumble": true, "at": Vector3(0.190, 1.366, 0.026), "point": Vector3(0.163, 1.490, -0.008),
		"free": ["HI-HAT", "CROWD SURF", "FEEDBACK", "BASS STOMP", "Bass Note", "Volume Up", "Drop the Beat"]}
	poses.bounce_rate = PI / float(kit.beat.period)   # she nods exactly on the beat
	if hermes:
		# No headphones on this body: the same held gesture puts her fist at her temple, under the wing of her cap.
		# The wrist is 7 cm higher and 1 cm further out than on her other costumes, clear of the wider hair.
		poses.ear.at = Vector3(0.200, 1.435, 0.035); poses.ear.point = Vector3(0.165, 1.550, 0.0)

func _ready() -> void:
	super()
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if not mat is BaseMaterial3D: continue
			if mat.resource_name == "mecha_glow": _glow.append(mat)
			elif mat.resource_name in ["band_white", "band_shine"]:
				if not _sweep:
					_sweep = ShaderMaterial.new()
					_sweep.shader = preload("res://newcomers/nous_girl/band_sweep.gdshader")
				mat.next_pass = _sweep
	if hermes:
		_wings = ShaderMaterial.new()
		_wings.shader = preload("res://newcomers/nous_girl/wing_glow.gdshader")
		for mesh in model.find_children("*", "MeshInstance3D", true, false):
			for i in mesh.mesh.get_surface_count():
				var mat = mesh.get_active_material(i)
				if mat is BaseMaterial3D: mat.next_pass = _wings
	_metronome = MeshInstance3D.new()
	_metronome.name = "BeatRing"
	_metronome.mesh = fx.meshes.ring
	_metronome.material_override = FX.material(Color(MINT, 0.5))
	_metronome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_metronome)
	for i in int(kit.beat.max_groove):
		var pip := MeshInstance3D.new()
		pip.name = "Groove%d" % (i + 1)
		pip.mesh = fx.meshes.ball
		pip.material_override = FX.material(PINK)
		pip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pip.scale = Vector3.ONE * 0.055
		add_child(pip)
		_pips.append(pip)

# ---------------- the beat ----------------
func beat_error() -> float:
	var period := float(kit.beat.period)
	var p := fposmod(frame_clock, period)
	return minf(p, period - p)

func _on_move_started() -> void:
	on_beat = beat_error() <= float(kit.beat.window)
	fired = false
	if on_beat:
		move_power = float(kit.beat.bonus)
		fx.ring(global_position + Vector3(0, 0.9, 0.35), 0.25, 0.75, 0.20, PINK)

# Breakbeat: her foot reaches outward from her body wherever it is in the circle.
func _strike_point(d: Dictionary) -> Vector3:
	if move_name != "BREAKBEAT": return super(d)
	var foot := bone_at("RightFoot")
	var out := foot.x - global_position.x
	return Vector3(foot.x + float(d.offset[0]) * clampf(out / 0.45, -1.0, 1.0), global_position.y + 0.16 + float(d.offset[1]), 0.0)

# The floor lights up like the record she is spinning on.
func _show_strike(d: Dictionary, at: Vector3) -> void:
	if move_name != "BREAKBEAT": super(d, at); return
	var c := global_position + Vector3.UP * 0.05
	for i in 4: fx.ring(c, 0.22 + 0.26 * i, 0.30 + 0.27 * i, 0.34 - 0.03 * i, PINK if i % 2 else accent, true, 0.02 * i)
	fx.dust(global_position, 0.0, 6)

func _on_struck(_target: Node, _damage: float) -> void:
	if on_beat and move_name != "Drop the Beat": _add_groove()

func _add_groove() -> void:
	on_beat = false     # one point per move, however many times it hits
	if groove >= int(kit.beat.max_groove): return
	groove += 1
	SOUND.play(self, "quark_ring", -15.0)

func _kit_reset() -> void:
	groove = 0
	on_beat = false
	step_links = 0
	step_queued = false
	if hermes and poses: poses.staff.hold = 0.0; poses.staff.rested = 0.0

func _kit_tick(_dt: float) -> void:
	var period := float(kit.beat.period)
	var p := fposmod(frame_clock, period) / period
	var live: bool = controls_enabled and stocks > 0
	_metronome.visible = live and is_grounded()
	_metronome.position = Vector3(0, 0.04, 0)
	var r := lerpf(0.85, 0.32, p)
	_metronome.scale = Vector3(r, 0.4, r)
	_metronome.material_override.albedo_color = Color(PINK if beat_error() <= float(kit.beat.window) else MINT, lerpf(0.10, 0.55, p))
	if _sweep:
		_sweep.set_shader_parameter("at", lerpf(-0.15, 1.15, clampf(p * period / 0.34, 0.0, 1.0)))
		_sweep.set_shader_parameter("tint", MINT.lerp(PINK, groove / 3.0))
	for mat in _glow: mat.emission_energy_multiplier = lerpf(3.2, 0.9, minf(1.0, p * 1.6)) + 0.6 * groove
	if _wings:
		_wings.set_shader_parameter("at", lerpf(-0.15, 1.15, clampf(p * period / 0.34, 0.0, 1.0)))
		_wings.set_shader_parameter("tint", MINT.lerp(PINK, groove / 3.0))
		_wings.set_shader_parameter("pulse", (lerpf(3.2, 0.9, minf(1.0, p * 1.6)) + 0.6 * groove) / 3.2)
	for i in _pips.size():
		_pips[i].visible = live and i < groove
		var angle := frame_clock * 2.2 + TAU * i / _pips.size()
		_pips[i].position = Vector3(cos(angle) * 0.42, 1.80 + 0.04 * sin(frame_clock * TAU / period), sin(angle) * 0.42)

# ---------------- the caduceus (costume 05) ----------------
func _physics_process(dt: float) -> void:
	super(dt)
	if not hermes: return
	var staff = poses.staff
	if ledge_grab and ledge_grab.active():        # the ledge poses her without poses.apply
		staff.hold = 0.0; staff.rested = 0.0
		staff.place(poses.frame())
	elif poses.taunting(): staff.place(poses.frame())   # the taunt has just moved her arms again
	var out: bool = staff.size > 0.5
	if out != _staff_out:
		_staff_out = out
		if visible and stocks > 0: fx.burst(skeleton.global_transform * (staff.head_at as Vector3) + Vector3(0, 0, 0.3), 6, 0.32, 0.22, GOLD)

# ---------------- specials ----------------
func special(slot: String, _aim: Vector2) -> void:
	match slot:
		"neutral":
			begin_special("Bass Note", float(kit.bass_note.duration))
			if is_grounded(): velocity.x = 0.0
		"side":
			step_links = 0
			_beat_step()
		"up":
			begin_special("Volume Up", float(kit.volume_up.duration))
			recovery_spent = true
			rise_from = global_position
			jumps_used = 2
			velocity = Vector3(facing * float(kit.volume_up.drift), float(kit.volume_up.rise), 0)
			fx.ring(global_position + Vector3.UP * 0.06, 0.2, 1.0, 0.28, MINT, true)
			SOUND.play(self, "sound_wave", -9.0)
		"down":
			begin_special("Drop the Beat", float(kit.drop.duration))
			SOUND.play(self, "swing_heavy", -13.0, 0.12)

func _beat_step() -> void:
	begin_special("Beat Step", float(kit.beat_step.duration))
	step_queued = false
	fx.dust(global_position - Vector3(facing * 0.2, 0, 0), -facing)
	SOUND.play(self, "dash", -11.0)

# A second special press during the step is only accepted on the beat.
func _short_eligible(action: String) -> bool:
	if action == "special" and _can_link(): return true
	return super(action)

func _can_link() -> bool:
	return move_name == "Beat Step" and step_links < int(kit.beat_step.links) and hitstun <= 0 and controls_enabled

func start_special(aim: Vector2) -> void:
	if move_name == "Beat Step":
		if _can_link() and beat_error() <= float(kit.beat.window) * 1.35:
			if absf(aim.x) > 0.1: facing = signf(aim.x)
			step_queued = true
		return
	super(aim)

func _tick_special(_dt: float) -> void:
	match move_name:
		"Bass Note":
			if not fired and move_clock >= float(kit.bass_note.fire_at):
				fired = true
				_fire_note()
		"Beat Step":
			var v: Dictionary = kit.beat_step
			if step_queued:
				step_links += 1
				_beat_step()
				on_beat = true
				move_power = float(kit.beat.bonus)
				return
			facing = move_heading
			if move_clock < float(v.travel):
				velocity.x = move_heading * float(v.speed)
				velocity.y = maxf(velocity.y, -0.5)
				var c := global_position + Vector3(move_heading * float(v.reach), 0.95, 0)
				hit_capsule(c - Vector3.UP * 0.35, c + Vector3.UP * 0.25, float(v.radius), float(v.damage) * move_power, float(v.push), 0.35, move_heading)
				fx.ribbon_point(global_position + Vector3(0, 0.55, 0.3), global_position + Vector3(0, 1.25, 0.3), PINK if on_beat else MINT, 0.14)
			else: velocity.x = move_toward(velocity.x, 0.0, 1.6)
		"Volume Up":
			var v: Dictionary = kit.volume_up
			var phase := int(move_clock / 0.12)
			if phase != move_beat and phase < 3:
				move_beat = phase
				struck.clear()
				for k in 3: fx.ring(rise_from.lerp(global_position, k * 0.5) + Vector3(0, 0.15, 0), 0.25, float(v.radius), 0.24, PINK if phase == 2 else MINT, true, 0.03 * k)
			if phase < 3:
				var last := phase == 2
				# The whole column of sound hits, from where she took off up to her raised fist.
				hit_capsule(rise_from + Vector3.UP * 0.5, global_position + Vector3.UP * 1.75, float(v.radius), (float(v.last_damage) if last else float(v.damage)) * move_power, float(v.last_push) if last else float(v.push), 2.2, move_heading, true)
		"Drop the Beat":
			if is_grounded(): velocity.x = 0.0
			if not fired and move_clock >= float(kit.drop.fire_at):
				fired = true
				_drop()

func _fire_note() -> void:
	var v: Dictionary = kit.bass_note.duplicate()
	if on_beat:
		v.speed = v.beat_speed; v.damage = v.beat_damage; v.push = v.beat_push
	var charged := on_beat
	var color := PINK if charged else MINT
	var note := _note(color, 1.45 if charged else 1.0)
	var at := bone_at("RightHand") + Vector3(facing * 0.25, 0, 0)
	var shot := shoot(at, v, note)
	if charged: shot.on_hit = func(_t): _add_groove()
	fx.ring(at + Vector3(0, 0, 0.3), 0.12, 0.42, 0.18, color)
	SOUND.play(self, "sound_wave" if charged else "quark_spark", -10.0)

# An eighth note: head, stem and flag.
func _note(color: Color, size: float) -> Node3D:
	var root := Node3D.new()
	for part in [["ball", Vector3(0, 0, 0), Vector3(0.17, 0.12, 0.10)], ["shard", Vector3(0.14, 0.26, 0), Vector3(0.05, 0.54, 0.05)], ["shard", Vector3(0.24, 0.48, 0), Vector3(0.22, 0.10, 0.05)]]:
		var node := MeshInstance3D.new()
		node.mesh = fx.meshes[part[0]]
		node.material_override = FX.material(color, false)
		node.position = part[1] * size
		node.scale = part[2] * size
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	return root

func _drop() -> void:
	var level := groove
	groove = 0
	var reach := float(kit.drop.range[level])
	var heart := global_position + Vector3(0, 0.55, 0)
	hit_capsule(heart - Vector3(reach * 0.55, 0, 0), heart + Vector3(reach * 0.55, 0, 0), reach * 0.45, float(kit.drop.damage[level]) * move_power, float(kit.drop.push[level]), 0.75, move_heading, true)
	for i in level + 1: fx.ring(global_position + Vector3.UP * 0.05, 0.3, reach * (1.0 - 0.18 * i), 0.34 + 0.05 * i, PINK if i % 2 else MINT, true, 0.05 * i)
	fx.burst(heart + Vector3(0, 0, 0.3), 6 + 3 * level, reach, 0.30, PINK if level else MINT)
	fx.dust(global_position, 0.0, 6)
	SOUND.play(self, "power_chord" if level < 3 else "quark_overload_full", -8.0 if level < 3 else -5.0)
	if level == 3: preload("res://scripts/ssb_presentation.gd").shake(self, 0.14, 0.22)
