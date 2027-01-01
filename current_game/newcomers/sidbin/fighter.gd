extends "res://newcomers/kit_fighter.gd"
## Sidbin, the Mirror Shade: a drifter who sees more than he speaks.
## BLIND SIDE: any hit of his that lands on an opponent's back (he is on the side they are facing
## away from) does more damage and launch, with its own mark and sound. His lenses turn prismatic
## while he stands behind someone within reach. Slip Past, Smoke Drift, Glint and About Face exist
## to get him there. Nothing is stored, so nothing is lost with a stock.

const TEAL := Color(0.30, 0.88, 0.84)
const MAUVE := Color(0.78, 0.48, 0.88)
const LAVENDER := Color(0.80, 0.76, 1.0)
const ASH := Color(0.62, 0.64, 0.72)
const GLASS := Color(0.92, 0.97, 1.0)
const SMOKE := [TEAL, MAUVE, LAVENDER, ASH]
var fired := false
var drift_spent := false           # one Smoke Drift per airtime
var ground_bound := false          # this slide or drift began on the floor, so it stops at a ledge
var blocked := false               # ...and it has reached one
var passing: Array = []            # fighters he is passing through
var face_wait := 0.0               # seconds until About Face works again
var dazzled := {}                  # opponent -> seconds of dazzle left
var turned := {}                   # opponent -> {"face", "left"}: held facing the new way while they stumble
var hit_log := {}                  # opponent -> was it a Blind Side hit, for the strike being delivered now
var lens_on := 0.0                 # 0-1: the prismatic cue
var lens_flash := 0.0              # 0-1: the white flash of About Face
var rise_from := Vector3.ZERO
var smoke_ticks := 0               # physics ticks he could not be hit in the last Smoke Drift
var blind_dealt := 0.0             # damage done by Blind Side hits, and by all his hits (for tests and the report)
var total_dealt := 0.0
var blind_hits := 0
var _lens_root: Node3D
var _lens_mat: ShaderMaterial
var _flares: Array[MeshInstance3D] = []
var _wait_mark: Node3D
var _wait_fill: Array[MeshInstance3D] = []
var _stars: Array[Node3D] = []
var _puff := 0.0

func _init() -> void:
	super()
	accent = LAVENDER
	accent2 = TEAL

func _setup_poses() -> void:
	var P = preload("res://newcomers/sidbin/poses.gd")
	poses = preload("res://newcomers/sidbin/rig.gd").new()
	poses.setup(self)
	poses.stand = P.STAND.duplicate()
	poses.run.merge(P.RUN, true)
	poses.rise.merge(P.RISE, true)
	poses.fall.merge(P.FALL, true)
	poses.hurt.merge(P.HURT, true)
	poses.crouch.merge(P.CROUCH, true)
	poses.land.merge(P.LAND, true)
	poses.tumble = P.TUMBLE.duplicate()
	poses.hop_up = P.HOP_UP.duplicate()
	poses.hop_down = P.HOP_DOWN.duplicate()
	poses.moves = P.moves()
	poses.low_moves = ["LOOSE CHAIN"]
	poses.body_feet = {"COLLAR UP": true, "SWIRL": true, "COAT SNAP": true}
	poses.pocket = P.POCKET
	poses.gait.merge({"jog": 9.0, "sprint": 11.7, "bounce": 0.85, "sway": 1.15}, true)

func _ready() -> void:
	super()
	_build_lenses()
	_build_marks()

# ---------------- his glasses ----------------
# Two discs and a small glint laid over the lenses of the model. Hidden unless the cue or a flash is on.
func _build_lenses() -> void:
	var body: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var verts: PackedVector3Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var v: Dictionary = kit.get("lens", {"x": 0.038, "y": 1.593, "r": 0.027})
	_lens_root = Node3D.new(); _lens_root.name = "Lenses"; skeleton.add_child(_lens_root)
	_lens_mat = ShaderMaterial.new()
	_lens_mat.shader = preload("res://newcomers/sidbin/lens.gdshader")
	var disc := SphereMesh.new(); disc.radius = 1.0; disc.height = 2.0; disc.radial_segments = 16; disc.rings = 6
	var bar := BoxMesh.new()
	for side in [-1.0, 1.0]:
		var depth := -9.0
		for p in verts:
			if absf(p.x - side * float(v.x)) < 0.022 and absf(p.y - float(v.y)) < 0.022: depth = maxf(depth, p.z)
		if depth < -8.0: depth = 0.17
		var lens := MeshInstance3D.new()
		lens.mesh = disc
		lens.material_override = _lens_mat
		lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lens.position = Vector3(side * float(v.x), float(v.y), depth + 0.004)
		lens.scale = Vector3(float(v.r), float(v.r), 0.004)
		_lens_root.add_child(lens)
		for turn in 2:
			var flare := MeshInstance3D.new()
			flare.mesh = bar
			flare.material_override = FX.material(TEAL if side < 0.0 else MAUVE)
			flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			flare.position = lens.position + Vector3(0, 0, 0.012)
			flare.rotation.z = PI * 0.5 * turn + PI * 0.25
			_lens_root.add_child(flare)
			_flares.append(flare)
	_lens_root.visible = false

# Over his head while About Face is not ready: a pair of lenses that fill up again. Over a dazzled opponent: stars.
func _build_marks() -> void:
	_wait_mark = Node3D.new(); _wait_mark.name = "AboutFaceWait"; _wait_mark.visible = false; add_child(_wait_mark)
	for side in [-1.0, 1.0]:
		for layer in 2:
			var m := MeshInstance3D.new()
			m.mesh = fx.meshes.ball
			m.material_override = FX.material(Color(0.16, 0.17, 0.22, 0.85) if layer == 0 else LAVENDER, layer == 1)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.position = Vector3(side * 0.105, 0, 0.01 * layer)
			m.scale = Vector3(0.085, 0.085, 0.01)
			_wait_mark.add_child(m)
			if layer == 1: _wait_fill.append(m)
	for i in 6:
		var s := Node3D.new(); s.name = "DazzleStar%d" % i; s.top_level = true; s.visible = false
		for turn in 2:
			var m := MeshInstance3D.new()
			m.mesh = fx.meshes.shard
			m.material_override = FX.material(GLASS if i % 2 == 0 else TEAL)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.scale = Vector3(0.20, 0.028, 0.02)
			m.rotation.z = PI * 0.5 * turn
			s.add_child(m)
		add_child(s)
		_stars.append(s)

# ---------------- Blind Side ----------------
# He is behind them when he is on the side they are facing away from.
func behind(target) -> bool:
	if not is_instance_valid(target) or target == self: return false
	return (global_position.x - target.global_position.x) * float(target.facing) < -0.05

func _cue() -> bool:
	for target in get_tree().get_nodes_in_group("fighters"):
		if not can_hit(target) or not behind(target): continue
		var gap: Vector3 = target.global_position - global_position
		if absf(gap.x) <= float(kit.blind_side.reach) and absf(gap.y) <= float(kit.blind_side.tall): return true
	return false

# The shared sweep, with one difference: a target hit from behind takes the Blind Side bonus.
func hit_capsule(from: Vector3, to: Vector3, radius: float, damage: float, push: float, lift: float, way: float, around := false) -> int:
	var landed := 0
	var pop: bool = normal().get("pop", false)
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
			var dir := Vector3(-toward * 0.10, 1.0, 0.0) if pop else Vector3(toward, lift, 0)
			_land(target, damage, dir, push, shape, pair[1], pair[0])
			break
	return landed

func _land(target, damage: float, dir: Vector3, push: float, shape, axis_point: Vector3, attack_point: Vector3) -> bool:
	var blind := behind(target)
	if blind:
		damage *= float(kit.blind_side.damage)
		push *= float(kit.blind_side.push)
	var before: float = target.damage_percent
	BODY.deliver_capsule(target, damage, dir, push, shape, axis_point, attack_point, self)
	var at := attack_point.lerp(axis_point, 0.5) + Vector3(0, 0, 0.4)
	if target.damage_percent <= before:
		fx.burst(at, 5, 0.4, 0.16, ASH)
		return false
	hit_log[target] = blind
	total_dealt += target.damage_percent - before
	if blind:
		blind_dealt += target.damage_percent - before
		blind_hits += 1
		_blind_mark(at)
	else: fx.burst(at, 7, 0.55, 0.20, accent2)
	_on_struck(target, damage)
	return true

# A cracked-mirror star in his three colours, and a glassy ring.
func _blind_mark(at: Vector3) -> void:
	for i in 6:
		var a := PI * i / 3.0 + 0.3
		var dir := Vector3(cos(a), sin(a), 0)
		fx.streak(at + dir * 0.10, at + dir * (0.85 if i % 2 == 0 else 0.55), 0.06, 0.30, [GLASS, TEAL, MAUVE][i % 3])
	fx.ring(at, 0.12, 0.58, 0.24, LAVENDER)
	fx.flash(at, 0.30, 0.16, GLASS)
	SOUND.play(self, "quark_ring", -7.0)
	SOUND.play(self, "steel", -12.0)

# One hit on the nearest part of a target to a point (Glint's far end and About Face use it through hit_capsule's rules).
func _nearest_shape(target, point: Vector3) -> Array:
	var best := []; var gap := 1.0e9
	for shape in target.get_hurtbox_shapes():
		if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
		var cap := shape.shape as CapsuleShape3D
		var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
		var near := Geometry3D.get_closest_point_to_segment(point, shape.to_global(-half), shape.to_global(half))
		if near.distance_to(point) < gap: gap = near.distance_to(point); best = [shape, near]
	return best

func _top_of(target) -> float:
	var top := -1.0e9
	for shape in target.get_hurtbox_shapes():
		if shape is CollisionShape3D and not shape.disabled and shape.shape is CapsuleShape3D:
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			top = maxf(top, maxf(shape.to_global(half).y, shape.to_global(-half).y) + cap.radius)
	return top - target.global_position.y if top > -1.0e8 else 1.7

# ---------------- hooks ----------------
func _on_move_started() -> void:
	fired = false
	blocked = false
	ground_bound = is_grounded()
	hit_log.clear()

func _on_struck(_target: Node, _damage: float) -> void:
	# Looking Down: he bounces off whoever he lands on.
	if move_name == "LOOKING DOWN" and not is_grounded():
		velocity = Vector3(velocity.x * 0.4, float(kit.bounce), 0)
		fx.ring(global_position + Vector3(0, 0.05, 0.3), 0.2, 0.7, 0.2, TEAL)
		_end_move()
		attack_cooldown = 0.14
		jumps_used = mini(jumps_used, 1)

func _end_move() -> void:
	super()
	if _visual_root: _visual_root.visible = true

func _kit_reset() -> void:
	drift_spent = false
	face_wait = 0.0
	lens_on = 0.0
	lens_flash = 0.0
	blocked = false
	dazzled.clear()
	turned.clear()
	hit_log.clear()
	_stop_passing(true)
	if _visual_root: _visual_root.visible = true

# He cannot be hit while he is smoke.
func is_smoke() -> bool:
	if move_name != "Smoke Drift": return false
	var v: Dictionary = kit.smoke_drift
	return move_clock >= float(v.start) and move_clock < float(v.start) + float(v.travel)

func is_ledge_intangible() -> bool:
	return is_smoke() or super()

func _kit_tick(dt: float) -> void:
	if is_grounded(): drift_spent = false
	face_wait = maxf(0.0, face_wait - dt)
	lens_flash = maxf(0.0, lens_flash - dt * 4.5)
	lens_on = move_toward(lens_on, 1.0 if _cue() else 0.0, dt * 9.0)
	if is_smoke(): smoke_ticks += 1
	_visual_root.visible = not is_smoke()
	_stop_passing(false)

# What he has left on other fighters. Runs every tick, also while he is in hitlag or on a ledge.
func _watch_others(dt: float) -> void:
	# A dazzled opponent stays dazzled only while they are still reeling from the flash.
	for target in dazzled.keys():
		var row: Dictionary = dazzled[target]
		row.left -= dt
		if not is_instance_valid(target) or target.stocks != row.stocks or not target.controls_enabled or target.hitstun <= 0.0 or row.left <= 0.0: dazzled.erase(target)
	# A turned opponent is held facing the new way until the stumble ends; after that it is theirs again.
	for target in turned.keys():
		var row: Dictionary = turned[target]
		row.left -= dt
		if not is_instance_valid(target) or target.stocks != row.stocks or not target.controls_enabled or target.hitstun <= 0.0 or row.left <= 0.0 or (target.get("tumble") != null and target.tumble.active):
			turned.erase(target); continue
		if target.facing != row.face: target.facing = row.face

func _physics_process(dt: float) -> void:
	if poses and poses.skirt:
		var from := global_position + Vector3.UP * 0.6
		var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.0, collision_mask)
		ray.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		poses.skirt.floor_y = (global_position.y if is_grounded() else (hit.position.y if not hit.is_empty() and not hit.collider.is_in_group("fighters") else -1000.0)) + 0.05
	_watch_others(dt)
	_drive_special()
	super(dt)
	_dress()

# Everything drawn on him after the pose: lenses, the wait mark, the stars over a dazzled opponent.
func _dress() -> void:
	if _lens_root == null: return
	var live: bool = controls_enabled and stocks > 0 and visible and _visual_root.visible
	var level := maxf(lens_on, lens_flash)
	_lens_root.visible = live and level > 0.02
	if _lens_root.visible:
		var head := skeleton.find_bone(H + "Head")
		_lens_root.transform = skeleton.get_bone_global_pose(head) * skeleton.get_bone_global_rest(head).affine_inverse()
		_lens_mat.set_shader_parameter("power", lens_on)
		_lens_mat.set_shader_parameter("flash", lens_flash)
		for i in _flares.size():
			var f := _flares[i]
			var size := (0.105 + 0.035 * sin(frame_clock * 7.0 + i)) * lens_on + 0.32 * lens_flash
			f.scale = Vector3(maxf(size, 0.001), 0.006 + 0.02 * lens_flash, 0.004)
			f.rotation.z = PI * 0.5 * (i % 2) + PI * 0.25 + 0.25 * sin(frame_clock * 2.2)
			f.material_override.albedo_color = GLASS if lens_flash > 0.3 else (TEAL if i < 2 else MAUVE)
	_wait_mark.visible = live and face_wait > 0.0
	if _wait_mark.visible:
		_wait_mark.position = Vector3(0, 2.10, 0.1)
		var full := 1.0 - face_wait / float(kit.about_face.wait)
		for m in _wait_fill: m.scale = Vector3(0.085 * full, 0.085 * full, 0.012)
	var slot := 0
	for target in dazzled:
		if not is_instance_valid(target): continue
		var top: float = _top_of(target)
		for i in 3:
			if slot >= _stars.size(): break
			var s := _stars[slot]; slot += 1
			var a := frame_clock * 7.0 + TAU * i / 3.0
			s.visible = live
			s.global_position = target.global_position + Vector3(cos(a) * 0.34, top + 0.10 + 0.04 * sin(frame_clock * 9.0 + i), 0.25 + sin(a) * 0.2)
			s.rotation.z = frame_clock * 3.0 + i
	while slot < _stars.size(): _stars[slot].visible = false; slot += 1

# ---------------- normals ----------------
func _strike_point(d: Dictionary) -> Vector3:
	match move_name:
		"LOOSE CHAIN":      # the far end of the chain, on the floor
			return Vector3(global_position.x + move_heading * float(d.reach[1]), global_position.y + 0.14, 0.0)
		"LOOKING UP":       # the sole of the raised boot, straight over him
			return Vector3(global_position.x, maxf(bone_at("RightFoot").y, bone_at("RightToeBase").y) + float(d.offset[1]), 0.0)
	return super(d)

func _strike(d: Dictionary, hit: Array) -> void:
	match move_name:
		"LOOSE CHAIN":
			var y := global_position.y + float(d.height)
			hit_capsule(Vector3(global_position.x + move_heading * float(d.reach[0]), y, 0), Vector3(global_position.x + move_heading * float(d.reach[1]), y, 0), float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading)
		"LOOKING UP":
			var point := _strike_point(d)
			hit_capsule(Vector3(point.x, bone_at("Hips").y + 0.25, 0), point, float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), move_heading, true)
		_: super(d, hit)

func _show_strike(d: Dictionary, at: Vector3) -> void:
	match move_name:
		"COAT SNAP":
			fx.streak(Vector3(at.x - move_heading * 0.55, at.y + 0.05, 0.3), Vector3(at.x + move_heading * 0.50, at.y + 0.12, 0.3), 0.09, 0.20, MAUVE)
			fx.streak(Vector3(at.x - move_heading * 0.40, at.y - 0.06, 0.3), Vector3(at.x + move_heading * 0.44, at.y - 0.02, 0.3), 0.04, 0.24, TEAL)
			fx.burst(Vector3(at.x + move_heading * 0.42, at.y + 0.05, 0.35), 5, 0.42, 0.18, LAVENDER, Vector3(move_heading, 0.1, 0), 1.6)
		"COLLAR UP":
			var c := bone_at("Hips")
			for i in 4: _disc(Vector3(c.x, c.y + 0.32 * i, 0.3), 0.35, 1.0 - 0.17 * i, 0.24 + 0.03 * i, [MAUVE, TEAL, LAVENDER, GLASS][i], 0.035 * i)
		"LOOSE CHAIN":
			var y := global_position.y + 0.07
			fx.streak(Vector3(global_position.x + move_heading * 0.35, y, 0.35), Vector3(at.x, y, 0.35), 0.05, 0.20, GLASS)
			fx.dust(Vector3(at.x - move_heading * 0.2, global_position.y, 0), move_heading, 4)
		"SLIP PAST":
			fx.dust(global_position, -move_heading, 5)
			fx.streak(global_position + Vector3(-move_heading * 0.9, 0.12, 0.3), global_position + Vector3(move_heading * 0.7, 0.12, 0.3), 0.06, 0.24, LAVENDER)
		"SWIRL":
			var c := bone_at("Hips")
			_disc(Vector3(c.x, c.y - 0.05, 0.3), 0.35, 1.08, 0.26, MAUVE)
			_disc(Vector3(c.x, c.y - 0.05, 0.3), 0.30, 0.95, 0.30, TEAL, 0.05)
		"LOOKING UP":
			fx.ring(at + Vector3(0, 0.05, 0.3), 0.12, 0.40, 0.18, accent)
			fx.streak(Vector3(at.x, at.y - 0.7, 0.3), at + Vector3(0, 0.12, 0.3), 0.05, 0.18, TEAL)
		_: super(d, at)

# A ring lying almost flat, seen a little from above: the sweep of the hem round him.
func _disc(at: Vector3, from: float, to: float, life: float, color: Color, delay := 0.0) -> void:
	fx._add("ring", life, color, at, at, Vector3(from, minf(from, 0.5), from), Vector3(to, minf(to, 0.5) * 0.4, to), Basis(Vector3.RIGHT, 0.26), delay)

# A slide or a grounded drift never carries him off the stage: at a ledge he stops, and if he is
# still inside someone there he backs out the way he came.
func _inside_someone() -> bool:
	for other in passing:
		if is_instance_valid(other) and _sunk_into(other): return true
	return false

func _keep_on_stage(speed: float) -> float:
	if ground_bound and not blocked and not _floor_ahead(move_heading): blocked = true
	if not blocked: return speed
	return -move_heading * 6.5 if _inside_someone() and _floor_ahead(-move_heading) else 0.0

func _pass_through() -> void:
	for other in get_tree().get_nodes_in_group("fighters"):
		if other != self and other is CharacterBody3D and not other in passing:
			passing.append(other)
			add_collision_exception_with(other); other.add_collision_exception_with(self)

func _stop_passing(now: bool) -> void:
	if passing.is_empty(): return
	var travelling: bool = is_smoke() or (move_name == "SLIP PAST" and move_clock < 0.36) or (move_name == "Smoke Drift" and move_clock < float(kit.smoke_drift.start) + float(kit.smoke_drift.travel) + 0.05)
	if not now and travelling: return
	for i in range(passing.size() - 1, -1, -1):
		var other = passing[i]
		if not now and is_instance_valid(other) and _sunk_into(other): continue
		if is_instance_valid(other):
			remove_collision_exception_with(other); other.remove_collision_exception_with(self)
		passing.remove_at(i)

func _drive_normal() -> void:
	super()
	if move_name == "SLIP PAST" and hitstun <= 0:
		_pass_through()
		velocity.x = _keep_on_stage(velocity.x)

# ---------------- specials ----------------
func special(slot: String, _aim: Vector2) -> void:
	match slot:
		"neutral":
			begin_special("Glint", float(kit.glint.duration))
			if is_grounded(): velocity.x = 0.0
			SOUND.play(self, "quark_spark_up", -13.0, 0.06)
		"side":
			if drift_spent and not is_grounded(): return
			drift_spent = true
			smoke_ticks = 0
			begin_special("Smoke Drift", float(kit.smoke_drift.duration))
			SOUND.play(self, "shadow_dash", -10.0)
		"up":
			begin_special("Updraft", float(kit.updraft.duration))
			recovery_spent = true
			jumps_used = 2
			rise_from = global_position
			velocity = Vector3(facing * float(kit.updraft.drift), float(kit.updraft.rise), 0)
			SOUND.play(self, "wing_gust", -10.0)
		"down":
			if face_wait > 0.0:
				begin_special("Lenses Dim", float(kit.about_face.dim))
				SOUND.play(self, "quark_fizzle", -13.0)
			else:
				begin_special("About Face", float(kit.about_face.whiff))
				SOUND.play(self, "optic_charge", -13.0)
			if is_grounded(): velocity.x = 0.0

func _drive_special() -> void:
	if counter_hitstop > 0 or hitstun > 0 or move_name != "Smoke Drift": return
	var v: Dictionary = kit.smoke_drift
	if is_smoke():
		_pass_through()
		velocity = Vector3(_keep_on_stage(move_heading * float(v.speed)), 0.0, 0.0)
	elif move_clock >= float(v.start) + float(v.travel): velocity.x = move_toward(velocity.x, 0.0, 5.5)
	else: velocity = Vector3(0.0, maxf(velocity.y, 0.0), 0.0)

func smoke_puffs(at: Vector3, count: int, spread: float, rise: float, life := 0.42) -> void:
	for i in count:
		var roll := fposmod(sin(frame_clock * 77.7 + i * 12.9 + at.x * 3.1) * 43758.5, 1.0)
		var roll2 := fposmod(roll * 7.31 + 0.37 * i, 1.0)
		var c: Color = SMOKE[int(roll * 40.0 + i) % SMOKE.size()]
		var from := at + Vector3((roll - 0.5) * spread, (roll2 - 0.5) * spread * 1.7, 0.25 + 0.2 * roll2)
		var size := 0.07 + 0.09 * roll2
		fx._add("puff", life * (0.7 + 0.6 * roll), Color(c.lerp(ASH, 0.25), 0.34), from, from + Vector3((roll2 - 0.5) * 0.3, rise * (0.5 + roll), 0), Vector3(size * 1.3, size, size), Vector3(size * 2.6, size * 2.0, size * 2.0))
		if i % 3 == 0:      # a wisp
			var tip := from + Vector3((roll - 0.5) * 0.5, 0.25 + rise * 0.6, 0)
			fx.streak(from, tip, 0.035, life * 0.8, Color(c, 0.5))

func _tick_special(dt: float) -> void:
	match move_name:
		"Glint":
			if is_grounded(): velocity.x = 0.0
			if not fired and move_clock >= float(kit.glint.fire_at):
				fired = true
				_glint()
		"Smoke Drift":
			var v: Dictionary = kit.smoke_drift
			facing = move_heading
			if is_smoke():
				if move_beat < 0:
					move_beat = 0
					smoke_puffs(global_position + Vector3(0, 0.95, 0), 22, 0.85, 0.35, 0.5)
				smoke_puffs(global_position + Vector3(-move_heading * 0.2, 0.95, 0), 7, 0.95, 0.25)
			elif move_clock >= float(v.start) + float(v.travel) and move_beat < 1:
				move_beat = 1
				smoke_puffs(global_position + Vector3(0, 0.95, 0), 18, 0.8, 0.5, 0.5)
				fx.dust(global_position, -move_heading)
			if not fired and move_clock >= float(v.hit_at):
				fired = true
				# He reforms with the coat thrown open: it hits whoever is beside him.
				var heart := global_position + Vector3(0, 0.95, 0)
				struck.clear()
				hit_capsule(heart - Vector3(move_heading * float(v.trail), 0.1, 0), heart + Vector3(move_heading * 0.15, 0.1, 0), float(v.radius), float(v.damage), float(v.push), float(v.lift), move_heading, true)
				fx.ring(heart + Vector3(0, 0, 0.3), 0.2, float(v.radius) + 0.25, 0.24, MAUVE)
				fx.streak(heart + Vector3(-move_heading * float(v.trail), 0.0, 0.3), heart + Vector3(0, 0, 0.3), 0.30, 0.22, Color(MAUVE, 0.5))
				fx.ring(heart + Vector3(0, 0, 0.3), 0.2, float(v.radius) - 0.1, 0.28, TEAL, false, 0.04)
				SOUND.play(self, "spin_swing", -11.0)
		"Updraft":
			var v: Dictionary = kit.updraft
			if move_clock < float(v.lift_time): velocity.y = float(v.rise) * (1.0 - 0.6 * smoothstep(float(v.lift_time) * 0.6, float(v.lift_time), move_clock))
			_puff += dt
			if _puff > 0.03 and move_clock < 0.5:
				_puff = 0.0
				smoke_puffs(Vector3(global_position.x, lerpf(rise_from.y, global_position.y, 0.55) + 0.1, 0), 6, 0.6, 0.7, 0.55)
				smoke_puffs(Vector3(global_position.x, global_position.y + 0.05, 0), 3, 0.5, 0.3, 0.4)
			var phase := int(move_clock / float(v.beat))
			if phase != move_beat and phase < 3:
				move_beat = phase
				struck.clear()
			if phase < 3:
				var last := phase == 2
				var lean := Vector3(move_heading * float(v.ahead), 0, 0)      # the column leans the way he faces
				hit_capsule(rise_from + lean + Vector3.UP * 0.5, global_position + lean + Vector3.UP * 1.5, float(v.radius), float(v.last_damage) if last else float(v.damage), float(v.last_push) if last else float(v.push), 2.2, move_heading, true)
		"About Face":
			if is_grounded(): velocity.x = 0.0
			if not fired and move_clock >= float(kit.about_face.fire_at):
				fired = true
				_about_face()
		"Lenses Dim":
			if is_grounded(): velocity.x = 0.0

# Light off the shard, down a thin line. Whoever is looking at him is dazzled.
func _glint() -> void:
	var v: Dictionary = kit.glint
	var hand := bone_at("RightHand")
	var from := Vector3(hand.x + facing * 0.16, hand.y + 0.14, 0)
	var to := Vector3(global_position.x + facing * float(v.length), from.y - float(v.drop), 0)      # four metres from where he stands
	struck.clear(); hit_log.clear()
	hit_capsule(from, to, float(v.radius), float(v.damage), float(v.push), float(v.lift), facing)
	for target in hit_log:
		if not hit_log[target]: _dazzle(target, float(v.dazzle))
	var lit := Vector3(0, 0, 0.32)
	fx.streak(from + lit, to + lit, 0.060, 0.26, GLASS)
	fx.streak(from + lit + Vector3(0, 0.035, 0), to + lit + Vector3(0, 0.02, 0), 0.022, 0.32, TEAL)
	fx.streak(from + lit - Vector3(0, 0.035, 0), to + lit - Vector3(0, 0.02, 0), 0.022, 0.32, MAUVE)
	fx.flash(from + lit, 0.26, 0.20, GLASS)
	for i in 4: fx.streak(from + lit, from + lit + Vector3(cos(PI * 0.5 * i + 0.4), sin(PI * 0.5 * i + 0.4), 0) * 0.42, 0.035, 0.22, GLASS)
	SOUND.play(self, "optic_fire", -12.0)

func _dazzle(target, seconds: float) -> void:
	if not is_instance_valid(target) or target.stocks <= 0 or not target.controls_enabled: return
	target.hitstun = maxf(target.hitstun, seconds)
	dazzled[target] = {"left": seconds, "stocks": target.stocks}
	var at: Vector3 = target.global_position + Vector3(0, _top_of(target) - 0.15, 0.35)
	fx.flash(at, 0.42, 0.22, GLASS)
	for i in 4: fx.streak(at, at + Vector3(cos(PI * 0.5 * i + 0.78), sin(PI * 0.5 * i + 0.78), 0) * 0.5, 0.05, 0.26, GLASS if i % 2 else TEAL)
	SOUND.play(self, "quark_spark", -11.0)

# Both lenses flash white. A close opponent in front of him is turned to face the other way and stumbles.
func _about_face() -> void:
	var v: Dictionary = kit.about_face
	lens_flash = 1.0
	face_wait = float(v.wait)
	var eyes := bone_at("Head") + Vector3(facing * 0.12, 0.09, 0)
	struck.clear(); hit_log.clear()
	for target in get_tree().get_nodes_in_group("fighters"):
		if not can_hit(target): continue
		var gap: Vector3 = target.global_position - global_position
		if gap.x * facing <= 0.0 or absf(gap.x) > float(v.reach) + float(v.radius) or absf(gap.y) > 1.3: continue
		var found := _nearest_shape(target, eyes)
		if found.is_empty(): continue
		struck.append(target)
		if _land(target, float(v.damage), Vector3(facing, 0.1, 0), float(v.push), found[0], found[1], eyes): _turn_round(target, float(v.stumble))
	var lit := eyes + Vector3(0, 0, 0.35)
	fx.flash(lit, 0.34, 0.22, GLASS)
	for i in 6: fx.streak(lit, lit + Vector3(cos(PI * i / 3.0), sin(PI * i / 3.0), 0) * (0.75 if i % 3 == 0 else 0.42), 0.05, 0.26, [GLASS, TEAL, MAUVE][i % 3])
	fx.ring(lit, 0.15, 0.70, 0.22, Color(LAVENDER, 0.7))
	SOUND.play(self, "optic_fire", -9.0)
	if not hit_log.is_empty():
		move_length = float(v.duration)
		attack_cooldown = maxf(0.0, float(v.duration) - move_clock)

# The turn goes through the fighter's own facing, the value all of its own code reads. Its drawn body is not touched.
func _turn_round(target, stumble: float) -> void:
	if not is_instance_valid(target) or target.stocks <= 0 or not target.controls_enabled: return
	if target.get("tumble") != null and target.tumble.active: return      # already launched: the flight is theirs
	var face: float = -1.0 if float(target.facing) > 0.0 else 1.0
	target.facing = face
	target.hitstun = maxf(target.hitstun, stumble)
	turned[target] = {"face": face, "left": stumble, "stocks": target.stocks}
	var at: Vector3 = target.global_position + Vector3(0, _top_of(target) * 0.55, 0.35)
	fx.ring(at, 0.75, 0.25, 0.24, GLASS)
	fx.streak(at - Vector3(face * 0.5, -0.15, 0), at + Vector3(face * 0.5, 0.15, 0), 0.05, 0.24, TEAL)
	fx.streak(at + Vector3(face * 0.5, 0.15, 0), at + Vector3(face * 0.28, 0.36, 0), 0.05, 0.24, TEAL)
	fx.streak(at + Vector3(face * 0.5, 0.15, 0), at + Vector3(face * 0.28, -0.06, 0), 0.05, 0.24, TEAL)
