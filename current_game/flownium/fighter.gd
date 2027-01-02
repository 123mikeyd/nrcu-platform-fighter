extends "res://scripts/fighter.gd"
## Flownium. One man, one suit in three stages that he earns and loses during a match (SUIT UP).
##   stage 1 Jacket + Gauntlet -> stage 2 Twin Gauntlets -> stage 3 Armoured Suit
## down+G calls the next stage's pieces (he can be hit out of it before the lock point). Damage taken in a
## stage wears its plating; at zero the pieces burst off and he drops one stage. Every stock starts in stage 1.
## Numbers: flownium/kit.json. Poses: flownium/motion.gd. Anything that depends on a mesh: flownium/bodies/.
const FX = preload("res://scripts/kit_fx.gd")
const SOUND = preload("res://scripts/fighter_sound.gd")
const BODY = preload("res://scripts/body_hurtboxes.gd")
const MATH = preload("res://scripts/combat_math.gd")
const SHOT = preload("res://newcomers/shot.gd")
const RUN_ATTACK_SPEED := 6.0
const TURN_MEMORY := 0.20
const FLAME := Color(1.0, 0.62, 0.22)

var kit: Dictionary = {}
var bodies := {}               # stage -> body file
var body: Dictionary = {}      # the one he is wearing
var stage := 1
var plating := 0.0
var rearm := 0.0               # seconds until he can call the pieces again after they were blown off
var suit_locked := false       # this Suit Up has passed its lock point
var model: Node3D
var sk: Skeleton3D
var skeleton: Skeleton3D
var skins := {}                # stage -> MeshInstance3D on the one shared skeleton
var poses
var fx
var suit
var accent := Color.WHITE
var accent2 := Color(1.0, 0.62, 0.20)
var move_name := ""
var move_clock := 0.0
var move_length := 0.0
var move_heading := 1.0
var move_connected := false
var move_beat := -1
var move_power := 1.0
var struck: Array = []
var chain_presses := 0
var chain_grace := 0.0
var chain_from := ""
var turn_from := 1.0
var turn_age := 9.0
var held_axis := 0.0
var crouch_held := false
var jump_held := false
var frame_clock := 0.0
var _counted := 0
var hurt_side := 1.0           # 1 = the hit came from in front
var air_side_spent := false    # the forward special is once per airtime
var air_beam_spent := false
var lift_air := false          # rose on the up special and has not landed: the suit's heavy fall waits
var hover_left := 0.0
var hovering := false
var hover_done := false
var charge_shown := 0.0
var fired_power := 0.0
var beam_tick := -1
var dj_clock := 9.0            # time since the mid-air jump
var was_grounded := true
var land_clock := 9.0
var armour_flash := 0.0
var ledge_base: Array = []     # the ledge grab's body measures at scale 1

func _init() -> void:
	kit = JSON.parse_string(FileAccess.get_file_as_string("res://flownium/kit.json"))
	for n in [1, 2, 3]: bodies[n] = JSON.parse_string(FileAccess.get_file_as_string("res://flownium/bodies/stage_%d.json" % n))
	body = bodies[1]

func roster_title() -> String: return "FLOWNIUM"
func body_scale() -> float: return float(body.scale)
func rules() -> Dictionary: return kit.rules
func tier() -> Dictionary: return kit.stages[str(stage)]

# ---------------- lifecycle ----------------
func _ready() -> void:
	fighter_name = roster_title()
	super()
	var receivers := preload("res://flownium/hurtboxes.gd").new()
	receivers.name = "BodyHurtboxes"
	add_child(receivers)
	fx = FX.of(self)
	SOUND.of(self)
	suit = preload("res://flownium/suit.gd").new()
	suit.name = "Suit"
	add_child(suit)
	get_node("PlayerLabel").position.y = 3.15
	if ledge_grab: ledge_base = [ledge_grab.shoulder_height, ledge_grab.arm_reach, ledge_grab.ankle_height]
	set_stage(1, false)

func _build_visuals() -> void:
	super()
	for child in _visual_root.get_children():
		_visual_root.remove_child(child)
		child.queue_free()
	# One skeleton, three skins. The bodies share bone names, order and rests, so each mesh is moved onto
	# the first body's skeleton and only one of them is shown.
	model = load(bodies[2].scene).instantiate()
	model.name = "FlowniumRig"
	_visual_root.add_child(model)
	sk = model.find_children("*", "Skeleton3D", true, false)[0]
	skeleton = sk
	for n in [1, 2, 3]:
		var source: Node3D = model if n == 2 else load(bodies[n].scene).instantiate()
		var mesh: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
		if n != 2:
			mesh.owner = null
			mesh.get_parent().remove_child(mesh)
			sk.add_child(mesh)
			mesh.skeleton = NodePath("..")
			source.free()
		mesh.name = "Stage%d" % n
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if mat is BaseMaterial3D:
				mat = mat.duplicate()
				mat.cull_mode = BaseMaterial3D.CULL_BACK   # he turns left by mirroring
				preload("res://scripts/legacy_palettes.gd").dye(mat, "flownium_s%d" % n, costume_id)
				mesh.set_surface_override_material(i, mat)
		skins[n] = mesh
	poses = preload("res://flownium/motion.gd").new()
	poses.setup(self, model, sk)

## The one place a stage changes.
func set_stage(next: int, announce := true) -> void:
	var was := stage
	stage = clampi(next, 1, 3)
	body = bodies[stage]
	plating = float(rules().plating) if stage > 1 else 0.0
	var colors = preload("res://scripts/legacy_palettes.gd").SUIT.get(costume_id, [Color(str(body.color)), Color(str(body.glow))])
	accent = colors[0]; accent2 = colors[1]
	for n in skins: skins[n].visible = n == stage
	var receivers = get_node_or_null("BodyHurtboxes")
	if receivers: receivers.fit(body.hurtboxes)
	if suit: suit.refresh()
	if ledge_grab and not ledge_base.is_empty():      # he hangs by this body's arms
		var k := body_scale()
		ledge_grab.shoulder_height = float(ledge_base[0]) * k
		ledge_grab.arm_reach = float(ledge_base[1]) * k
		ledge_grab.ankle_height = float(ledge_base[2]) * k
		ledge_grab.hang_drop = ledge_grab.shoulder_height + sqrt(maxf(0.01, pow(ledge_grab.arm_reach * 0.96, 2) - pow(float(ledge_grab.body.out) - ledge_grab.GRIP.x, 2))) - ledge_grab.GRIP.y
	if announce and was != stage:
		var mid := global_position + Vector3(0, 1.0, 0.3)
		fx.ring(mid, 0.3, 1.25, 0.26, accent)
		fx.flash(mid, 0.45, 0.08, accent2)
	state_changed.emit()

func ground_speed_multiplier() -> float:
	return super() * float(tier().speed)

func try_jump() -> bool:
	if move_name != "": return false
	var before := jumps_used
	if not super(): return false
	if jumps_used > before:
		velocity.y *= float(tier().jump)
		if jumps_used >= 2:
			dj_clock = 0.0
			_fire_air_cushion()
	return true

# The mid-air jump is a blast from whatever he is wearing: gauntlet, both gauntlets, boots.
func _fire_air_cushion() -> void:
	var at := global_position + Vector3(0, 0.25, 0.2)
	fx.ring(at, 0.15, 0.7, 0.22, FLAME)
	fx.burst(at, 7, 0.9, 0.22, FLAME, Vector3.DOWN, 1.2)
	fx.streak(at + Vector3(0, 0.5, 0), at + Vector3(0, -0.7, 0), 0.16, 0.16, accent2)

func _end_move() -> void:
	move_name = ""
	move_beat = -1
	move_power = 1.0
	struck.clear()
	beam_tick = -1

func _reset_kit() -> void:
	_end_move()
	chain_presses = 0
	chain_grace = 0.0
	turn_age = 9.0
	charging = false
	charge_time = 0.0
	charge_shown = 0.0
	hovering = false; hover_done = false; hover_left = 0.0
	air_side_spent = false; air_beam_spent = false; lift_air = false
	rearm = 0.0
	suit_locked = false
	SOUND.stop_loop(self)
	if suit: suit.clear()
	if sk and stage != 1: set_stage(1, false)
	elif suit: suit.refresh()

func lose_stock() -> void:
	_reset_kit()
	super()

func reset_fighter(new_spawn: Vector3, reset_stocks := false) -> void:
	_reset_kit()
	if fx: fx.clear()
	super(new_spawn, reset_stocks)

func cancel_for_ledge() -> void:      # the suit stays on while he hangs
	if move_name == "Suit Up" and not suit_locked: suit.drop_pieces()
	_end_move()
	chain_presses = 0
	chain_grace = 0.0
	charging = false
	charge_time = 0
	attack_cooldown = 0
	hovering = false
	SOUND.stop_loop(self)

## The idle gesture of each stage has a small effect of its own.
func habit_fx(which: int) -> void:
	match which:
		1:
			var cuff := bone_at("RightForeArm")
			fx.burst(cuff + Vector3(-facing * 0.15, 0, 0.3), 5, 0.5, 0.2, FLAME, Vector3(-facing, 0.2, 0), 1.0)
			SOUND.play(self, "thruster", -22)
		2:
			var meet := limb_point("LeftHand").lerp(limb_point("RightHand"), 0.5) + Vector3(0, 0, 0.3)
			fx.burst(meet, 6, 0.45, 0.16, accent2)
			fx.ring(meet, 0.08, 0.34, 0.14, Color.WHITE)
			SOUND.play(self, "steel", -15)
		3:
			SOUND.play(self, "servo_swing", -20)

# ---------------- being hit: plating, the heavy suit, the break ----------------
func receive_hit(hit_damage: float, direction: Vector3, base_knockback: float) -> void:
	var before := damage_percent
	var open: bool = hit_damage > 0.0 and controls_enabled and stocks > 0 and not is_revival_protected() and not is_ledge_intangible()
	if stage == 3 and open and hit_damage < float(rules().armour) and hitstun <= 0.0 and not (tumble and tumble.active):
		# The suit shrugs a light hit off: no flinch, the move carries on. The damage and the plating still count.
		hit_source = null
		collateral_hit = false
		damage_percent = MATH.apply_damage(damage_percent, hit_damage)
		armour_flash = 0.18
		var at := global_position + Vector3(0, 1.15, 0.35)
		fx.ring(at, 0.2, 0.7, 0.2, accent)
		fx.burst(at, 7, 0.6, 0.2, accent2, Vector3(-direction.x, 0.4, 0), 2.2)
		SOUND.play(self, "steel", -9)
		_wear(damage_percent - before)
		state_changed.emit()
		return
	hurt_side = -signf(direction.x * facing) if absf(direction.x) > 0.01 else 1.0
	super(hit_damage, direction, base_knockback * float(tier().launch))
	if damage_percent > before:
		if move_name == "Suit Up" and not suit_locked: suit.drop_pieces()
		_end_move()
		chain_presses = 0
		chain_grace = 0.0
		charging = false
		charge_time = 0.0
		hovering = false
		SOUND.stop_loop(self)
		_wear(damage_percent - before)

func _wear(amount: float) -> void:
	if stage <= 1 or amount <= 0.0: return
	plating -= amount
	if suit: suit.pulse = maxf(suit.pulse, 0.18)
	if plating <= 0.0: break_plating()

func break_plating() -> void:
	var lost := stage
	suit.burst(lost)
	var mid := global_position + Vector3(0, 1.0, 0.3)
	fx.ring(mid, 0.3, 1.5, 0.3, Color.WHITE)
	fx.burst(mid, 12, 1.3, 0.3, Color(str(bodies[lost].glow)))
	SOUND.play(self, "quark_break", -7)
	rearm = float(rules().rearm)
	set_stage(lost - 1, false)

# ---------------- normals ----------------
func normal() -> Dictionary:
	return kit.normals.get(move_name, {})

func _chain_open() -> bool:
	return (normal().has("next") or chain_grace > 0.0) and hitstun <= 0 and controls_enabled

func _short_eligible(action: String) -> bool:
	if action == "attack" and _chain_open() and freeze_remaining <= 0 and sleep_remaining <= 0 and not magic_locked(): return true
	return super(action)

func _unhandled_input(event: InputEvent) -> void:
	if _short_action(event) == "attack" and event.is_pressed() and not event.is_echo() and not _short_down.has("attack") and normal().has("next") and _chain_open():
		var raw := _read_raw_controls(0)
		if not raw.up and not raw.down:
			chain_presses = mini(chain_presses + 1, 1)
			_counted += 1
	super(event)

func _busy() -> bool:
	return not controls_enabled or stocks <= 0 or hitstun > 0 or freeze_remaining > 0 or sleep_remaining > 0 or magic_locked() or landing_lag > 0 or charging or (tumble != null and tumble.active)

func basic_attack(aim: Vector2, air: bool) -> void:
	if _chain_open() and not air:
		if absf(aim.y) <= 0.1:
			if move_name == "" and chain_grace > 0.0: _begin_normal(chain_from)
			elif _counted > 0: _counted -= 1
			else: chain_presses = mini(chain_presses + 1, 1)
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
			if stage == 3: facing = signf(aim.x)      # the heavy suit has one big air punch: he turns into it
		else: slot = "nair"
	elif aim.y > 0.1: slot = "down"
	elif aim.y < -0.1: slot = "up"
	elif absf(aim.x) > 0.1:
		facing = signf(aim.x)
		slot = "run" if velocity.x * facing > RUN_ATTACK_SPEED else "side"
	chain_presses = 0
	_begin_normal(tier().slots[slot])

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
	hovering = false
	var d := normal()
	move_length = float(d.duration)
	attack_cooldown = move_length
	if d.has("dash"):
		if not d.has("dash_at"): velocity.x = move_heading * float(d.dash)
		fx.dust(global_position - Vector3(move_heading * 0.25, 0, 0), -move_heading)
	elif not d.get("air", false): velocity.x = 0.0
	if d.has("carry"): velocity.x = move_heading * maxf(absf(velocity.x), float(d.carry)) if velocity.x * move_heading >= 0.0 else move_heading * float(d.carry)
	var cue: Array = d.get("sound", ["swing_light", -12])
	SOUND.play(self, cue[0], float(cue[1]), maxf(0.0, float(d.hits[0][0]) - 0.07))

func read_controls(delta: float) -> Dictionary:
	var input: Dictionary = super(delta)
	if control_type == "bot": input = _bot_plan(input)
	crouch_held = input.down
	jump_held = input.jump
	var rooted: bool = move_name != "" and ((not normal().is_empty() and not normal().get("air", false)) or normal().is_empty())
	if rooted or charging:
		input = input.duplicate()
		input.left = false
		input.right = false
	return input

## The CPU suits up when nobody is near enough to stop it.
func _bot_plan(input: Dictionary) -> Dictionary:
	if stage >= 3 or rearm > 0.0 or move_name != "" or not is_grounded() or hitstun > 0.0 or attack_cooldown > 0.0: return input
	var nearest := INF
	for other in get_tree().get_nodes_in_group("fighters"):
		if can_hit(other): nearest = minf(nearest, global_position.distance_to(other.global_position))
	if nearest < 3.6 or absf(global_position.x) > 7.0: return input
	var out := input.duplicate()
	out.left = false; out.right = false; out.up = false; out.jump = false; out.attack = false
	out.down = true; out.special = true
	return out

func _floor_ahead(side: float) -> bool:
	var from := global_position + Vector3(side * 0.5, 0.35, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.85, collision_mask)
	ray.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _drive_normal() -> void:
	var d := normal()
	if d.is_empty() or hitstun > 0: return
	if d.has("dash"):
		var from := float(d.get("dash_at", 0.0))
		velocity.x = move_heading * float(d.dash) * (1.0 - smoothstep(from + 0.22, from + 0.42, move_clock)) if move_clock >= from else 0.0
	elif not d.get("air", false):
		var step: Array = d.get("step", [0, 0, 0])
		velocity.x = move_heading * float(step[2]) if move_clock >= float(step[0]) and move_clock < float(step[1]) and _floor_ahead(move_heading) else 0.0
	elif d.has("dive"):
		if move_clock < 0.12: velocity.y = maxf(velocity.y, 1.2)
		else: velocity = Vector3(velocity.x * 0.9, -float(d.dive), 0)
	elif stage == 3 and move_clock < float(d.hits[0][1]):
		# The suit's boots hold him up while the big air punch winds up.
		velocity.y = maxf(velocity.y, -2.0)
		if Engine.get_physics_frames() % 2 == 0:
			for limb in ["LeftFoot", "RightFoot"]: _jet(bone_at(limb), Vector3(0, -1, 0), 0.4, 0.12)

func _tick_normal(dt: float) -> void:
	var d := normal()
	move_clock += dt
	var air: bool = d.get("air", false)
	if air and is_grounded() and velocity.y <= 0.0:
		if d.has("dive") and move_clock > 0.12:
			fx.ring(global_position + Vector3.UP * 0.05, 0.25, 1.15, 0.30, accent, true)
			fx.dust(global_position, 0.0, 6)
			_strike(d, d.hits[0])
			if d.has("quake"): _quake(d, d.hits[0])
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
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin

## Where a limb hits from. A hand is its fist: the point comes from the body file, so a new mesh moves it.
func limb_point(limb: String) -> Vector3:
	if limb.ends_with("Hand"):
		var fist: Dictionary = body.hands[limb.trim_suffix("Hand")]
		return sk.global_transform * (sk.get_bone_global_pose(sk.find_bone(limb)) * Vector3(fist.at[0], fist.at[1], fist.at[2]))
	return bone_at(limb)

func _strike_point(d: Dictionary) -> Vector3:
	var way := -move_heading if d.get("back", false) else move_heading
	var joint := limb_point(str(d.limb))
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
			fx.ring(point + Vector3(0, 0, 0.30), float(d.radius) * 0.45, float(d.radius), 0.18, accent)
			if d.has("quake") and not d.get("air", false): _quake(d, hit)
		_strike(d, hit)
	var first := float(d.hits[0][0]); var last := float(d.hits[-1][1])
	if d.get("trail", false) and move_clock >= first - 0.035 and move_clock <= last + 0.02:
		var way := (point - (global_position + Vector3.UP * 0.9)).normalized()
		fx.ribbon_point(point - way * float(d.radius) * 0.5 + Vector3(0, 0, 0.3), point + way * float(d.radius) * 0.7 + Vector3(0, 0, 0.3), accent, 0.10)

func _strike(d: Dictionary, hit: Array) -> void:
	var way := -move_heading if d.get("back", false) else move_heading
	var point := _strike_point(d)
	var from := Vector3(point.x, minf(point.y, global_position.y + float(d.get("column", 99.0))), 0.0)
	hit_capsule(from, point, float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), way, d.get("around", false))

## A shockwave along the floor, both ways.
func _quake(d: Dictionary, hit: Array) -> void:
	var reach := float(d.quake)
	var floor_at := global_position + Vector3(0, 0.3, 0)
	hit_capsule(floor_at - Vector3(reach, 0, 0), floor_at + Vector3(reach, 0, 0), 0.32, float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading, true)
	for s in [-1.0, 1.0]:
		fx.streak(global_position + Vector3(s * 0.4, 0.12, 0.3), global_position + Vector3(s * reach, 0.12, 0.3), 0.16, 0.24, accent2)
		fx.dust(global_position + Vector3(s * reach * 0.6, 0, 0), s, 5)
	fx.ring(global_position + Vector3.UP * 0.06, 0.4, reach, 0.3, accent, true)
	SOUND.play(self, "explosion", -11)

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
			BODY.deliver_capsule(target, damage, Vector3(toward, lift, 0), push, shape, pair[1], pair[0], self)
			fx.burst(pair[0].lerp(pair[1], 0.5) + Vector3(0, 0, 0.4), 7, 0.55, 0.20, accent2)
			break
	return landed

# ---------------- specials ----------------
func start_special(aim: Vector2) -> void:
	if _busy() or attack_cooldown > 0 or move_name != "": return
	if revival and not revival.permit_attack(): return
	cancel_presentation_taunt("special")
	chain_grace = 0.0
	var slot := "neutral"
	if aim.y < -0.1:
		if recovery_spent: return
		if absf(aim.x) > 0.1: facing = signf(aim.x)
		slot = "up"
	elif aim.y > 0.1: slot = "down"
	elif absf(aim.x) > 0.1:
		facing = signf(aim.x)
		slot = "side"
	special(tier().specials[slot])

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
	hovering = false

func special(label: String) -> void:
	var grounded := is_grounded()
	match label:
		"Suit Up":
			if rearm > 0.0:      # the pieces are still scattered: nothing answers
				begin_special("Suit Up (no answer)", 0.30)
				suit.pulse = 0.4
				SOUND.play(self, "quark_fizzle", -12)
				return
			suit_locked = false
			begin_special(label, float(rules().suit_time[str(stage)]))
			suit.call_pieces(stage + 1, float(rules().lock[str(stage)]))
			SOUND.play(self, "servo_swing", -10)
			SOUND.play(self, "quark_charge", -14)
		"Purge":
			begin_special(label, float(rules().purge.time))
			SOUND.play(self, "quark_charge", -12)
		"Charge Shot":
			begin_special(label, 9.0)
			charging = true
			charge_time = 0.0
			fired_power = -1.0
			SOUND.loop(self, "cannon_charge", -14)
		"Palm Beam":
			if not grounded and air_beam_spent: return
			if not grounded: air_beam_spent = true
			begin_special(label, float(kit.specials[label].time))
			beam_tick = -1
			SOUND.play(self, "optic_charge", -12)
		"Rocket Punch", "Thruster Dash", "Ram Jet", "Burst Step":
			if not grounded and air_side_spent: return
			if not grounded: air_side_spent = true
			begin_special(label, float(kit.specials[label].time))
			SOUND.play(self, "thruster", -9, maxf(0.0, float(kit.specials[label].from) - 0.06))
			if label == "Burst Step": _burst_step_blast()
		"Gauntlet Haul", "Thruster Lift", "Full Burn":
			begin_special(label, float(kit.specials[label].time))
			recovery_spent = true
			lift_air = true
			velocity.y = float(kit.specials[label].rise)
			velocity.x *= 0.4
			if ssb_movement: ssb_movement.begin_authored_flight()
			SOUND.play(self, "thruster", -8)
			if grounded: fx.dust(global_position, 0.0, 7)

func _burst_step_blast() -> void:
	var d: Dictionary = kit.specials["Burst Step"]
	var at := global_position + Vector3(-move_heading * 0.6, 0.8, 0)
	fx.flash(at + Vector3(0, 0, 0.3), 0.7, 0.12, FLAME)
	fx.burst(at + Vector3(0, 0, 0.3), 9, 1.1, 0.2, FLAME, Vector3(-move_heading, 0.1, 0), 1.4)
	move_heading = -move_heading      # the blast goes off behind him
	hit_capsule(at, at + Vector3(move_heading * 0.5, 0, 0), float(d.radius), float(d.damage), float(d.push), float(d.lift), move_heading)
	move_heading = -move_heading
	struck.clear()

func advance_charge(delta: float) -> void:
	if move_name != "Charge Shot": return
	charge_time = minf(charge_time + delta, float(kit.specials["Charge Shot"].full))

func release_special() -> void:
	if move_name != "Charge Shot" or not charging: return
	var d: Dictionary = kit.specials["Charge Shot"]
	if charge_time < float(d.least):       # a tap still fires, after the shortest wind-up
		return
	charging = false
	SOUND.stop_loop(self)
	fired_power = clampf((charge_time - float(d.least)) / (float(d.full) - float(d.least)), 0.0, 1.0)
	charge_time = 0.0
	move_clock = 0.0
	move_length = float(d.fire)
	attack_cooldown = move_length
	last_move = "Charge Shot"
	var muzzle := limb_point("RightHand") + Vector3(move_heading * 0.25, 0, 0)
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new(); sphere.radius = lerpf(0.16, 0.36, fired_power); sphere.height = sphere.radius * 2.0
	ball.mesh = sphere; ball.material_override = FX.material(accent2.lerp(Color.WHITE, 0.35))
	var shot := SHOT.new()
	shot.source = self
	shot.direction = move_heading
	shot.color = accent2
	shot.speed = lerpf(d.speed[0], d.speed[1], fired_power)
	shot.damage = lerpf(d.damage[0], d.damage[1], fired_power)
	shot.push = lerpf(d.push[0], d.push[1], fired_power)
	shot.lifetime = float(d.lifetime)
	shot.drawing = ball
	get_parent().add_child(shot)
	shot.global_position = Vector3(muzzle.x, muzzle.y, 0)
	fx.flash(muzzle + Vector3(0, 0, 0.3), 0.35 + 0.4 * fired_power, 0.1, Color.WHITE)
	fx.ring(muzzle + Vector3(0, 0, 0.3), 0.15, 0.5 + 0.5 * fired_power, 0.16, accent2)
	SOUND.play(self, "cannon_fire", -7)
	velocity.x = -move_heading * lerpf(0.5, 3.0, fired_power)

func _special_strike(d: Dictionary, around := false) -> void:
	var joint := limb_point(str(d.limb))
	var point := Vector3(joint.x + move_heading * float(d.offset[0]), joint.y + float(d.offset[1]), 0.0)
	hit_capsule(Vector3(point.x - move_heading * 0.35, point.y, 0), point, float(d.radius), float(d.damage), float(d.push), float(d.lift), move_heading, around)

func _jet(from: Vector3, way: Vector3, length: float, width: float) -> void:
	fx.streak(from + Vector3(0, 0, 0.25), from + way.normalized() * length + Vector3(0, 0, 0.25), width, 0.09, FLAME)
	fx.streak(from + Vector3(0, 0, 0.27), from + way.normalized() * length * 0.55 + Vector3(0, 0, 0.27), width * 0.45, 0.09, Color.WHITE)

func _tick_special(dt: float) -> void:
	var grounded := is_grounded()
	match move_name:
		"Suit Up":
			velocity.x = move_toward(velocity.x, 0.0, 40.0 * dt)
			if not grounded: velocity.y = maxf(velocity.y, -3.0)
			if not suit_locked and move_clock >= float(rules().lock[str(stage)]):
				suit_locked = true
				suit.lock_pieces()
				set_stage(stage + 1)
				SOUND.play(self, "steel", -6)
				SOUND.play(self, "quark_spark", -10)
				if grounded: fx.ring(global_position + Vector3.UP * 0.06, 0.2, 1.0, 0.24, accent, true)
		"Purge":
			velocity.x = move_toward(velocity.x, 0.0, 40.0 * dt)
			if not grounded: velocity.y = maxf(velocity.y, -3.0)
			var p: Dictionary = rules().purge
			if stage == 3 and move_clock >= float(p.at):
				var mid := global_position + Vector3(0, 1.0, 0)
				suit.burst(3, 1.6)
				fx.ring(mid + Vector3(0, 0, 0.3), 0.4, float(p.radius), 0.28, Color.WHITE)
				fx.flash(mid + Vector3(0, 0, 0.3), 0.6, 0.08, accent2)
				fx.burst(mid + Vector3(0, 0, 0.3), 14, float(p.radius), 0.3, accent2)
				SOUND.play(self, "explosion", -6)
				hit_capsule(mid + Vector3(0, -0.5, 0), mid + Vector3(0, 0.5, 0), float(p.radius), float(p.damage), float(p.push), float(p.lift), move_heading, true)
				rearm = float(rules().rearm)
				set_stage(1, false)
		"Charge Shot":
			velocity.x = move_toward(velocity.x, 0.0, 30.0 * dt)
			if charging:
				move_clock = 0.0       # held: the move does not run out
				attack_cooldown = 1.0
				var d: Dictionary = kit.specials["Charge Shot"]
				charge_shown = clampf(charge_time / float(d.full), 0.0, 1.0)
				var muzzle := limb_point("RightHand") + Vector3(move_heading * 0.2, 0, 0.3)
				if Engine.get_physics_frames() % 5 == 0: fx.ring(muzzle, 0.5 * (0.4 + charge_shown), 0.12, 0.14, accent2)
				fx.flash(muzzle, 0.10 + 0.22 * charge_shown, 0.05, accent2.lerp(Color.WHITE, charge_shown))
				if control_type != "human" and charge_time >= 0.35: release_special()
		"Rocket Punch", "Thruster Dash", "Ram Jet":
			var d: Dictionary = kit.specials[move_name]
			var on: bool = move_clock >= float(d.from) and move_clock < float(d.to)
			if on:
				velocity.x = move_heading * float(d.speed)
				velocity.y = 0.0 if not grounded else velocity.y
				_special_strike(d)
				var hand := limb_point("RightHand")
				if move_name == "Thruster Dash":
					for limb in ["LeftHand", "RightHand"]: _jet(limb_point(limb), Vector3(-move_heading, -0.1, 0), 0.9, 0.16)
				elif move_name == "Ram Jet":
					_jet(bone_at("LeftFoot"), Vector3(-move_heading, -0.05, 0), 1.1, 0.2)
					_jet(bone_at("RightFoot"), Vector3(-move_heading, -0.05, 0), 1.1, 0.2)
				else: _jet(bone_at("RightForeArm"), Vector3(-move_heading, 0.05, 0), 0.9, 0.2)
			elif move_clock >= float(d.to): velocity.x = move_toward(velocity.x, 0.0, 60.0 * dt)
			else:
				velocity.x = move_toward(velocity.x, 0.0, 60.0 * dt)
				if not grounded: velocity.y = maxf(velocity.y, -2.0)
		"Burst Step":
			var d: Dictionary = kit.specials[move_name]
			if move_clock >= float(d.from) and move_clock < float(d.to):
				velocity.x = move_heading * float(d.speed)
				if not grounded: velocity.y = 0.0
			elif move_clock >= float(d.to): velocity.x = move_toward(velocity.x, move_heading * 4.0, 90.0 * dt)
		"Gauntlet Haul", "Thruster Lift", "Full Burn":
			var d: Dictionary = kit.specials[move_name]
			if move_clock >= float(d.from) and move_clock < float(d.to): _special_strike(d, true)
			if velocity.y > 1.0:
				if move_name == "Gauntlet Haul": _jet(limb_point("RightHand") + Vector3(0, -0.1, 0), Vector3(0, -1, 0), 0.9, 0.2)
				elif move_name == "Thruster Lift":
					for limb in ["LeftHand", "RightHand"]: _jet(limb_point(limb), Vector3(0, -1, 0), 0.9, 0.17)
				else:
					for limb in ["LeftFoot", "RightFoot"]: _jet(bone_at(limb), Vector3(0, -1, 0), 1.3, 0.22)
					for limb in ["LeftHand", "RightHand"]: _jet(limb_point(limb), Vector3(0, -1, 0), 0.6, 0.12)
		"Palm Beam":
			var d: Dictionary = kit.specials[move_name]
			velocity.x = 0.0
			if not grounded: velocity.y = 0.0
			var palm := limb_point("RightHand")
			var ticks: Array = d.ticks
			if move_clock >= float(ticks[0]) - 0.02 and move_clock <= float(ticks[-1]) + 0.08:
				var end := palm + Vector3(move_heading * float(d.reach), 0, 0)
				fx.streak(palm + Vector3(0, 0, 0.3), end + Vector3(0, 0, 0.3), 0.30, 0.07, accent2)
				fx.streak(palm + Vector3(0, 0, 0.32), end + Vector3(0, 0, 0.32), 0.12, 0.07, Color.WHITE)
			for i in ticks.size():
				if i > beam_tick and move_clock >= float(ticks[i]):
					beam_tick = i
					struck.clear()
					var last: bool = i == ticks.size() - 1
					hit_capsule(Vector3(palm.x, palm.y, 0), Vector3(palm.x + move_heading * float(d.reach), palm.y, 0), float(d.radius), float(d.damage), float(d.last_push) if last else float(d.push), float(d.lift), move_heading)
					SOUND.play(self, "optic_fire", -12)

# ---------------- each tick ----------------
func _hover(dt: float) -> void:
	var can: bool = stage == 3 and not is_grounded() and hitstun <= 0.0 and move_name == "" and controls_enabled and not (tumble and tumble.active) and not (ledge_grab and ledge_grab.active())
	if is_grounded():
		hover_left = float(rules().hover); hover_done = false; hovering = false
		return
	var want: bool = can and jump_held and velocity.y <= 0.5 and hover_left > 0.0 and not hover_done
	if hovering and not want: hover_done = true      # once per airtime
	hovering = want
	if hovering:
		hover_left -= dt
		velocity.y = GRAVITY * dt + 0.25 * sin(frame_clock * 9.0)
		for limb in ["LeftFoot", "RightFoot"]: _jet(bone_at(limb), Vector3(0, -1, 0), 0.55, 0.16)
		last_move = "HOVER"

func _physics_process(dt: float) -> void:
	var held := counter_hitstop > 0
	_note_turn(dt)
	if not held:
		_drive_normal()
		_hover(dt)
	super(dt)
	if ledge_grab and ledge_grab.active():
		ledge_grab.pose()
		suit.tick(dt)
		return
	if held: return
	frame_clock += dt
	chain_grace = maxf(0.0, chain_grace - dt)
	rearm = maxf(0.0, rearm - dt)
	armour_flash = maxf(0.0, armour_flash - dt)
	dj_clock += dt
	var grounded := is_grounded()
	if grounded:
		air_side_spent = false; air_beam_spent = false
		if velocity.y <= 0.0 and move_name not in ["Gauntlet Haul", "Thruster Lift", "Full Burn"]: lift_air = false
		if not was_grounded:
			land_clock = 0.0
			if stage == 3 and hitstun <= 0.0:
				fx.ring(global_position + Vector3.UP * 0.05, 0.2, 0.9, 0.22, accent, true)
				fx.dust(global_position, 0.0, 5)
	land_clock += dt
	was_grounded = grounded
	# The heavy suit drops like armour, except between the up special and his next landing.
	var extra := float(tier().fall) - 1.0
	if extra > 0.0 and not grounded and velocity.y < 0.0 and not hovering and not lift_air and hitstun <= 0.0 and move_name == "" and not (tumble and tumble.active):
		move_and_collide(Vector3(0, velocity.y * extra * dt, 0))
	if move_name != "" and (hitstun > 0.0 or not controls_enabled):
		if move_name == "Suit Up" and not suit_locked: suit.drop_pieces()
		charging = false
		SOUND.stop_loop(self)
		_end_move()
	if not normal().is_empty(): _tick_normal(dt)
	elif move_name != "":
		move_clock += dt
		_tick_special(dt)
		if move_name != "" and move_clock >= move_length: _end_move()
	_visual_root.scale.x = facing
	poses.apply(dt, move_name, move_clock)
	if ledge_grab and move_name == "": ledge_grab.fade()
	_check_strike()
	suit.tick(dt)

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
