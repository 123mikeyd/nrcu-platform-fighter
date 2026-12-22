extends Node3D
# The Field (2026-12-14, Mike): Flower Meadow redone as an open grassy field, the place you take a printer to.
# Decorative only, apart from the one crossing cloud platform. Fighters stand on the arena's own main floor (24 wide);
# this dresses it as the flat top of a grassy rise that falls away in grass at both ends and toward the camera.
# Lifecycle follows rain_street_match_stage.gd: borrow the arena's environment and lights, give them back on exit.
# Kept light on purpose: one painted backdrop, one ground mesh, alpha-cut cards for grass and trees, two lights, no real-time extras.
const HALF := 12.0        # half width of the play floor
const TOP := -0.05        # top of the arena's main floor
const TEX := "res://assets/world_textures/"
const ART := "res://assets/stage_art/field/"
const WIRE_Z := -7.0
const POLE_X := [-31.5, -19.0, -6.5, 6.0, 18.5, 31.0]
const WIRE_Y := 6.6

var arena
var saved_world: WorldEnvironment
var saved_environment: Environment
var saved_lights: Array = []
var cloud_platforms := true   # versus has it; Printer Smash turns it off before adding the stage
var riders: Array = []       # [body, kind]; one crossing cloud (2026-12-14, Mike: only the top cloud, passing side to side)
var cloud_rest := 0          # physics frames left with the cloud's collision off after it goes back to its start
var ride_clock := 0.0
var rng := RandomNumberGenerator.new()
var mats := {}
var art := {}
var birds: Array = []
var chirps: Array = []
var chirp_player: AudioStreamPlayer

func _ready() -> void:
	name = "OfficeFieldStage"
	arena = get_parent()
	rng.seed = 1999
	for child in arena.get_children():
		if child is WorldEnvironment:
			saved_world = child; saved_environment = child.environment
		if child is Light3D:
			saved_lights.append([child, child.visible]); child.visible = false
	# More room around the fight (2026-12-14, Mike): the floor is the same size, the edge of play is further out.
	var bounds := preload("res://scripts/stage_bounds.gd")
	bounds.side = 24.0; bounds.top = 19.0; bounds.bottom = -11.0
	_sky()
	_ground()
	_trees()
	_lines()
	_growth()
	_birds()
	if cloud_platforms: _platforms()

func _exit_tree() -> void:
	preload("res://scripts/stage_bounds.gd").reset()
	_exit_riders()
	if is_instance_valid(saved_world): saved_world.environment = saved_environment
	for item in saved_lights:
		if is_instance_valid(item[0]): item[0].visible = item[1]

# ---------- cloud platforms ----------
# One cloud to fight on: it comes in from off screen on the left, crosses, leaves on the right, then starts again.
# Built like the old Meadow crossing (character_world.gd): AnimatableBody3D on layer 2 in
# "pass_through_platforms" with top_y / half_width / thickness, so jumping up through and dropping down work as on any shelf.
const CLOUD_SIZE := Vector3(4.2, 0.4, 3.4)

func _platforms() -> void:
	var white := flat("cloud", Color("f7f8f6")); var shade := flat("cloud_shade", Color("dfe5ea"))
	for kind in ["crossing"]:
		var body := AnimatableBody3D.new(); body.name = "Cloud" + kind.capitalize()
		body.collision_layer = 2; body.collision_mask = 0
		body.position = _cloud_spot(kind, 0.0)
		arena.add_child(body)
		var c := CollisionShape3D.new(); var shape := BoxShape3D.new(); shape.size = CLOUD_SIZE; c.shape = shape; body.add_child(c)
		body.add_to_group("pass_through_platforms")
		body.set_meta("top_y", body.position.y + CLOUD_SIZE.y / 2); body.set_meta("half_width", CLOUD_SIZE.x / 2); body.set_meta("thickness", CLOUD_SIZE.y)
		# flat on top so the footing is clear, puffy underneath and at the ends
		ball("Top", Vector3(0, -0.2, 0), Vector3(4.7, 0.8, 3.0), white, body)
		ball("Under", Vector3(0, -0.85, 0.5), Vector3(4.4, 0.9, 3.0), flat("cloud_belly", Color("b9c6d4")), body)
		for i in 7:
			var px := -1.9 + i * 0.63
			var size := rng.randf_range(0.9, 1.35)
			ball("Puff", Vector3(px, -0.42 - rng.randf_range(0.0, 0.15), 1.1 + rng.randf_range(-0.15, 0.15)), Vector3(size * 1.25, size * 0.8, size), white, body)
		for side in [-1.0, 1.0]: ball("End", Vector3(side * 2.15, -0.3, 0.3), Vector3(1.2, 0.85, 2.2), white, body)
		for n in body.get_children():
			if n is MeshInstance3D: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		riders.append([body, kind])

const CLOUD_FROM := -28.0     # past the edge of play on the left; a rider who stays on to the far side is carried out
const CLOUD_TO := 28.0
const CLOUD_SPEED := 2.1      # a crossing takes about 27 s
const CLOUD_Y := 3.4          # top at 3.6: a double jump from the grass reaches it

func _cloud_spot(_kind: String, t: float) -> Vector3:
	return Vector3(CLOUD_FROM + fposmod(t * CLOUD_SPEED, CLOUD_TO - CLOUD_FROM), CLOUD_Y, 0)

func _physics_process(delta: float) -> void:
	if riders.is_empty() or get_tree().paused: return
	var body: AnimatableBody3D = riders[0][0]
	var before := body.position.x
	ride_clock += delta
	var spot := _cloud_spot("crossing", ride_clock)
	# Going back to the start must not drag along anything still standing on it. A rider keeps the platform's speed
	# for a frame after contact, so the collision goes off shortly before the jump back, not on it.
	if spot.x > CLOUD_TO - 0.6:
		body.collision_layer = 0
	elif spot.x < before:
		cloud_rest = 3
	elif cloud_rest > 0:
		cloud_rest -= 1
		if cloud_rest == 0: body.collision_layer = 2
	body.position = spot
	body.set_meta("top_y", spot.y + CLOUD_SIZE.y / 2)

func _exit_riders() -> void:
	for r in riders:
		if is_instance_valid(r[0]): r[0].queue_free()
	riders.clear()

# ---------- helpers ----------
func mat(key: String, color: Color, texture := "", tile := Vector3.ONE, rough := 0.95) -> StandardMaterial3D:
	if mats.has(key): return mats[key]
	var m := StandardMaterial3D.new(); m.albedo_color = color; m.roughness = rough
	if texture != "":
		m.albedo_texture = load(TEX + texture + ".png"); m.uv1_scale = tile
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats[key] = m
	return m

func flat(key: String, color: Color) -> StandardMaterial3D:
	if mats.has(key): return mats[key]
	var m := StandardMaterial3D.new(); m.albedo_color = color; m.roughness = 1.0
	m.emission_enabled = true; m.emission = color; m.emission_energy_multiplier = 0.85   # stays bright whatever the sun does
	m.disable_fog = true
	mats[key] = m
	return m

func box(tag: String, pos: Vector3, size: Vector3, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size
	n.name = tag; n.mesh = b; n.position = pos; n.material_override = material
	parent.add_child(n)
	return n

func ball(tag: String, pos: Vector3, size: Vector3, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var s := SphereMesh.new()
	s.radius = 0.5; s.height = 1.0; s.radial_segments = 12; s.rings = 6
	n.name = tag; n.mesh = s; n.position = pos; n.scale = size; n.material_override = material
	parent.add_child(n)
	return n

func rod(tag: String, a: Vector3, b: Vector3, radius: float, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var c := CylinderMesh.new()
	c.top_radius = radius; c.bottom_radius = radius; c.height = a.distance_to(b); c.radial_segments = 8; c.rings = 1
	n.name = tag; n.mesh = c; n.position = (a + b) * 0.5; n.material_override = material
	var dir := (b - a).normalized()
	if absf(dir.dot(Vector3.UP)) < 0.999: n.quaternion = Quaternion(Vector3.UP, dir)
	parent.add_child(n)
	return n

func multi(tag: String, mesh: Mesh, transforms: Array, material: Material) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size(): mm.set_instance_transform(i, transforms[i])
	var n := MultiMeshInstance3D.new(); n.name = tag; n.multimesh = mm; n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func picture(file: String) -> Texture2D:
	if art.has(file): return art[file]
	var img := (load(ART + file + ".png") as Texture2D).get_image()
	if img.is_compressed(): img.decompress()
	img.generate_mipmaps()
	art[file] = ImageTexture.create_from_image(img)
	return art[file]

func card_mat(file: String, tint := Color.WHITE, lit := false) -> StandardMaterial3D:
	# Alpha-cut picture card: no blending, so it sorts for free and costs little.
	var key := "card_" + file + str(lit)
	if mats.has(key): return mats[key]
	var m := StandardMaterial3D.new(); m.albedo_texture = picture(file); m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not lit: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mats[key] = m
	return m

# ---------- sky, light, painted distance ----------
const BACK_Z := -150.0
const BACK_H := 120.0
const BACK_W := 860.0       # two repeats of the mirrored painting
const BACK_HORIZON := 7.0   # about camera height, so the painted horizon sits where the real one would

func _sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color8(109, 159, 204)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d3dde0"); env.ambient_light_energy = 0.5
	env.tonemap_mode = saved_environment.tonemap_mode if saved_environment else Environment.TONE_MAPPER_LINEAR
	if is_instance_valid(saved_world): saved_world.environment = env
	var sun := DirectionalLight3D.new(); sun.name = "FieldSun"
	sun.rotation_degrees = Vector3(-52, -28, 0); sun.light_color = Color("fff1d6"); sun.light_energy = 1.0
	sun.shadow_enabled = true; sun.directional_shadow_max_distance = 45.0
	add_child(sun)
	var fill := DirectionalLight3D.new(); fill.name = "FieldFill"
	fill.rotation_degrees = Vector3(-20, 150, 0); fill.light_color = Color("bcd3e6"); fill.light_energy = 0.3
	add_child(fill)
	# The far country and the sky are one painting on a wall well behind the field.
	var wall := MeshInstance3D.new(); wall.name = "PaintedDistance"
	var quad := QuadMesh.new(); quad.size = Vector2(BACK_W, BACK_H); wall.mesh = quad
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = picture("backdrop"); m.uv1_scale = Vector3(2, 1, 1); m.uv1_offset = Vector3(0.28, 0, 0)   # keeps the mirror line off centre; m.disable_fog = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	wall.material_override = m
	wall.position = Vector3(0, BACK_HORIZON + BACK_H * (0.5 - 0.47), BACK_Z)   # the painting's horizon is 47% up from its bottom
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wall)

# ---------- ground ----------
const CORNER_X := 10.4   # the front edge runs straight between these, then angles back to the ends
const CORNER_Z := 0.3
const SPREAD := 4.0     # behind the fight the hilltop widens by this much per metre back
const BACK := -64.0     # far lip of the hilltop

func edge_x(z: float) -> float:
	# Half width of the hilltop at depth z. The fight is on a spur that juts toward the camera from a broad hilltop.
	return HALF + maxf(-z - 1.0, 0.0) * SPREAD

func height(x: float, z: float) -> float:
	# Level on the hilltop; everywhere else is the country far below. The sides are sheer earth banks (see _banks).
	if z > 2.5 or z < BACK or absf(x) > edge_x(z): return LOW
	return TOP

const LOW := -24.0   # the country below the hill; far enough down that anyone falling is off screen before reaching it

const GROUND_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 near_tint : source_color;
uniform vec3 far_color : source_color;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float drop = max(-0.05 - wpos.y, 0.0);   // on the slopes, slide the picture with the fall so it does not smear
	vec2 uv = wpos.xz + vec2(-sign(wpos.x) * drop * 0.8, drop * 0.8);
	vec3 c = texture(tex, uv * 0.55).rgb;
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.5) * near_tint;   // calmer than the raw picture, to sit with the painted distance
	// broad light and dry patches, so the tiling never shows
	float patch = texture(tex, wpos.xz * 0.017 + vec2(0.37, 0.11)).g;
	float dry = smoothstep(0.42, 0.62, texture(tex, wpos.zx * 0.009).r + patch * 0.4);
	c = mix(c, c * vec3(1.25, 1.14, 0.82), dry * 0.4) * mix(0.88, 1.08, patch);
	float far = max(smoothstep(14.0, 60.0, -wpos.z), smoothstep(-6.0, -20.0, wpos.y));
	ALBEDO = mix(c, far_color, far);
	ROUGHNESS = 1.0;
}
"""

func _ground() -> void:
	var main: StaticBody3D = arena.get_node("MainPlatform")
	main.get_child(0).hide()   # this stage draws the floor
	# The hilltop: flat grass, the shape of the spur. It dips a little past the far lip so the join with the painting is hidden.
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far_x := edge_x(BACK)
	# The two front corners are cut back (CORNER_*), so the bank never stands between the camera and a fighter hanging off an end.
	var outline := [Vector3(-CORNER_X, TOP, 2.5), Vector3(CORNER_X, TOP, 2.5), Vector3(HALF, TOP, CORNER_Z), Vector3(HALF, TOP, -1.0), Vector3(far_x, TOP, BACK), Vector3(far_x, TOP - 3.0, BACK - 30.0),
		Vector3(-far_x, TOP - 3.0, BACK - 30.0), Vector3(-far_x, TOP, BACK), Vector3(-HALF, TOP, -1.0), Vector3(-HALF, TOP, CORNER_Z)]
	for tri in [[0, 1, 2], [0, 2, 9], [9, 2, 3], [9, 3, 8], [8, 3, 4], [8, 4, 7], [7, 4, 5], [7, 5, 6]]:
		for k in [tri[0], tri[2], tri[1]]:
			st.set_normal(Vector3.UP); st.add_vertex(outline[k])
	var land := MeshInstance3D.new(); land.name = "FieldGround"; land.mesh = st.commit()
	var shader := Shader.new(); shader.code = GROUND_SHADER
	var sm := ShaderMaterial.new(); sm.shader = shader
	sm.set_shader_parameter("tex", picture("grass"))
	sm.set_shader_parameter("near_tint", Color(0.9, 0.98, 0.72))
	sm.set_shader_parameter("far_color", Color8(128, 138, 92))
	land.material_override = sm
	add_child(land)
	box("LowCountry", Vector3(0, LOW - 0.05, -60), Vector3(900, 0.1, 260), sm)
	_banks()
	var worn := ball("WornPatch", Vector3(0.6, TOP, 0.1), Vector3(3.6, 0.03, 2.4), mat("worn", Color("7f8450"), "soil", Vector3(2, 2, 1)))
	worn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	worn.visible = not cloud_platforms   # the trampled patch belongs to Printer Smash

# ---------- earth banks ----------
func _banks() -> void:
	# The sheer sides of the hilltop, in cut earth: the front under the fight, the two ends where fighters fall and hang,
	# and the flanks running back. Grass hangs over the top edge.
	var dirt := StandardMaterial3D.new(); dirt.albedo_texture = picture("dirt"); dirt.albedo_color = Color(0.92, 0.86, 0.8); dirt.roughness = 1.0
	dirt.cull_mode = BaseMaterial3D.CULL_DISABLED; dirt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var path := [Vector3(-edge_x(BACK), TOP, BACK), Vector3(-HALF, TOP, -1.0), Vector3(-HALF, TOP, CORNER_Z), Vector3(-CORNER_X, TOP, 2.5), Vector3(CORNER_X, TOP, 2.5), Vector3(HALF, TOP, CORNER_Z), Vector3(HALF, TOP, -1.0), Vector3(edge_x(BACK), TOP, BACK)]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.0
	var depth := TOP - LOW
	for i in path.size() - 1:
		var a: Vector3 = path[i]; var b: Vector3 = path[i + 1]
		var along := Vector2(b.x - a.x, b.z - a.z).length()
		var normal := Vector3(b.z - a.z, 0, -(b.x - a.x)).normalized() * -1.0
		var u0 := run / 7.0; var u1 := (run + along) / 7.0; var v1 := depth / 7.0
		var quad := [[a, Vector2(u0, 0)], [b, Vector2(u1, 0)], [b + Vector3.DOWN * depth, Vector2(u1, v1)], [a + Vector3.DOWN * depth, Vector2(u0, v1)]]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(normal); st.set_uv(quad[k][1]); st.add_vertex(quad[k][0])
		run += along
	var wall := MeshInstance3D.new(); wall.name = "EarthBanks"; wall.mesh = st.commit(); wall.material_override = dirt
	add_child(wall)
	# a thin dark seam of turf where grass meets earth, following the same edge
	var turf := mat("turf_lip", Color("4f6b2c"))
	for i in range(1, path.size() - 2):
		var a: Vector3 = path[i]; var b: Vector3 = path[i + 1]
		var seam := box("TurfSeam", (a + b) * 0.5 + Vector3(0, -0.07, 0), Vector3(a.distance_to(b) + 0.1, 0.16, 0.14), turf)
		seam.rotation.y = -atan2(b.z - a.z, b.x - a.x)

# ---------- trees ----------
func _trees() -> void:
	# Oaks standing in the field: picture cards with a soft ground shadow.
	var shadow := StandardMaterial3D.new(); shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; shadow.albedo_color = Color(0.1, 0.16, 0.05, 0.38)
	var spots := [[-26.0, -30.0, 13.0, 0], [-9.5, -44.0, 12.0, 1], [8.0, -58.0, 14.0, 0], [21.0, -34.0, 11.0, 1], [34.0, -52.0, 13.0, 2],
		[-40.0, -56.0, 13.0, 1], [-17.0, -66.0, 12.0, 2], [48.0, -38.0, 12.0, 0], [-52.0, -36.0, 11.0, 2], [1.0, -72.0, 11.0, 1], [26.0, -70.0, 12.0, 0], [-31.0, -72.0, 12.0, 0]]
	for sp in spots:
		var tex := picture("tree_%d" % sp[3])
		var h: float = sp[2]; var w := h * tex.get_width() / tex.get_height()
		var n := MeshInstance3D.new(); n.name = "Oak"; var q := QuadMesh.new(); q.size = Vector2(w, h); n.mesh = q
		var base := height(sp[0], sp[1])
		n.position = Vector3(sp[0], base + h * 0.5 - 0.25, sp[1])
		var far := clampf((-sp[1] - 25.0) / 55.0, 0.0, 1.0)
		var m: StandardMaterial3D = card_mat("tree_%d" % sp[3]).duplicate()
		m.albedo_color = Color(0.86, 0.9, 0.84).lerp(Color(0.72, 0.84, 0.86), far)   # further trees pale toward the sky
		n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if sp[3] == 1 and int(sp[0]) % 2 == 0: n.scale.x = -1.0
		add_child(n)
		var sh := ball("OakShadow", Vector3(sp[0] + h * 0.18, base + 0.03, sp[1] + 0.6), Vector3(w * 0.95, 0.02, h * 0.3), shadow)
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------- power line ----------
func wire_y(x: float, row: int) -> float:
	# Height of a wire at x: it hangs lowest halfway between two poles.
	var sag := 0.0
	for i in POLE_X.size() - 1:
		if x >= POLE_X[i] and x <= POLE_X[i + 1]:
			var t: float = (x - POLE_X[i]) / (POLE_X[i + 1] - POLE_X[i])
			sag = 4.0 * t * (1.0 - t) * 0.55
	return WIRE_Y - sag - (0.9 if row == 3 else 0.0)

func wire_z(row: int) -> float:
	return WIRE_Z + [-0.85, 0.0, 0.85, 0.25][row]

func _lines() -> void:
	# A power line running across the field from left to right, behind the fight.
	var pole := mat("pole", Color("5b4636"), "wood", Vector3(1, 6, 1)); var iron := mat("iron", Color("2b2d2f")); var glass := mat("insulator", Color("9fb7b0"), "", Vector3.ONE, 0.3)
	for x in POLE_X:
		var lean := rng.randf_range(-0.07, 0.07)
		rod("Pole", Vector3(x, height(x, WIRE_Z) - 0.3, WIRE_Z), Vector3(x + lean, WIRE_Y + 0.75, WIRE_Z), 0.16, pole)
		box("CrossArm", Vector3(x, WIRE_Y - 0.12, WIRE_Z), Vector3(0.16, 0.16, 2.1), pole)
		for brace in [-1.0, 1.0]: rod("Brace", Vector3(x, WIRE_Y - 0.8, WIRE_Z), Vector3(x, WIRE_Y - 0.18, WIRE_Z + brace * 0.7), 0.03, iron)
		for row in 3: rod("Insulator", Vector3(x, WIRE_Y - 0.04, wire_z(row)), Vector3(x, WIRE_Y + 0.02, wire_z(row)), 0.07, glass)
	var line := mat("line", Color("1c1c1e"))
	for row in 4:
		var x: float = POLE_X[0]
		while x < POLE_X[-1] - 0.01:
			var nx := minf(x + 1.25, POLE_X[-1])
			var seg := rod("Wire", Vector3(x, wire_y(x, row), wire_z(row)), Vector3(nx, wire_y(nx, row), wire_z(row)), 0.022 if row < 3 else 0.03, line)
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			x = nx

# ---------- grass ----------
func _growth() -> void:
	var card := QuadMesh.new(); card.size = Vector2(0.7, 1.0); card.center_offset = Vector3(0, 0.5, 0)
	var sets: Array = [[], [], [], []]
	# the field behind the fight, thickest near it
	for i in 520:
		var z := -2.7 - pow(rng.randf(), 1.6) * 20.0
		var x := rng.randf_range(-34.0, 34.0)
		if absf(x) > edge_x(z) - 0.5: continue
		var h := rng.randf_range(0.7, 1.5)
		var basis := Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)).scaled(Vector3(h * rng.randf_range(0.9, 1.3) * (-1.0 if rng.randf() < 0.5 else 1.0), h, 1))
		sets[rng.randi() % 4].append(Transform3D(basis, Vector3(x, height(x, z) - 0.04, z)))
	# short growth along the front lip and the two cut corners
	for i in 420:
		var x := rng.randf_range(-HALF, HALF)
		var z := 2.5 if absf(x) <= CORNER_X else lerpf(2.5, CORNER_Z, (absf(x) - CORNER_X) / (HALF - CORNER_X))
		var h := rng.randf_range(0.28, 0.6)
		var basis := Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)).scaled(Vector3(h * 1.2, h, 1))
		sets[rng.randi() % 4].append(Transform3D(basis, Vector3(x, TOP - 0.08, z + rng.randf_range(-0.12, 0.04))))
	for k in 4: multi("Grass%d" % k, card, sets[k], card_mat("tuft_%d" % k, Color(0.62, 0.88, 0.5)))

# ---------- birds on the wire ----------
# A few small birds come in, land on the line, sit and chirp for a while, then fly off again. Nothing depends on them.
const BIRDS := 5

func _birds() -> void:
	chirp_player = AudioStreamPlayer.new(); chirp_player.name = "BirdChirps"; chirp_player.volume_db = -17.0; chirp_player.max_polyphony = 2
	if AudioServer.get_bus_index("SFX") >= 0: chirp_player.bus = "SFX"
	add_child(chirp_player)
	for v in 3: chirps.append(_chirp_sound(v))
	var feather := [Color("3a3532"), Color("5a4a3c"), Color("2b3440"), Color("6b5a48"), Color("44403a")]
	for i in BIRDS:
		var b := Node3D.new(); b.name = "Bird"; b.scale = Vector3.ONE * 2.0; add_child(b)   # drawn large so they read from the fight camera
		var body_mat := mat("bird%d" % i, feather[i]); var pale := mat("bird_belly", Color("b9ad9a")); var beak := mat("bird_beak", Color("d39a3a"))
		ball("Body", Vector3(0, 0, 0), Vector3(0.42, 0.26, 0.24), body_mat, b)
		ball("Belly", Vector3(0.03, -0.04, 0), Vector3(0.3, 0.2, 0.2), pale, b)
		var head := ball("Head", Vector3(0.2, 0.11, 0), Vector3(0.19, 0.18, 0.18), body_mat, b)
		box("Beak", Vector3(0.6, -0.05, 0), Vector3(0.5, 0.22, 0.26), beak, head)
		box("Tail", Vector3(-0.3, 0.0, 0), Vector3(0.26, 0.03, 0.13), body_mat, b).rotation.z = 0.25
		var wings: Array = []
		for side in [-1.0, 1.0]:
			var pivot := Node3D.new(); pivot.position = Vector3(0, 0.05, side * 0.08); b.add_child(pivot)
			box("Wing", Vector3(-0.03, 0, side * 0.2), Vector3(0.26, 0.02, 0.4), body_mat, pivot)
			wings.append(pivot)
		for n in b.find_children("*", "MeshInstance3D", true, false): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visible = false
		birds.append({"node": b, "head": head, "wings": wings, "state": "away", "t": 0.0, "wait": 1.0 + i * 2.2 + rng.randf_range(0.0, 2.0),
			"from": Vector3.ZERO, "to": Vector3.ZERO, "mid": Vector3.ZERO, "span": 1.0, "perch": Vector3.ZERO, "chirp_in": 0.0, "bob": 0.0, "face": 1.0})

func _chirp_sound(variant: int) -> AudioStreamWAV:
	# Two or three quick rising notes, made here so there is no sound file to ship.
	var rate := 22050
	var notes: Array = [[[3100.0, 4300.0, 0.07], [3500.0, 4700.0, 0.06], [3900.0, 5100.0, 0.09]], [[4200.0, 3300.0, 0.08], [3300.0, 4600.0, 0.1]], [[3600.0, 3900.0, 0.05], [3600.0, 3900.0, 0.05], [3600.0, 3900.0, 0.05], [4000.0, 4800.0, 0.08]]][variant]
	var buf := StreamPeerBuffer.new()
	var phase := 0.0
	for note in notes:
		var count := int(note[2] * rate)
		for i in count:
			var t := float(i) / count
			phase += TAU * lerpf(note[0], note[1], t) / rate
			buf.put_16(int(clampf(sin(phase) * sin(t * PI) * 0.55, -1.0, 1.0) * 32767.0))
		for i in int(0.035 * rate): buf.put_16(0)
	var wav := AudioStreamWAV.new(); wav.format = AudioStreamWAV.FORMAT_16_BITS; wav.mix_rate = rate; wav.stereo = false; wav.data = buf.data_array
	return wav

func _perch_free(x: float) -> bool:
	for b in birds:
		if b.state != "away" and absf(b.perch.x - x) < 0.7: return false
	return true

func _send(b: Dictionary) -> void:
	# pick a free place on one of the front wires and a way in from off screen
	var x := 0.0
	for attempt in 8:
		x = rng.randf_range(-13.0, 13.0)
		var near_pole := false
		for px in POLE_X:
			if absf(px - x) < 0.5: near_pole = true
		if not near_pole and _perch_free(x): break
	var row := 2
	b.perch = Vector3(x, wire_y(x, row) + 0.24, wire_z(row))
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	b.from = Vector3(x + side * rng.randf_range(24.0, 30.0), rng.randf_range(9.0, 14.0), WIRE_Z - rng.randf_range(2.0, 14.0))
	b.to = b.perch
	b.mid = b.from.lerp(b.to, 0.6) + Vector3(0, rng.randf_range(-2.5, 0.5), 0)
	b.span = rng.randf_range(3.2, 4.4); b.t = 0.0; b.state = "arriving"
	b.node.position = b.from
	b.node.visible = true

func _bird_tick(b: Dictionary, delta: float) -> void:
	var node: Node3D = b.node
	b.t += delta
	match b.state:
		"away":
			if b.t >= b.wait: _send(b)
		"arriving", "leaving":
			var u := clampf(b.t / b.span, 0.0, 1.0)
			var e := 1.0 - pow(1.0 - u, 2.0) if b.state == "arriving" else u * u   # slows in to land, speeds up leaving
			var p: Vector3 = b.from.lerp(b.mid, e).lerp(b.mid.lerp(b.to, e), e)
			var step: Vector3 = p - node.position
			node.position = p
			if absf(step.x) > 0.0005: b.face = signf(step.x)
			node.rotation = Vector3(0, 0.0 if b.face > 0.0 else PI, clampf(step.y * 6.0, -0.5, 0.6))
			var flap := sin(b.t * 28.0)
			for i in 2: b.wings[i].rotation.x = (-1.0 if i == 0 else 1.0) * (0.25 + flap * 0.85)
			if u >= 1.0:
				if b.state == "arriving":
					b.state = "perched"; b.t = 0.0; b.wait = rng.randf_range(6.0, 13.0); b.chirp_in = rng.randf_range(0.6, 2.5)
					node.position = b.perch; node.rotation = Vector3(0, rng.randf_range(-1.9, -1.2), 0)   # sits facing the fight
					for i in 2: b.wings[i].rotation.x = (-1.0 if i == 0 else 1.0) * -1.25    # wings folded
				else:
					b.state = "away"; b.t = 0.0; b.wait = rng.randf_range(4.0, 11.0); node.visible = false
		"perched":
			b.chirp_in -= delta
			b.bob = maxf(0.0, b.bob - delta * 3.0)
			if b.chirp_in <= 0.0:
				b.chirp_in = rng.randf_range(1.8, 5.0); b.bob = 1.0
				chirp_player.stream = chirps[rng.randi() % chirps.size()]; chirp_player.pitch_scale = rng.randf_range(0.9, 1.25); chirp_player.play()
				if rng.randf() < 0.3: node.rotation.y = rng.randf_range(-2.2, -0.9)   # looks about
			node.position.y = b.perch.y + absf(sin(b.bob * PI * 2.0)) * 0.05
			b.head.position.y = 0.11 + sin(b.bob * PI) * 0.04
			if b.t >= b.wait:
				var side := -1.0 if rng.randf() < 0.5 else 1.0
				b.from = b.perch; b.to = Vector3(b.perch.x + side * rng.randf_range(24.0, 32.0), rng.randf_range(11.0, 17.0), WIRE_Z - rng.randf_range(4.0, 16.0))
				b.mid = b.from + Vector3(side * 3.0, 2.2, -1.0)
				b.span = rng.randf_range(3.0, 4.0); b.t = 0.0; b.state = "leaving"

func _process(delta: float) -> void:
	if get_tree().paused: return
	for b in birds: _bird_tick(b, delta)
