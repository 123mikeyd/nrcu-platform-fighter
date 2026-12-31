extends "res://newcomers/kit_fighter.gd"
## Arts Bro paints with his hands, in the three colours of his mask. The paint he has is
## the paint you can see over his open right palm.
##
## The Living Sketch (down + special) spends all of it on a life-size drawing of himself:
##   - it stands for a few seconds; the ring at its feet closes as its time runs out
##   - an opponent who touches it is splattered
##   - while it stands, every Ink Bolt he throws is thrown by the drawing as well
##   - down + special again bursts it at once
##   - his palm is empty while it stands and refills, colour by colour, after it is gone

const MAGENTA := Color(1.0, 0.30, 0.78)
const VIOLET := Color(0.62, 0.40, 1.0)
const CYAN := Color(0.30, 0.86, 1.0)
const PALETTE := [MAGENTA, VIOLET, CYAN]
const SKETCH = preload("res://newcomers/arts_bro/sketch.gd")
# Moves that leave the paint hand alone.
const KEEPS := ["PENCIL", "DROP SHADOW", "BACKGROUND"]

var paint := 3.0                # 0-3, one for each colour over his palm
var sketch: Node3D
var stroke := 0                 # which colour the next stroke is painted in
var fired := false
var rise_from := Vector3.ZERO
var _glow: ShaderMaterial       # the light of his mask
var _flare := 0.0
var _palm: Node3D               # the paint over his open hand
var _hand_was := Vector3.ZERO

func _init() -> void:
	super()
	accent = MAGENTA
	accent2 = CYAN

func _setup_poses() -> void:
	var P = preload("res://newcomers/arts_bro/poses.gd")
	poses = preload("res://newcomers/arts_bro/body.gd").new()
	poses.setup(self)
	poses.stand = P.STAND.duplicate()
	poses.crouch.merge(P.CROUCH, true)
	poses.carry = P.CARRY
	poses.rise.merge(P.CARRY, true)
	poses.tumble = P.TUMBLE.duplicate()      # launched: turns over almost straight, so the robe stays closed
	poses.hop_up = P.HOP_UP.duplicate()      # the mid-air jump: lower knees, and the paint hand stays as it is
	poses.moves = P.moves()
	poses.low_moves = ["DROP SHADOW"]
	poses.body_feet = {"SPLATTER": true, "Flourish": true}
	poses.bounce = 0.0
	poses.bounce_rate = 1.7     # slow breath: he is looking, not bouncing
	poses.gait.bounce = 0.8
	poses.gait.arm = 0.9

func _ready() -> void:
	super()
	_glow = ShaderMaterial.new()
	_glow.shader = preload("res://newcomers/arts_bro/mask_glow.gdshader")
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if not mat is BaseMaterial3D: continue
			if mat.albedo_texture:
				_glow.set_shader_parameter("tex", mat.albedo_texture)
				mat.next_pass = _glow
			else: mat.metallic_specular = 0.0   # the robe's lining: no sheen from the sky at its edges
	_palm = preload("res://newcomers/arts_bro/palm_paint.gd").new()
	_palm.name = "PalmPaint"
	add_child(_palm)
	_palm.setup(self, fx.meshes.ball, PALETTE, func(c): return FX.material(c, false))

# ---------------- paint ----------------
func sketch_alive() -> bool:
	return is_instance_valid(sketch) and not sketch.is_queued_for_deletion()

func carrying() -> bool:
	if hitstun > 0.0 or not controls_enabled or stocks <= 0: return false
	if accepted_taunt and accepted_taunt.active: return false
	return move_name == "" or move_name in KEEPS

# Every stroke takes the next colour of the three.
func _on_move_started() -> void:
	fired = false
	accent = PALETTE[stroke % 3]
	accent2 = PALETTE[(stroke + 1) % 3]
	stroke += 1
	_hand_was = Vector3.ZERO

func _kit_reset() -> void:
	_drop_sketch()
	paint = 3.0
	stroke = 0
	_flare = 0.0

func _drop_sketch() -> void:
	if is_instance_valid(sketch): sketch.queue_free()
	sketch = null

func _kit_tick(dt: float) -> void:
	var live: bool = controls_enabled and stocks > 0
	if sketch_alive():
		if not live: _drop_sketch()
		elif sketch.age >= sketch.life:
			# Its time ran out: it dries up and flakes away.
			fx.burst(sketch.global_position + Vector3(0, 0.9, 0.3), 8, 0.7, 0.35, VIOLET)
			_drop_sketch()
		elif sketch.age >= float(kit.sketch.arm):
			var base: Vector3 = sketch.global_position
			if _paint_hit(base + Vector3.UP * 0.35, base + Vector3.UP * 1.45, float(kit.sketch.touch_radius), 0.0, 0.0, 0.0, base.x, true) > 0:
				_burst_sketch()
	else:
		paint = minf(3.0, paint + dt * 3.0 / float(kit.sketch.refill))
	_flare = maxf(0.0, _flare - dt * 2.2)
	if _glow:
		var standing := 0.45 + 0.25 * sin(frame_clock * 5.0) if sketch_alive() else 0.0
		_glow.set_shader_parameter("energy", 0.22 + standing + 1.3 * _flare)
		_glow.set_shader_parameter("tint", accent)
		_glow.set_shader_parameter("tint_mix", 0.55 * _flare)

# One sweep against every opponent, pushed away from `centre_x`. `probe` only reports contact.
func _paint_hit(from: Vector3, to: Vector3, radius: float, damage: float, push: float, lift: float, centre_x: float, probe := false) -> int:
	var landed := 0
	for target in get_tree().get_nodes_in_group("fighters"):
		if not can_hit(target): continue
		for shape in target.get_hurtbox_shapes():
			if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			var pair := Geometry3D.get_closest_points_between_segments(from, to, shape.to_global(-half), shape.to_global(half))
			if pair[0].distance_to(pair[1]) > radius + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
			landed += 1
			if not probe:
				var side: float = target.global_position.x - centre_x
				var away := signf(side) if absf(side) > 0.05 else facing
				BODY.deliver_capsule(target, damage, Vector3(away, lift, 0), push, shape, pair[1], pair[0], self)
				fx.burst(pair[0].lerp(pair[1], 0.5) + Vector3(0, 0, 0.4), 7, 0.55, 0.22, CYAN)
			break
	return landed

# ---------------- strokes ----------------
# Paint hangs in the air a moment longer than a spark would.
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
	if d.get("trail", false) and move_clock >= first - 0.06 and move_clock <= last + 0.03:
		_paint_trail(0.10 + float(d.radius) * 0.22, 0.42, str(d.limb), accent)

func _strike_point(d: Dictionary) -> Vector3:
	if move_name == "DROP SHADOW": return Vector3(global_position.x, global_position.y + 0.14, 0.0)
	return super(d)

func _strike(d: Dictionary, hit: Array) -> void:
	if move_name != "DROP SHADOW": super(d, hit); return
	# His shadow lies along the floor, both ways.
	var reach := float(d.reach)
	var c := _strike_point(d)
	hit_capsule(c - Vector3(reach, 0, 0), c + Vector3(reach, 0, 0), float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading, true)

func _show_strike(d: Dictionary, at: Vector3) -> void:
	var r := float(d.radius)
	var front := Vector3(0, 0, 0.3)
	match move_name:
		"DROP SHADOW":
			var reach := float(d.reach) + r
			# A low dark wave that stays on top of the floor, never cut in half by it.
			var c := global_position + Vector3(0, 0.10, 0.25)
			for side in [-1.0, 1.0]:
				fx.streak(c, c + Vector3(side * reach, 0, 0), 0.15, 0.36, VIOLET)
				fx.streak(c + Vector3(0, 0.05, 0), c + Vector3(side * reach * 0.8, 0.05, 0), 0.05, 0.30, MAGENTA)
			fx.ring(global_position + Vector3.UP * 0.05, 0.25, reach, 0.34, VIOLET, true)
			fx.ring(global_position + Vector3.UP * 0.05, 0.20, reach * 0.7, 0.30, CYAN, true, 0.04)
			fx.dust(global_position, 0.0, 6)
		"CROP":
			# The four sides of the frame, closing on what is inside.
			var s := 0.62
			for side in [[Vector3(-s, s, 0), Vector3(s, s, 0)], [Vector3(s, s, 0), Vector3(s, -s, 0)], [Vector3(s, -s, 0), Vector3(-s, -s, 0)], [Vector3(-s, -s, 0), Vector3(-s, s, 0)]]:
				fx.streak(at + front + side[0], at + front + side[1], 0.07, 0.24, accent)
				fx.streak(at + front + side[0] * 0.55, at + front + side[1] * 0.55, 0.05, 0.30, accent2)
		"SPLATTER":
			var c := global_position + Vector3(0, 0.95, 0.3)
			fx.burst(c, 12, r * 1.05, 0.30, accent)
			fx.burst(c, 10, r * 0.75, 0.26, accent2)
		"COLOUR":
			for i in 3: fx.burst(at + front, 6, r * (1.5 - 0.25 * i), 0.30, PALETTE[i], Vector3(move_heading, 0.35, 0), 1.5)
			fx.ring(at + front, r * 0.3, r * 1.1, 0.22, accent)
		"HIGHLIGHT":
			fx.burst(at + front, 7, r * 1.6, 0.30, Color.WHITE.lerp(accent, 0.35), Vector3(move_heading * 0.2, 1, 0), 0.9)
			fx.ring(at + front, r * 0.3, r * 0.9, 0.20, accent)
		_:
			fx.ring(at + front, r * 0.3, r * 0.9, 0.20, accent)
			fx.burst(at + front, 5, r * 1.3, 0.24, accent2, Vector3(-move_heading if d.get("back", false) else move_heading, 0.2, 0), 1.6)

# ---------------- specials ----------------
func special(slot: String, _aim: Vector2) -> void:
	match slot:
		"neutral":
			begin_special("Ink Bolt", float(kit.ink_bolt.duration))
			if is_grounded(): velocity.x = 0.0
		"side":
			begin_special("Brush Dash", float(kit.brush_dash.duration))
			fx.dust(global_position - Vector3(facing * 0.2, 0, 0), -facing)
			SOUND.play(self, "dash", -11.0)
			_flare = 0.7
		"up":
			begin_special("Flourish", float(kit.flourish.duration))
			recovery_spent = true
			rise_from = global_position
			jumps_used = 2
			velocity = Vector3(facing * float(kit.flourish.drift), float(kit.flourish.rise), 0)
			fx.ring(global_position + Vector3.UP * 0.06, 0.2, 1.0, 0.28, accent, true)
			SOUND.play(self, "wing_gust", -10.0)
			_flare = 1.0
		"down":
			if sketch_alive():
				begin_special("Splat", float(kit.sketch.splat_duration))
			elif paint >= 2.999:
				begin_special("Living Sketch", float(kit.sketch.duration))
				SOUND.play(self, "quark_ring", -13.0, 0.08)
			else: return
			if is_grounded(): velocity.x = 0.0

func _tick_special(_dt: float) -> void:
	match move_name:
		"Ink Bolt":
			if not fired and move_clock >= float(kit.ink_bolt.fire_at):
				fired = true
				_fire_bolt()
		"Brush Dash":
			var v: Dictionary = kit.brush_dash
			facing = move_heading
			if move_clock < float(v.travel):
				velocity.x = move_heading * float(v.speed)
				velocity.y = maxf(velocity.y, -0.5)
				var c := global_position + Vector3(move_heading * float(v.reach), 0.95, 0)
				hit_capsule(c - Vector3.UP * 0.35, c + Vector3.UP * 0.25, float(v.radius), float(v.damage) * move_power, float(v.push), 0.35, move_heading)
				_paint_trail(0.20, 0.50)
			else: velocity.x = move_toward(velocity.x, 0.0, 1.6)
		"Flourish":
			var v: Dictionary = kit.flourish
			var phase := int(move_clock / 0.12)
			if phase != move_beat and phase < 3:
				move_beat = phase
				struck.clear()
			if phase < 3:
				var last := phase == 2
				# The whole spiral hits, from where he took off up to his raised hand.
				hit_capsule(rise_from + Vector3.UP * 0.5, global_position + Vector3.UP * 1.9, float(v.radius), (float(v.last_damage) if last else float(v.damage)) * move_power, float(v.last_push) if last else float(v.push), 2.2, move_heading, true)
			if move_clock > 0.08 and move_clock < 0.52: _paint_trail(0.11, 0.55)
		"Living Sketch":
			if is_grounded(): velocity.x = 0.0
			if move_clock > 0.09 and move_clock < 0.30: _paint_trail(0.09, 0.40)
			if not fired and move_clock >= float(kit.sketch.fire_at):
				fired = true
				_draw_sketch()
		"Splat":
			if is_grounded(): velocity.x = 0.0
			if not fired and move_clock >= float(kit.sketch.splat_at):
				fired = true
				_flare = 1.0
				if sketch_alive(): _burst_sketch()

# A stroke left hanging in the air behind his painting hand. Specials run through all three
# colours; a normal is one stroke of one colour.
func _paint_trail(width: float, life: float, bone := "RightHand", color = null) -> void:
	var hand := bone_at(bone)
	var reach := (hand - bone_at(bone.replace("Hand", "ForeArm"))).normalized() * 0.12 if bone.ends_with("Hand") else Vector3.ZERO
	hand += reach + Vector3(0, 0, 0.25)
	if _hand_was != Vector3.ZERO and _hand_was.distance_to(hand) < 1.5 and _hand_was.distance_to(hand) > 0.01:
		var along := (hand - _hand_was).normalized() * 0.03
		fx.streak(_hand_was - along, hand + along, width, life, color if color != null else PALETTE[int(move_clock / 0.07) % 3])
	_hand_was = hand

# Paint covers what is behind it; it does not glow like a spark.
func _physics_process(dt: float) -> void:
	super(dt)
	for kind in ["ring", "shard", "ball"]:
		for node in fx.pools[kind]:
			var m: BaseMaterial3D = node.material_override
			if m.blend_mode != BaseMaterial3D.BLEND_MODE_MIX: m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX

func _fire_bolt() -> void:
	var v: Dictionary = kit.ink_bolt
	var hand := bone_at("RightHand")
	# Leaves from inside his reach, so it still hits someone standing right in front of him.
	var at := Vector3(global_position.x + facing * minf(absf(hand.x - global_position.x) + 0.25, 0.55), hand.y + 0.02, 0)
	shoot(at, v, _blot(accent, 1.0))
	fx.burst(at + Vector3(0, 0, 0.3), 5, 0.45, 0.20, accent2, Vector3(facing, 0.2, 0), 1.4)
	SOUND.play(self, "goo_shot", -10.0)
	_flare = 1.0
	if not sketch_alive(): return
	# The drawing throws one too, at whoever is nearest to it.
	var from: Vector3 = sketch.palm()
	var way: float = sketch.facing
	var best := INF
	for target in get_tree().get_nodes_in_group("fighters"):
		if not can_hit(target): continue
		var gap: float = target.global_position.x - sketch.global_position.x
		if absf(gap) < best and absf(gap) > 0.05: best = absf(gap); way = signf(gap)
	var twin := v.duplicate()
	twin.damage = v.twin_damage; twin.push = v.twin_push
	var shot := shoot(from + Vector3(way * 0.2, 0, 0), twin, _blot(accent2, 0.85))
	shot.direction = way
	sketch.flash = 1.0
	fx.ring(from + Vector3(0, 0, 0.3), 0.10, 0.40, 0.20, accent2)

# A blot of ink with two drops strung out behind it.
func _blot(color: Color, size: float) -> Node3D:
	var root := Node3D.new()
	for part in [[Vector3(0, 0, 0), Vector3(0.19, 0.14, 0.12)], [Vector3(-0.24, 0.03, 0), Vector3(0.09, 0.07, 0.07)], [Vector3(-0.40, -0.02, 0), Vector3(0.05, 0.04, 0.04)]]:
		var node := MeshInstance3D.new()
		node.mesh = fx.meshes.ball
		node.material_override = FX.material(color, false)
		node.position = Vector3(part[0].x * facing, part[0].y, 0) * size
		node.scale = part[1] * size
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	return root

func _draw_sketch() -> void:
	paint = 0.0
	_flare = 1.0
	var snap: Dictionary = poses.snapshot_stand()
	_drop_sketch()
	sketch = SKETCH.new()
	sketch.name = "LivingSketch"
	get_parent().add_child(sketch)
	sketch.global_position = Vector3(global_position.x + facing * float(kit.sketch.ahead), global_position.y, 0)
	sketch.build(snap, facing, float(kit.sketch.life), fx.meshes.ring, FX.material(Color(CYAN, 0.55)))
	fx.ring(sketch.global_position + Vector3.UP * 0.05, 0.15, 0.70, 0.30, MAGENTA, true)
	SOUND.play(self, "quark_phase", -12.0)

func _burst_sketch() -> void:
	if not sketch_alive(): return
	var base: Vector3 = sketch.global_position
	var heart := base + Vector3(0, 0.9, 0)
	var r := float(kit.sketch.burst_radius)
	_drop_sketch()
	_paint_hit(heart - Vector3.UP * 0.55, heart + Vector3.UP * 0.55, r, float(kit.sketch.burst), float(kit.sketch.burst_push), 0.7, base.x)
	for i in 3:
		fx.ring(heart + Vector3(0, 0, 0.3), 0.2, r * (1.25 - 0.22 * i), 0.30 + 0.05 * i, PALETTE[i], false, 0.04 * i)
		fx.burst(heart + Vector3(0, 0, 0.3), 8, r * (1.5 - 0.2 * i), 0.34, PALETTE[i])
	SOUND.play(self, "jelly", -8.0)
	SOUND.play(self, "goo_shot", -11.0, 0.03)
