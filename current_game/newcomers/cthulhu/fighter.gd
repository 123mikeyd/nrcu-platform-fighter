extends "res://newcomers/kit_fighter.gd"
## Cthulhu: the smallest fighter. A round baby Cthulhu who fights with his huge head, his wings,
## his face tentacles, his belly and his tail (his legs are far too short to kick with).
## FIGURINE (down + G): he turns into the grey stone figurine from the workshop cupboard, on its
## little round base, for as long as the button is held: 0.4 s at least, 1.5 s at most. While
## stone, hits do half damage and cannot make him flinch or launch him, and he cannot move,
## attack or jump. In the air the statue drops like a rock and hits whoever it lands on.
## Afterwards he must wait 3 s, shown as a bar over his head, before he can turn to stone again.

const GREEN := Color(0.66, 0.86, 0.38)
const TAN := Color(0.96, 0.84, 0.58)
const STONE := Color(0.74, 0.75, 0.80)
const INK = preload("res://newcomers/cthulhu/ink.gd")
const STAIN = preload("res://newcomers/cthulhu/stain.gd")
const MATH = preload("res://scripts/combat_math.gd")

var stone := false           # he is the figurine right now
var stone_clock := 0.0       # seconds as stone, this time
var stone_wait := 0.0        # seconds until he may turn to stone again
var stone_air := false       # this figurine has been in the air
var _stone_drop := false     # this figurine is a falling one: its drop hit is live
var _stone_y := 1.0e9        # his height last tick, to cover the distance fallen
var stone_count := 0         # figurines started (for tests)
var stone_hits := 0          # hits the stone has shrugged off (for tests)
var stone_last := 0.0        # how long the last figurine lasted (for tests)
var duds := 0                # down + G pressed while he had to wait (for tests)
var tug_target: Node3D       # who the tentacles have hold of
var tug_left := 0.0
var tug_pulled := 0          # opponents pulled (for tests)
var fired := false
var _plop_bounce := false
var _flash := 0.0
var _nag := 0.0
var _skins: Array = []       # [mesh, surface, his own material]
var _stone_mat: ShaderMaterial
var _base: MeshInstance3D
var _tag: Node3D
var _bar: MeshInstance3D
var _chip: MeshInstance3D
var _ending := false

func _init() -> void:
	super()
	accent = GREEN
	accent2 = TAN

func _setup_poses() -> void:
	var P = preload("res://newcomers/cthulhu/poses.gd")
	poses = preload("res://newcomers/cthulhu/rig.gd").new()
	poses.setup(self)
	poses.stand = P.STAND.duplicate()
	poses.crouch = P.CROUCH.duplicate()
	poses.land = P.LAND.duplicate()
	poses.rise = P.RISE.duplicate()
	poses.fall = P.FALL.duplicate()
	poses.hurt = P.HURT.duplicate()
	poses.thrown = P.THROWN.duplicate()
	poses.tumble = P.TUMBLE.duplicate()
	poses.open_out = P.OPEN_OUT.duplicate()
	poses.hop_up = P.HOP_UP.duplicate()
	poses.hop_down = P.HOP_DOWN.duplicate()
	poses.tumble_flail = 0.5
	poses.spin_centre = 2.4          # he turns about his middle, which is far above his hips
	poses.moves = P.moves()
	poses.low_moves = ["TAIL SPIN"]
	poses.bounce = 0.014
	poses.bounce_rate = 3.1
	var run_speed := MOVE_SPEED * float(kit.speed)
	poses.gait = {"jog": run_speed, "sprint": minf(run_speed * 1.3, 12.0), "bounce": 1.0, "sway": 1.0, "arm": 1.0}
	poses.bound = {"length": 2.5, "sprint": 3.3}
	poses.fill()

func _ready() -> void:
	super()
	# He is 1.35 m: the body that walls and other fighters meet is his size, not a grown man's.
	for child in get_children():
		if child is CollisionShape3D and child.shape is CapsuleShape3D:
			var cap := child.shape as CapsuleShape3D
			cap.radius = float(kit.pill[0]); cap.height = float(kit.pill[1])
			child.position.y = cap.height * 0.5
			break
	_stone_mat = ShaderMaterial.new()
	_stone_mat.shader = preload("res://newcomers/cthulhu/stone.gdshader")
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			_skins.append([mesh, i, mat])
			if mat is BaseMaterial3D and mat.albedo_texture: _stone_mat.set_shader_parameter("tex", mat.albedo_texture)
	# the figurine's little round base
	var disc := CylinderMesh.new()
	disc.top_radius = 0.40; disc.bottom_radius = 0.45; disc.height = float(kit.figurine.base); disc.radial_segments = 24
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color(0.42, 0.43, 0.46); rock.roughness = 1.0
	_base = MeshInstance3D.new()
	_base.name = "FigurineBase"
	_base.mesh = disc
	_base.material_override = rock
	_base.position.y = disc.height * 0.5
	_base.visible = false
	add_child(_base)
	# the wait, over his head: a stone chip and a bar that fills as the wait runs out
	_tag = Node3D.new()
	_tag.name = "FigurineWait"
	add_child(_tag)
	_quad(0.66, 0.15, Color(0.04, 0.04, 0.07, 0.80), 1)
	_bar = _quad(0.44, 0.07, STONE, 3)
	_chip = _quad(0.10, 0.10, STONE, 3)
	_chip.position = Vector3(-0.255, 0.0, 0.002); _chip.rotation.z = PI * 0.25
	_tag.visible = false

func _quad(w: float, h: float, color: Color, order: int) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(w, h)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true; mat.albedo_color = color; mat.render_priority = order
	var node := MeshInstance3D.new(); node.mesh = q; node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tag.add_child(node)
	return node

# ---------------- the Figurine ----------------
func _stone_held() -> bool:
	if control_type != "human": return stone_clock < 0.9      # the CPU holds it for 0.9 s
	return bool(_read_raw_controls(0).special)

func _begin_stone() -> void:
	var v: Dictionary = kit.figurine
	begin_special("Figurine", float(v.max) + float(v.thaw) + 0.2)
	stone = true
	stone_clock = 0.0
	stone_air = not is_grounded()
	_stone_drop = stone_air
	_stone_y = 1.0e9
	stone_count += 1
	struck.clear()
	velocity = Vector3(0, -float(v.drop) if stone_air else 0.0, 0)
	poses.still = true
	_dress_stone(true)
	_flash = 1.0
	var mid := global_position + Vector3(0, 0.7, 0.3)
	fx.ring(mid, 1.1, 0.35, 0.16, STONE)
	SOUND.play(self, "steel", -10.0)

func _dress_stone(on: bool) -> void:
	for row in _skins:
		if is_instance_valid(row[0]): row[0].set_surface_override_material(row[1], _stone_mat if on else row[2])
	if is_instance_valid(_base): _base.visible = on

func _end_stone() -> void:
	if not stone: return
	stone = false
	stone_last = stone_clock
	stone_wait = float(kit.figurine.wait)
	poses.still = false
	_dress_stone(false)
	var mid := global_position + Vector3(0, 0.7, 0.3)
	fx.burst(mid, 9, 0.8, 0.26, STONE)
	fx.ring(mid, 0.3, 0.9, 0.2, STONE)
	SOUND.play(self, "quark_break", -14.0)
	if move_name == "Figurine" and not _ending:      # a moment to shake the dust off, open to anything
		move_length = move_clock + float(kit.figurine.thaw)
		attack_cooldown = float(kit.figurine.thaw)

func _end_move() -> void:
	if stone:
		_ending = true
		_end_stone()
		_ending = false
	poses.tug_length = 0.0
	tug_target = null
	tug_left = 0.0
	super()

func _tick_stone(dt: float) -> void:
	var v: Dictionary = kit.figurine
	stone_clock += dt
	if is_instance_valid(caught_by) or move_name != "Figurine":      # a grab breaks the stone
		_end_stone()
		return
	var air: bool = not is_grounded()
	if air:
		stone_air = true
		_drop_hit()
	elif stone_air:
		_drop_hit()      # the tick he touches the floor still counts: whoever is under him is hit before the shockwave
		_stone_land()
		_end_stone()
		return
	if stone_clock >= float(v.max) or (not air and stone_clock >= float(v.min) and not _stone_held()): _end_stone()

# A dropped statue hits whatever it comes down on. It does not depend on his speed at the moment
# of contact: a fighter's body can stop him a tick before the hit area reaches their hurt area
# (bodies taller than their hurt area), so the hit stays live while he rests on somebody, covers
# the whole distance he fell this tick, and reaches a little below his base. `struck` keeps it
# to one hit per opponent per drop. A statue made on the ground never gets here unless it falls.
func _drop_hit() -> void:
	var v: Dictionary = kit.figurine
	var feet := global_position
	var fell: float = maxf(0.0, _stone_y - feet.y) if _stone_y < 1.0e8 else 0.0
	_stone_y = feet.y
	if not (_stone_drop or velocity.y < -6.0 or fell > 0.1): return
	_stone_drop = true
	hit_capsule(feet + Vector3(0, -0.10, 0), feet + Vector3(0, 0.75 + fell, 0), float(v.radius), float(v.damage), float(v.push), float(v.lift), move_heading, true)

func _stone_land() -> void:      # the thud, and a small shockwave along the floor
	var v: Dictionary = kit.figurine
	var at := global_position
	hit_capsule(at + Vector3(-float(v.wave), 0.2, 0), at + Vector3(float(v.wave), 0.2, 0), 0.28, float(v.wave_damage), 3.2, 0.7, move_heading, true)
	fx.ring(at + Vector3.UP * 0.05, 0.3, float(v.wave) + 0.2, 0.30, STONE, true)
	fx.dust(at, 0.0, 8)
	SOUND.play(self, "fleety_stomp", -6.0)
	preload("res://scripts/ssb_presentation.gd").shake(self, 0.12, 0.2)
	landing_lag = maxf(landing_lag, 0.12)

func _dud() -> void:      # down + G while he has to wait: nothing happens, and the bar says why
	duds += 1
	_nag = 0.3
	SOUND.play(self, "quark_fizzle", -18.0)

# Stone takes half the damage and none of the knock.
func receive_hit(hit_damage: float, direction: Vector3, base_knockback: float) -> void:
	if stone and hit_damage > 0.0 and controls_enabled and stocks > 0 and not is_revival_protected() and not is_ledge_intangible():
		var source = hit_source
		hit_source = null
		collateral_hit = false
		counter_blocked_hit = false
		if preload("res://scripts/ssb_clank.gd").blocks(self, source): return
		last_damage_source = source
		damage_percent = MATH.apply_damage(damage_percent, hit_damage * float(kit.figurine.share))
		stone_hits += 1
		_flash = 1.0
		var at := global_position + Vector3(-signf(direction.x) * 0.25, 0.8, 0.35)
		fx.burst(at, 6, 0.5, 0.2, STONE, Vector3(-direction.x, 0.5, 0), 2.0)
		fx.ring(at, 0.15, 0.55, 0.16, STONE)
		SOUND.play(self, "steel", -8.0)
		state_changed.emit()
		return
	super(hit_damage, direction, base_knockback)

func apply_freeze(caster: Node3D) -> bool:      # a statue cannot be frozen or sung to sleep
	return false if stone else super(caster)

func apply_sleep(caster: Node3D, extra_hold := 0.0, anchor_owner = null) -> bool:
	return false if stone else super(caster, extra_hold, anchor_owner)

# A statue does not walk, jump or steer.
func read_controls(delta: float) -> Dictionary:
	var input: Dictionary = super(delta)
	if stone:
		input = input.duplicate()
		for k in ["left", "right", "up", "jump", "down"]: input[k] = false
	return input

func _tick_character_move(delta: float) -> void:
	super(delta)
	if move_name == "REACH" and move_clock < 0.30 and hitstun <= 0.0: velocity.x = move_heading * maxf(absf(velocity.x), float(kit.reach.carry))
	if not stone: return
	if ledge_grab: ledge_grab.cooldown = maxf(ledge_grab.cooldown, 0.15)      # a falling statue does not catch a ledge
	if is_grounded(): velocity.x = 0.0
	else: velocity = Vector3(0, -float(kit.figurine.drop), 0)

# ---------------- hooks ----------------
func _kit_reset() -> void:
	if stone:
		stone = false
		if poses: poses.still = false
		_dress_stone(false)
	stone_wait = 0.0
	stone_clock = 0.0
	tug_target = null
	tug_left = 0.0
	fired = false
	_plop_bounce = false
	_flash = 0.0
	if poses: poses.tug_length = 0.0

func _on_move_started() -> void:
	fired = false
	_plop_bounce = false
	match move_name:
		"REACH":      # it carries him forward
			velocity.x = move_heading * maxf(absf(velocity.x), float(kit.reach.carry))
			velocity.y = maxf(velocity.y, float(kit.reach.lift))
		"DOME":       # crown first, still rising
			velocity.y = maxf(velocity.y, float(kit.dome.lift))

func _on_struck(_target: Node, _damage: float) -> void:
	if move_name == "PLOP": _plop_bounce = true

func _kit_tick(dt: float) -> void:
	_flash = maxf(0.0, _flash - dt * 6.0)
	_nag = maxf(0.0, _nag - dt)
	if stone: _tick_stone(dt)
	else: stone_wait = maxf(0.0, stone_wait - dt)      # the wait only runs while he is flesh again
	if _plop_bounce and move_name == "PLOP":            # he bounces off whoever he sat on
		_end_move()
		attack_cooldown = 0.12
		velocity.y = float(kit.plop.bounce)
		fx.ring(global_position + Vector3(0, 0.1, 0.3), 0.2, 0.8, 0.2, TAN)
	_plop_bounce = false
	_tick_pull(dt)
	_stone_mat.set_shader_parameter("flash", _flash * 0.7)
	# the read-out over his head
	var live: bool = controls_enabled and stocks > 0 and visible
	_tag.visible = live and (stone or stone_wait > 0.0)
	if _tag.visible:
		var v: Dictionary = kit.figurine
		var share := clampf(1.0 - stone_clock / float(v.max), 0.0, 1.0) if stone else clampf(1.0 - stone_wait / float(v.wait), 0.0, 1.0)
		_tag.position = Vector3(0, 1.80, 0.6)
		_tag.scale = Vector3.ONE * (1.0 + 0.35 * sin(_nag * 40.0) * _nag / 0.3)
		_bar.scale.x = maxf(share, 0.001)
		_bar.position = Vector3(0.05 - 0.22 * (1.0 - share), 0, 0.002)
		var tint := Color(1, 1, 1) if stone else Color(1.0, 0.36, 0.30).lerp(STONE, share)
		(_bar.material_override as StandardMaterial3D).albedo_color = tint
		(_chip.material_override as StandardMaterial3D).albedo_color = STONE if stone else Color(0.45, 0.45, 0.50)

# ---------------- normals with their own shape ----------------
func _strike(d: Dictionary, hit: Array) -> void:
	match move_name:
		"FEELER FLICK":      # the lash itself: from his face out to the tips
			var root: Vector3 = poses.feeler_root(); var tip: Vector3 = poses.feeler_tip()
			root.z = 0.0; tip.z = 0.0
			tip.x = maxf((tip.x - global_position.x) * move_heading, float(d.offset[0]) + 0.1) * move_heading + global_position.x
			hit_capsule(root, tip, float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading)
		"TAIL SPIN":         # along the floor, as far behind him as in front
			var low := global_position + Vector3(0, 0.30, 0)
			hit_capsule(low - Vector3(float(d.radius), 0, 0), low + Vector3(float(d.radius), 0, 0), 0.38, float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading, true)
		"WHIRL":             # wing tip to wing tip
			var mid := bone_at("Spine2"); mid.z = 0.0
			hit_capsule(mid - Vector3(float(d.radius), 0, 0), mid + Vector3(float(d.radius), 0, 0), 0.34, float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading, true)
		_: super(d, hit)

func _show_strike(d: Dictionary, at: Vector3) -> void:
	match move_name:
		"FEELER FLICK":
			var tip: Vector3 = poses.feeler_tip()
			fx.burst(Vector3(tip.x, tip.y, 0.3), 4, 0.35, 0.14, GREEN, Vector3(move_heading, 0, 0), 1.4)
		"WING CLAP":
			var top := bone_at("Head") + Vector3(0, 0.78, 0.3)
			fx.burst(top, 8, 0.7, 0.2, TAN)
			fx.ring(top, 0.1, 0.6, 0.16, TAN)
		"TAIL SPIN":
			fx.ring(global_position + Vector3.UP * 0.05, 0.3, float(d.radius) + 0.15, 0.24, GREEN, true)
			fx.dust(global_position, 0.0, 4)
		"WHIRL":
			var mid := bone_at("Spine2")
			fx.ring(Vector3(mid.x, mid.y, 0.3), 0.3, float(d.radius) + 0.1, 0.2, TAN)
		"BIG HEAD", "BELLY SLIDE", "DOME", "PLOP": pass      # the body is the hit; the hit sparks say the rest
		_: super(d, at)

# ---------------- specials ----------------
func special(slot: String, _aim: Vector2) -> void:
	match slot:
		"neutral":
			begin_special("Ink Spit", float(kit.ink.duration))
			if is_grounded(): velocity.x = 0.0
			SOUND.play(self, "jelly", -13.0, 0.04)
		"side":
			begin_special("Tentacle Tug", float(kit.tug.duration))
			if is_grounded(): velocity.x = 0.0
			SOUND.play(self, "cane_swing", -11.0, float(kit.tug.from) - 0.05)
		"up":
			begin_special("Flap Flap Flap", float(kit.flap.duration))
			recovery_spent = true
			jumps_used = 2
		"down":
			if stone or stone_wait > 0.0: _dud()
			else: _begin_stone()
	fired = false

func _tick_special(_dt: float) -> void:
	match move_name:
		"Ink Spit":
			if is_grounded(): velocity.x = 0.0
			if not fired and move_clock >= float(kit.ink.fire_at):
				fired = true
				_spit()
		"Tentacle Tug": _tick_tug()
		"Flap Flap Flap":
			var v: Dictionary = kit.flap
			var beat := int(move_clock / float(v.beat))
			if beat != move_beat and beat < 3:      # each beat lifts him a step
				move_beat = beat
				velocity.y = float(v.rise)
				var under := global_position + Vector3(0, 0.25, 0.3)
				fx.dust(under + Vector3(-0.45, 0, 0), -1.0, 3)
				fx.dust(under + Vector3(0.45, 0, 0), 1.0, 3)
				SOUND.play(self, "wing_flap", -9.0)
		"Figurine":
			if is_grounded(): velocity.x = 0.0

func mouth() -> Vector3:
	var at: Vector3 = poses.feeler_root()
	return Vector3(at.x + facing * 0.05, at.y + 0.02, 0.0)

func _spit() -> void:
	var v: Dictionary = kit.ink
	var shot := INK.new()
	shot.source = self
	shot.direction = facing
	shot.color = Color(0.02, 0.02, 0.04)
	shot.speed = float(v.speed); shot.rise = float(v.up); shot.gravity = float(v.gravity)
	shot.damage = float(v.damage); shot.push = float(v.push); shot.lift = float(v.lift)
	shot.lifetime = float(v.lifetime)
	shot.drawing = _ink_blob()
	shot.on_hit = func(t): stain(t)
	get_parent().add_child(shot)
	var at := mouth() + Vector3(facing * 0.18, 0.05, 0)
	shot.global_position = at
	SOUND.play(self, "goo_shot", -10.0)

func _ink_blob() -> Node3D:
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(0.015, 0.015, 0.03)
	ink.roughness = 0.10
	ink.metallic = 0.3
	ink.metallic_specular = 1.0
	var ball := SphereMesh.new(); ball.radius = 0.17; ball.height = 0.34; ball.radial_segments = 14; ball.rings = 7
	var root := Node3D.new()
	for part in [[Vector3.ZERO, 1.0], [Vector3(-0.17, 0.02, 0), 0.55], [Vector3(-0.29, -0.01, 0), 0.32]]:
		var node := MeshInstance3D.new()
		node.mesh = ball
		node.material_override = ink
		node.position = part[0]
		node.scale = Vector3.ONE * float(part[1])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	return root

# Ink on an opponent: slowed and stained for a moment. A second blob only tops the time up.
func stain(target) -> void:
	if not is_instance_valid(target) or target == self or not is_inside_tree(): return
	for old in get_tree().get_nodes_in_group("goo_puddles"):
		if old.get("target") == target and old.source == self and not old.is_queued_for_deletion():
			old.refresh(float(kit.ink.slow_time))
			return
	var mark := STAIN.new()
	mark.name = "InkStain"
	mark.source = self
	mark.target = target
	mark.lifetime = float(kit.ink.slow_time)
	mark.slow = float(kit.ink.slow)
	get_parent().add_child(mark)

func stained(target) -> bool:
	for old in get_tree().get_nodes_in_group("goo_puddles"):
		if old.get("target") == target and old.source == self and not old.is_queued_for_deletion() and old.lifetime > 0.0: return true
	return false

# ---- Tentacle Tug: out, take hold of the first opponent they touch, and haul them in ----
func _tick_tug() -> void:
	var v: Dictionary = kit.tug
	facing = move_heading
	if is_grounded(): velocity.x = 0.0
	elif move_clock < float(v.to) + 0.1: velocity = Vector3(velocity.x * 0.85, maxf(velocity.y, -1.2), 0)      # he hangs in the air while they are out
	var from := Vector3(global_position.x + move_heading * 0.30, global_position.y + float(v.height), 0)
	if is_instance_valid(tug_target):      # the tentacles stay on them as they come in
		poses.tug_length = clampf(absf(tug_target.global_position.x - global_position.x) - 0.55, 0.30, float(v.reach))
		return
	var out := smoothstep(float(v.from) - 0.03, float(v.from) + 0.07, move_clock) * (1.0 - smoothstep(float(v.to), float(v.to) + 0.26, move_clock))
	var reach := lerpf(0.30, float(v.reach) - 0.50, out)
	poses.tug_length = reach
	if move_clock < float(v.from) or move_clock > float(v.to): return
	var tip := from + Vector3(move_heading * reach, 0, 0)
	if move_beat != 0:
		move_beat = 0
		fx.streak(from + Vector3(0, 0, 0.3), tip + Vector3(0, 0, 0.3), 0.05, 0.12, Color(GREEN, 0.5))
	# only the nearest opponent on the line is taken
	var best: Node3D; var best_gap := 1.0e9; var best_shape; var best_pair := []
	for target in get_tree().get_nodes_in_group("fighters"):
		if not can_hit(target): continue
		var side: float = (target.global_position.x - global_position.x) * move_heading
		if side <= 0.0: continue
		for shape in target.get_hurtbox_shapes():
			if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			var pair := Geometry3D.get_closest_points_between_segments(from, tip, shape.to_global(-half), shape.to_global(half))
			if pair[0].distance_to(pair[1]) > float(v.radius) + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
			if side < best_gap: best_gap = side; best = target; best_shape = shape; best_pair = pair
			break
	if best == null: return
	var before: float = best.damage_percent
	BODY.deliver_capsule(best, float(v.damage), Vector3(move_heading, float(v.lift), 0), float(v.push), best_shape, best_pair[1], best_pair[0], self)
	move_connected = true
	if best.damage_percent <= before: return      # blocked or shrugged off entirely: nothing to pull
	tug_target = best
	tug_left = float(v.pull_time)
	tug_pulled += 1
	move_clock = 0.34                              # the pose goes straight to the haul
	move_length = move_clock + float(v.pull_time) + float(v.after)
	attack_cooldown = move_length - move_clock
	fx.burst(best_pair[1] + Vector3(0, 0, 0.35), 5, 0.4, 0.16, GREEN)
	SOUND.play(self, "snapline", -12.0)

func _floor_under(who: Node3D, x: float) -> bool:
	var from := Vector3(x, who.global_position.y + 0.4, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.6, who.collision_mask)
	var skip: Array[RID] = []
	for f in get_tree().get_nodes_in_group("fighters"): skip.append(f.get_rid())
	ray.exclude = skip
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

# The pull: a short slide to just in front of him, off balance until they arrive. It is not a hold:
# nobody is carried, and a target standing on the stage is never dragged past its edge.
func _tick_pull(dt: float) -> void:
	if tug_left <= 0.0: return
	if move_name != "Tentacle Tug" or not is_instance_valid(tug_target) or not can_hit(tug_target) or (tug_target.tumble != null and tug_target.tumble.active):
		tug_left = 0.0
		return
	var v: Dictionary = kit.tug
	var goal: float = global_position.x + move_heading * float(v.keep)
	var gap: float = goal - tug_target.global_position.x
	if gap * move_heading > 0.0: gap = 0.0      # already nearer than that: never pushed away
	var speed := clampf(gap / maxf(tug_left, dt), -20.0, 20.0)
	if tug_target.is_grounded() and not _floor_under(tug_target, tug_target.global_position.x + speed * dt + signf(speed) * 0.2): speed = 0.0
	tug_target.velocity.x = speed
	tug_target.hitstun = maxf(tug_target.hitstun, tug_left + float(v.daze))
	tug_left -= dt
	if tug_left <= 0.0:
		tug_target.velocity.x = 0.0
