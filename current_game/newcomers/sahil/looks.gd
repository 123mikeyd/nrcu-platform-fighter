extends RefCounted
# Sahil's Multiverse looks. Each style redraws his whole body: a material over his own mesh plus
# the pieces that style wears. Built once; one style is shown at a time.
const H := "mixamorig_"
const LONG := 1.15            # the katana is drawn a little long so it reads from the match camera
const PALETTES = preload("res://newcomers/sahil/palettes.gd")
var palette: Dictionary
var actor
var sk: Skeleton3D
var body: MeshInstance3D
var base_mat: Material
var mats := {}
var groups: Array = []          # {node, style, bone, to, hint, rest_inv}
var sword: Node3D               # the drawn katana, in his camera-side hand
var hilt: Node3D                # the same hilt while it is still in the scabbard
var flames: Array = []
var boost := 0.0                # 0 idle thrusters, 1 full burn
var clock := 0.0
var now := ""

func setup(a) -> void:
	actor = a
	palette = PALETTES.of(a.costume_id)
	sk = a.skeleton
	body = a.model.find_children("*", "MeshInstance3D", true, false)[0]
	base_mat = body.get_active_material(0)
	if palette.albedo != "":
		base_mat = base_mat.duplicate()
		(base_mat as BaseMaterial3D).albedo_texture = load(palette.albedo)
	body.mesh = _with_rest(body.mesh)
	body.set_surface_override_material(0, base_mat)
	var tex: Texture2D = (base_mat as BaseMaterial3D).albedo_texture
	var pen := ShaderMaterial.new(); pen.shader = preload("res://newcomers/sahil/outline.gdshader")
	mats.ink = _shader("res://newcomers/sahil/ink.gdshader", tex, 0)
	mats.ink.next_pass = pen
	mats.ink.set_shader_parameter("wash_color", _rgb(palette.wash))
	mats.samurai = _shader("res://newcomers/sahil/armour.gdshader", tex, 0)
	mats.mecha = _shader("res://newcomers/sahil/armour.gdshader", tex, 1)
	for m in [mats.samurai, mats.mecha]:
		m.set_shader_parameter("silk_color", _rgb(palette.silk)); m.set_shader_parameter("neon_color", _rgb(palette.neon))
		m.set_shader_parameter("night_color", _rgb(palette.night)); m.set_shader_parameter("dawn_color", _rgb(palette.dawn))
	# Chibi: his own colours turned up and held in a thick toy outline.
	var toy := (base_mat as BaseMaterial3D).duplicate() as BaseMaterial3D
	toy.albedo_color = palette.toy
	toy.roughness = 1.0
	var rim := ShaderMaterial.new(); rim.shader = preload("res://newcomers/sahil/outline.gdshader")
	rim.set_shader_parameter("grow", 0.034)
	rim.set_shader_parameter("color", palette.rim)
	toy.next_pass = rim
	mats.chibi = toy
	_build_samurai()
	_build_mecha()
	show("")

# The same mesh with each vertex's resting position stored on it, so a style can be painted by
# body region (chest rows, sleeve rings, shin guards) and stay put while he moves.
func _with_rest(mesh: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var at := PackedFloat32Array(); at.resize(v.size() * 3)
		for i in v.size():
			at[i * 3] = v[i].x; at[i * 3 + 1] = v[i].y; at[i * 3 + 2] = v[i].z
		arrays[Mesh.ARRAY_CUSTOM0] = at
		var flags: int = (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out

static func _rgb(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b)      # as written, like the shader's own literals

func _shader(path: String, tex: Texture2D, kind: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("kind", kind)
	return m

static func solid(color: Color, metal: float, rough: float, glow := Color.BLACK, energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color; m.metallic = metal; m.roughness = rough
	if energy > 0.0:
		m.emission_enabled = true; m.emission = glow; m.emission_energy_multiplier = energy
	return m

# ---------------- pieces ----------------
# A frame along a limb: x down the limb, y on the side the hint points to.
static func frame(from: Vector3, to: Vector3, hint: Vector3) -> Transform3D:
	var x := (to - from).normalized()
	var z := x.cross(hint)
	if z.length() < 0.15: z = x.cross(Vector3.BACK)
	z = z.normalized()
	return Transform3D(Basis(x, z.cross(x), z), from)

# A set of pieces that rides one bone, or lies along the limb from `bone` to `to` without rolling with it.
func _group(style: String, bone: String, to := "", hint := Vector3.UP) -> Node3D:
	var g := Node3D.new()
	g.visible = false
	sk.add_child(g)
	var item := {"node": g, "style": style, "bone": sk.find_bone(H + bone), "to": -1, "hint": hint}
	if to != "":
		item.to = sk.find_bone(H + to)
		item.rest_inv = frame(sk.get_bone_global_rest(item.bone).origin, sk.get_bone_global_rest(item.to).origin, hint).affine_inverse()
	else: item.rest_inv = sk.get_bone_global_rest(item.bone).affine_inverse()
	groups.append(item)
	return g

func _piece(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material, turn := Basis.IDENTITY) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh; m.material_override = mat; m.transform = Transform3D(turn, at)
	parent.add_child(m)
	return m

func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material, turn := Basis.IDENTITY) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = size
	return _piece(parent, b, at, mat, turn)

func _rod(parent: Node3D, radius: float, length: float, at: Vector3, mat: Material, turn := Basis.IDENTITY, tip := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new(); c.top_radius = radius; c.bottom_radius = radius if tip < 0.0 else tip; c.height = length; c.radial_segments = 12; c.rings = 1
	return _piece(parent, c, at, mat, turn)

func _build_samurai() -> void:
	var lacquer := solid(Color(0.035, 0.03, 0.045), 0.3, 0.2)
	var gold := solid(Color(0.86, 0.60, 0.17), 0.9, 0.3, Color(0.86, 0.6, 0.17), 0.22)
	var wrap := solid((palette.silk as Color).lightened(0.06), 0.0, 0.6)
	# Sode: four laced plates hanging over each upper arm.
	for side in [1.0, -1.0]:
		var name := "Left" if side > 0.0 else "Right"
		var hint := Vector3(side * 0.45, 0.89, 0.0)
		var g := _group("samurai", name + "Arm", name + "ForeArm", hint)
		var from := sk.get_bone_global_rest(sk.find_bone(H + name + "Arm")).origin
		var to := sk.get_bone_global_rest(sk.find_bone(H + name + "ForeArm")).origin
		var f := frame(from, to, hint)
		for i in 4:
			var at: Vector3 = f * Vector3(-0.05 + 0.078 * i, 0.150 - 0.010 * i, 0.0)
			_box(g, Vector3(0.092, 0.03, 0.27 + 0.03 * i), at, lacquer, f.basis)
			_box(g, Vector3(0.012, 0.034, 0.275 + 0.03 * i), at + f.basis.x * 0.042, gold, f.basis)
	# Scabbard through the belt on his far hip, mouth forward.
	var hip := _group("samurai", "Hips")
	var axis := Vector3(0.0, 0.30, 1.0).normalized()
	var lay := frame(Vector3.ZERO, axis, Vector3.UP).basis      # x along the sword
	var mid := Vector3(0.245, 0.95, -0.10)
	_box(hip, Vector3(0.80, 0.055, 0.034), mid, lacquer, lay)
	for k in [-0.36, 0.05, 0.385]: _box(hip, Vector3(0.03, 0.062, 0.04), mid + axis * k, gold, lay)
	# The gold world crest, front and back.
	var chest := _group("samurai", "Spine2")
	_rod(chest, 0.085, 0.02, Vector3(0, 1.30, 0.205), gold, Basis(Vector3.RIGHT, PI * 0.5))
	_rod(chest, 0.055, 0.024, Vector3(0, 1.30, 0.207), lacquer, Basis(Vector3.RIGHT, PI * 0.5))
	_rod(chest, 0.12, 0.02, Vector3(0, 1.22, -0.235), gold, Basis(Vector3.RIGHT, PI * 0.5))
	_rod(chest, 0.085, 0.024, Vector3(0, 1.22, -0.237), lacquer, Basis(Vector3.RIGHT, PI * 0.5))
	hilt = Node3D.new(); hip.add_child(hilt)
	_box(hilt, Vector3(0.25, 0.04, 0.034), mid + axis * 0.545, wrap, lay)
	for k in [0.47, 0.545, 0.62]: _box(hilt, Vector3(0.02, 0.046, 0.04), mid + axis * k, gold, lay)
	_rod(hilt, 0.055, 0.014, mid + axis * 0.41, gold, lay * Basis(Vector3.BACK, PI * 0.5))
	# The drawn sword. Its own y runs from the grip to the point; +z is the cutting edge.
	sword = Node3D.new(); sword.visible = false; sk.add_child(sword)
	_box(sword, Vector3(0.034, 0.25, 0.04), Vector3(0, 0.02, 0), wrap)
	for k in [-0.07, 0.02, 0.11]: _box(sword, Vector3(0.04, 0.02, 0.046), Vector3(0, k, 0), gold)
	_rod(sword, 0.055, 0.014, Vector3(0, 0.155, 0), gold)
	var steel := solid(Color(0.92, 0.94, 1.0), 0.35, 0.18, Color(0.80, 0.78, 1.0), 0.9)
	var edge := solid((palette.accent as Color).lightened(0.2), 0.0, 0.3, palette.accent, 3.0)
	_box(sword, Vector3(0.014, 0.44, 0.040), Vector3(0, 0.38, 0), steel)
	_box(sword, Vector3(0.014, 0.40, 0.036), Vector3(0, 0.79, -0.012), steel, Basis(Vector3.RIGHT, -0.06))
	_box(sword, Vector3(0.018, 0.44, 0.012), Vector3(0, 0.38, 0.022), edge)
	_box(sword, Vector3(0.018, 0.40, 0.012), Vector3(0, 0.79, 0.008), edge, Basis(Vector3.RIGHT, -0.06))

# ---- hard-surface pieces: flat-shaded slabs and prisms, so plates catch the light as plates ----
static func _face(st: SurfaceTool, pts: Array, centre: Vector3) -> void:
	var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
	var mid := Vector3.ZERO
	for q in pts: mid += q
	mid /= pts.size()
	var order := pts.duplicate()
	if n.dot(mid - centre) < 0.0:
		n = -n
		order.reverse()
	for k in range(1, order.size() - 1):       # clockwise seen from outside
		for q in [order[0], order[k + 1], order[k]]:
			st.set_normal(n); st.add_vertex(q)

# A box whose +y face is scaled by `top` (x, z) and slid by `lean` (x, z).
static func slab_mesh(size: Vector3, top := Vector2.ONE, lean := Vector2.ZERO) -> ArrayMesh:
	var h := size * 0.5
	var c := []
	for y in [-1.0, 1.0]:
		var k := Vector2.ONE if y < 0.0 else top
		var o := Vector2.ZERO if y < 0.0 else lean
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			c.append(Vector3(corner.x * h.x * k.x + o.x, y * h.y, corner.y * h.z * k.y + o.y))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for quad in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		_face(st, [c[quad[0]], c[quad[1]], c[quad[2]], c[quad[3]]], Vector3.ZERO)
	return st.commit()

# A many-sided column along y, wider or narrower at the top.
static func prism_mesh(low: float, high: float, height: float, sides := 8) -> ArrayMesh:
	var a := []; var b := []
	for k in sides:
		var t := TAU * (k + 0.5) / sides
		a.append(Vector3(cos(t) * low, -height * 0.5, sin(t) * low))
		b.append(Vector3(cos(t) * high, height * 0.5, sin(t) * high))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_face(st, a, Vector3.ZERO); _face(st, b, Vector3.ZERO)
	for k in sides: _face(st, [a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]], Vector3.ZERO)
	return st.commit()

func _slab(parent: Node3D, size: Vector3, at: Vector3, mat: Material, turn := Basis.IDENTITY, top := Vector2.ONE, lean := Vector2.ZERO) -> MeshInstance3D:
	return _piece(parent, slab_mesh(size, top, lean), at, mat, turn)

func _prism(parent: Node3D, low: float, high: float, height: float, at: Vector3, mat: Material, turn := Basis.IDENTITY, sides := 8) -> MeshInstance3D:
	return _piece(parent, prism_mesh(low, high, height, sides), at, mat, turn)

# A slab laid on a limb frame. size is (across, along the limb, thickness); at is (along, toward the hint, across).
# `top` narrows the end nearer the hand or foot.
func _on_limb(parent: Node3D, f: Transform3D, size: Vector3, at: Vector3, mat: Material, top := Vector2.ONE, lean := Vector2.ZERO) -> MeshInstance3D:
	return _slab(parent, size, f * at, mat, Basis(f.basis.z, f.basis.x, f.basis.y), top, lean)

func _rest_at(bone: String) -> Vector3:
	return sk.get_bone_global_rest(sk.find_bone(H + bone)).origin

# Mecha: a matte pilot suit under hard plates. Titanium on the shoulders, chest, knees and gauntlets, gunmetal
# elsewhere, violet light strips, a high collar, and a pack with a power core and two jet pods that are always there.
func _build_mecha() -> void:
	var plate := solid(Color(0.24, 0.26, 0.34), 0.35, 0.42)
	var bright := solid(Color(0.50, 0.53, 0.62), 0.4, 0.34)
	var dark := solid(Color(0.06, 0.065, 0.095), 0.3, 0.5)
	var neon := solid(palette.neon, 0.0, 0.5, palette.neon, 3.0)
	var lit := solid(palette.neon, 0.0, 0.5, (palette.neon as Color).lightened(0.08), 1.6)
	var paint := solid(palette.paint, 0.2, 0.42)      # the plates that carry his palette: chest, shoulders, gauntlets, hips, knees, toes
	# ---- chest, collar, back and the pack: all ride the upper spine ----
	var chest := _group("mecha", "Spine2")
	_slab(chest, Vector3(0.46, 0.18, 0.11), Vector3(0, 1.355, 0.215), paint, Basis.IDENTITY, Vector2(0.80, 0.70), Vector2(0, -0.02))
	_slab(chest, Vector3(0.36, 0.13, 0.09), Vector3(0, 1.205, 0.228), plate, Basis.IDENTITY, Vector2(1.22, 1.08))
	_slab(chest, Vector3(0.13, 0.17, 0.035), Vector3(0, 1.335, 0.283), bright, Basis.IDENTITY, Vector2(0.8, 1.0))
	for turn in [0.78, -0.78]: _box(chest, Vector3(0.115, 0.024, 0.02), Vector3(0, 1.335, 0.303), neon, Basis(Vector3.BACK, turn))
	for x in [-0.135, 0.135]: _box(chest, Vector3(0.13, 0.02, 0.02), Vector3(x, 1.268, 0.276), neon)
	# The high collar of his sheet, open at the front for the beard.
	_slab(chest, Vector3(0.42, 0.18, 0.07), Vector3(0, 1.49, -0.262), plate, Basis.IDENTITY, Vector2(0.78, 0.8), Vector2(0, 0.03))
	_box(chest, Vector3(0.30, 0.022, 0.03), Vector3(0, 1.575, -0.238), neon)
	for x in [-1.0, 1.0]:
		_slab(chest, Vector3(0.06, 0.17, 0.30), Vector3(x * 0.205, 1.475, -0.085), plate, Basis(Vector3.BACK, x * -0.22), Vector2(1.0, 0.72), Vector2(0, -0.03))
		_slab(chest, Vector3(0.07, 0.07, 0.10), Vector3(x * 0.15, 1.43, 0.14), bright, Basis(Vector3.BACK, x * -0.3))
	# Back plate, pack and power core.
	_slab(chest, Vector3(0.44, 0.34, 0.08), Vector3(0, 1.25, -0.245), plate, Basis.IDENTITY, Vector2(0.92, 1.0))
	_slab(chest, Vector3(0.30, 0.32, 0.13), Vector3(0, 1.265, -0.345), dark, Basis.IDENTITY, Vector2(0.82, 0.75))
	_prism(chest, 0.085, 0.07, 0.03, Vector3(0, 1.28, -0.415), bright, Basis(Vector3.RIGHT, -PI * 0.5))
	var ring := TorusMesh.new(); ring.inner_radius = 0.035; ring.outer_radius = 0.062
	_piece(chest, ring, Vector3(0, 1.28, -0.432), neon, Basis(Vector3.RIGHT, PI * 0.5))
	# Two jet pods on arms off the pack, nozzles down and back. Flame only while the boost fires.
	for x in [-1.0, 1.0]:
		_slab(chest, Vector3(0.13, 0.07, 0.09), Vector3(x * 0.185, 1.33, -0.36), bright)
		var pod := Node3D.new()
		pod.transform = Transform3D(Basis(Vector3.BACK, x * 0.22) * Basis(Vector3.RIGHT, deg_to_rad(38.0)), Vector3(x * 0.255, 1.25, -0.455))
		chest.add_child(pod)
		_prism(pod, 0.080, 0.070, 0.40, Vector3.ZERO, dark, Basis.IDENTITY, 10)
		_prism(pod, 0.070, 0.045, 0.07, Vector3(0, 0.235, 0), bright, Basis.IDENTITY, 10)
		_prism(pod, 0.086, 0.086, 0.04, Vector3(0, 0.08, 0), bright, Basis.IDENTITY, 10)
		_prism(pod, 0.066, 0.104, 0.11, Vector3(0, -0.255, 0), bright, Basis.IDENTITY, 10)      # the nozzle bell
		_prism(pod, 0.09, 0.09, 0.024, Vector3(0, -0.19, 0), neon, Basis.IDENTITY, 10)
		_prism(pod, 0.05, 0.08, 0.012, Vector3(0, -0.312, 0), lit, Basis.IDENTITY, 10)             # the throat glows faintly; flame only in the boost
		_slab(pod, Vector3(0.02, 0.30, 0.12), Vector3(0.0, 0.0, -0.125), paint, Basis.IDENTITY, Vector2(1.0, 0.4), Vector2(0, 0.035))
		var jet := Node3D.new(); jet.position = Vector3(0, -0.30, 0); jet.visible = false; pod.add_child(jet)
		var fire := StandardMaterial3D.new()
		fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fire.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fire.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; fire.cull_mode = BaseMaterial3D.CULL_DISABLED
		fire.albedo_color = Color(0.3, 0.6, 1.0, 0.9)
		var cone := _rod(jet, 0.085, 1.0, Vector3(0, -0.5, 0), fire, Basis.IDENTITY, 0.0)
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var core := _rod(jet, 0.045, 0.6, Vector3(0, -0.3, 0), fire, Basis.IDENTITY, 0.0)
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flames.append(jet)
	# ---- belly plates, one on each lower spine joint so they slide as he bends ----
	var belly := _group("mecha", "Spine1")
	_slab(belly, Vector3(0.31, 0.085, 0.07), Vector3(0, 1.105, 0.238), dark, Basis.IDENTITY, Vector2(1.1, 1.0))
	_box(belly, Vector3(0.20, 0.016, 0.02), Vector3(0, 1.105, 0.276), lit)
	var waist := _group("mecha", "Spine")
	_slab(waist, Vector3(0.29, 0.075, 0.07), Vector3(0, 1.02, 0.24), dark, Basis.IDENTITY, Vector2(1.07, 1.0))
	# ---- belt, buckle and hip plates ----
	var hips := _group("mecha", "Hips")
	_slab(hips, Vector3(0.17, 0.10, 0.05), Vector3(0, 0.945, 0.25), bright, Basis.IDENTITY, Vector2(1.25, 1.0))
	_box(hips, Vector3(0.09, 0.02, 0.02), Vector3(0, 0.945, 0.28), neon)
	for x in [-1.0, 1.0]:
		_slab(hips, Vector3(0.05, 0.25, 0.25), Vector3(x * 0.285, 0.81, 0.01), paint, Basis(Vector3.BACK, x * 0.1), Vector2(1.0, 1.2))
		_box(hips, Vector3(0.02, 0.16, 0.02), Vector3(x * 0.315, 0.80, 0.01), lit, Basis(Vector3.BACK, x * 0.1))
	_slab(hips, Vector3(0.30, 0.15, 0.045), Vector3(0, 0.86, -0.225), plate, Basis.IDENTITY, Vector2(1.15, 1.0))
	# ---- arms ----
	for side in [1.0, -1.0]:
		var name := "Left" if side > 0.0 else "Right"
		var hint := Vector3(side * 0.45, 0.89, 0.0)
		var g := _group("mecha", name + "Arm", name + "ForeArm", hint)
		var f := frame(_rest_at(name + "Arm"), _rest_at(name + "ForeArm"), hint)
		_on_limb(g, f, Vector3(0.33, 0.25, 0.09), Vector3(0.035, 0.152, 0.0), paint, Vector2(0.8, 1.0))
		_on_limb(g, f, Vector3(0.20, 0.16, 0.045), Vector3(-0.005, 0.218, 0.0), plate, Vector2(0.78, 1.0))
		_on_limb(g, f, Vector3(0.335, 0.022, 0.03), Vector3(0.165, 0.118, 0.0), neon)
		for across in [-0.17, 0.17]: _on_limb(g, f, Vector3(0.04, 0.22, 0.14), Vector3(0.05, 0.072, across), plate, Vector2(1.0, 0.7))
		_on_limb(g, f, Vector3(0.215, 0.10, 0.215), Vector3(0.19, 0.0, 0.0), dark)
		# Gauntlet: one block round the forearm, a raised plate on top and a guard over the knuckles.
		var hint2 := Vector3(side * 0.6, 0.5, 0.6)
		var w := _group("mecha", name + "ForeArm", name + "Hand", hint2)
		var f2 := frame(_rest_at(name + "ForeArm"), _rest_at(name + "Hand"), hint2)
		_on_limb(w, f2, Vector3(0.205, 0.23, 0.205), Vector3(0.135, 0.0, 0.0), plate, Vector2(0.84, 0.84))
		_on_limb(w, f2, Vector3(0.15, 0.19, 0.04), Vector3(0.135, 0.115, 0.0), paint, Vector2(0.8, 1.0))
		_on_limb(w, f2, Vector3(0.03, 0.15, 0.02), Vector3(0.135, 0.142, 0.0), neon)
		_on_limb(w, f2, Vector3(0.17, 0.075, 0.07), Vector3(0.30, 0.05, 0.0), bright, Vector2(0.9, 0.8))
	# ---- legs: knee cap, shin guard and boot plates ride the shin and foot bones ----
	for side in [1.0, -1.0]:
		var name := "Left" if side > 0.0 else "Right"
		var thigh := _group("mecha", name + "UpLeg")
		var ft := frame(_rest_at(name + "UpLeg"), _rest_at(name + "Leg"), Vector3.BACK)
		_on_limb(thigh, ft, Vector3(0.15, 0.19, 0.05), Vector3(0.25, 0.128, 0.0), paint, Vector2(0.85, 1.0))
		_on_limb(thigh, ft, Vector3(0.09, 0.016, 0.02), Vector3(0.20, 0.158, 0.0), lit)
		_on_limb(thigh, ft, Vector3(0.045, 0.19, 0.15), Vector3(0.25, 0.01, side * -0.118), plate, Vector2(1.0, 0.8))
		var shin := _group("mecha", name + "Leg")
		var f := frame(_rest_at(name + "Leg"), _rest_at(name + "Foot"), Vector3.BACK)
		_on_limb(shin, f, Vector3(0.16, 0.14, 0.07), Vector3(0.0, 0.135, 0.0), paint, Vector2(0.85, 0.7), Vector2(0, -0.012))
		_on_limb(shin, f, Vector3(0.17, 0.25, 0.065), Vector3(0.185, 0.125, 0.0), plate, Vector2(0.72, 0.8))
		_on_limb(shin, f, Vector3(0.022, 0.19, 0.02), Vector3(0.185, 0.162, 0.0), neon)
		for across in [-0.108, 0.108]: _on_limb(shin, f, Vector3(0.04, 0.23, 0.17), Vector3(0.18, 0.01, across), plate, Vector2(1.0, 0.75))
		_on_limb(shin, f, Vector3(0.15, 0.19, 0.045), Vector3(0.14, -0.118, 0.0), dark, Vector2(0.8, 1.0))
		var boot := _group("mecha", name + "Foot")
		var foot := _rest_at(name + "Foot")
		_slab(boot, Vector3(0.18, 0.075, 0.215), Vector3(foot.x, 0.155, foot.z + 0.012), plate, Basis.IDENTITY, Vector2(0.9, 0.9))
		_slab(boot, Vector3(0.165, 0.08, 0.18), Vector3(foot.x + side * 0.02, 0.062, 0.105), paint, Basis.IDENTITY, Vector2(0.82, 0.72), Vector2(0, -0.02))
		_box(boot, Vector3(0.12, 0.018, 0.02), Vector3(foot.x + side * 0.02, 0.085, 0.192), neon)

# ---------------- each frame ----------------
func show(style: String) -> void:
	now = style
	body.set_surface_override_material(0, mats.get(style, base_mat))
	for item in groups: item.node.visible = item.style == style
	fit()

func tick(dt: float) -> void:
	clock += dt
	boost = move_toward(boost, 1.0 if actor.move_name == "Mecha Boost" and actor.move_clock < 0.5 else 0.0, dt * 6.0)
	if mats.has(now) and mats[now] is ShaderMaterial:
		mats[now].set_shader_parameter("clock", clock)
		mats[now].set_shader_parameter("surge", boost)
	for i in flames.size():      # no flame unless the boost is firing
		var flicker := 0.82 + 0.18 * sin(clock * 71.0 + i * 2.1)
		flames[i].visible = boost > 0.02
		flames[i].scale = Vector3(0.7 + 0.5 * boost, lerpf(0.1, 0.95, boost) * flicker, 0.7 + 0.5 * boost)

func fit() -> void:
	for item in groups:
		var node: Node3D = item.node
		if not node.visible: continue
		if item.to >= 0: node.transform = frame(sk.get_bone_global_pose(item.bone).origin, sk.get_bone_global_pose(item.to).origin, item.hint) * item.rest_inv
		else: node.transform = sk.get_bone_global_pose(item.bone) * item.rest_inv
	var drawn: bool = now == "samurai" and actor.sword_out
	sword.visible = drawn
	hilt.visible = now == "samurai" and not drawn
	if drawn: sword.transform = grip().scaled_local(Vector3.ONE * LONG)

# Where the sword sits: in the right hand, pointing where the pose says the blade points.
func grip() -> Transform3D:
	var hand := sk.get_bone_global_pose(sk.find_bone(H + "RightHand"))
	var palm: Vector3 = hand.origin + (hand.basis * actor.poses.hand_dir["Right"]).normalized() * 0.07
	var inv := sk.global_basis.inverse()
	var blade: Vector3 = actor.poses.blade_now()
	var y := (inv * Vector3(blade.x * actor.facing, blade.y, blade.z)).normalized()
	var fore := (inv * Vector3(actor.facing, -0.2, 0.0)).normalized()
	var z := fore - y * fore.dot(y)
	if z.length() < 0.1: z = (inv * Vector3.DOWN) - y * (inv * Vector3.DOWN).dot(y)
	z = z.normalized()
	return Transform3D(Basis(y.cross(z), y, z), palm)

func tip() -> Vector3:      # world position of the sword's point
	return sk.global_transform * (grip() * Vector3(0, 0.98 * LONG, 0))
