extends "res://newcomers/kit_fighter.gd"
## Glitchwave is out of step with himself. His Echo, an afterimage, does everything he did
## 1.2 seconds ago. Whenever the Echo stands apart from him it lights up and its strikes are
## real (half damage), and Rewind puts him back where it stands. Being hit breaks the Echo.

const MAGENTA := Color(1.0, 0.25, 0.85)
const CYAN := Color(0.25, 0.95, 1.0)
var echo: Node3D
var fired := false
var skip_spent := false          # one Frame Skip per airtime
var warp_aim := 0.0
var move_serial := 0
var passing: Array = []          # fighters he is skipping through
var cloak_flash := 0.0
var _cloak: ShaderMaterial       # the lit squares on his cloak

func _init() -> void:
	super()
	accent = MAGENTA
	accent2 = CYAN

func _setup_poses() -> void:
	var P = preload("res://newcomers/glitchwave/poses.gd")
	poses = preload("res://newcomers/glitchwave/rig.gd").new()
	poses.setup(self)
	poses.stand = P.STAND.duplicate()
	poses.rise.merge(P.RISE, true)
	poses.fall.merge(P.FALL, true)
	poses.hurt.merge(P.HURT, true)
	poses.crouch.merge(P.CROUCH, true)
	poses.land.merge(P.LAND, true)
	poses.moves = P.moves()
	poses.low_moves = ["Z-FIGHT", "Rewind", "Desync"]
	poses.body_feet = {"INFINITE LOOP": true}
	poses.guard_run = P.RUN_GUARD
	poses.gait.jog = 9.1
	poses.gait.sprint = 11.8

func _ready() -> void:
	super()
	_cloak = ShaderMaterial.new()
	_cloak.shader = preload("res://newcomers/glitchwave/cloak_glitch.gdshader")
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if mat is BaseMaterial3D and mat.albedo_texture:
				_cloak.set_shader_parameter("tex", mat.albedo_texture)
				mat.next_pass = _cloak
	echo = preload("res://newcomers/glitchwave/echo.gd").new()
	add_child(echo)
	echo.setup(self)

# ---------------- the Echo ----------------
func echo_lit() -> bool:
	return echo != null and echo.lit

func hit_capsule(from: Vector3, to: Vector3, radius: float, damage: float, push: float, lift: float, way: float, around := false) -> int:
	if echo: echo.hits.append({"from": from, "to": to, "radius": radius, "damage": damage, "push": push, "lift": lift, "way": way, "around": around, "key": move_serial * 16 + maxi(move_beat, 0)})
	return super(from, to, radius, damage, push, lift, way, around)

# The Echo's copy of a strike he threw: same place, same reach, part of the damage.
func echo_strike(h: Dictionary, origin: Vector3) -> void:
	if h.key != echo.key:
		echo.key = h.key
		echo.struck.clear()
		fx.ring((h.to as Vector3) + Vector3(0, 0, 0.30), float(h.radius) * 0.4, float(h.radius), 0.18, CYAN)
	var share := float(kit.echo.share)
	for target in get_tree().get_nodes_in_group("fighters"):
		if target in echo.struck or not can_hit(target): continue
		var side: float = target.global_position.x - origin.x
		if not h.around and side * float(h.way) <= 0: continue
		for shape in target.get_hurtbox_shapes():
			if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			var pair := Geometry3D.get_closest_points_between_segments(h.from, h.to, shape.to_global(-half), shape.to_global(half))
			if pair[0].distance_to(pair[1]) > float(h.radius) + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
			echo.struck.append(target)
			var toward: float = (signf(side) if absf(side) > 0.05 else float(h.way)) if h.around else float(h.way)
			BODY.deliver_capsule(target, float(h.damage) * share, Vector3(toward, h.lift, 0), float(h.push) * 0.75, shape, pair[1], pair[0], self)
			fx.burst(pair[0].lerp(pair[1], 0.5) + Vector3(0, 0, 0.4), 7, 0.55, 0.20, CYAN)
			break

func echo_throw(s: Dictionary) -> void:
	var v: Dictionary = kit.glitch_knife.duplicate()
	v.damage = float(v.damage) * float(kit.echo.share)
	var was := facing
	facing = s.way
	shoot(s.at, v, _blade(CYAN, s.way)).color = CYAN
	facing = was

func _break_echo() -> void:
	if echo.visible: fx.burst(echo.where() + Vector3(0, 0.95, 0.3), 10, 0.9, 0.26, CYAN)
	echo.clear()

func receive_hit(hit_damage: float, direction: Vector3, base_knockback: float) -> void:
	var before := damage_percent
	super(hit_damage, direction, base_knockback)
	if damage_percent > before and echo: _break_echo()

# ---------------- hooks ----------------
func _on_move_started() -> void:
	move_serial += 1
	fired = false

func _end_move() -> void:
	super()
	if _visual_root: _visual_root.visible = true

func _kit_reset() -> void:
	skip_spent = false
	cloak_flash = 0.0
	_stop_passing(true)
	if poses: poses.knife_gone = 0.0
	if echo: echo.clear()

func _kit_tick(dt: float) -> void:
	if is_grounded(): skip_spent = false
	poses.knife_gone = maxf(0.0, poses.knife_gone - dt)
	cloak_flash = maxf(0.0, cloak_flash - dt * 2.2)
	if _cloak: _cloak.set_shader_parameter("power", clampf((0.85 if echo_lit() else 0.16 + 0.10 * sin(frame_clock * 2.4)) + cloak_flash, 0.0, 1.6))
	_visual_root.visible = not _unseen()
	_stop_passing(false)

# Between two pictures of him there is nothing to see.
func _unseen() -> bool:
	match move_name:
		"Frame Skip": return _travelling(kit.frame_skip)
		"Cape Warp": return _travelling(kit.cape_warp)
	var skip: Array = normal().get("skip", [])
	return not skip.is_empty() and move_clock >= float(skip[0]) and move_clock < float(skip[1]) and int(round(move_clock * 60.0)) % 2 == 0

func _travelling(v: Dictionary) -> bool:
	return move_clock >= float(v.start) and move_clock < float(v.start) + float(v.travel)

func _show_strike(d: Dictionary, at: Vector3) -> void:
	match move_name:
		"Z-FIGHT":      # along the floor, not through it
			var y := global_position.y + 0.06
			for i in 2: fx.streak(Vector3(at.x - move_heading * 0.75, y + 0.05 * i, 0.3), Vector3(at.x + move_heading * 0.42, y + 0.05 * i, 0.3), 0.07, 0.20, CYAN if i else MAGENTA)
			fx.dust(Vector3(at.x, global_position.y, 0), move_heading, 4)
		"SCANLINE":
			fx.streak(Vector3(at.x - move_heading * 1.0, at.y, 0.3), Vector3(at.x + move_heading * 0.45, at.y, 0.3), 0.06, 0.22, MAGENTA)
			fx.streak(Vector3(at.x - move_heading * 0.8, at.y + 0.05, 0.3), Vector3(at.x + move_heading * 0.38, at.y + 0.05, 0.3), 0.025, 0.26, CYAN)
		"LAG SPIKE":
			super(d, at)
			_slices(global_position - Vector3(move_heading * 0.55, 0, 0), global_position, 4)
		_: super(d, at)

# Strips of him left hanging in the air along the way.
func _slices(from: Vector3, to: Vector3, count: int) -> void:
	for i in count:
		var k := (i + 0.5) / count
		var roll := fposmod(sin(frame_clock * 91.7 + i * 12.9) * 43758.5, 1.0)
		var at := from.lerp(to, k) + Vector3(0.3 * (roll - 0.5), 0.25 + 1.45 * fposmod(roll * 7.0 + k, 1.0), 0.3)
		var half := 0.12 + 0.22 * roll
		fx.streak(at - Vector3(half, 0, 0), at + Vector3(half, 0, 0), 0.05 + 0.08 * fposmod(roll * 3.0, 1.0), 0.18 + 0.05 * i, MAGENTA if roll > 0.5 else CYAN)

# ---------------- specials ----------------
func special(slot: String, aim: Vector2) -> void:
	match slot:
		"neutral":
			begin_special("Glitch Knife", float(kit.glitch_knife.duration))
			if is_grounded(): velocity.x = 0.0
			SOUND.play(self, "swing_light", -11.0, 0.08)
		"side":
			if skip_spent and not is_grounded(): return
			skip_spent = true
			begin_special("Frame Skip", float(kit.frame_skip.duration))
			SOUND.play(self, "shadow_dash", -10.0)
		"up":
			begin_special("Cape Warp", float(kit.cape_warp.duration))
			recovery_spent = true
			jumps_used = 2
			warp_aim = clampf(aim.x, -1.0, 1.0)
			SOUND.play(self, "dream_teleport", -9.0)
		"down":
			if echo_lit():
				begin_special("Rewind", float(kit.rewind.duration))
				SOUND.play(self, "quark_collapse", -9.0)
			else:
				begin_special("Desync", float(kit.rewind.fizz_duration))
				SOUND.play(self, "quark_fizzle", -10.0)
			if is_grounded(): velocity.x = 0.0

# Speeds are set before the engine moves him, so a skip covers the same ground every time.
func _physics_process(dt: float) -> void:
	_drive_special()
	super(dt)
	if accepted_taunt and accepted_taunt.active and accepted_taunt.get("posed"): poses.knife_on_arm()
	if echo: echo.tick(controls_enabled and stocks > 0)

func _drive_special() -> void:
	if counter_hitstop > 0 or hitstun > 0: return
	match move_name:
		"Frame Skip":
			var v: Dictionary = kit.frame_skip
			if _travelling(v):
				velocity = Vector3(move_heading * float(v.speed), 0.0, 0.0)
				for other in get_tree().get_nodes_in_group("fighters"):
					if other != self and other is CharacterBody3D and not other in passing:
						passing.append(other)
						add_collision_exception_with(other); other.add_collision_exception_with(self)
			elif move_clock >= float(v.start) + float(v.travel): velocity.x = move_toward(velocity.x, 0.0, 6.0)
			else: velocity = Vector3(0.0, maxf(velocity.y, 0.0), 0.0)
		"Cape Warp":
			var v: Dictionary = kit.cape_warp
			if _travelling(v): velocity = Vector3(warp_aim * float(v.drift), float(v.rise), 0.0)
			elif move_clock < float(v.start): velocity = Vector3(0.0, maxf(velocity.y, 0.0), 0.0)
		"Rewind", "Desync":
			if not fired and not is_grounded(): velocity = Vector3(velocity.x * 0.8, maxf(velocity.y, -1.0), 0.0)

# Bodies stay passable until he is clear of them, then are solid again.
func _stop_passing(now: bool) -> void:
	if passing.is_empty() or (not now and move_name == "Frame Skip" and move_clock < float(kit.frame_skip.start) + float(kit.frame_skip.travel)): return
	for i in range(passing.size() - 1, -1, -1):
		var other = passing[i]
		if not now and is_instance_valid(other) and _sunk_into(other): continue
		if is_instance_valid(other):
			remove_collision_exception_with(other); other.remove_collision_exception_with(self)
		passing.remove_at(i)

func _tick_special(_dt: float) -> void:
	match move_name:
		"Glitch Knife":
			if is_grounded(): velocity.x = 0.0
			if not fired and move_clock >= float(kit.glitch_knife.fire_at):
				fired = true
				var at := Vector3(bone_at("RightHand").x + facing * 0.30, global_position.y + float(kit.glitch_knife.height), 0)
				shoot(at, kit.glitch_knife, _blade(MAGENTA, facing))
				poses.knife_gone = float(kit.glitch_knife.back_in)
				echo.shots.append({"at": at, "way": facing})
				fx.ring(at + Vector3(0, 0, 0.3), 0.10, 0.36, 0.16, MAGENTA)
				SOUND.play(self, "quark_blade", -11.0)
		"Frame Skip":
			var v: Dictionary = kit.frame_skip
			facing = move_heading
			if _travelling(v):
				if not fired:
					fired = true
					cloak_flash = 1.0
					fx.ring(global_position + Vector3(0, 0.9, 0.3), 0.2, 0.8, 0.2, MAGENTA)
				# Everything between this picture of him and the next is cut.
				var from := global_position + Vector3(0, 0.95, 0)
				hit_capsule(from, from + Vector3(move_heading * (float(v.speed) / 60.0 + 0.55), 0, 0), float(v.radius), float(v.damage), float(v.push), float(v.lift), move_heading)
				_slices(global_position - Vector3(move_heading * 0.5, 0, 0), global_position, 2)
			elif fired and move_beat < 0:
				move_beat = 0
				cloak_flash = 0.7
				fx.ring(global_position + Vector3(0, 0.9, 0.3), 0.7, 0.2, 0.2, CYAN)
				fx.dust(global_position, -move_heading)
		"Cape Warp":
			var v: Dictionary = kit.cape_warp
			if _travelling(v):
				if not fired:
					fired = true
					cloak_flash = 1.0
					fx.ring(global_position + Vector3(0, 0.9, 0.3), 0.9, 0.15, 0.22, MAGENTA)
				_slices(global_position - Vector3(0, 0.5, 0), global_position, 2)
			elif fired and move_beat < 0:
				move_beat = 0
				velocity.y = minf(velocity.y, 3.0)
				cloak_flash = 0.9
				# The cloak snaps open where he arrives.
				var heart := global_position + Vector3(0, 0.95, 0)
				hit_capsule(heart - Vector3(0, 0.35, 0), heart + Vector3(0, 0.35, 0), float(v.radius), float(v.damage), float(v.push), 1.2, move_heading, true)
				fx.ring(heart + Vector3(0, 0, 0.3), 0.2, float(v.radius), 0.24, MAGENTA)
				fx.burst(heart + Vector3(0, 0, 0.3), 8, float(v.radius), 0.24, CYAN)
		"Rewind":
			var v: Dictionary = kit.rewind
			if not fired and move_clock >= float(v.jump_at):
				fired = true
				var left := global_position
				if echo.ready_now(): global_position = echo.where()
				velocity = Vector3.ZERO
				echo.clear()
				cloak_flash = 1.2
				_slices(left, left, 4)
				fx.ring(left + Vector3(0, 0.9, 0.3), 0.8, 0.1, 0.24, CYAN)
				var heart := global_position + Vector3(0, 0.85, 0)
				hit_capsule(heart - Vector3(0, 0.3, 0), heart + Vector3(0, 0.3, 0), float(v.radius), float(v.damage), float(v.push), 0.7, move_heading, true)
				for i in 2: fx.ring(heart + Vector3(0, 0, 0.3), 0.15, float(v.radius) * (1.0 - 0.25 * i), 0.26 + 0.05 * i, MAGENTA if i else CYAN, false, 0.04 * i)
				SOUND.play(self, "quark_ring", -9.0)
			if is_grounded(): velocity.x = 0.0
		"Desync":
			var v: Dictionary = kit.rewind
			if is_grounded(): velocity.x = 0.0
			if not fired and move_clock >= float(v.fizz_at):
				fired = true
				cloak_flash = 0.6
				var heart := global_position + Vector3(0, 0.85, 0)
				hit_capsule(heart - Vector3(0, 0.3, 0), heart + Vector3(0, 0.3, 0), float(v.fizz_radius), float(v.fizz_damage), float(v.fizz_push), 0.5, move_heading, true)
				fx.ring(heart + Vector3(0, 0, 0.3), 0.15, float(v.fizz_radius), 0.20, MAGENTA)

# The thrown knife: the blade from his hand, point first.
func _blade(color: Color, way: float) -> Node3D:
	var root := Node3D.new()
	for part in [[color, Vector3(0.07, 0.46, 0.02), 0.0], [Color(1, 1, 1, 0.9), Vector3(0.022, 0.38, 0.024), 0.0], [Color(CYAN if color == MAGENTA else MAGENTA, 0.7), Vector3(0.06, 0.40, 0.014), 0.03]]:
		var node := MeshInstance3D.new()
		var shape := PrismMesh.new(); shape.size = part[1]
		node.mesh = shape
		node.material_override = FX.material(part[0], false)
		node.rotation.z = -way * PI * 0.5
		node.position = Vector3(0, part[2], 0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	return root
