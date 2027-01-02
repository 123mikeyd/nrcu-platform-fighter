extends "res://scripts/fighter.gd"
## Shared body of every newcomer: model, code poses, hurtboxes and the data-driven normals.
## A fighter overrides _setup_poses(), special() and the _on_* hooks. Numbers live in moves.json.

const FX = preload("res://scripts/kit_fx.gd")
const SOUND = preload("res://scripts/fighter_sound.gd")
const INDEX = preload("res://newcomers/index.gd")
const SHOT = preload("res://newcomers/shot.gd")
const BODY = preload("res://scripts/body_hurtboxes.gd")
const H := "mixamorig_"
const RUN_ATTACK_SPEED := 6.0
const TURN_MEMORY := 0.20

var kit: Dictionary = {}
var accent := Color.WHITE
var accent2 := Color(1.0, 0.62, 0.20)
var model: Node3D
var skeleton: Skeleton3D
var poses
var fx
var move_name := ""
var move_clock := 0.0
var move_length := 0.0
var move_heading := 1.0
var move_connected := false
var move_beat := -1
var move_power := 1.0        # damage multiplier for the current move
var struck: Array = []
var chain_presses := 0
var chain_grace := 0.0
var chain_from := ""
var turn_from := 1.0
var turn_age := 9.0
var held_axis := 0.0
var crouch_held := false
var frame_clock := 0.0
var _counted := 0

func _init() -> void:
	kit = JSON.parse_string(FileAccess.get_file_as_string((get_script() as Script).resource_path.get_base_dir() + "/moves.json"))

# ---------------- for each fighter to fill in ----------------
func _setup_poses() -> void: pass
func special(_slot: String, _aim: Vector2) -> void: pass    # slot: neutral, side, up, down
func _tick_special(_dt: float) -> void: pass
func _on_move_started() -> void: pass
func _on_struck(_target: Node, _damage: float) -> void: pass
func _kit_reset() -> void: pass
func _kit_tick(_dt: float) -> void: pass

# ---------------- lifecycle ----------------
func _ready() -> void:
	super()
	var receivers := preload("res://newcomers/hurtboxes.gd").new()
	receivers.name = "BodyHurtboxes"
	add_child(receivers)
	fx = FX.of(self)

func _build_visuals() -> void:
	super()
	for child in _visual_root.get_children():
		_visual_root.remove_child(child)
		child.queue_free()
	var look: Dictionary = INDEX.costume(character_id, costume_id)   # empty for a fighter with no costumes
	model = load(look.get("model", INDEX.FIGHTERS[character_id].model)).instantiate()
	model.name = "NewcomerRig"
	_visual_root.add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if mat is BaseMaterial3D:
				mat = mat.duplicate()
				mat.cull_mode = BaseMaterial3D.CULL_BACK   # mirrored to turn left; see Quark
				if look.has("albedo") and mat.albedo_texture: mat.albedo_texture = load(look.albedo)
				mesh.set_surface_override_material(i, mat)
	model.rotation.y = PI * 0.5
	poses = preload("res://newcomers/rig_poses.gd").new()
	poses.setup(self)
	_setup_poses()

func ground_speed_multiplier() -> float:
	return super() * float(kit.get("speed", 1.0))

func _end_move() -> void:
	move_name = ""
	move_beat = -1
	move_power = 1.0
	struck.clear()

func _reset_kit() -> void:
	_end_move()
	chain_presses = 0
	chain_grace = 0.0
	turn_age = 9.0
	SOUND.stop_loop(self)
	_kit_reset()

func receive_hit(hit_damage: float, direction: Vector3, base_knockback: float) -> void:
	var before := damage_percent
	super(hit_damage, direction, base_knockback)
	if damage_percent > before:
		_end_move()
		chain_presses = 0
		chain_grace = 0.0
		SOUND.stop_loop(self)

func lose_stock() -> void:
	_reset_kit()
	super()

func reset_fighter(new_spawn: Vector3, reset_stocks := false) -> void:
	_reset_kit()
	if fx: fx.clear()
	super(new_spawn, reset_stocks)

func cancel_for_ledge() -> void:
	_end_move()
	chain_presses = 0
	chain_grace = 0.0
	charging = false
	charge_time = 0
	attack_cooldown = 0
	SOUND.stop_loop(self)

# ---------------- normals ----------------
func normal() -> Dictionary:
	return kit.normals.get(move_name, {})

func _chain_open() -> bool:
	return (normal().has("next") or chain_grace > 0.0) and hitstun <= 0 and controls_enabled

func _short_eligible(action: String) -> bool:
	if action == "attack" and _chain_open() and freeze_remaining <= 0 and sleep_remaining <= 0 and not magic_locked(): return true
	return super(action)

# Count string presses as they arrive; hitlag would merge quick taps into one.
func _unhandled_input(event: InputEvent) -> void:
	if _short_action(event) == "attack" and event.is_pressed() and not event.is_echo() and not _short_down.has("attack") and normal().has("next") and _chain_open():
		var raw := _read_raw_controls(0)
		if not raw.up and not raw.down:
			chain_presses = mini(chain_presses + 1, 2)
			_counted += 1
	super(event)

func _busy() -> bool:
	return not controls_enabled or stocks <= 0 or hitstun > 0 or freeze_remaining > 0 or sleep_remaining > 0 or magic_locked() or landing_lag > 0 or charging or (tumble != null and tumble.active)

func basic_attack(aim: Vector2, air: bool) -> void:
	if _chain_open() and not air:
		if absf(aim.y) <= 0.1:
			if move_name == "" and chain_grace > 0.0: _begin_normal(chain_from)
			elif _counted > 0: _counted -= 1
			else: chain_presses = mini(chain_presses + 1, 2)
			return
		if move_name != "": return
	if _busy() or attack_cooldown > 0 or move_name != "": return
	if revival and not revival.permit_attack(): return
	cancel_presentation_taunt("attack")
	var slot := "jab"
	if air:
		if aim.y > 0.1: slot = "dair"
		elif aim.y < -0.1: slot = "uair"
		elif absf(aim.x) > 0.1:
			var turned: bool = turn_age < TURN_MEMORY and turn_from * aim.x < 0
			slot = "bair" if turned else "fair"
			facing = turn_from if turned else signf(aim.x)
		else: slot = "nair"
	elif aim.y > 0.1: slot = "down"
	elif aim.y < -0.1: slot = "up"
	elif absf(aim.x) > 0.1:
		facing = signf(aim.x)
		slot = "run" if velocity.x * facing > RUN_ATTACK_SPEED else "side"
	chain_presses = 0
	_begin_normal(kit.slots[slot])

func _begin_normal(label: String) -> void:
	move_name = label
	last_move = label
	move_clock = 0.0
	move_connected = false
	move_beat = -1
	move_power = 1.0
	struck.clear()
	chain_grace = 0.0
	_counted = 0
	move_heading = facing
	var d := normal()
	move_length = float(d.duration)
	attack_cooldown = move_length
	if d.has("dash"):
		velocity.x = move_heading * float(d.dash)
		fx.dust(global_position - Vector3(move_heading * 0.25, 0, 0), -move_heading)
	elif not d.get("air", false): velocity.x = 0.0
	var cue: Array = d.get("sound", ["swing_light", -12])
	SOUND.play(self, cue[0], float(cue[1]), maxf(0.0, float(d.hits[0][0]) - 0.07))
	_on_move_started()

# Planted in a ground normal, the stick aims; it does not walk or turn.
func read_controls(delta: float) -> Dictionary:
	var input: Dictionary = super(delta)
	crouch_held = input.down
	if move_name != "" and not normal().is_empty() and not normal().get("air", false):
		input = input.duplicate()
		input.left = false
		input.right = false
	return input

# The mid-air jump animation starts with the cushion effect. Looks only: scripts/tumble_turn.gd.
func _fire_air_cushion() -> void:
	super()
	if poses: poses.aerial.second_jump()

func try_jump() -> bool:
	if move_name != "": return false
	return super()

func _floor_ahead(side: float) -> bool:
	var from := global_position + Vector3(side * 0.5, 0.35, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.85, collision_mask)
	ray.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _drive_normal() -> void:
	var d := normal()
	if d.is_empty() or hitstun > 0: return
	if d.has("dash"): velocity.x = move_heading * float(d.dash) * (1.0 - smoothstep(0.22, 0.42, move_clock))
	elif not d.get("air", false):
		var step: Array = d.get("step", [0, 0, 0])
		velocity.x = move_heading * float(step[2]) if move_clock >= float(step[0]) and move_clock < float(step[1]) and _floor_ahead(move_heading) else 0.0
	elif d.has("dive"):
		if move_clock < 0.12: velocity.y = maxf(velocity.y, 1.2)
		else: velocity = Vector3(velocity.x * 0.9, -float(d.dive), 0)

func _tick_normal(dt: float) -> void:
	var d := normal()
	move_clock += dt
	var air: bool = d.get("air", false)
	if air and is_grounded() and velocity.y <= 0.0:
		if d.has("dive") and move_clock > 0.12:
			fx.ring(global_position + Vector3.UP * 0.05, 0.25, 1.15, 0.30, accent, true)
			fx.dust(global_position, 0.0, 6)
			_strike(d, d.hits[0])
		landing_lag = maxf(landing_lag, float(d.land))
		attack_cooldown = 0.0
		_end_move()
		return
	if not air and not is_grounded() and not d.has("dash"):
		attack_cooldown = 0.0
		_end_move()
		return
	facing = move_heading
	if d.has("next") and chain_presses > 0 and move_clock >= float(d.next_at):
		chain_presses -= 1
		_begin_normal(d.next)
		return
	if move_clock >= move_length:
		if d.has("next"):
			chain_grace = 0.10
			chain_from = d.next
		_end_move()

func bone_at(bone: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(H + bone)).origin

func _strike_point(d: Dictionary) -> Vector3:
	var way := -move_heading if d.get("back", false) else move_heading
	var joint := bone_at(str(d.limb))
	return Vector3(joint.x + way * float(d.offset[0]), joint.y + float(d.offset[1]), 0.0)

func _check_strike() -> void:
	var d := normal()
	if d.is_empty(): return
	var point := _strike_point(d)
	for i in d.hits.size():
		var hit: Array = d.hits[i]
		if move_clock < float(hit[0]) or move_clock > float(hit[1]): continue
		if i != move_beat:
			move_beat = i
			struck.clear()
			_show_strike(d, point)
		_strike(d, hit)
	var first := float(d.hits[0][0]); var last := float(d.hits[-1][1])
	if d.get("trail", false) and move_clock >= first - 0.035 and move_clock <= last + 0.02:
		var way := (point - (global_position + Vector3.UP * 0.9)).normalized()
		fx.ribbon_point(point - way * float(d.radius) * 0.5 + Vector3(0, 0, 0.3), point + way * float(d.radius) * 0.7 + Vector3(0, 0, 0.3), accent, 0.10)

func _show_strike(d: Dictionary, at: Vector3) -> void:
	var r := float(d.radius)
	fx.ring(at + Vector3(0, 0, 0.30), r * 0.45, r, 0.18, accent)

func _strike(d: Dictionary, hit: Array) -> void:
	var way := -move_heading if d.get("back", false) else move_heading
	var point := _strike_point(d)
	var from := Vector3(point.x, minf(point.y, global_position.y + float(d.get("column", 99.0))), 0.0)
	hit_capsule(from, point, float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), way, d.get("around", false))

# One sweep against every opponent's visible capsules. Each target is hit once per `struck` list.
func hit_capsule(from: Vector3, to: Vector3, radius: float, damage: float, push: float, lift: float, way: float, around := false) -> int:
	var landed := 0
	for target in get_tree().get_nodes_in_group("fighters"):
		if target in struck or not can_hit(target): continue
		var side: float = target.global_position.x - global_position.x
		if not around and side * way <= 0: continue
		for shape in target.get_hurtbox_shapes():
			if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			var pair := Geometry3D.get_closest_points_between_segments(from, to, shape.to_global(-half), shape.to_global(half))
			if pair[0].distance_to(pair[1]) > radius + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
			struck.append(target)
			move_connected = true
			landed += 1
			var toward := (signf(side) if absf(side) > 0.05 else move_heading) if around else way
			var before: float = target.damage_percent
			BODY.deliver_capsule(target, damage, Vector3(toward, lift, 0), push, shape, pair[1], pair[0], self)
			fx.burst(pair[0].lerp(pair[1], 0.5) + Vector3(0, 0, 0.4), 7, 0.55, 0.20, accent2)
			if target.damage_percent > before: _on_struck(target, damage)
			break
	return landed

# ---------------- specials ----------------
func start_special(aim: Vector2) -> void:
	if _busy() or attack_cooldown > 0 or move_name != "": return
	if revival and not revival.permit_attack(): return
	cancel_presentation_taunt("special")
	chain_grace = 0.0
	if aim.y < -0.1:
		if recovery_spent: return
		if absf(aim.x) > 0.1: facing = signf(aim.x)
		special("up", aim)
	elif aim.y > 0.1: special("down", aim)
	elif absf(aim.x) > 0.1:
		facing = signf(aim.x)
		special("side", aim)
	else: special("neutral", aim)

func begin_special(label: String, duration: float) -> void:
	move_name = label
	last_move = label
	move_clock = 0.0
	move_length = duration
	move_heading = facing
	move_connected = false
	move_beat = -1
	move_power = 1.0
	struck.clear()
	attack_cooldown = duration
	_on_move_started()

func shoot(at: Vector3, values: Dictionary, drawing: Node3D = null) -> Node3D:
	var shot := SHOT.new()
	shot.source = self
	shot.direction = facing
	shot.color = accent
	shot.speed = float(values.speed)
	shot.damage = float(values.damage)
	shot.push = float(values.push)
	shot.lifetime = float(values.lifetime)
	shot.drawing = drawing
	get_parent().add_child(shot)
	shot.global_position = Vector3(at.x, at.y, 0)
	return shot

func release_special() -> void:
	pass

# ---------------- each tick ----------------
func _physics_process(dt: float) -> void:
	var held := counter_hitstop > 0
	_note_turn(dt)
	if not held: _drive_normal()
	super(dt)
	if ledge_grab and ledge_grab.active():
		ledge_grab.pose()
		if poses.skirt: poses.skirt.solve(dt)
		return
	if held: return
	frame_clock += dt
	chain_grace = maxf(0.0, chain_grace - dt)
	_kit_tick(dt)
	if move_name != "" and (hitstun > 0.0 or not controls_enabled): _end_move()
	if not normal().is_empty(): _tick_normal(dt)
	elif move_name != "":
		move_clock += dt
		_tick_special(dt)
		if move_name != "" and move_clock >= move_length: _end_move()
	_visual_root.scale.x = facing
	poses.apply(dt, move_name, move_clock)
	preload("res://scripts/posed_taunt.gd").apply(self)
	if ledge_grab and move_name == "": ledge_grab.fade()
	_check_strike()

func _note_turn(dt: float) -> void:
	turn_age += dt
	var axis := 0.0
	if control_type == "human":
		var raw: Dictionary = _read_raw_controls(0)
		axis = float(int(raw.right or _pending_short.has("right")) - int(raw.left or _pending_short.has("left")))
	if axis != held_axis:
		held_axis = axis
		if axis != 0.0:
			turn_from = facing
			turn_age = 0.0
