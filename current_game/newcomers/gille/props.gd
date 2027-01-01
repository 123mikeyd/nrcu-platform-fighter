extends RefCounted
# The things Gille handles: each is a few small meshes, built fresh for the fighter that asks (nothing is
# kept in a static). Each is shown only during its own move.

static func paint(color: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m

static func flat(color: Color, order := 0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if color.a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.render_priority = order
	return m

static func part(mesh: Mesh, mat: Material, at: Vector3, parent: Node3D, id := "") -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if id != "": node.name = id
	parent.add_child(node)
	return node

static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

static func tube(radius: float, height: float, top := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = radius
	c.top_radius = radius if top < 0.0 else top
	c.height = height
	c.radial_segments = 14
	c.rings = 1
	return c

static func ball(radius: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 16
	s.rings = 8
	return s

# A brown clipboard with a sheet of paper and a steel clip. It lies in the X-Y plane, clip at the top.
static func clipboard() -> Node3D:
	var root := Node3D.new()
	root.name = "Clipboard"
	part(box(Vector3(0.30, 0.40, 0.022)), paint(Color(0.50, 0.32, 0.17)), Vector3.ZERO, root, "Board")
	part(box(Vector3(0.25, 0.31, 0.008)), paint(Color(0.96, 0.96, 0.93)), Vector3(0, -0.025, 0.014), root, "Paper")
	part(box(Vector3(0.25, 0.31, 0.008)), paint(Color(0.96, 0.96, 0.93)), Vector3(0, -0.025, -0.014), root, "PaperBack")
	for i in 5:
		part(box(Vector3(0.18 if i % 2 == 0 else 0.13, 0.014, 0.004)), paint(Color(0.30, 0.33, 0.40)), Vector3(-0.02 if i % 2 else 0.0, 0.07 - 0.045 * i, 0.019), root)
	part(box(Vector3(0.12, 0.055, 0.03)), paint(Color(0.72, 0.74, 0.78), 0.35, 0.8), Vector3(0, 0.175, 0.012), root, "Clip")
	return root

# The red insulated flask from the film: red body, steel collar and base, black lid that comes off.
static func thermos() -> Node3D:
	var root := Node3D.new()
	root.name = "Thermos"
	part(tube(0.058, 0.23), paint(Color(0.80, 0.09, 0.10), 0.45, 0.25), Vector3(0, 0, 0), root, "Body")
	part(tube(0.060, 0.03), paint(Color(0.74, 0.76, 0.80), 0.3, 0.85), Vector3(0, -0.125, 0), root, "Base")
	part(tube(0.060, 0.035), paint(Color(0.74, 0.76, 0.80), 0.3, 0.85), Vector3(0, 0.125, 0), root, "Collar")
	part(tube(0.050, 0.055, 0.044), paint(Color(0.07, 0.07, 0.08), 0.6), Vector3(0, 0.17, 0), root, "Lid")
	return root

# A cardboard parcel: tape along the top, a white label on the near face.
static func parcel(size := Vector3(0.44, 0.34, 0.38)) -> Node3D:
	var root := Node3D.new()
	root.name = "Parcel"
	part(box(size), paint(Color(0.72, 0.54, 0.33)), Vector3.ZERO, root, "Box")
	part(box(Vector3(size.x + 0.004, 0.012, 0.07)), paint(Color(0.86, 0.74, 0.52), 0.5), Vector3(0, size.y * 0.5, 0), root, "Tape")
	part(box(Vector3(0.07, size.y + 0.004, size.z + 0.004)), paint(Color(0.86, 0.74, 0.52), 0.5), Vector3(0, 0, 0), root, "TapeSide")
	part(box(Vector3(0.16, 0.11, 0.004)), paint(Color(0.95, 0.95, 0.92)), Vector3(-0.09, -0.02, size.z * 0.5 + 0.002), root, "Label")
	part(box(Vector3(0.11, 0.016, 0.004)), paint(Color(0.15, 0.15, 0.18)), Vector3(-0.09, -0.04, size.z * 0.5 + 0.005), root, "Barcode")
	return root

static func label(text: String, size: int, color: Color, parent: Node3D, at := Vector3.ZERO, order := 6) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.outline_size = 10
	l.modulate = color
	l.outline_modulate = Color(0.06, 0.06, 0.09)
	l.no_depth_test = true
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.render_priority = order
	l.position = at
	parent.add_child(l)
	return l

# The red notification badge: a round red bubble with a tail and a white "!", and the thread it pulls him by.
static func badge() -> Node3D:
	var root := Node3D.new()
	root.name = "Badge"
	var rim := part(ball(1.0), flat(Color(1, 1, 1), 2), Vector3(0, 0, -0.02), root, "Rim")
	rim.scale = Vector3(0.215, 0.215, 0.03)
	var disc := part(ball(1.0), flat(Color(0.93, 0.20, 0.22), 3), Vector3.ZERO, root, "Disc")
	disc.scale = Vector3(0.19, 0.19, 0.05)
	var tail := part(box(Vector3(0.11, 0.11, 0.03)), flat(Color(0.93, 0.20, 0.22), 3), Vector3(0, -0.17, 0), root, "Tail")
	tail.rotation.z = PI * 0.25
	label("!", 72, Color.WHITE, root, Vector3(0, 0.0, 0.08), 7).outline_size = 0
	var line := part(box(Vector3(0.018, 1.0, 0.018)), flat(Color(0.93, 0.20, 0.22), 2), Vector3.ZERO, root, "Line")
	line.visible = false
	return root

# The status dot: a dark rim, a coloured disc and a dark middle that closes as he stands still.
static func dot() -> Node3D:
	var root := Node3D.new()
	root.name = "StatusDot"
	var rim := part(ball(1.0), flat(Color(0.10, 0.11, 0.14), 4), Vector3(0, 0, -0.01), root, "Rim")
	rim.scale = Vector3(0.118, 0.118, 0.02)
	var fill := part(ball(1.0), flat(Color(0.5, 0.53, 0.58), 5), Vector3(0, 0, 0.02), root, "Fill")
	fill.scale = Vector3(0.088, 0.088, 0.02)
	var hole := part(ball(1.0), flat(Color(0.10, 0.11, 0.14), 6), Vector3(0, 0, 0.05), root, "Hole")
	hole.scale = Vector3(0.048, 0.048, 0.02)
	for n in [rim, fill, hole]:
		var mat := n.material_override as StandardMaterial3D
		mat.no_depth_test = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA      # drawn in order, over the stage
	return root
