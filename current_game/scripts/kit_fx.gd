extends Node3D
# Pooled, presentation-only effects for fighters posed in code (Fleety, Quark) and the
# shared jump and landing dust. Nothing here queries, moves or damages anyone.
# World-anchored: an effect stays where it happened instead of following the fighter.

const MAX_LIVE := 72
var live: Array[Dictionary] = []
var pools := {"ring": [], "shard": [], "ball": [], "puff": [], "coin": []}
var meshes := {}
# A ribbon that follows the striking limb. Each entry is {inner, outer, age}.
var ribbon: Array[Dictionary] = []
var ribbon_life := 0.12
var ribbon_color := Color.WHITE
var _ribbon_node: MeshInstance3D
var _edge_node: MeshInstance3D
var fired := {}   # counts by kind, for tests

func _init() -> void:
	name = "KitFx"
	top_level = true
	var ring := TorusMesh.new()
	ring.inner_radius = 0.9; ring.outer_radius = 1.0; ring.rings = 32; ring.ring_segments = 6
	var shard := BoxMesh.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0; ball.height = 2.0; ball.radial_segments = 12; ball.rings = 6
	var coin := CylinderMesh.new()
	coin.top_radius = 1.0; coin.bottom_radius = 1.0; coin.height = 0.22; coin.radial_segments = 18
	meshes = {"ring": ring, "shard": shard, "ball": ball, "puff": ball, "coin": coin}

func _ready() -> void:
	global_transform = Transform3D.IDENTITY
	_ribbon_node = _strip("LimbRibbon")
	_edge_node = _strip("LimbEdge")

static func material(color: Color, glow := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	return m

func _strip(id: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = id
	node.mesh = ImmediateMesh.new()
	node.material_override = material(Color.WHITE)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-40, -20, -4), Vector3(80, 60, 8))
	node.visible = false
	add_child(node)
	return node

func _take(kind: String) -> MeshInstance3D:
	for node in pools[kind]:
		if not node.visible:
			node.visible = true
			return node
	if live.size() >= MAX_LIVE:
		var oldest: Dictionary = live.pop_front()
		oldest.node.visible = false
		if oldest.kind == kind:
			oldest.node.visible = true
			return oldest.node
	var node := MeshInstance3D.new()
	node.mesh = meshes[kind]
	node.material_override = material(Color.WHITE, kind not in ["puff", "coin"])
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	pools[kind].append(node)
	return node

func _add(kind: String, life: float, color: Color, at: Vector3, to: Vector3, from_scale: Vector3, to_scale: Vector3, basis := Basis.IDENTITY, delay := 0.0) -> void:
	fired[kind] = int(fired.get(kind, 0)) + 1
	var item := {"kind": kind, "node": _take(kind), "age": -delay, "life": life, "color": color, "at": at, "to": to, "s0": from_scale, "s1": to_scale, "basis": basis}
	live.append(item)
	_show(item)

# ---- effects ----
# A ring facing the camera, or lying on the floor. Radii are real metres.
func ring(at: Vector3, from: float, to: float, life: float, color: Color, floor_ring := false, delay := 0.0) -> void:
	var b := Basis.IDENTITY if floor_ring else Basis(Vector3.RIGHT, PI * 0.5)
	_add("ring", life, color, at, at, Vector3(from, minf(from, 0.5), from), Vector3(to, minf(to, 0.5) * 0.4, to), b, delay)

func flash(at: Vector3, radius: float, life: float, color: Color) -> void:
	_add("ball", life, color, at, at, Vector3.ONE * radius, Vector3.ONE * radius * 0.25)

# Slivers thrown outward. `toward` narrows the fan to one side.
func burst(at: Vector3, count: int, reach: float, life: float, color: Color, toward := Vector3.ZERO, fan := TAU) -> void:
	var base := atan2(toward.y, toward.x) if toward != Vector3.ZERO else 0.35
	for i in count:
		var step := float(i) / maxf(1.0, count - (1.0 if fan < TAU else 0.0)) - (0.5 if fan < TAU else 0.0)
		var angle := base + fan * step
		var dir := Vector3(cos(angle), sin(angle), 0)
		var length := reach * (0.42 if i % 2 == 0 else 0.28)
		_add("shard", life * (1.0 if i % 2 == 0 else 0.8), color, at + dir * reach * 0.2, at + dir * reach * (1.0 if i % 2 == 0 else 0.72),
			Vector3(length, 0.035, 0.02), Vector3(length * 0.35, 0.008, 0.02), Basis(Vector3.BACK, angle))

func streak(from: Vector3, to: Vector3, width: float, life: float, color: Color) -> void:
	var along := to - from
	if along.length() < 0.01: return
	var mid := (from + to) * 0.5
	_add("shard", life, color, mid, mid, Vector3(along.length(), width, 0.02), Vector3(along.length(), width * 0.1, 0.02), Basis(Vector3.BACK, atan2(along.y, along.x)))

# A crooked spark between two points.
func bolt(from: Vector3, to: Vector3, life: float, color: Color, seed_value: int) -> void:
	var last := from
	var across := (to - from).cross(Vector3.BACK).normalized()
	for i in range(1, 5):
		var k := i / 4.0
		var bend := 0.0 if i == 4 else (fposmod(sin(float(seed_value * 7 + i * 13)) * 43.7, 1.0) - 0.5) * 0.3
		var next := from.lerp(to, k) + across * bend
		streak(last, next, 0.04, life, color)
		last = next

# Dust kicked away from a planted foot.
func dust(at: Vector3, side: float, amount := 5) -> void:
	for i in amount:
		var spread := float(i) / maxf(1, amount - 1)
		var way := side if side != 0.0 else (1.0 if i % 2 == 0 else -1.0)
		var size := 0.062 - 0.02 * spread
		_add("puff", 0.24 + 0.08 * spread, Color(0.74, 0.70, 0.64, 0.30), at + Vector3(way * 0.08, 0.05, 0.05 * sin(i * 2.3)),
			at + Vector3(way * (0.28 + 0.42 * spread), 0.09 + 0.10 * (i % 3), 0.1 * sin(i * 2.3)), Vector3(size * 1.5, size * 0.8, size), Vector3(size * 2.6, size * 1.5, size))

func coin(at: Vector3, to: Vector3, life: float) -> void:
	_add("coin", life, Color(1.0, 0.78, 0.22), at, to, Vector3.ONE * 0.085, Vector3.ONE * 0.085, Basis(Vector3.RIGHT, PI * 0.5))

# ---- limb ribbon ----
func ribbon_point(inner: Vector3, outer: Vector3, color: Color, life := 0.12) -> void:
	ribbon_color = color
	ribbon_life = life
	if not ribbon.is_empty() and ribbon[-1].outer.distance_to(outer) < 0.004: return   # held pose or hitlag
	if not ribbon.is_empty() and ribbon[-1].outer.distance_to(outer) > 1.6: ribbon.clear()   # a cut, not a swing
	ribbon.append({"inner": inner, "outer": outer, "age": 0.0})
	if ribbon.size() > 14: ribbon.pop_front()

func _draw_ribbon() -> void:
	var on := ribbon.size() > 1
	_ribbon_node.visible = on
	_edge_node.visible = on
	_ribbon_node.mesh.clear_surfaces()
	_edge_node.mesh.clear_surfaces()
	if not on: return
	_ribbon_node.material_override.albedo_color = Color(ribbon_color, 0.24)
	_edge_node.material_override.albedo_color = Color(ribbon_color.lerp(Color.WHITE, 0.6), 0.9)
	# Rounded through the sampled points, thin at the tail, full behind the limb, closed at the tip.
	var outer := PackedVector3Array(); var inner := PackedVector3Array()
	var last := ribbon.size() - 1
	for i in last:
		var a := ribbon[maxi(i - 1, 0)]; var b := ribbon[i]; var c := ribbon[i + 1]; var d := ribbon[mini(i + 2, last)]
		for step in 4:
			outer.append(b.outer.cubic_interpolate(c.outer, a.outer, d.outer, step / 4.0))
			inner.append(b.inner.cubic_interpolate(c.inner, a.inner, d.inner, step / 4.0))
	outer.append(ribbon[last].outer); inner.append(ribbon[last].inner)
	var gone := clampf(ribbon[last].age / ribbon_life, 0.0, 1.0)
	for pair in [[_ribbon_node.mesh, 1.0], [_edge_node.mesh, 0.16]]:
		var mesh: ImmediateMesh = pair[0]
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in outer.size():
			var u := float(i) / (outer.size() - 1)
			var width := smoothstep(0.0, 0.8, u) * (1.0 - 0.75 * smoothstep(0.86, 1.0, u)) * (1.0 - gone)
			mesh.surface_add_vertex(outer[i])
			mesh.surface_add_vertex(outer[i].lerp(inner[i], float(pair[1]) * width))
		mesh.surface_end()

# ---- lifetime ----
func _process(delta: float) -> void:
	if live.is_empty() and ribbon.is_empty(): return
	for i in range(live.size() - 1, -1, -1):
		var item := live[i]
		item.age += delta
		if item.age >= item.life:
			item.node.visible = false
			live.remove_at(i)
		else: _show(item)
	for p in ribbon: p.age += delta
	while not ribbon.is_empty() and ribbon[0].age >= ribbon_life: ribbon.pop_front()
	_draw_ribbon()

func _show(item: Dictionary) -> void:
	var node: MeshInstance3D = item.node
	var k := clampf(item.age / item.life, 0.0, 1.0)
	var out := 1.0 - pow(1.0 - k, 2.4)
	var size: Vector3 = item.s0.lerp(item.s1, out)
	var spin := Basis(Vector3.UP, item.age * 26.0) if item.kind == "coin" else Basis.IDENTITY
	var lift := Vector3(0, sin(PI * k) * 0.22, 0) if item.kind == "coin" else Vector3.ZERO
	node.global_transform = Transform3D(spin * item.basis * Basis.from_scale(size.max(Vector3.ONE * 0.0001)), item.at.lerp(item.to, out) + lift)
	var c: Color = item.color
	c.a *= 0.0 if item.age < 0.0 else 1.0 - smoothstep(0.35, 1.0, k)
	node.material_override.albedo_color = c

func clear() -> void:
	for item in live: item.node.visible = false
	live.clear()
	ribbon.clear()
	if is_instance_valid(_ribbon_node): _draw_ribbon()

func active_count() -> int:
	return live.size()

static func of(actor: Node3D) -> Node3D:
	var found := actor.get_node_or_null("KitFx")
	if found: return found
	var made: Node3D = load("res://scripts/kit_fx.gd").new()
	actor.add_child(made)
	return made
