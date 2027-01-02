extends "res://newcomers/kit_fighter.gd"
## Tinuviel dances and sings under the stars. She carries one star over her open hand.
## Enchantment: every special that hits hangs a sleepy star over that opponent (three at most,
## and they fade if she leaves them alone). Lullaby sings a starred opponent to sleep, longer for
## each star, and takes the stars back.
## She is light: she falls slowly unless the player holds down.

const GOLD := Color(1.0, 0.80, 0.34)
const MOON := Color(0.70, 0.82, 1.0)
const DUSK := Color(0.50, 0.40, 1.0)
const STAR = preload("res://newcomers/tinuviel/star.gd")
var stars := {}                  # opponent -> {"n": stars hung, "left": seconds until they fade}
var fired := false
var starred: Array = []          # opponents this special has already given a star
var rise_from := Vector3.ZERO
var glow := 0.0                  # how brightly the gold stars of her gown are lit, 0-1
var drifting := false            # falling slowly this tick
var _shimmer: ShaderMaterial
var _palm_star: Node3D
var _moon: MeshInstance3D
var _hung: Array[Node3D] = []
var _motes := 0.0

func _init() -> void:
	super()
	accent = MOON
	accent2 = GOLD

func _setup_poses() -> void:
	var P = preload("res://newcomers/tinuviel/poses.gd")
	poses = preload("res://newcomers/tinuviel/body.gd").new()
	poses.setup(self)
	poses.stand = P.STAND.duplicate()
	poses.rise = P.RISE.duplicate()
	poses.fall = P.FALL.duplicate()
	poses.hurt.merge(P.HURT, true)
	poses.tumble = P.TUMBLE.duplicate()      # launched: laid out, so her legs stay inside the gown
	poses.hop_up = P.HOP_UP.duplicate()      # the mid-air jump: knees only as high as the gown allows
	poses.land.merge(P.LAND, true)
	poses.crouch.merge(P.CROUCH, true)
	poses.carry = P.CARRY.duplicate()
	poses.moves = P.moves()
	poses.low_moves = ["NIPHREDIL", "Lullaby"]
	poses.body_feet = {"PIROUETTE": true, "STARWHEEL": true, "Hair Lash": true}
	poses.gait.merge({"bounce": 1.25, "sway": 0.8}, true)
	if poses.skirt:
		poses.skirt = preload("res://newcomers/tinuviel/gown.gd").new()
		poses.skirt.setup(self, skeleton)
		poses.skirt.thick = Vector3(0.125, 0.105, 0.066)

func _ready() -> void:
	super()
	# The gold stars printed on her gown can light up.
	_shimmer = ShaderMaterial.new()
	_shimmer.shader = preload("res://newcomers/tinuviel/star_glow.gdshader")
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if mat is BaseMaterial3D and mat.albedo_texture:
				_shimmer.set_shader_parameter("print", mat.albedo_texture)
				mat.next_pass = _shimmer
	_palm_star = _star_node(0.085, GOLD)
	_palm_star.name = "PalmStar"
	add_child(_palm_star)
	_moon = MeshInstance3D.new()
	_moon.name = "Moon"
	_moon.mesh = _crescent()
	_moon.material_override = FX.material(MOON)
	_moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moon.top_level = true
	_moon.visible = false
	add_child(_moon)
	for i in 3 * int(kit.star.max):
		var s := _star_node(0.13, GOLD)
		s.name = "HungStar%d" % i
		s.visible = false
		add_child(s)
		_hung.append(s)

# A four-pointed star with a soft heart.
func _star_node(size: float, color: Color) -> Node3D:
	var root := Node3D.new()
	root.top_level = true
	for part in [["shard", 0.0, Vector3(2.0, 0.20, 0.03)], ["shard", PI * 0.5, Vector3(2.0, 0.20, 0.03)], ["shard", PI * 0.25, Vector3(0.9, 0.12, 0.03)], ["shard", PI * 0.75, Vector3(0.9, 0.12, 0.03)], ["ball", 0.0, Vector3(0.30, 0.30, 0.2)], ["ball", 0.0, Vector3(1.0, 1.0, 0.2)]]:
		var node := MeshInstance3D.new()
		node.mesh = fx.meshes[part[0]]
		node.material_override = FX.material(Color(color, 0.10) if (part[2] as Vector3).x == 1.0 else (Color.WHITE if part[0] == "ball" else color))
		node.rotation.z = part[1]
		node.scale = part[2] * size
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	return root

func _crescent() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 33:
		var a := lerpf(-2.25, 2.25, i / 32.0) - PI * 0.5      # open side up: a cradle
		var out := Vector3(cos(a), sin(a), 0)
		var inner := Vector3(cos(a) * 0.80, sin(a) * 0.80 + 0.34, 0)
		st.add_vertex(out); st.add_vertex(out.lerp(inner, clampf(1.0 - absf(i - 16) / 16.5, 0.0, 1.0) * 0.9 + 0.02))
	return st.commit()

# ---------------- stars ----------------
func twinkle(at: Vector3, size: float, color: Color, life := 0.24, delay := 0.0) -> void:
	at += Vector3(0, 0, 0.32)
	for i in 4:
		var k := 1.0 if i < 2 else 0.5
		fx._add("shard", life, color, at, at, Vector3(size * 2.0 * k, size * 0.18 * k, 0.02), Vector3(size * 0.5 * k, 0.008, 0.02), Basis(Vector3.BACK, PI * (0.5 * i if i < 2 else 0.25 + 0.5 * i)), delay)
	fx._add("ball", life * 0.7, Color(1, 1, 1, 0.85), at, at, Vector3.ONE * size * 0.22, Vector3.ONE * size * 0.06, Basis.IDENTITY, delay)

func star_count(target) -> int:
	return int(stars[target].n) if stars.has(target) else 0

func hang_star(target) -> void:
	if not is_instance_valid(target) or target == self: return
	var had := star_count(target)
	stars[target] = {"n": mini(had + 1, int(kit.star.max)), "left": float(kit.star.life)}
	glow = 1.0
	twinkle(target.global_position + Vector3(0, 2.0, 0), 0.34, GOLD, 0.30)
	SOUND.play(self, "quark_ring", -15.0)

func _on_move_started() -> void:
	fired = false
	starred.clear()

func _on_struck(target: Node, _damage: float) -> void:
	if move_name in ["Hair Lash", "Moonrise"] and not target in starred:
		starred.append(target)
		hang_star(target)

func _kit_reset() -> void:
	stars.clear()
	fired = false
	glow = 0.0
	drifting = false
	if is_instance_valid(_moon): _moon.visible = false

func _kit_tick(dt: float) -> void:
	for target in stars.keys():
		if not is_instance_valid(target) or target.stocks <= 0 or not target.controls_enabled: stars.erase(target); continue
		stars[target].left -= dt
		if stars[target].left <= 0.0: stars.erase(target)
	glow = move_toward(glow, 0.0, dt * 1.3)
	# Light as a leaf: she drifts down unless the player pulls her down.
	var cap := float(kit.float.fall)
	drifting = not is_grounded() and velocity.y < -cap and hitstun <= 0.0 and not crouch_held and controls_enabled and not normal().has("dive") and not (tumble != null and tumble.active)
	if drifting:
		velocity.y = -cap
		_motes += dt
		if _motes > 0.09:
			_motes = 0.0
			var at := global_position + Vector3(0.25 * sin(frame_clock * 9.0), 0.25, 0.3)
			fx._add("shard", 0.34, Color(GOLD, 0.8), at, at + Vector3(0, 0.5, 0), Vector3(0.05, 0.05, 0.02), Vector3(0.01, 0.01, 0.02), Basis(Vector3.BACK, PI * 0.25))

func _physics_process(dt: float) -> void:
	if poses and poses.skirt:
		var from := global_position + Vector3.UP * 0.6
		var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.6, collision_mask)
		ray.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		poses.skirt.floor_y = global_position.y if is_grounded() else (hit.position.y if not hit.is_empty() and not hit.collider.is_in_group("fighters") else -1000.0)
	super(dt)
	_dress()      # also after a ledge pose, which skips the usual one

# Everything that is drawn on her after the pose: the star in her palm, the gown, hung stars.
func _dress() -> void:
	if _shimmer == null: return
	var live: bool = controls_enabled and stocks > 0 and visible
	var total := 0
	var slot := 0
	for target in stars:
		var n: int = stars[target].n
		total += n
		var blink := float(stars[target].left) < 2.0 and fmod(frame_clock, 0.24) < 0.10
		for i in n:
			if slot >= _hung.size(): break
			var s := _hung[slot]; slot += 1
			var angle := frame_clock * 2.4 + TAU * i / n
			s.visible = live and not blink
			s.global_position = target.global_position + Vector3(cos(angle) * 0.40, 2.12 + 0.04 * sin(frame_clock * 3.0 + i), sin(angle) * 0.40)
			s.rotation.z = frame_clock * 1.5
	while slot < _hung.size(): _hung[slot].visible = false; slot += 1
	var singing := move_name == "Lullaby"
	var level := clampf(0.10 + 0.22 * total + 0.9 * glow + (0.5 + 0.4 * sin(frame_clock * 16.0) if singing else 0.0), 0.0, 1.6)
	_shimmer.set_shader_parameter("level", level if live else 0.0)
	var carried := float(poses._pose_feet.get("palm", 0.0)) if poses._pose_feet is Dictionary else 0.0
	var shown: bool = live and not (move_name == "Starfall" and fired) and not (move_name == "NIPHREDIL" and move_clock > 0.12 and move_clock < 0.36)
	_palm_star.visible = shown
	if shown:
		var hand := bone_at("RightHand"); var tip := hand + (hand - bone_at("RightForeArm")).normalized() * 0.11
		_palm_star.global_position = tip + Vector3(0, 0.11 if carried > 0.3 else 0.0, 0.22)
		_palm_star.scale = Vector3.ONE * (1.0 + 0.10 * sin(frame_clock * 5.0) + 0.25 * total + 0.5 * glow)
		_palm_star.rotation.z = 0.35 * sin(frame_clock * 1.3)
	_moon.visible = live and move_name == "Moonrise" and move_clock > 0.05
	if _moon.visible:
		var grow := smoothstep(0.05, 0.22, move_clock) * (1.0 - smoothstep(float(kit.moonrise.duration) - 0.2, float(kit.moonrise.duration), move_clock))
		_moon.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * maxf(grow, 0.01)), global_position + Vector3(0, 0.62, -0.25))
		_moon.material_override.albedo_color = Color(MOON, 0.85 * grow)

# ---------------- normals ----------------
# Niphredil come up out of the ground around her feet, not from her hand.
func _strike_point(d: Dictionary) -> Vector3:
	if move_name != "NIPHREDIL": return super(d)
	return Vector3(global_position.x, global_position.y + 0.30, 0.0)

func _show_strike(d: Dictionary, at: Vector3) -> void:
	match move_name:
		"NIPHREDIL":
			for side in [-1.0, 1.0]:
				for i in 3:
					var x: float = side * (0.52 + 0.30 * i)
					twinkle(global_position + Vector3(x, 0.16 + 0.10 * (i % 2), 0), 0.20 - 0.03 * i, Color.WHITE if i % 2 else GOLD, 0.34, 0.04 * i)
					fx._add("shard", 0.30, Color(0.55, 0.9, 0.6, 0.9), global_position + Vector3(x, 0.02, 0.3), global_position + Vector3(x, 0.10, 0.3), Vector3(0.02, 0.02, 0.02), Vector3(0.02, 0.20, 0.02), Basis.IDENTITY, 0.04 * i)
			fx.ring(global_position + Vector3.UP * 0.04, 0.3, 1.25, 0.34, MOON, true)
			var palm := bone_at("RightHand")
			fx.streak(palm + Vector3(0, 0, 0.3), Vector3(palm.x, global_position.y + 0.02, 0.3), 0.07, 0.26, GOLD)
		"PIROUETTE", "STARWHEEL":
			var c := bone_at("Spine1")
			for i in 6: twinkle(c + Vector3(cos(TAU * i / 6.0) * 0.85, sin(TAU * i / 6.0) * 0.5 - 0.1, 0), 0.13, GOLD if i % 2 else MOON, 0.26, 0.02 * i)
			fx.ring(Vector3(c.x, c.y - 0.15, 0.3), 0.4, 1.0, 0.22, MOON)
		"FIRST STAR", "CORONA":
			twinkle(at, 0.42, GOLD, 0.30)
			if move_name == "CORONA":
				for i in 5: twinkle(at + Vector3(cos(PI * i / 4.0) * 0.5, sin(PI * i / 4.0) * 0.28, 0), 0.12, MOON, 0.26, 0.02 * i)
		"TRESSES":
			fx.ring(at + Vector3(0, 0, 0.3), 0.15, float(d.radius), 0.18, DUSK)
			twinkle(at, 0.16, GOLD, 0.22)
		_:
			twinkle(at, float(d.radius) * 0.8, GOLD)

# ---------------- specials ----------------
func special(slot: String, _aim: Vector2) -> void:
	match slot:
		"neutral":
			begin_special("Starfall", float(kit.starfall.duration))
			if is_grounded(): velocity.x = 0.0
			SOUND.play(self, "quark_spark_up", -12.0, 0.05)
		"side":
			begin_special("Hair Lash", float(kit.hair_lash.duration))
			if is_grounded(): velocity.x = 0.0
			SOUND.play(self, "cane_swing", -9.0, 0.10)
		"up":
			begin_special("Moonrise", float(kit.moonrise.duration))
			recovery_spent = true
			jumps_used = 2
			rise_from = global_position
			velocity = Vector3(facing * float(kit.moonrise.drift), float(kit.moonrise.rise), 0)
			fx.ring(global_position + Vector3.UP * 0.06, 0.2, 0.9, 0.30, MOON, true)
			SOUND.play(self, "quark_leap", -11.0)
		"down":
			begin_special("Lullaby", float(kit.lullaby.duration))
			SOUND.play(self, "slumber", -10.0, 0.16)

func _tick_special(_dt: float) -> void:
	match move_name:
		"Starfall":
			if is_grounded(): velocity.x = 0.0
			if not fired and move_clock >= float(kit.starfall.fire_at):
				fired = true
				_fire_star()
		"Hair Lash":
			var v: Dictionary = kit.hair_lash
			facing = move_heading
			if is_grounded(): velocity.x = 0.0
			if move_clock >= float(v.from) and move_clock <= float(v.to):
				var root := global_position + Vector3(move_heading * 0.35, 1.22, 0)
				var tip := global_position + Vector3(move_heading * float(v.reach), 1.05, 0)
				hit_capsule(root, tip, float(v.radius), float(v.damage), float(v.push), float(v.lift), move_heading)
				# The lash itself: a dark ribbon out to its full reach, lit at the tip.
				var u := smoothstep(float(v.from) - 0.03, float(v.from) + 0.05, move_clock)
				var end := root.lerp(tip, u) + Vector3(0, 0.25 * sin(PI * u), 0.3)
				fx.ribbon_point(end - Vector3(move_heading * 0.9 * u, 0.10, 0), end, DUSK, 0.16)
				if not fired and u >= 1.0:
					fired = true
					twinkle(tip, 0.26, GOLD, 0.26)
		"Moonrise":
			var v: Dictionary = kit.moonrise
			if move_clock < float(v.lift_time): velocity.y = float(v.rise) * (1.0 - 0.6 * smoothstep(float(v.lift_time) * 0.6, float(v.lift_time), move_clock))
			var phase := int(move_clock / float(v.beat))
			if phase != move_beat and phase < 3:
				move_beat = phase
				struck.clear()
				fx.ring(global_position + Vector3(0, 0.1, 0), 0.2, float(v.radius), 0.26, MOON if phase < 2 else GOLD, true)
			if phase < 3:
				var last := phase == 2
				hit_capsule(rise_from + Vector3.UP * 0.5, global_position + Vector3.UP * 1.6, float(v.radius), float(v.last_damage) if last else float(v.damage), float(v.last_push) if last else float(v.push), 2.2, move_heading, true)
		"Lullaby":
			if is_grounded(): velocity.x = 0.0
			if not fired and move_clock >= float(kit.lullaby.fire_at):
				fired = true
				_sing()

func _fire_star() -> void:
	var v: Dictionary = kit.starfall
	var shot := STAR.new()
	shot.source = self
	shot.direction = facing
	shot.color = GOLD
	shot.speed = float(v.speed); shot.fall = float(v.fall)
	shot.damage = float(v.damage); shot.push = float(v.push); shot.lift = float(v.lift)
	shot.lifetime = float(v.lifetime)
	shot.drawing = _star_node(0.26, GOLD)
	shot.drawing.top_level = false
	shot.on_hit = func(t): hang_star(t)
	get_parent().add_child(shot)
	var at := Vector3(global_position.x + facing * float(v.ahead), global_position.y + float(v.up), 0)
	shot.global_position = at
	twinkle(at, 0.34, GOLD, 0.22)

func _sing() -> void:
	var v: Dictionary = kit.lullaby
	var reach := float(v.range)
	var heart := global_position + Vector3(0, 0.75, 0)
	struck.clear()
	hit_capsule(heart - Vector3(reach * 0.55, 0, 0), heart + Vector3(reach * 0.55, 0, 0), reach * 0.45, float(v.damage), float(v.push), 0.25, move_heading, true)
	for target in struck.duplicate():
		var n := star_count(target)
		if n > 0 and target.apply_sleep(self, n * float(kit.star.sleep_each)):
			stars.erase(target)
			twinkle(target.global_position + Vector3(0, 1.9, 0), 0.4, MOON, 0.4)
	var mouth := bone_at("Head") + Vector3(0, 0.08, 0.3)
	for i in 3: fx.ring(mouth, 0.15, reach * (0.55 + 0.22 * i), 0.50 + 0.08 * i, DUSK if i % 2 else MOON, false, 0.10 * i)
	fx.ring(global_position + Vector3.UP * 0.05, 0.3, reach, 0.5, MOON, true)
	for i in 6: twinkle(mouth + Vector3((i - 2.5) * 0.5, 0.25 + 0.2 * (i % 2), 0), 0.10, GOLD if i % 2 else MOON, 0.5, 0.06 * i)
	glow = 1.0
