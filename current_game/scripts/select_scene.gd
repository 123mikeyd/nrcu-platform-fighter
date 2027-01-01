extends TextureRect
# The lit 3D scene under the roster of the fighter select page (Mike 2027-01-01: "Sound. and a better lit, better
# scene."): one temple interior at dusk, drawn in ONE SubViewport behind the page's 2D controls.
#   a polished dark marble floor, steps, fluted columns to either side and an evening sky between them; one round
#   marble plinth per player with a ring in that player's colour; two braziers with fire, shafts of light, dust, embers.
# The fighters are the live bodies of select_live.gd, built into anchor(slot); this script never poses a fighter.
#
# How it is lit (third pass: "a bright room with fighters in it" had to become a dusk temple lit by fire):
#   the room     a dim, cool ambient and a weak moon from behind; the fire lights only what is near it
#   a fighter    a warm KEY from its brazier's side (a spot that flickers with that fire and makes the pool of light
#                on and around the plinth), and a cool RIM from behind on both sides. The rim is two things: two
#                directional lights whose cull mask names only BODY_LAYER, so they touch the fighters and nothing of
#                the room; and an edge of light drawn over each body as a second pass (scene_rim.gdshader), because
#                a black coat gives almost nothing back to a real light.
#   the ring     glows in the player's colour and, on FULL, is a small light that colours the plinth top and the feet
#
# The project renders with gl_compatibility everywhere, so nothing here needs more than that: real lights, additive
# quads for fire, shafts, rings and their bloom, CPU particles. No screen-space reflection, no volumetric fog, no depth
# of field, and no overlay on the screen: the edges are dark because no light reaches them.
# Glow: measured, it does work in a SubViewport under gl_compatibility (out/select_cinematic/probe/glow_test.gd), so
# FULL turns it on; the bloom round the fire and the rings is also drawn as additive sprites, which LIGHT relies on.
# The floor has no mirrored render any more (the second pass had one: a second camera, mirrored in the floor).
# With the camera this low, the mirror image of anything more than about 0.35 m above the floor at the plinths falls
# below the page's hint row, so a fighter's reflection could never be seen whatever the plaque covers; what was left,
# faint column feet in the open floor, cost a fifth of the frame. The floor is polished by a baked sheen, by the real
# lights' highlights on it, and by the pools of colour and firelight that are added to it.
#
# Two quality levels:  FULL   moon shadows, ring lights, all particles, 2x MSAA, glow
#                      LIGHT  no shadows, a soft blob under each fighter, few particles, no MSAA, no glow
# LIGHT is chosen when OS.has_feature("web"). Nothing the player clicks is in this scene, and the camera's slow
# drift turns about the plinths' own line, so the plinths stay under their 2D controls.
const ART := "res://assets/select_temple/"
const PLINTH_H := 0.40       # top of a plinth above the floor
const RING_Y := 0.30         # the ring sits from here to RING_TOP, under the top lip
const RING_TOP := 0.36
const DRUM_R := 0.85
const TALL := 2.05           # the height the tallest fighter is shown at (select_live.gd scales every body by one rule)
const CAMERA_AT := Vector3(0.0, 1.2, 8.0)   # low and close: below the fighters' chests, so the shot looks up at them
const BODY_LAYER := 4        # render layer 3: the fighters, and only they. The rim lights light this layer alone
const MOON := Color(0.58, 0.70, 1.0)
const RIM := Color(0.62, 0.78, 1.0)
const FIRE := Color(1.0, 0.62, 0.28)
const KEY := Color(1.0, 0.74, 0.46)
const KEY_ENERGY := 3.8
const RIM_ENERGY := 2.0
const RIM_EDGE := 1.7        # strength of the edge of light drawn over every fighter (scene_rim.gdshader)
const FIRE_ENERGY := 4.5

var quality := "full"
var viewport: SubViewport
var world: Node3D
var camera: Camera3D
var floor_material: ShaderMaterial
var plinths: Array = []      # per slot: root, anchor, ring, glow, halo, streak, lamp, light, veil, blob, colour, flare, active, shade, side
var braziers: Array = []     # per side: root, light, fires, glow, spill, power, phase, flick
var shafts: Array = []       # the shafts of light
var columns: Array = []      # where the columns stand
var column_parts: Array = [] # their five parts (foot, base, fluted shaft, capital, slab), each one MultiMesh
var pillars: Array = []      # where the four great pillars behind the braziers stand
var pillar_parts: Array = [] # their three parts (foot, base, fluted shaft)
var clock := 0.0
var mark_in := 0.0
var focal := 800.0           # pixels (of the page's 1280 x 720 canvas) per unit of slope
var pitch := 0.05            # the camera looks down by this much
var look_target := Vector3.ZERO
var held: Array = []         # textures and meshes made here, kept for as long as the scene lives (never static)

func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var full := quality == "full"
	viewport = SubViewport.new(); viewport.name = "SceneViewport"
	viewport.own_world_3d = true; viewport.size = Vector2i(64, 32)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.msaa_3d = Viewport.MSAA_2X if full else Viewport.MSAA_DISABLED
	add_child(viewport)
	world = Node3D.new(); world.name = "SceneWorld"; viewport.add_child(world)
	camera = Camera3D.new(); camera.name = "SceneCamera"; camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.near = 0.5; camera.far = 80.0
	world.add_child(camera); camera.current = true
	_light(full)
	_room(full)
	for i in 4: _plinth(i, full)
	for side in [-1.0, 1.0]: _brazier(side, full)
	_air(full)
	texture = viewport.get_texture()
	visibility_changed.connect(_sync)
	_sync()

# ---------- building ----------
func _marble(tint := Color.WHITE, rough := 0.38, grain := 0.22) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(ART + "scene_marble_pale.png"); m.albedo_color = tint
	m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * grain
	m.roughness = rough
	return m

func _part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = material; mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _cylinder(top: float, bottom: float, height: float, sides := 40) -> CylinderMesh:
	var c := CylinderMesh.new(); c.top_radius = top; c.bottom_radius = bottom; c.height = height
	c.radial_segments = sides; c.rings = 1
	return c

func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new(); b.size = size
	return b

func _quad(size: Vector2, flat := false) -> QuadMesh:
	var q := QuadMesh.new(); q.size = size
	if flat: q.orientation = PlaneMesh.FACE_Y
	return q

# A fluted column shaft: a cylinder whose outline is scalloped all the way round, with true normals, so the flutes
# catch the light. Its foot is at y = 0.
func _fluted(r_low: float, r_top: float, height: float, flutes := 20) -> ArrayMesh:
	var steps := flutes * 8
	var points := PackedVector3Array(); var normals := PackedVector3Array(); var uvs := PackedVector2Array(); var index := PackedInt32Array()
	for ring in 2:
		var radius := r_low if ring == 0 else r_top
		for k in steps + 1:
			var a := TAU * k / steps
			var r := radius * (1.0 - 0.13 * (0.5 - 0.5 * cos(flutes * a)))
			var dr := -radius * 0.13 * 0.5 * flutes * sin(flutes * a)
			var tangent := Vector2(dr * cos(a) - r * sin(a), dr * sin(a) + r * cos(a))
			var n := Vector2(tangent.y, -tangent.x).normalized()
			points.append(Vector3(r * cos(a), height * ring, r * sin(a)))
			normals.append(Vector3(n.x, 0.0, n.y))
			uvs.append(Vector2(4.0 * k / steps, 1.0 - ring))
	for k in steps:
		var low := k; var high := steps + 1 + k
		index.append_array([low, low + 1, high, high, low + 1, high + 1])
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points; arrays[Mesh.ARRAY_NORMAL] = normals; arrays[Mesh.ARRAY_TEX_UV] = uvs; arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	held.append(mesh)
	return mesh

func _soft_disc() -> GradientTexture2D:   # white in the middle, clear at the rim
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.55, Color(1, 1, 1, 0.8))
	var t := GradientTexture2D.new(); t.gradient = g; t.width = 64; t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5)
	held.append(t)
	return t

# ring: 0 a shaft, above 0 a ring of that radius, below 0 a soft round glow (scene_shaft.gdshader)
func _glow_material(colour: Color, strength: float, ring := 0.0, offset := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load(ART + "scene_shaft.gdshader")
	m.set_shader_parameter("noise", load(ART + "scene_noise.png"))
	m.set_shader_parameter("colour", colour)
	m.set_shader_parameter("strength", strength); m.set_shader_parameter("ring", ring); m.set_shader_parameter("seed", offset)
	return m

func _light(full: bool) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.006, 0.008, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.29, 0.52); env.ambient_light_energy = 0.30
	if full:
		env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.04; env.glow_hdr_threshold = 0.9
	var we := WorldEnvironment.new(); we.name = "Dusk"; we.environment = env; world.add_child(we)
	# the moon, from behind and above: weak, it only picks out the tops of the steps and the floor, and on FULL it
	# casts the shadows, which fall towards the player
	var moon := DirectionalLight3D.new(); moon.name = "Moon"; moon.light_color = MOON; moon.light_energy = 0.5
	moon.shadow_enabled = full; moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 28.0; moon.shadow_opacity = 0.8
	world.add_child(moon); moon.look_at_from_position(Vector3(-2.4, 6.0, -8.0), Vector3(0, 0.6, 0), Vector3.UP)
	# the rim: two cool lights from behind, one over each shoulder, for the fighters alone
	for side in [-1.0, 1.0]:
		var rim := DirectionalLight3D.new(); rim.name = "RimLeft" if side < 0.0 else "RimRight"
		rim.light_color = RIM; rim.light_energy = RIM_ENERGY; rim.shadow_enabled = false
		rim.light_cull_mask = BODY_LAYER
		world.add_child(rim); rim.look_at_from_position(Vector3(side * 6.0, 3.0, -5.5), Vector3(0, 1.3, 0), Vector3.UP)
	# and a little fill from the front for the fighters alone, so that black clothes are dark grey, not a hole
	var fill := DirectionalLight3D.new(); fill.name = "BodyFill"; fill.light_color = Color(0.86, 0.84, 1.0); fill.light_energy = 0.4
	fill.shadow_enabled = false; fill.light_cull_mask = BODY_LAYER; fill.light_specular = 0.0
	world.add_child(fill); fill.look_at_from_position(Vector3(0.0, 3.0, 8.0), Vector3(0, 1.3, 0), Vector3.UP)

func _room(full: bool) -> void:
	# floor
	floor_material = ShaderMaterial.new(); floor_material.shader = load(ART + "scene_floor.gdshader")
	floor_material.set_shader_parameter("marble", load(ART + "scene_marble_dark.png"))
	floor_material.set_shader_parameter("sheen", 1.0)
	var ground := _part(world, _quad(Vector2(60, 30), true), floor_material, Vector3(0, 0, -1.0), false)
	ground.name = "Floor"
	# five broad steps up to the terrace: dark stone, so they are lit only where the fire is near
	var stone := _marble(Color(0.36, 0.35, 0.37), 0.6)
	for k in range(1, 6): _part(world, _box(Vector3(44, 0.14 * k, 0.45)), stone, Vector3(0, 0.07 * k, -2.6 - 0.45 * k)).name = "Step%d" % k
	_part(world, _box(Vector3(44, 0.70, 10.0)), stone, Vector3(0, 0.35, -10.075)).name = "Terrace"
	# The colonnade across the back of the terrace, in two groups with the sky open between them: each column a square
	# foot and a round base, a fluted shaft that narrows upwards, a flared capital under a square slab, and a beam
	# across the tops. The columns are of a height whose capitals are inside the picture.
	var pale := _marble(Color(0.62, 0.60, 0.60), 0.7, 0.5)
	var shaft := _fluted(0.27, 0.22, 2.05, 12)
	var torus := _cylinder(0.31, 0.35, 0.12, 24)
	var foot := _box(Vector3(0.80, 0.12, 0.80))
	var bell := _cylinder(0.38, 0.23, 0.20, 24)
	var slab := _box(Vector3(0.84, 0.14, 0.84))
	# (all the columns are drawn as five MultiMeshes, one per part, so the whole colonnade costs five draw calls)
	var places: Array = []
	for row in [[-9.3, [3.9, 6.1, 8.3, 10.5, 12.7]]]:
		for x in row[1]:
			for side in [-1.0, 1.0]: places.append(Vector3(side * x, 0.70, row[0]))
		var first: float = row[1][0]; var last: float = row[1][row[1].size() - 1]
		for side in [-1.0, 1.0]:
			_part(world, _box(Vector3(last - first + 1.0, 0.5, 0.78)), pale, Vector3(side * (first + last) * 0.5, 0.70 + 2.63 + 0.25, row[0])).name = "Beam"
	columns = places
	for part in [[foot, 0.06, "Foot"], [torus, 0.18, "Base"], [shaft, 0.24, "Shaft"], [bell, 2.39, "Capital"], [slab, 2.56, "Slab"]]:
		var many := MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.mesh = part[0]; many.instance_count = places.size()
		for k in places.size(): many.set_instance_transform(k, Transform3D(Basis.IDENTITY, places[k] + Vector3(0, part[1], 0)))
		var drawn := MultiMeshInstance3D.new(); drawn.name = "Column" + part[2]; drawn.multimesh = many; drawn.material_override = pale
		world.add_child(drawn); column_parts.append(drawn)
		held.append(many)
	# In front of that far colonnade, behind each brazier: two great pillars of the near porch, whose tops are out of
	# the picture. They are what the fire lights: gold on the side towards it, dark on the other.
	for side in [-1.0, 1.0]:
		for x in [5.7, 8.3]: pillars.append(Vector3(side * x, 0.70, -6.0))
	for part in [[_box(Vector3(1.7, 0.2, 1.7)), 0.1, "Foot"], [_cylinder(0.70, 0.78, 0.24, 28), 0.32, "Base"], [_fluted(0.62, 0.55, 7.0, 16), 0.44, "Shaft"]]:
		var many := MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.mesh = part[0]; many.instance_count = pillars.size()
		for k in pillars.size(): many.set_instance_transform(k, Transform3D(Basis.IDENTITY, pillars[k] + Vector3(0, part[1], 0)))
		var drawn := MultiMeshInstance3D.new(); drawn.name = "Pillar" + part[2]; drawn.multimesh = many; drawn.material_override = pale
		world.add_child(drawn); pillar_parts.append(drawn)
		held.append(many)
	# the last of the day's light from the west, on the set only (not the fighters): dim, and from the side, so the
	# flutes and the steps have a lit and a dark side
	var afterglow := DirectionalLight3D.new(); afterglow.name = "Afterglow"; afterglow.light_color = Color(0.56, 0.50, 0.78)
	afterglow.light_energy = 0.38; afterglow.shadow_enabled = false; afterglow.light_cull_mask = 0xFFFFF & ~BODY_LAYER
	world.add_child(afterglow); afterglow.look_at_from_position(Vector3(-9.0, 2.6, 4.0), Vector3(0, 1.4, -6.0), Vector3.UP)
	var sky := ShaderMaterial.new(); sky.shader = load(ART + "scene_sky.gdshader")
	_part(world, _quad(Vector2(110, 14)), sky, Vector3(0, 4.6, -26.0), false).name = "Sky"

func _plinth(i: int, full: bool) -> void:
	var root := Node3D.new(); root.name = "Plinth%d" % (i + 1); world.add_child(root)
	var pale := _marble(Color(0.58, 0.57, 0.58), 0.42)
	_part(root, _cylinder(DRUM_R + 0.08, DRUM_R + 0.10, 0.08), pale, Vector3(0, 0.04, 0))
	_part(root, _cylinder(DRUM_R, DRUM_R, RING_Y - 0.08), pale, Vector3(0, 0.08 + (RING_Y - 0.08) * 0.5, 0))
	var ring_material := StandardMaterial3D.new(); ring_material.albedo_color = Color(0.05, 0.05, 0.05)
	ring_material.emission_enabled = true; ring_material.roughness = 0.4
	var ring := _part(root, _cylinder(DRUM_R + 0.012, DRUM_R + 0.012, RING_TOP - RING_Y), ring_material, Vector3(0, (RING_Y + RING_TOP) * 0.5, 0), false)
	ring.name = "Ring"
	_part(root, _cylinder(DRUM_R + 0.05, DRUM_R + 0.05, PLINTH_H - RING_TOP), pale, Vector3(0, (PLINTH_H + RING_TOP) * 0.5, 0))
	# the ring's colour, three times over as light that is added to the picture: a thin ring round the fighter's feet
	# on the plinth's top, a soft streak along the ring's front (its bloom), and a pool on the floor round the plinth
	var halo_material := _glow_material(Color.WHITE, 0.5, 0.86)
	_part(root, _quad(Vector2((DRUM_R + 0.05) * 2.0, (DRUM_R + 0.05) * 2.0), true), halo_material, Vector3(0, PLINTH_H + 0.003, 0), false).name = "Halo"
	var streak_material := _glow_material(Color.WHITE, 0.4, -1.0)
	_part(root, _quad(Vector2(DRUM_R * 2.0 + 0.9, 0.5)), streak_material, Vector3(0, (RING_Y + RING_TOP) * 0.5, DRUM_R + 0.03), false).name = "RingBloom"
	var glow_material := _glow_material(Color.WHITE, 0.2, 0.58)
	var glow := _part(root, _quad(Vector2(3.6, 3.6), true), glow_material, Vector3(0, 0.006, 0), false); glow.name = "RingGlow"
	# FULL: the ring is also a small light, so the plinth's top and the fighter's feet take a little of its colour
	var ring_light: OmniLight3D = null
	if full:
		ring_light = OmniLight3D.new(); ring_light.name = "RingLight"; ring_light.omni_range = 1.5; ring_light.omni_attenuation = 1.6
		ring_light.shadow_enabled = false; ring_light.light_energy = 0.0
		root.add_child(ring_light); ring_light.position = Vector3(0, PLINTH_H + 0.14, 0.35)
	# the key: this fighter's own warm light, from its brazier's side (fit() aims it). It makes the pool of light on
	# and around the plinth, flickers with that fire, and fades up when a fighter appears
	var lamp := SpotLight3D.new(); lamp.name = "Lamp"; lamp.light_color = KEY; lamp.light_energy = 0.0
	lamp.spot_range = 8.0; lamp.spot_angle = 25.0; lamp.spot_angle_attenuation = 1.4; lamp.spot_attenuation = 0.7; lamp.shadow_enabled = false   # it dies before the steps
	root.add_child(lamp); lamp.position = Vector3(-2.6, 3.7, 3.2)
	# a veil of shadow in front of the plinth: a fighter rises out of it
	var veil_material := StandardMaterial3D.new(); veil_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	veil_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; veil_material.albedo_texture = _soft_disc()
	veil_material.albedo_color = Color(0.004, 0.006, 0.016, 0.0); veil_material.no_depth_test = false
	var veil := _part(root, _quad(Vector2(3.0, 3.8)), veil_material, Vector3(0, PLINTH_H + 1.35, 0.95), false); veil.name = "Veil"
	veil.visible = false
	var blob: MeshInstance3D = null
	if not full:   # LIGHT: no shadows, so a soft dark blob grounds the fighter
		var blob_material := StandardMaterial3D.new(); blob_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		blob_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; blob_material.albedo_texture = _soft_disc()
		blob_material.albedo_color = Color(0, 0, 0, 0.6)
		blob = _part(root, _quad(Vector2(1.5, 1.5), true), blob_material, Vector3(0, PLINTH_H + 0.004, 0), false); blob.name = "Blob"
	var anchor := Node3D.new(); anchor.name = "Anchor"; anchor.position = Vector3(0, PLINTH_H, 0); root.add_child(anchor)
	var rim_material := ShaderMaterial.new(); rim_material.shader = load(ART + "scene_rim.gdshader")
	rim_material.set_shader_parameter("colour", Color(0.50, 0.72, 1.0)); rim_material.set_shader_parameter("strength", RIM_EDGE)
	root.visible = false
	plinths.append({"root": root, "anchor": anchor, "ring": ring_material, "glow": glow_material, "halo": halo_material, "streak": streak_material, "rim": rim_material,
		"lamp": lamp, "light": ring_light, "veil": veil, "veil_material": veil_material, "blob": blob, "colour": Color.WHITE, "flare": 0.0,
		"active": false, "shade": 0.0, "side": 0, "tween": null})

func _brazier(side: float, full: bool) -> void:
	var root := Node3D.new(); root.name = "BrazierLeft" if side < 0.0 else "BrazierRight"; world.add_child(root)
	var bronze := StandardMaterial3D.new(); bronze.albedo_color = Color(0.40, 0.25, 0.11); bronze.metallic = 0.8; bronze.roughness = 0.45
	var bowl := StandardMaterial3D.new(); bowl.albedo_color = Color(0.46, 0.29, 0.13); bowl.metallic = 0.6; bowl.roughness = 0.5
	bowl.emission_enabled = true; bowl.emission = Color(0.55, 0.20, 0.04); bowl.emission_energy_multiplier = 0.45   # the fire's glow on its own bowl
	_part(root, _cylinder(0.30, 0.36, 0.07, 20), bronze, Vector3(0, 0.035, 0))
	_part(root, _cylinder(0.05, 0.08, 1.04, 10), bronze, Vector3(0, 0.59, 0))
	_part(root, _cylinder(0.12, 0.06, 0.10, 12), bronze, Vector3(0, 1.13, 0))
	_part(root, _cylinder(0.52, 0.16, 0.30, 28), bowl, Vector3(0, 1.30, 0))
	var coals := StandardMaterial3D.new(); coals.albedo_color = Color(0.1, 0.03, 0.0); coals.emission_enabled = true
	coals.emission = Color(1.0, 0.40, 0.06); coals.emission_energy_multiplier = 2.5
	_part(root, _cylinder(0.49, 0.49, 0.02, 28), coals, Vector3(0, 1.455, 0), false)
	# the fire: three sheets over each other, a wide red one, a middle one and a small hot core, each moving at its
	# own speed (scene_fire.gdshader); behind them a soft warm glow, the fire's bloom, and a spill of it on the floor
	var fires: Array = []
	var sheets := [[Vector2(1.55, 1.5), 0.0, 0.75, 0.0], [Vector2(1.12, 1.2), 0.5, 1.0, 0.41], [Vector2(0.68, 0.84), 1.0, 1.35, 0.83]]
	for k in sheets.size():
		var fm := ShaderMaterial.new(); fm.shader = load(ART + "scene_fire.gdshader")
		fm.set_shader_parameter("noise", load(ART + "scene_noise.png"))
		fm.set_shader_parameter("heat", sheets[k][1]); fm.set_shader_parameter("speed", sheets[k][2])
		fm.set_shader_parameter("seed", sheets[k][3] + (0.23 if side > 0.0 else 0.0))
		var size: Vector2 = sheets[k][0]
		_part(root, _quad(size), fm, Vector3(0.0, 1.42 + size.y * 0.5, 0.03 * k), false).name = "Fire%d" % k
		fires.append(fm)
	var glow_material := _glow_material(FIRE, 0.3, -1.0)
	_part(root, _quad(Vector2(3.4, 3.4)), glow_material, Vector3(0, 1.95, -0.06), false).name = "FireBloom"
	var spill_material := _glow_material(FIRE, 0.12, -1.0)
	_part(root, _quad(Vector2(5.0, 4.0), true), spill_material, Vector3(0, 0.012, 0.3), false).name = "FireSpill"
	# and the real light of it: warm, with a short reach, on the bowl, the steps behind, the floor below and the
	# nearest columns. It flickers.
	var light := OmniLight3D.new(); light.name = "FireLight"; light.light_color = FIRE; light.light_energy = FIRE_ENERGY
	light.omni_range = 9.0; light.omni_attenuation = 1.5; light.shadow_enabled = false
	light.light_specular = 0.3   # on the polished floor its mirror image would be a white blot in the page's bottom corner
	root.add_child(light); light.position = Vector3(0, 1.8, 0.8)
	var embers := CPUParticles3D.new(); embers.name = "Embers"; embers.amount = 26 if full else 8; embers.lifetime = 3.4
	embers.direction = Vector3.UP; embers.spread = 26.0; embers.initial_velocity_min = 0.6; embers.initial_velocity_max = 1.5
	embers.gravity = Vector3(0, 0.3, 0); embers.tangential_accel_min = -0.6; embers.tangential_accel_max = 0.6
	embers.scale_amount_min = 0.5; embers.scale_amount_max = 1.5
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; embers.emission_sphere_radius = 0.28
	embers.mesh = _quad(Vector2(0.06, 0.06)); embers.color_ramp = _ramp(Color(1.0, 0.86, 0.5), Color(1.0, 0.34, 0.08))
	embers.material_override = _spark(); embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(embers); embers.position = Vector3(0, 1.75, 0)
	braziers.append({"root": root, "light": light, "fires": fires, "glow": glow_material, "spill": spill_material, "power": 1.0,
		"phase": 1.7 if side > 0.0 else 0.0, "flick": 1.0, "tween": null})

func _spark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft_disc()
	return m

func _ramp(colour: Color, last := Color(-1, 0, 0)) -> Gradient:
	var end := colour if last.r < 0.0 else last
	var g := Gradient.new(); g.set_color(0, Color(colour, 0.0)); g.set_color(1, Color(end, 0.0))
	g.add_point(0.15, Color(colour, 1.0)); g.add_point(0.7, Color(end, 0.7))
	return g

func _motes(amount: int, box: Vector3, size: float, colour: Color) -> CPUParticles3D:
	var dust := CPUParticles3D.new(); dust.amount = amount; dust.lifetime = 8.0; dust.preprocess = 8.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; dust.emission_box_extents = box
	dust.direction = Vector3(1, 0.25, 0); dust.spread = 180.0; dust.initial_velocity_min = 0.02; dust.initial_velocity_max = 0.07
	dust.gravity = Vector3.ZERO; dust.scale_amount_min = 0.5; dust.scale_amount_max = 1.5
	dust.mesh = _quad(Vector2(size, size)); dust.color_ramp = _ramp(colour); dust.material_override = _spark()
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return dust

func _air(full: bool) -> void:
	# Three shafts of moonlight slanting in between the columns, behind the fighters: soft additive sheets, each with
	# dust drifting inside it and a pale pool where it meets the floor.
	for row in [[-3.9, -2.3, 0.44, 0.0, 2.0], [-1.1, -3.1, 0.30, 0.31, 1.5], [4.4, -2.5, -0.46, 0.62, 2.2]]:
		var length := 7.6
		var beam := _part(world, _quad(Vector2(row[4], length)), _glow_material(Color(0.72, 0.82, 1.0), 0.66, 0.0, row[3]), Vector3(row[0], 3.3, row[1]), false)
		beam.rotation.z = row[2]; beam.name = "Shaft"
		shafts.append(beam)
		var motes := _motes(14 if full else 4, Vector3(row[4] * 0.3, length * 0.42, 0.2), 0.034, Color(0.82, 0.90, 1.0))
		motes.name = "ShaftDust"; beam.add_child(motes)
		var land := Vector3(row[0] + sin(row[2]) * length * 0.5, 0.014, row[1] + 0.3)
		_part(world, _quad(Vector2(row[4] * 1.5, 1.5), true), _glow_material(Color(0.60, 0.72, 1.0), 0.2, -1.0), land, false).name = "ShaftPool"
	# and warm dust in the firelight round the plinths
	var dust := _motes(34 if full else 10, Vector3(6.0, 1.5, 1.3), 0.03, Color(1.0, 0.84, 0.58))
	dust.name = "Dust"
	world.add_child(dust); dust.position = Vector3(0, 1.9, 0.7)

# ---------- what the page asks ----------
# Place the scene on the page and aim the camera so that, in the page's own pixels, the front of a plinth's drum
# just under its ring is at plaque_y and the top of the tallest fighter is at head_y (both measured from the page's
# top). Plinths stand spacing pixels apart. Returns the pixels that one metre covers at the plinths.
func fit(rect: Rect2, plaque_y: float, head_y: float, spacing: float, slots: Array, colours: Array, active: int) -> float:
	position = rect.position; size = rect.size
	var half := rect.size.y * 0.5
	var low := Vector3(0, RING_Y, DRUM_R)
	var high := Vector3(0, PLINTH_H + TALL, 0)
	var want_low := plaque_y - rect.position.y
	var want_high := head_y - rect.position.y
	for n in 24:
		var a := _project_y(low, half); var b := _project_y(high, half)
		focal *= (want_low - want_high) / maxf(a - b, 1.0)
		a = _project_y(low, half); b = _project_y(high, half)
		pitch += atan(((a + b) - (want_low + want_high)) * 0.5 / focal)
	var ppm := focal / _depth(Vector3(0, PLINTH_H, 0))
	var shown := 0
	for i in 4:
		var p: Dictionary = plinths[i]
		var on: bool = i in slots
		p.root.visible = on
		if not on: continue
		p.root.position.x = (shown - (slots.size() - 1) * 0.5) * spacing / ppm
		p.colour = colours[i]; p.active = i == active
		for key in ["glow", "halo", "streak"]: p[key].set_shader_parameter("colour", p.colour)
		if p.light: p.light.light_color = p.colour
		# the key comes from the side of the nearer brazier (the left one for a plinth in the middle)
		p.side = 0 if p.root.position.x <= 0.01 else 1
		var from := -1.0 if p.side == 0 else 1.0
		p.lamp.look_at_from_position(p.root.position + Vector3(from * 2.6, 3.7, 3.2), p.root.position + Vector3(0, 1.15, 0), Vector3.UP)
		shown += 1
	# the braziers stand near the foot of the steps, 76 pixels in from the page's sides: behind the plinths' line, so a
	# fighter on an outer plinth stands in front of the fire, never inside it
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		braziers[k].root.position = Vector3(side * (rect.size.x * 0.5 - 76.0) * _depth(Vector3(0, 1.2, -1.7)) / focal, 0, -1.7)
	look_target = Vector3(0, PLINTH_H, 0)
	_aim(0.0)
	_sync()
	return ppm

func _basis() -> Basis:
	return Basis(Vector3.RIGHT, -pitch)

func _depth(p: Vector3) -> float:
	return -(_basis().inverse() * (p - CAMERA_AT)).z

func _project_y(p: Vector3, half: float) -> float:
	var q := _basis().inverse() * (p - CAMERA_AT)
	return half - q.y / -q.z * focal

# Where a point of the scene is on the page (with the camera at rest).
func on_page(p: Vector3) -> Vector2:
	var q := _basis().inverse() * (p - CAMERA_AT)
	return position + Vector2(size.x * 0.5 + q.x / -q.z * focal, size.y * 0.5 - q.y / -q.z * focal)

func plinth_at(slot: int) -> Vector3:
	return plinths[slot].root.position

func anchor(slot: int) -> Node3D:
	return plinths[slot].anchor

# Everything that is drawn of a fighter goes on BODY_LAYER: the rim lights and the fill find it there, and the set's
# side light leaves it alone. Called when a body arrives, and a few times a second for what a taunt adds later.
func mark(slot: int) -> void:
	var p: Dictionary = plinths[slot]
	for v in p.anchor.find_children("*", "VisualInstance3D", true, false):
		if v.layers != BODY_LAYER: v.layers = BODY_LAYER
		# the cool edge from behind, drawn over the body's own materials (scene_rim.gdshader), so it shows on black too
		if v is MeshInstance3D and v.material_overlay == null and not v.has_meta("no_rim"):
			if _takes_rim(v): v.material_overlay = p.rim
			else: v.set_meta("no_rim", true)

# The edge of light is a second pass over the same mesh. It is left off a mesh it would be wrong on: one whose own
# shader moves its vertices (the second pass would draw it unmoved: Don Piedro), and see-through, unshaded or additive
# parts (auras, wings, flashes), which have no solid edge to light.
func _takes_rim(m: MeshInstance3D) -> bool:
	if m.mesh == null: return false
	for s in m.mesh.get_surface_count():
		var material: Material = m.get_active_material(s)
		if material is ShaderMaterial:
			if material.shader == null or "void vertex" in material.shader.code or "blend_add" in material.shader.code: return false
		elif material is BaseMaterial3D:
			if material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED: return false
			if material.blend_mode != BaseMaterial3D.BLEND_MODE_MIX: return false
	return true

# A pick: the ring flares and the nearer brazier surges for a moment.
func flare(slot: int) -> void:
	var p: Dictionary = plinths[slot]
	p.flare = 1.0
	var b: Dictionary = braziers[0 if p.root.position.x <= 0.0 else 1]
	if b.tween: b.tween.kill()
	b.tween = create_tween()
	b.tween.tween_method(_surge.bind(braziers.find(b)), 2.1, 1.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _surge(v: float, side: int) -> void:
	braziers[side].power = v

# A fighter appears on a plinth: out of shadow, its key fading up over `seconds`. `rest` is how much shadow stays
# (a fighter that is only being looked at keeps a little; a pick has none).
func reveal(slot: int, seconds: float, rest: float, from := 1.0) -> void:
	var p: Dictionary = plinths[slot]
	if p.tween: p.tween.kill()
	p.shade = maxf(from, p.shade)
	p.tween = create_tween()
	p.tween.tween_method(_shade.bind(slot), p.shade, rest, maxf(seconds, 0.01))

func _shade(v: float, slot: int) -> void:
	plinths[slot].shade = v

func settle(slot: int, rest: float) -> void:   # no fade: the shadow that should be there now
	var p: Dictionary = plinths[slot]
	if p.tween and p.tween.is_valid() and p.tween.is_running(): return
	p.shade = rest

# ---------- every frame ----------
func _aim(t: float) -> void:
	# a slow drift: the camera turns a few centimetres about the plinths' line, so the plinths stay where they are
	var swing := sin(t * 0.11) * 0.006          # about 5 cm to either side, a period of nearly a minute
	var lift := sin(t * 0.083 + 1.0) * 0.003    # about 2 cm up and down
	var turn := Basis(Vector3.UP, swing) * Basis(Vector3.RIGHT, -lift)
	var at: Vector3 = look_target + turn * (CAMERA_AT - look_target)
	camera.fov = rad_to_deg(2.0 * atan(size.y * 0.5 / focal))
	camera.transform = Transform3D(turn * _basis(), at)

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	clock += delta
	_aim(clock)
	for b in braziers:
		# a fire's flicker: three unrelated waves, about a fifth either way
		var f: float = 1.0 + 0.13 * sin(clock * 9.1 + b.phase) + 0.09 * sin(clock * 14.7 + b.phase * 2.3) + 0.06 * sin(clock * 23.3 + b.phase * 0.7)
		b.flick = f
		b.light.light_energy = FIRE_ENERGY * f * b.power
		b.glow.set_shader_parameter("strength", 0.30 * f * minf(b.power, 1.6))
		b.spill.set_shader_parameter("strength", 0.12 * f * minf(b.power, 1.6))
		for fm in b.fires: fm.set_shader_parameter("power", b.power)
	mark_in -= delta
	var marking := mark_in <= 0.0
	if marking: mark_in = 0.2
	for i in plinths.size():
		var p: Dictionary = plinths[i]
		if not p.root.visible: continue
		if marking: mark(i)
		p.flare = move_toward(p.flare, 0.0, delta / 0.8)
		var flare: float = p.flare * p.flare
		var c: Color = p.colour   # kept saturated: a ring brighter than the screen's white would turn every colour pale
		var top: float = maxf(maxf(c.r, c.g), maxf(c.b, 0.01))
		p.ring.emission = Color(pow(c.r / top, 1.6), pow(c.g / top, 1.6), pow(c.b / top, 1.6))
		p.ring.emission_energy_multiplier = (1.0 if p.active else 0.7) * (0.92 + 0.08 * sin(clock * 2.4)) + flare * 5.0
		p.glow.set_shader_parameter("strength", (0.30 if p.active else 0.16) + flare * 1.1)
		p.halo.set_shader_parameter("strength", (0.6 if p.active else 0.34) + flare * 2.0)
		p.streak.set_shader_parameter("strength", (0.42 if p.active else 0.24) + flare * 1.4)
		if p.light: p.light.light_energy = (2.2 if p.active else 1.5) + flare * 5.0
		# the key flickers with the fire on its side, and surges with it
		var fire: Dictionary = braziers[p.side]
		p.lamp.light_energy = KEY_ENERGY * (1.0 - p.shade) * fire.flick * sqrt(fire.power)
		p.veil.visible = p.shade > 0.004
		p.veil_material.albedo_color.a = p.shade * 0.92
		p.rim.set_shader_parameter("amount", 1.0 - p.shade)

func _sync() -> void:
	if viewport == null: return
	var on := is_visible_in_tree() and size.y > 2.0
	var scale_now := 1.0
	if is_inside_tree(): scale_now = clampf(get_viewport().get_final_transform().get_scale().x * get_global_transform().get_scale().x, 0.5, 2.0)
	var want := Vector2i(maxi(int(ceil(size.x * scale_now)), 2), maxi(int(ceil(size.y * scale_now)), 2))
	if on and viewport.size != want: viewport.size = want
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and viewport != null: _sync()

func _exit_tree() -> void:
	for p in plinths:
		if p.tween: p.tween.kill()
		p.tween = null
	for b in braziers:
		if b.tween: b.tween.kill()
		b.tween = null
	texture = null
	plinths.clear(); braziers.clear(); shafts.clear(); columns.clear(); column_parts.clear(); pillars.clear(); pillar_parts.clear(); held.clear()
