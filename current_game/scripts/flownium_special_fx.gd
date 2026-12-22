extends Node3D
# Mike 12-19: Flownium's specials "still need better effects" -> all three of: bigger brighter jets with a trail,
# a burst when the move fires, a proper cannon shot for Neutral B; keep it cyan.
# Drawn effects only. Nothing here is a hit area and nothing here changes timing, travel or damage: the jets' contact,
# the shot and its damage stay in bobo_thruster_effect.gd / bobo_charge_shot.gd. Flownium only (added by flownium_player.gd).
const CORE := Color(0.85, 1.0, 1.0)
const CYAN := Color(0.1, 0.8, 1.0)
const JET_LENGTH := 2.1
const GHOSTS := 10
const GHOST_EVERY := 0.035
const GHOST_LIFE := 0.28
const RING_LIFE := 0.30
var actor
var jets: Array = []        # [core, glow] per hand
var ghosts: Array = []      # {node, material, age, stretch}
var rings: Array = []       # {node, material, age, grow}
var flash: MeshInstance3D
var flash_age := 9.0
var halo: MeshInstance3D
var gather: MeshInstance3D
var clock := 0.0
var ghost_wait := 0.0
var ghost_next := 0
var was_powered := false
var was_fired := false

func glow_material(color: Color, alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	return m
func part(id: String, mesh: Mesh, color: Color, alpha: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = id; node.mesh = mesh; node.top_level = true
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = glow_material(color, alpha)
	node.hide(); add_child(node)
	return node
func cone(near: float, far: float) -> CylinderMesh:
	var c := CylinderMesh.new(); c.height = 1.0; c.bottom_radius = near; c.top_radius = far; c.radial_segments = 14; c.rings = 1
	return c
func torus() -> TorusMesh:
	var t := TorusMesh.new(); t.inner_radius = 0.34; t.outer_radius = 0.44; t.rings = 24; t.ring_segments = 8
	return t
func ball(radius: float) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = radius; s.height = radius * 2.0; s.radial_segments = 16; s.rings = 8
	return s
## Scales a basis along its own axes (Basis.scaled would scale along the world's).
func stretch(basis: Basis, by: Vector3) -> Basis: return basis * Basis.from_scale(by)
## Basis whose Y axis points along dir.
func aim(dir: Vector3) -> Basis:
	if dir.dot(Vector3.UP) < -0.999: return Basis(Vector3.RIGHT, PI)
	if dir.dot(Vector3.UP) > 0.999: return Basis.IDENTITY
	return Basis(Quaternion(Vector3.UP, dir.normalized()))

func _ready() -> void:
	actor = get_parent()
	process_priority = 110 # after flownium_look.gd has posed the visible model
	for i in 2:
		jets.append([part("JetCore%d" % i, cone(0.10, 0.015), CORE, 0.9), part("JetGlow%d" % i, cone(0.30, 0.05), CYAN, 0.38)])
	for i in GHOSTS:
		var node := part("Ghost%d" % i, ball(0.5), CYAN, 0.0)
		ghosts.append({"node": node, "material": node.material_override, "age": 9.0, "basis": Basis.IDENTITY})
	for i in 3:
		var node := part("Ring%d" % i, torus(), CORE, 0.0)
		rings.append({"node": node, "material": node.material_override, "age": 9.0, "grow": 2.2})
	flash = part("MuzzleFlash", ball(0.5), CORE, 0.0)
	halo = part("ChargeHalo", ball(0.5), CYAN, 0.0)
	gather = part("ChargeGather", torus(), CORE, 0.0)

func ring(at: Vector3, axis: Vector3, grow: float) -> void:
	var oldest: Dictionary = rings[0]
	for r in rings:
		if r.age > oldest.age: oldest = r
	oldest.age = 0.0; oldest.grow = grow
	oldest.node.global_transform = Transform3D(aim(axis), at)
	oldest.node.show()

func _process(delta: float) -> void:
	clock += delta
	var move: String = actor.special_move
	var effect = actor.special_effect
	var powered: bool = effect != null and move in ["up", "side"] and effect.powered(actor)
	var travel := Vector3.UP if move == "up" else Vector3(actor.special_facing, 0, 0)
	var centre: Vector3 = actor.global_position + Vector3.UP * 0.85
	# 1. Jets: long, bright, tapered, from the visible hands, pointing away from where he is going.
	for i in 2:
		var core: MeshInstance3D = jets[i][0]; var glow: MeshInstance3D = jets[i][1]
		core.visible = powered; glow.visible = powered
		if not powered: continue
		var hand: Vector3 = actor.visual_emitter("LeftHand" if i == 0 else "RightHand", move)
		var length := JET_LENGTH * (1.0 + 0.10 * sin(clock * 47.0 + i * 1.7))
		var basis := stretch(aim(-travel), Vector3(1, length, 1))
		core.global_transform = Transform3D(basis, hand - travel * length * 0.5)
		glow.global_transform = Transform3D(stretch(basis, Vector3(1.0 + 0.12 * sin(clock * 31.0 + i), 1, 1.0 + 0.12 * sin(clock * 31.0 + i))), hand - travel * length * 0.5)
	# 1b. Trail: fading cyan afterimages left behind him (a streak on Side B, a column on Up B).
	ghost_wait -= delta
	if powered and ghost_wait <= 0.0:
		ghost_wait = GHOST_EVERY
		var g: Dictionary = ghosts[ghost_next]; ghost_next = (ghost_next + 1) % GHOSTS
		g.age = 0.0
		g.basis = stretch(aim(travel), Vector3(0.75, 1.9, 0.75))
		g.node.global_transform = Transform3D(g.basis, centre)
		g.node.show()
	for g in ghosts:
		if g.age >= GHOST_LIFE:
			g.node.hide(); continue
		g.age += delta
		var u: float = clampf(g.age / GHOST_LIFE, 0, 1)
		g.material.albedo_color.a = 0.34 * (1.0 - u)
		g.node.global_basis = stretch(g.basis, Vector3(1.0 - 0.45 * u, 1.0 + 0.5 * u, 1.0 - 0.45 * u))
	# 2. Burst the moment the move fires: a ring behind him (Side B) or under his feet (Up B).
	if powered and not was_powered:
		# The game is seen from the side, so the Side B rings face the camera (a ring around his travel line would be a thin line).
		ring(centre - travel * 0.5 if move == "side" else actor.global_position + Vector3.UP * 0.1, Vector3.BACK if move == "side" else travel, 2.6)
		ring(centre - travel * 0.9 if move == "side" else actor.global_position - Vector3.UP * 0.25, Vector3.BACK if move == "side" else travel, 1.6)
	was_powered = powered
	for r in rings:
		if r.age >= RING_LIFE:
			r.node.hide(); continue
		r.age += delta
		var u: float = clampf(r.age / RING_LIFE, 0, 1)
		var s: float = lerpf(0.35, r.grow, 1.0 - (1.0 - u) * (1.0 - u))
		r.node.scale = Vector3(s, 1.0, s)
		r.material.albedo_color.a = 0.95 * (1.0 - u)
	# 3. Neutral B: glow gathering on the gauntlet while he charges, a muzzle flash when it fires, a shaped bolt.
	var charging: bool = move == "neutral_charge" or (move == "neutral_release" and not actor.special_fired)
	halo.visible = charging; gather.visible = charging
	if charging:
		var power: float = actor.special_power if move == "neutral_release" else clampf(actor.charge_time / actor.MAX_CHARGE_TIME, 0, 1)
		var muzzle: Vector3 = actor.visual_emitter("LeftHand", "neutral")
		var pulse := 1.0 + 0.12 * sin(clock * (14.0 + 16.0 * power))
		halo.global_transform = Transform3D(stretch(Basis.IDENTITY, Vector3.ONE * lerpf(0.5, 1.5, power) * pulse), muzzle)
		halo.material_override.albedo_color.a = lerpf(0.22, 0.5, power)
		var period: float = lerpf(0.5, 0.22, power)
		var u: float = fposmod(clock, period) / period # rings closing in on the gauntlet, faster as the charge builds
		var s: float = lerpf(2.4, 0.5, u)
		gather.global_transform = Transform3D(stretch(aim(Vector3.BACK), Vector3(s, 1, s)), muzzle)
		gather.material_override.albedo_color.a = lerpf(0.0, 0.85, u)
	var fired: bool = move == "neutral_release" and actor.special_fired
	if fired and not was_fired:
		var muzzle: Vector3 = actor.visual_emitter("LeftHand", "neutral")
		flash_age = 0.0
		flash.global_position = muzzle + Vector3(actor.special_facing * 0.25, 0, 0)
		flash.show()
		ring(muzzle + Vector3(actor.special_facing * 0.3, 0, 0), Vector3.BACK, lerpf(1.3, 2.4, actor.special_power))
	was_fired = fired
	if flash_age < 0.14:
		flash_age += delta
		var u: float = clampf(flash_age / 0.14, 0, 1)
		flash.scale = Vector3.ONE * lerpf(0.5, 1.9, u)
		flash.material_override.albedo_color.a = 0.9 * (1.0 - u)
	else: flash.hide()
	for shot in actor.special_shots:
		if is_instance_valid(shot) and not shot.has_meta("flownium_bolt"): dress_shot(shot)

## Turns the plain projectile ball into a cannon bolt: bright core, cyan shell, tail. The ball itself (and its hit) is untouched.
func dress_shot(shot) -> void:
	shot.set_meta("flownium_bolt", true)
	var size: float = lerpf(0.75, 1.35, shot.power)
	var along := aim(Vector3(shot.direction, 0, 0))
	var core := MeshInstance3D.new(); core.mesh = ball(0.17); core.material_override = glow_material(CORE, 0.95)
	var shell := MeshInstance3D.new(); shell.mesh = ball(0.30); shell.material_override = glow_material(CYAN, 0.42)
	var tail := MeshInstance3D.new(); tail.mesh = cone(0.24, 0.0); tail.material_override = glow_material(CYAN, 0.36)
	for node in [core, shell, tail]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shot.add_child(node)
	# A comet: stretched bright head, cyan shell, and a long tail that starts inside the head and thins out behind it.
	core.transform = Transform3D(stretch(along, Vector3(size, 2.6 * size, size)), Vector3.ZERO)
	shell.transform = Transform3D(stretch(along, Vector3(size, 2.4 * size, size)), Vector3.ZERO)
	tail.transform = Transform3D(stretch(aim(Vector3(-shot.direction, 0, 0)), Vector3(size, 2.2 * size, size)), Vector3(-shot.direction * 1.25 * size, 0, 0))
