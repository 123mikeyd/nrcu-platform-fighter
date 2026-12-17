extends Node3D
# Music Hall, rebuilt (2026-12-14): new boards / panelling / curtain art and the Nous Girl sticker crowd in the pit
# and the back rows. It is a walled stage: a short wall at each end of the floor, launched fighters bounce off the walls,
# and the way out is up and over. Two lighting rafters bracketed to the side walls and one long truss on chain hoists
# over the middle, which rides slowly up and down the way a real one is trimmed.
# Layout it expects from the arena: main floor 20 wide; LeftPlatform / RightPlatform are the two rafters (see BOX_*).
# The truss is this script's own moving platform, built like the old Meadow crossing (AnimatableBody3D, layer 2, pass-through).
# Lifecycle follows rain_street_match_stage.gd. Kept light: one shadowed light, two small fill lights, beams are plain
# see-through cones (no real spotlights), crowd is flat cards. No strobes; lights only drift.
const ART := "res://assets/stage_art/hall/"
const STICKERS := "res://assets/stage_art/crowd/"   # sticker 36 is never used; one tint per seat
const IDLE := [1, 3, 6, 7, 10, 11, 14, 28, 39, 49, 51, 56, 59, 60]
const HYPE := [2, 13, 20, 33, 34, 37, 38, 52, 58]
const TINTS := [Color(1, 1, 1), Color(1, 1, 1), Color(0.45, 0.85, 1.0), Color(1.0, 0.55, 0.8), Color(0.6, 1.0, 0.5), Color(1.0, 0.85, 0.35), Color(0.75, 0.6, 1.0), Color(1.0, 0.62, 0.4), Color(0.5, 1.0, 0.85)]
const HALF := 10.0          # half width of the stage floor
const TOP := -0.05
const BOX_X := 7.9          # centre of each wall rafter: it runs from the wall (x=10) in to x=5.8
const BOX_SIZE := Vector3(4.2, 0.4, 3.4)
const BOX_Y := 3.1          # centre height; top at 3.3
const WALL_TOP := 5.2       # the side walls stand this high; above them is open
const WALL_THICK := 1.0
const TRUSS_SIZE := Vector3(8.0, 0.4, 3.4)
const TRUSS_Y := 6.2       # middle of its travel
const TRUSS_REACH := 0.6    # rides this far up and down on its hoists

var arena
var saved_world: WorldEnvironment
var saved_environment: Environment
var saved_lights: Array = []
var rng := RandomNumberGenerator.new()
var art := {}
var mats := {}
var seats: Array = []
var beams: Array = []
var truss: AnimatableBody3D
var walls: Array = []
var clock := 0.0
var ride_clock := 0.0
var hype := false

func _ready() -> void:
	name = "MusicHallStage"
	arena = get_parent()
	rng.seed = 808
	for child in arena.get_children():
		if child is WorldEnvironment:
			saved_world = child; saved_environment = child.environment
		if child is Light3D:
			saved_lights.append([child, child.visible]); child.visible = false
	var bounds := preload("res://scripts/stage_bounds.gd")
	bounds.wall_bounce = true
	_light()
	_room()
	_stage()
	_walls()
	_rafters()
	_backline()
	_crowd()
	_truss()

func _exit_tree() -> void:
	preload("res://scripts/stage_bounds.gd").reset()
	if is_instance_valid(arena) and arena.has_node("MainPlatform"): arena.get_node("MainPlatform").remove_meta("no_ledge")
	for w in walls:
		if is_instance_valid(w): w.queue_free()
	if is_instance_valid(truss): truss.queue_free()
	if is_instance_valid(saved_world): saved_world.environment = saved_environment
	for item in saved_lights:
		if is_instance_valid(item[0]): item[0].visible = item[1]

# ---------- helpers ----------
func picture(file: String, folder := ART, width := 0) -> Texture2D:
	var key := folder + file
	if art.has(key): return art[key]
	var source := load(folder + file + ".png") as Texture2D
	if source == null: return null
	var img := source.get_image()
	if img.is_compressed(): img.decompress()
	if width > 0 and img.get_width() != width: img.resize(width, int(float(width) * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	art[key] = ImageTexture.create_from_image(img)
	return art[key]

func tex_mat(key: String, file: String, tile: Vector3, tint := Color.WHITE, rough := 0.8) -> StandardMaterial3D:
	if mats.has(key): return mats[key]
	var m := StandardMaterial3D.new(); m.albedo_texture = picture(file); m.albedo_color = tint; m.uv1_scale = tile; m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats[key] = m
	return m

func plain(key: String, color: Color, rough := 0.7, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	if mats.has(key): return mats[key]
	var m := StandardMaterial3D.new(); m.albedo_color = color; m.roughness = rough; m.metallic = metal
	if glow > 0.0: m.emission_enabled = true; m.emission = color; m.emission_energy_multiplier = glow
	mats[key] = m
	return m

func box(tag: String, pos: Vector3, size: Vector3, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size
	n.name = tag; n.mesh = b; n.position = pos; n.material_override = material
	parent.add_child(n)
	return n

func rod(tag: String, a: Vector3, b: Vector3, radius: float, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var c := CylinderMesh.new()
	c.top_radius = radius; c.bottom_radius = radius; c.height = a.distance_to(b); c.radial_segments = 10; c.rings = 1
	n.name = tag; n.mesh = c; n.position = (a + b) * 0.5; n.material_override = material
	var dir := (b - a).normalized()
	if absf(dir.dot(Vector3.UP)) < 0.999: n.quaternion = Quaternion(Vector3.UP, dir)
	parent.add_child(n)
	return n

func cone(parent: Node3D, color: Color, length: float, spread: float, strength := 0.16) -> MeshInstance3D:
	# A light beam: a see-through cone, drawn additively. Costs far less than a real spotlight.
	var n := MeshInstance3D.new(); var c := CylinderMesh.new()
	c.top_radius = 0.1; c.bottom_radius = spread; c.height = length; c.radial_segments = 16; c.rings = 1; c.cap_top = false; c.cap_bottom = false
	n.mesh = c; n.position.y = -length * 0.5
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(color, strength); m.cull_mode = BaseMaterial3D.CULL_DISABLED
	n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

# ---------- light ----------
func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color("0b0a0d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e7d3bd"); env.ambient_light_energy = 0.55
	env.tonemap_mode = saved_environment.tonemap_mode if saved_environment else Environment.TONE_MAPPER_LINEAR
	if is_instance_valid(saved_world): saved_world.environment = env
	var key := DirectionalLight3D.new(); key.name = "HallKey"
	key.rotation_degrees = Vector3(-46, -18, 0); key.light_color = Color("ffe6c4"); key.light_energy = 0.95
	key.shadow_enabled = true; key.directional_shadow_max_distance = 40.0
	add_child(key)
	for side in [-1.0, 1.0]:
		var rim := OmniLight3D.new(); rim.position = Vector3(side * 8.0, 5.0, -4.0)
		rim.light_color = Color("ff5aa0") if side < 0.0 else Color("48b8ff"); rim.light_energy = 2.2; rim.omni_range = 13.0
		add_child(rim)

# ---------- the room ----------
func _room() -> void:
	var panel := tex_mat("panel", "panel", Vector3(6, 3, 1), Color(0.95, 0.9, 0.9))
	var panel_side := tex_mat("panel_side", "panel", Vector3(3, 3, 1), Color(0.8, 0.76, 0.76))
	var curtain := tex_mat("curtain", "curtain", Vector3(1.2, 1, 1), Color(1, 0.95, 0.95), 0.95)
	var curtain_wide := tex_mat("curtain_wide", "curtain", Vector3(9, 0.35, 1), Color(0.9, 0.82, 0.82), 0.95)
	var gold := plain("gold", Color("c9a45a"), 0.35, 0.8)
	box("BackWall", Vector3(0, 6, -16.2), Vector3(40, 20, 0.5), panel)
	for side in [-1.0, 1.0]:
		box("SideWall", Vector3(side * 15.5, 4, -9.5), Vector3(0.5, 24, 13.5), panel_side)
		# house curtains drawn back at each side of the stage, and a gold-edged column in front of each
		box("SideDrape", Vector3(side * 13.6, 3.5, -2.9), Vector3(4.4, 19, 0.3), tex_mat("curtain_tall", "curtain", Vector3(1.2, 1.3, 1), Color(1, 0.95, 0.95), 0.95))
		box("DrapeEdge", Vector3(side * 11.45, 3.5, -2.75), Vector3(0.16, 19, 0.16), gold)
	# valance across the top of the opening, in place of the old roof beams
	box("Valance", Vector3(0, 12.2, -2.9), Vector3(31, 3.4, 0.35), curtain_wide)
	box("ValanceTrim", Vector3(0, 10.45, -2.7), Vector3(31, 0.14, 0.14), gold)
	for i in 16:
		var tassel := box("ValanceSwag", Vector3(-14.5 + i * 1.93 + 0.96, 10.2, -2.72), Vector3(1.5, 0.5, 0.1), curtain_wide)
		tassel.rotation.z = PI / 4.0; tassel.scale = Vector3(0.7, 0.7, 1)
	# a backdrop curtain behind the band, lit from below
	box("BackDrape", Vector3(0, 8.6, -15.8), Vector3(22, 9.5, 0.3), tex_mat("curtain_back", "curtain", Vector3(4.5, 1, 1), Color(0.45, 0.4, 0.5), 0.95))

# ---------- stage floor and front ----------
func _stage() -> void:
	arena.get_node("MainPlatform").get_child(0).hide()
	arena.get_node("MainPlatform").set_meta("no_ledge", true)   # its ends are buried in the walls
	var boards := tex_mat("boards", "stagefloor", Vector3(5, 4.5, 1), Color(0.6, 0.56, 0.58), 0.6)
	var boards_edge := tex_mat("boards_edge", "stagefloor", Vector3(5, 0.25, 1), Color(0.7, 0.62, 0.56), 0.6)
	var fascia := tex_mat("fascia", "panel", Vector3(5, 1, 1), Color(0.75, 0.68, 0.68))
	var gold := plain("gold", Color("c9a45a"), 0.35, 0.8)
	box("StageDeck", Vector3(0, TOP - 0.25, -6.75), Vector3(HALF * 2, 0.5, 18.5), boards)
	box("DeckEdge", Vector3(0, TOP - 0.25, 2.52), Vector3(HALF * 2 + 0.1, 0.5, 0.06), boards_edge)
	box("StageFront", Vector3(0, TOP - 2.6, 2.45), Vector3(HALF * 2, 4.2, 0.1), fascia)
	box("FrontTrim", Vector3(0, TOP - 0.55, 2.56), Vector3(HALF * 2 + 0.2, 0.12, 0.12), gold)
	for side in [-1.0, 1.0]:
		box("StageEnd", Vector3(side * HALF, TOP - 2.6, -6.75), Vector3(0.1, 4.2, 18.5), fascia)
		box("EndTrim", Vector3(side * (HALF + 0.02), TOP - 0.55, -6.75), Vector3(0.12, 0.12, 18.5), gold)
	# footlights along the front lip
	var lamp := plain("footlight", Color("ffd9a0"), 0.5, 0.0, 2.0); var shell := plain("black", Color("151517"))
	for i in 17:
		var x := -HALF + 1.0 + i * 1.125
		box("FootlightShell", Vector3(x, TOP + 0.1, 2.25), Vector3(0.34, 0.2, 0.26), shell)
		box("Footlight", Vector3(x, TOP + 0.12, 2.1), Vector3(0.26, 0.12, 0.06), lamp)

# ---------- side walls ----------
func _walls() -> void:
	# A short solid wall at each end of the stage floor. Fighters stop against it, launched fighters bounce off it
	# (stage_bounds.wall_bounce), and anyone sent over the top is out.
	var face := tex_mat("wall_face", "panel", Vector3(0.5, 1.4, 1), Color(1.0, 0.92, 0.9))
	var side_face := tex_mat("wall_side", "panel", Vector3(2.2, 1.4, 1), Color(0.85, 0.78, 0.76))
	var gold := plain("gold", Color("c9a45a"), 0.35, 0.8); var lamp := plain("wall_lamp", Color("ffd9a0"), 0.5, 0.0, 1.8)
	var h := WALL_TOP + 4.0    # runs down past the stage front so there is no gap under it
	for side in [-1.0, 1.0]:
		var body := StaticBody3D.new(); body.name = "HallWallLeft" if side < 0.0 else "HallWallRight"
		body.collision_layer = 1; body.collision_mask = 0
		body.position = Vector3(side * (HALF + WALL_THICK * 0.5), WALL_TOP - h * 0.5, 0)
		body.set_meta("no_ledge", true)   # the walls are for bouncing off, not hanging from
		arena.add_child(body); walls.append(body)
		var c := CollisionShape3D.new(); var shape := BoxShape3D.new(); shape.size = Vector3(WALL_THICK, h, 5.0); c.shape = shape; body.add_child(c)
		box("Wall", Vector3.ZERO, Vector3(WALL_THICK, h, 5.0), face, body)
		box("WallInner", Vector3(-side * (WALL_THICK * 0.5 + 0.01), 0, 0), Vector3(0.02, h, 5.0), side_face, body)
		box("WallCap", Vector3(0, h * 0.5 + 0.09, 0), Vector3(WALL_THICK + 0.3, 0.18, 5.2), gold, body)
		box("WallBand", Vector3(0, h * 0.5 - 1.2, 2.52), Vector3(WALL_THICK + 0.1, 0.1, 0.06), gold, body)
		var globe := MeshInstance3D.new(); var sph := SphereMesh.new(); sph.radius = 0.28; sph.height = 0.56; globe.mesh = sph
		globe.material_override = lamp; globe.position = Vector3(0, h * 0.5 + 0.45, 1.6); globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(globe)

# ---------- hanging rafters (playable) ----------
func _rafters() -> void:
	# A lighting rafter bracketed to each side wall, held by tie rods from higher up the wall. Open steel, so it reads as rigging to stand on.
	var steel := plain("truss_steel", Color("3a3d42"), 0.4, 0.7); var deck := plain("truss_deck", Color("22242a"), 0.6, 0.4); var black := plain("black", Color("151517"))
	var edge := plain("truss_edge", Color("ffcf4a"), 0.5, 0.0, 0.6)
	var colors := [Color("38c8ff"), Color("ff3d8b"), Color("ffb534")]
	for side in [-1.0, 1.0]:
		var body: StaticBody3D = arena.get_node("LeftPlatform" if side < 0.0 else "RightPlatform")
		body.get_child(0).hide()
		var rig := Node3D.new(); rig.name = "Rafter"; rig.position = Vector3(side * BOX_X, BOX_Y, 0); add_child(rig)
		var hw := BOX_SIZE.x * 0.5
		box("Deck", Vector3(0, 0.14, 0), Vector3(BOX_SIZE.x, 0.12, 2.4), deck, rig)
		box("DeckEdge", Vector3(0, 0.16, 1.2), Vector3(BOX_SIZE.x, 0.1, 0.08), edge, rig)
		for z in [-1.1, 1.1]:
			for y in [0.05, -0.6]: rod("Chord", Vector3(-hw, y, z), Vector3(hw, y, z), 0.055, steel, rig)
			for i in 8:
				var x0 := -hw + i * (BOX_SIZE.x / 8.0)
				rod("Lace", Vector3(x0, -0.6 if i % 2 else 0.05, z), Vector3(x0 + BOX_SIZE.x / 8.0, 0.05 if i % 2 else -0.6, z), 0.028, steel, rig)
		for z in [-1.1, 1.1]:
			rod("TieRod", Vector3(side * hw, 1.85, z), Vector3(-side * (hw - 0.3), 0.08, z), 0.035, steel, rig)
			rod("Strut", Vector3(side * hw, -1.5, z), Vector3(side * (hw - 1.5), -0.6, z), 0.045, steel, rig)
			box("WallPlate", Vector3(side * (hw - 0.03), 1.85, z), Vector3(0.06, 0.3, 0.3), steel, rig)
			box("WallPlateLow", Vector3(side * (hw - 0.03), -1.5, z), Vector3(0.06, 0.3, 0.3), steel, rig)
		for i in 3:
			var can := Node3D.new(); can.position = Vector3(-1.2 + i * 1.2, -0.8, 0.9); can.rotation.x = -0.35; rig.add_child(can)
			rod("Can", Vector3(0, 0.22, 0), Vector3(0, -0.18, 0), 0.17, black, can)
			rod("Lens", Vector3(0, -0.18, 0), Vector3(0, -0.2, 0), 0.14, plain("rafter_lens%d" % i, colors[i], 0.4, 0.0, 2.2), can)
		for n in rig.find_children("*", "MeshInstance3D", true, false): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------- band gear ----------
func _backline() -> void:
	var black := plain("black", Color("151517")); var grille := plain("grille", Color("2a2c30"), 0.5, 0.4); var gold := plain("gold", Color("c9a45a"), 0.35, 0.8)
	var riser := tex_mat("riser", "stagefloor", Vector3(1.5, 1, 1), Color(0.6, 0.55, 0.52), 0.6)
	box("DrumRiser", Vector3(0, TOP + 0.25, -8.6), Vector3(5.4, 0.5, 3.6), riser)
	box("RiserSkirt", Vector3(0, TOP + 0.25, -6.78), Vector3(5.4, 0.5, 0.05), black)
	for x in [-8.3, -6.3, 6.3, 8.3]:
		for tier in 2:
			var y := TOP + 0.75 + tier * 1.5
			box("AmpCabinet", Vector3(x, y, -6.6), Vector3(1.8, 1.45, 1.1), black)
			box("AmpGrille", Vector3(x, y, -6.03), Vector3(1.56, 1.2, 0.04), grille)
			for cx in [-0.38, 0.38]:
				for cy in [-0.3, 0.3]:
					var cone_ring := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.2; t.outer_radius = 0.27; t.rings = 16; t.ring_segments = 6
					cone_ring.mesh = t; cone_ring.material_override = black; cone_ring.rotation.x = PI / 2.0
					cone_ring.position = Vector3(x + cx, y + cy, -6.0); add_child(cone_ring)
			box("AmpBadge", Vector3(x, y + 0.66, -6.02), Vector3(1.56, 0.06, 0.05), gold)
	# drum kit
	var shell := plain("drum_shell", Color("b3262b"), 0.3, 0.3); var skin := plain("drum_skin", Color("a8a296")); var chrome := plain("chrome", Color("c8ccd0"), 0.25, 0.9)
	var kick := rod("KickDrum", Vector3(0, TOP + 1.2, -8.9), Vector3(0, TOP + 1.2, -8.1), 0.72, shell); kick.mesh.radial_segments = 20
	rod("KickSkin", Vector3(0, TOP + 1.2, -8.1), Vector3(0, TOP + 1.2, -8.08), 0.66, skin).mesh.radial_segments = 20
	for x in [-0.55, 0.55]: rod("Tom", Vector3(x, TOP + 2.0, -8.5), Vector3(x, TOP + 2.35, -8.42), 0.34, shell)
	rod("FloorTom", Vector3(1.45, TOP + 0.6, -8.3), Vector3(1.45, TOP + 1.4, -8.3), 0.42, shell)
	rod("Snare", Vector3(-1.3, TOP + 1.25, -8.2), Vector3(-1.3, TOP + 1.5, -8.2), 0.36, chrome)
	for c in [[-2.0, 2.7, 0.62], [2.0, 2.9, 0.7], [-0.9, 3.0, 0.45]]:
		rod("CymbalStand", Vector3(c[0], TOP + 0.5, -8.7), Vector3(c[0], TOP + c[1], -8.7), 0.025, chrome)
		var cym := rod("Cymbal", Vector3(c[0], TOP + c[1], -8.7), Vector3(c[0] + 0.01, TOP + c[1] + 0.02, -8.69), c[2], gold); cym.mesh.radial_segments = 20
	if ResourceLoader.exists("res://assets/turbofit/real_guitar.glb"):
		var guitar = load("res://assets/turbofit/real_guitar.glb").instantiate(); guitar.name = "BacklineBass"
		add_child(guitar); guitar.position = Vector3(3.9, TOP + 1.3, -7.4); guitar.scale = Vector3.ONE * 0.64; guitar.rotation.z = -0.15
		rod("BassStand", Vector3(3.9, TOP, -7.4), Vector3(3.9, TOP + 1.1, -7.4), 0.03, chrome)
	# monitor wedges at the back of the fight line
	for x in [-4.2, -1.4, 1.4, 4.2]:
		var wedge := box("Monitor", Vector3(x, TOP + 0.24, -2.9), Vector3(1.1, 0.5, 0.7), black); wedge.rotation.x = 0.35
	# static beams from the valance, drifting slowly
	var colors := [Color("ff3d8b"), Color("38c8ff"), Color("ffb534"), Color("9a6bff"), Color("38c8ff"), Color("ff3d8b")]
	for i in 6:
		var pivot := Node3D.new(); pivot.position = Vector3(-11.0 + i * 4.4, 10.3, -5.5); add_child(pivot)
		cone(pivot, colors[i], 10.2, 1.8)
		box("BeamCan", Vector3(0, 0.1, 0), Vector3(0.5, 0.5, 0.5), black, pivot)
		beams.append([pivot, i * 1.1, 0.16 + 0.03 * (i % 3)])

# ---------- crowd ----------
func seat(pos: Vector3, size: float, mood: Array, dim := 1.0) -> void:
	var id: int = mood[rng.randi() % mood.size()]
	var t := picture("ng_%02d" % id, STICKERS, 256)
	if t == null: return
	var s := Sprite3D.new(); s.texture = t; s.pixel_size = size / 256.0
	var tint: Color = TINTS[rng.randi() % TINTS.size()]
	s.modulate = Color(tint.r * dim, tint.g * dim, tint.b * dim)   # seats behind the fight are kept dark so fighters stay readable
	s.shaded = false; s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.position = pos; add_child(s)
	seats.append([s, pos.y, rng.randf_range(0.0, TAU), rng.randf_range(2.4, 3.4)])

func _crowd() -> void:
	# Spacing rule: in one row, seats are further apart than a sticker is wide, so neighbours never cut into each other;
	# rows sit at clearly different depths and are offset by half a seat, so the row behind looks out between the row in front.
	hype = OS.get_environment("HYPE") == "1"
	var step := plain("bleacher", Color("1b1c22"))
	for row in 6:
		var y := 1.3 + row * 1.18; var z := -10.9 - row * 0.8
		box("Bleacher", Vector3(0, y - 0.62, z - 0.2), Vector3(19, 1.18, 0.86), step)
		for i in 14:
			var x := -8.45 + i * 1.3 + (0.65 if row % 2 else 0.0)
			if absf(x) > 8.9 or (row == 0 and absf(x) < 3.2): continue    # the drum kit stands in front of the first row
			seat(Vector3(x, y + 0.52, z), 1.15, HYPE if (hype and rng.randf() < 0.8) else IDLE, 0.36)
	# the pit: two rows below the stage lip
	for i in 15: seat(Vector3(-11.2 + i * 1.6, -2.0, 3.2), 1.4, HYPE if hype else IDLE, 0.72)
	for i in 16: seat(Vector3(-12.0 + i * 1.6, -2.95, 4.0), 1.5, HYPE if hype else IDLE)
	box("PitBarrier", Vector3(0, -4.15, 4.35), Vector3(27, 1.5, 0.1), plain("black", Color("151517")))

# ---------- lighting truss (moving platform) ----------
func _truss() -> void:
	truss = AnimatableBody3D.new(); truss.name = "LightingTruss"
	truss.collision_layer = 2; truss.collision_mask = 0
	truss.position = Vector3(0, TRUSS_Y, 0)
	arena.add_child(truss)
	var c := CollisionShape3D.new(); var shape := BoxShape3D.new(); shape.size = TRUSS_SIZE; c.shape = shape; truss.add_child(c)
	truss.add_to_group("pass_through_platforms")
	truss.set_meta("top_y", TRUSS_Y + TRUSS_SIZE.y / 2); truss.set_meta("half_width", TRUSS_SIZE.x / 2); truss.set_meta("thickness", TRUSS_SIZE.y)
	var steel := plain("truss_steel", Color("3a3d42"), 0.4, 0.7); var deck := plain("truss_deck", Color("22242a"), 0.6, 0.4); var black := plain("black", Color("151517"))
	var hw := TRUSS_SIZE.x * 0.5
	box("Deck", Vector3(0, 0.14, 0), Vector3(TRUSS_SIZE.x, 0.12, 2.4), deck, truss)
	box("DeckEdge", Vector3(0, 0.16, 1.2), Vector3(TRUSS_SIZE.x, 0.1, 0.08), plain("truss_edge", Color("ffcf4a"), 0.5, 0.0, 0.6), truss)
	for z in [-1.1, 1.1]:
		for y in [0.05, -0.75]: rod("Chord", Vector3(-hw, y, z), Vector3(hw, y, z), 0.06, steel, truss)
		for i in 14:
			var x0 := -hw + i * (TRUSS_SIZE.x / 14.0)
			rod("Lace", Vector3(x0, -0.75 if i % 2 else 0.05, z), Vector3(x0 + TRUSS_SIZE.x / 14.0, 0.05 if i % 2 else -0.75, z), 0.03, steel, truss)
	for x in [-hw, 0.0, hw]:
		for y in [0.05, -0.75]: rod("Cross", Vector3(x, y, -1.1), Vector3(x, y, 1.1), 0.04, steel, truss)
	for x in [-hw + 0.4, hw - 0.4]:
		for z in [-1.0, 1.0]: rod("Chain", Vector3(x, 0.2, z), Vector3(x, 9.0, z), 0.025, black, truss)
		box("Hoist", Vector3(x, 0.45, 0), Vector3(0.35, 0.4, 0.5), plain("hoist", Color("d0a020"), 0.5, 0.3), truss)
	var colors := [Color("ff3d8b"), Color("ffb534"), Color("38c8ff"), Color("9a6bff"), Color("ffb534"), Color("38c8ff")]
	for i in 6:
		var x := -3.0 + i * 1.2
		var can := Node3D.new(); can.position = Vector3(x, -0.95, 0.9); can.rotation.x = -0.35; truss.add_child(can)
		rod("Can", Vector3(0, 0.25, 0), Vector3(0, -0.2, 0), 0.19, black, can)
		rod("Lens", Vector3(0, -0.2, 0), Vector3(0, -0.22, 0), 0.16, plain("lens%d" % i, colors[i], 0.4, 0.0, 2.2), can)
		cone(can, colors[i], 6.5, 1.3, 0.1).position.y -= 0.2
	for n in truss.find_children("*", "MeshInstance3D", true, false): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _physics_process(delta: float) -> void:
	if not is_instance_valid(truss) or get_tree().paused: return
	ride_clock += delta
	truss.position = Vector3(0, TRUSS_Y + TRUSS_REACH * sin(ride_clock * 0.4), 0)
	truss.set_meta("top_y", truss.position.y + TRUSS_SIZE.y / 2)

func _process(delta: float) -> void:
	if get_tree().paused: return
	clock += delta
	for s in seats: s[0].position.y = s[1] + sin(clock * s[3] + s[2]) * 0.06
	for b in beams: b[0].rotation.z = sin(clock * b[2] + b[1]) * 0.3
