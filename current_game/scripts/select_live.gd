extends TextureRect
# A fighter's real 3D body on a select card: the chosen costume, idling, with its taunt when it is picked.
# Bodies are built the way the results screen builds them (victory_screen.gd _make_visual, VISUALS, LIBS) and moved
# with the clips and taunts the game already has; nothing here poses a fighter by itself.
#
# Loading: everything a body needs is requested from the loader thread first, so building it on the main thread
# finds its files already loaded. Until the body is in, the card keeps its still picture.
# Memory: a card holds at most two bodies, the player's pick and the fighter under the cursor. Anything else is freed
# as soon as the card shows another fighter, and everything is freed when the card leaves the tree.
# Cost: one viewport per card, no larger than the card on screen, no shadows, not drawn while the card is hidden.
# Second pass: with `stage` set the bodies stand in the page's one lit scene (select_scene.gd) instead, on a plinth.
const Victory = preload("res://scripts/victory_screen.gd")
const Posed = preload("res://scripts/posed_taunt.gd")
const Index = preload("res://newcomers/index.gd")
const Data = preload("res://scripts/select_tiles_data.gd")
const StandIn = preload("res://scripts/select_stand_in.gd")
const FLOWNIUM := "res://scripts/select_flownium.gd"
const TAUNT_ROOT := "res://assets/accepted_taunts/"
# The five fighters whose own animation player has their idle; everyone else idles from the results library.
const OWN_IDLE := {"teknium": "Idle", "doge_man": "Idle", "turbofit": "Idle", "witcheer": "DapperCaneIdleV004", "bobo": "Idle"}
# The results screen turns three bodies for its own clips; the idle and the taunt need these turns instead (by eye).
const CARD_YAW := {"turbofit": PI, "flownium": PI * 0.5}
# On a plinth a body is turned by its own shoulders (_turn). A body with no arms to read has no chest, and stands as
# it was built; for the one such fighter whose front is not where the results screen's rig points (GGB is a cube: his
# face is on one side of it), this is the extra turn that brings his face to where a chest would point.
const PLINTH_YAW := {"ggb": 1.33}
# The select rig already faces the camera for both idle and AcceptedTaunt.
# Bodies that stall the game while they are built (Don Piedro reads 25 MB of animation textures on the main thread,
# about 0.3 s; Witcheer assembles his clips, about 0.2 s): not built for the fighter under the cursor, only for a pick.
const PICK_ONLY := ["don_piedro", "witcheer"]
const PICK_STALL_DELAY := 0.45   # ... and on a pick only after the coin, the name and the sash have landed
const TURN := 0.30          # how far the body is turned away from facing the player
const FOV := 14.0
const HOVER_DELAY := 0.25   # a fighter under a moving cursor is not loaded; the tile pop has ended by then
const TALL := 2.05          # a fighter this tall, or taller, fills the card's height
const SMALL := 0.80         # the smallest fighters are still drawn at this share of it

signal changed   # a body came in or went away: the card shows its still picture whenever is_live() is false

var viewport: SubViewport
var world: Node3D
var camera: Camera3D
var maker: Control               # a results screen that is never shown; it builds the bodies
var bodies := {}                 # "id/costume" -> record. At most two: the pick and the fighter under the cursor
var shown_key := ""
var pick_key := ""
var slot := 0
var view := {"floor": 200.0, "centre": 100.0, "max_h": 180.0, "max_w": 180.0}   # set by the card, in its own pixels
var fixed_camera := false        # the tile tool aims the camera itself
var stage: Node3D                # set before this enters the tree: the bodies are built into this node of a shared scene
                                 # (select_scene.gd, a plinth) and there is no viewport, camera or light of its own.
                                 # view.max_h and view.max_w are then metres, and the body is scaled instead of the camera moved.
var facing := 1.0                # on a card: which way the body is turned from the front
var turn_to := 0.0:              # on a plinth: where the body's chest points, as an angle from straight at the camera
	set(v):                      # (positive: towards the right of the picture). The page turns everyone towards the middle.
		if is_equal_approx(v, turn_to): return
		for body in bodies.values():
			if body.state == "live" and body.has("holder"): body.holder.rotation.y += v - turn_to
		turn_to = v
var orphans: Array = []          # loads that were asked for and are no longer wanted: fetched once, then dropped
var used_don_taunt := false
var voice: AudioStreamPlayer
var build_ms := {}               # how long each body took to build on the main thread (tests print it)

func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if stage != null:
		world = stage
		maker = Victory.new()
		visibility_changed.connect(_sync)
		return
	viewport = SubViewport.new()
	viewport.name = "LiveViewport"
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.size = Vector2i(64, 64)
	viewport.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("web") else Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	world = Node3D.new(); world.name = "LiveWorld"; viewport.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.84, 0.92)
	env.ambient_light_energy = 0.85
	var we := WorldEnvironment.new(); we.environment = env; world.add_child(we)
	# No shadows anywhere. The key lights the face, the two rims draw an edge round dark fighters.
	for row in [["Key", Vector3(-32, -24, 0), 1.25, Color(1.0, 0.97, 0.92)], ["Fill", Vector3(-8, 52, 0), 0.45, Color(0.78, 0.86, 1.0)],
			["RimLeft", Vector3(-18, -152, 0), 1.5, Color(0.86, 0.93, 1.0)], ["RimRight", Vector3(-18, 152, 0), 1.5, Color(1.0, 0.94, 0.84)]]:
		var light := DirectionalLight3D.new(); light.name = row[0]
		light.rotation_degrees = row[1]; light.light_energy = row[2]; light.light_color = row[3]
		light.shadow_enabled = false
		world.add_child(light)
	camera = Camera3D.new(); camera.name = "LiveCamera"; camera.fov = FOV; camera.keep_aspect = Camera3D.KEEP_HEIGHT
	world.add_child(camera); camera.current = true
	maker = Victory.new()
	texture = viewport.get_texture()
	visibility_changed.connect(_sync)
	resized.connect(_aim)

# ---------- what the card asks ----------
func show_fighter(id: String, costume: String, is_pick: bool) -> void:
	var key := id + "/" + costume
	if is_pick: pick_key = key
	if key == shown_key and bodies.has(key) and not (is_pick and bodies[key].get("skipped", false)): return
	shown_key = key
	if bodies.has(key) and is_pick and bodies[key].get("skipped", false): bodies.erase(key)
	if not bodies.has(key):
		bodies[key] = {"key": key, "id": id, "costume": costume, "state": "wait", "since": Time.get_ticks_msec(),
			"delay": (PICK_STALL_DELAY if id in PICK_ONLY else 0.0) if is_pick else HOVER_DELAY, "pending": [], "held": {}, "taunt": -1.0}
		if not is_pick and id in PICK_ONLY: bodies[key].state = "none"; bodies[key].skipped = true
	_prune()
	_sync()
	changed.emit()

func show_nothing() -> void:
	shown_key = ""; pick_key = ""
	_prune(); _sync()

func is_live() -> bool:
	return bodies.has(shown_key) and bodies[shown_key].state == "live"

func is_settled() -> bool:   # nothing still loading for the fighter on show
	return not bodies.has(shown_key) or bodies[shown_key].state in ["live", "none"]

func live_id() -> String:
	return str(bodies[shown_key].id) if is_live() else ""

func live_costume() -> String:
	return str(bodies[shown_key].costume) if is_live() else ""

# The taunt, once. Returns its line ("" for a fighter whose taunt has none) and how long it runs.
func taunt() -> Dictionary:
	if not is_live(): return {"line": "", "seconds": 0.0}
	var body: Dictionary = bodies[shown_key]
	_end_taunt(body)
	var id: String = body.id
	var line: String = str(Posed.DATA[id].line) if Posed.has(id) else ""
	var seconds := 0.0
	match body.kind:
		"lib":
			var clip := "victory/VictoryDance_Taunt"
			if body.player.has_animation(clip):
				seconds = body.player.get_animation(clip).length
				body.player.play(clip, 0.12)
		"own":
			if not body.player.has_animation("AcceptedTaunt") and ResourceLoader.exists(TAUNT_ROOT + id + ".res"):
				body.player.get_animation_library("").add_animation("AcceptedTaunt", load(TAUNT_ROOT + id + ".res").duplicate(true))
			if body.player.has_animation("AcceptedTaunt"):
				seconds = body.player.get_animation("AcceptedTaunt").length
				body.saved_y = body.visual.position.y
				# the same few fixes the match makes while this clip plays (accepted_taunt.gd present())
				if id == "witcheer":
					body.cane_was = body.visual.cane.visible; body.accent_was = body.visual.accent.visible
					body.visual.cane.hide(); body.visual.accent.hide(); body.visual.position.y = 0.0282828137 * body.visual.VISUAL_SCALE
				if id == "teknium": body.visual.position.y = 0
				if id == "turbofit" and body.visual.guitar_moves: body.visual.guitar_moves.hide_now()
				body.player.play("AcceptedTaunt", 0.1)
				if ResourceLoader.exists(TAUNT_ROOT + id + ".wav"):   # Hermes Crab's taunt is the only one with a sound
					if not is_instance_valid(voice):
						voice = AudioStreamPlayer.new(); voice.bus = &"SFX"; add_child(voice)
					voice.stream = load(TAUNT_ROOT + id + ".wav"); voice.play()
		"don":
			if not body.has("don"):
				body.don = load("res://scripts/accepted_don_taunt.gd").new(); body.don.setup(body.visual); used_don_taunt = true
			body.visual.set_process(false)
			seconds = 85.0 / 30.0
		"reel":
			body.visual.resting = false; body.visual._clock = 0.0
			seconds = float(body.visual.catalog[body.visual.SHOW].seconds)
		"flownium":
			body.visual.taunt_clock = 0.0
			seconds = 2.4
		"ggb":
			if not body.has("posed"): body.posed = Posed.new()
			body.posed.begin(body.actor)
			if is_instance_valid(body.posed.label): body.posed.label.hide()   # the card shows the line itself
			seconds = Posed.length(id)
	if seconds <= 0.0: return {"line": "", "seconds": 0.0}
	body.taunt = 0.0; body.taunt_len = seconds
	return {"line": line, "seconds": seconds}

# ---------- loading ----------
static func load_list(id: String, costume: String) -> Array:
	var out: Array = []
	if not Victory.VISUALS.has(id): return out
	# The body's own script is loaded on the main thread when the body is built (a script loaded from the loader
	# thread leaves parser objects behind at exit). What it preloads and loads by name, its scenes and clips, is the
	# heavy part; tools/select_tile.gd lists that per fighter in PRELOADS, and it is loaded ahead here.
	for path in Data.PRELOADS.get(id, []):
		if ResourceLoader.exists(path): out.append(path)
	if id == "mephisto":
		out.append("res://assets/mephisto03/mephisto03.glb")
		out.append("res://assets/shadow_beast_rev003/shadow_beast_rev003.glb")
	# Preload the same instance-local texture Victory applies on the plinth.
	if id == "mephisto" or (id in ["quark", "flownium"] and costume != "01"):
		var key := "flownium_s1" if id == "flownium" else id
		var dye := "res://assets/legacy_palettes/%s_%s.jpg" % [key, costume]
		if ResourceLoader.exists(dye): out.append(dye)
	if Victory.LIBS.has(id): out.append(Victory.LIBS[id])
	var look: Dictionary = Index.costume(id, costume)
	var models: Dictionary = load("res://scripts/posed_results.gd").MODELS
	if look.has("model"): out.append(look.model)
	elif models.has(id): out.append(models[id])
	if look.has("albedo"): out.append(look.albedo)
	if OWN_IDLE.has(id): out.append(TAUNT_ROOT + id + ".res")
	return out

func _request(body: Dictionary) -> void:
	body.state = "loading"
	# What the match itself preloads for this fighter and costume (match_preparation.gd): asked for once here, so the
	# match finds it loaded and nothing is read twice.
	var prep = load("res://scripts/match_preparation.gd").new()
	prep.select_resources([{"kind": "bot", "character": body.id, "costume": body.costume}], "")
	var asked: Array = prep.pending.duplicate()
	prep.pending.clear(); prep.desired.clear(); prep.free()
	for path in load_list(body.id, body.costume):
		if path in asked or path.get_extension() == "gd" or not ResourceLoader.exists(path): continue
		if ResourceLoader.load_threaded_request(path) == OK: asked.append(path)
	body.pending = asked

func _poll(body: Dictionary) -> void:
	for i in range(body.pending.size() - 1, -1, -1):
		var path: String = body.pending[i]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		if status == ResourceLoader.THREAD_LOAD_LOADED: body.held[path] = ResourceLoader.load_threaded_get(path)
		body.pending.remove_at(i)
	if body.pending.is_empty(): _build(body)

func _build(body: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	var id: String = body.id
	body.state = "none"
	if not Victory.VISUALS.has(id): changed.emit(); return
	var holder := Node3D.new(); holder.name = "Body_" + id
	holder.rotation.y = Victory.FACE_CAMERA + (turn_to + float(PLINTH_YAW.get(id, 0.0)) if stage != null else TURN * facing) + float(Victory.YAW_FIX.get(id, 0.0)) + float(CARD_YAW.get(id, 0.0))
	world.add_child(holder)
	var actor: Node3D = StandIn.new(); actor.name = "Actor"; actor.player_index = slot + 1
	if id == "ggb": actor.character_id = id   # only his taunt reads the stand-in; other bodies must not take it for their fighter
	holder.add_child(actor)
	var root := Node3D.new(); root.name = "VisualRoot"; actor.add_child(root); actor._visual_root = root
	var entry := {"id": id, "color": load("res://scripts/roster.gd").palette(id, slot), "costume": body.costume}
	var visual: Node3D = maker._make_visual(entry, root, FLOWNIUM if id == "flownium" else Victory.VISUALS[id])
	body.holder = holder; body.actor = actor; body.visual = visual
	var player = visual.get("animation_player")
	body.player = player
	var kind := ""
	if id == "ggb": kind = "ggb"; visual.name = "GGBVisual"
	elif id == "don_piedro": kind = "don"; visual.set_process(true)
	elif id == "mephisto": kind = "reel"; visual.resting = true; visual.set_process(true)
	elif id == "flownium": kind = "flownium"
	elif OWN_IDLE.has(id) and player and player.has_animation(OWN_IDLE[id]):
		kind = "own"; body.idle = OWN_IDLE[id]
		player.get_animation(body.idle).loop_mode = Animation.LOOP_LINEAR
		player.play(body.idle)
	elif Victory.LIBS.has(id) and player:
		if not player.has_animation_library("victory"): player.add_animation_library("victory", load(Victory.LIBS[id]))
		if player.has_animation("victory/VictoryClap"):   # for these fighters the recorded idle (newcomers/record_results.gd)
			kind = "lib"; body.idle = "victory/VictoryClap"
			player.play(body.idle)
	if kind == "":   # no idle to play: this fighter keeps its still picture
		_free_nodes(body)
		changed.emit()
		return
	if id == "doge_v2" and stage != null:
		for node in visual.find_children("*", "Skeleton3D", true, false):
			var bone: int = node.find_bone("mixamorig_Head")
			if bone < 0: continue
			var look := DogeLook.new()
			look.name = "DogeLook"; look.head = bone
			node.add_child(look); body.look = look
			break
	if id == "mephisto" and stage != null:
		var guardian = load("res://scripts/mephisto03_companion.gd").new()
		guardian.name = "ShadowGuardian"
		holder.add_child(guardian)
		guardian.setup_rig()
		guardian.set_process(false)
		guardian.sample("Idle", 0.0)
		guardian.curl(0.0)
		# setup_rig creates private materials. Keep his eye map, not the attack flash.
		for mat in guardian.body_materials:
			mat.set_shader_parameter("backhand_light", 0.0)
			mat.set_shader_parameter("grade_dark", guardian.RUST)
			mat.set_shader_parameter("grade_light", guardian.GOLDEN_BROWN)
			mat.set_shader_parameter("fade_bottom", 0.85)
			mat.set_shader_parameter("fade_top", 1.45)
		# The match's setup_effects needs a combat actor. Use only its smoke shader here.
		var quad := QuadMesh.new()
		quad.size = Vector2(1.05, 0.82)
		for i in 12:
			var card := MeshInstance3D.new()
			card.mesh = quad
			card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var smoke := ShaderMaterial.new()
			smoke.shader = preload("res://scripts/mephisto03_mist.gdshader")
			card.material_override = smoke
			guardian.add_child(card)
			guardian.mist.append(card)
		# Her guardian's look is locked (smoke, dust and rust): the scene draws no edge of light over it (select_scene.gd)
		for part in guardian.find_children("*", "MeshInstance3D", true, false): part.set_meta("no_rim", true)
		body.guardian = guardian
	body.kind = kind
	body.state = "live"
	if stage != null:
		if player and kind in ["own", "lib"]: player.advance(0.0)
		body.turn_tries = 0
		_turn(body)
	build_ms[body.key] = (Time.get_ticks_usec() - t0) / 1000.0
	_sync()
	_aim()
	changed.emit()

# On a plinth everyone stands three-quarters to the camera. Some idles stand side-on (GottZ), so the body is turned
# by where its chest really points in its idle, read from its shoulders; a body with no arms to tell by keeps the
# turn it was built with. A body whose skeleton only exists a frame or two after it is built (Flownium) is read then.
func _turn(body: Dictionary) -> void:
	var chest := chest_yaw(body)
	body.chest = chest
	# (a reading more than 115 degrees away from the turn the body was built with is not believed: every body was
	# checked by eye to face the front, give or take a profile)
	body.turned = not is_nan(chest) and absf(wrapf(turn_to - chest - body.holder.rotation.y, -PI, PI)) < 2.0
	if body.turned: body.holder.rotation.y = turn_to - chest

# Which way the body's chest points, as an angle about the vertical in the holder's own space (0: along the holder's
# +Z), read from a left and a right shoulder or upper-arm bone. NAN when the body has no such bones.
func chest_yaw(body: Dictionary) -> float:
	var skeleton: Skeleton3D = null
	var companion: Node = body.get("guardian")   # a companion on the same plinth is not the fighter: its bones do not count
	for sk in body.holder.find_children("*", "Skeleton3D", true, false):
		if companion != null and companion.is_ancestor_of(sk): continue
		if skeleton == null or sk.get_bone_count() > skeleton.get_bone_count(): skeleton = sk
	if skeleton == null: return NAN
	var found := [-1, -1]      # left, right
	var rank := [99, 99]
	for i in skeleton.get_bone_count():
		var n := skeleton.get_bone_name(i).to_lower()
		var r := 99
		if "upperarm" in n or "upper_arm" in n or "uparm" in n: r = 0
		elif "arm" in n and not ("fore" in n or "lower" in n or "armature" in n or "armor" in n or "twist" in n or "roll" in n or "ik" in n): r = 1
		elif "shoulder" in n or "clavicle" in n: r = 2   # last: on some rigs both collar bones start at the spine
		if r == 99: continue
		var side := -1
		if "left" in n or n.ends_with(".l") or n.ends_with("_l") or n.ends_with("-l") or "_l_" in n or ".l." in n or n.begins_with("l_") or " l " in n: side = 0
		elif "right" in n or n.ends_with(".r") or n.ends_with("_r") or n.ends_with("-r") or "_r_" in n or ".r." in n or n.begins_with("r_") or " r " in n: side = 1
		if side >= 0 and r < rank[side]: found[side] = i; rank[side] = r
	if found[0] < 0 or found[1] < 0: return NAN
	var to_holder: Transform3D = body.holder.global_transform.affine_inverse() * skeleton.global_transform
	var across: Vector3 = to_holder * skeleton.get_bone_global_pose(found[0]).origin - to_holder * skeleton.get_bone_global_pose(found[1]).origin
	across.y = 0.0
	if across.length() < 0.04: return NAN
	var forward := across.cross(Vector3.UP)
	return atan2(forward.x, forward.z)

# ---------- every frame ----------
func _process(delta: float) -> void:
	var now := Time.get_ticks_msec()
	for body in bodies.values():
		match body.state:
			"wait":
				if now - int(body.since) >= int(body.delay * 1000.0): _request(body)
			"loading": _poll(body)
			"live":
				if body.key == shown_key and is_visible_in_tree(): _animate(body, delta)
	for i in range(orphans.size() - 1, -1, -1):
		if ResourceLoader.load_threaded_get_status(orphans[i]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if ResourceLoader.load_threaded_get_status(orphans[i]) == ResourceLoader.THREAD_LOAD_LOADED: ResourceLoader.load_threaded_get(orphans[i])
			orphans.remove_at(i)

# Only the rebuilt Doge Man on the select plinth. Add to the clip pose after
# AnimationPlayer, so this never accumulates and never edits the match rig.
class DogeLook extends SkeletonModifier3D:
	var head := -1
	var aim := Vector2.ZERO
	var last_forward := Vector3.ZERO   # facing after animation and tracking, for the screen test

	func _process_modification() -> void:
		var sk := get_skeleton()
		if not sk or head < 0: return
		var pose := sk.get_bone_global_pose(head)
		var world_basis := sk.global_basis.orthonormalized()
		var forward := (world_basis * pose.basis * sk.get_bone_global_rest(head).basis.inverse()).z.normalized()
		var yaw := atan2(forward.x, forward.z)
		var twist := Basis(Vector3.UP, yaw + aim.x) * Basis(Vector3.RIGHT, -aim.y) * Basis(Vector3.UP, -yaw)
		last_forward = twist * forward
		if not aim.is_zero_approx():
			pose.basis = world_basis.inverse() * twist * world_basis * pose.basis
			sk.set_bone_global_pose(head, pose)

var pointer_seen := false
var pointer_at := Vector2.ZERO
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		pointer_at = event.position
		pointer_seen = true
	elif event is InputEventScreenTouch or event is InputEventJoypadButton or event is InputEventKey:
		pointer_seen = false

func _track_pointer(body: Dictionary, dt: float) -> void:
	var look: DogeLook = body.look
	var sk := look.get_skeleton()
	var view := sk.get_viewport()
	var scene := view.get_parent() as Control
	var cam := view.get_camera_3d()
	var wanted := Vector2.ZERO
	if pointer_seen and scene and cam and body.taunt < 0 and get_viewport_rect().has_point(pointer_at):
		var pose := sk.get_bone_global_pose(look.head)
		var at := sk.global_transform * pose.origin
		var pointer := scene.get_global_transform_with_canvas().affine_inverse() * pointer_at
		var offset := pointer - cam.unproject_position(at) * scene.size / view.get_visible_rect().size
		var toward := (cam.global_position - at).normalized()
		var nose := (sk.global_basis * pose.basis * sk.get_bone_global_rest(look.head).basis.inverse()).z.normalized()
		var yaw := atan2(toward.x,toward.z) + 0.82 * tanh(offset.x / 143.0)
		var pitch := -0.07 - 0.41 * tanh(offset.y / 135.0)
		wanted.x = clampf(angle_difference(atan2(nose.x,nose.z),yaw), -0.98, 0.98)
		wanted.y = clampf(pitch - asin(clampf(nose.y,-1.0,1.0)), -0.45, 0.68)
	look.aim = look.aim.lerp(wanted,1.0 - exp(-dt * 10.0))

func _guardian_pose(body: Dictionary, dt: float) -> void:
	var guardian = body.guardian
	guardian.clock += dt
	guardian.sample("Idle", fmod(guardian.clock, guardian.player.get_animation(guardian.clips.Idle).length))
	var loom := 0.0
	if body.taunt >= 0.0:
		loom = sin(PI * clampf(body.taunt / body.taunt_len, 0.0, 1.0))
	var side := 1.0 if stage.global_position.x < 0.0 else -1.0
	var size_m := float(view.max_h) / 2.05
	# Depth already moves the outer guardians inward in projection.
	var k := size_m * (1.21 + 0.025 * loom)
	var inset := 0.32 - absf(stage.global_position.x) * 0.075
	var pose := Transform3D(Basis(Vector3.UP, side * 0.22).scaled(Vector3.ONE * k), Vector3(side * inset, 0.78 + 0.025 * loom, -0.72) * size_m)
	guardian.transform = body.holder.transform.affine_inverse() * pose
	for i in guardian.mist.size():
		var card: MeshInstance3D = guardian.mist[i]
		var phase: float = guardian.clock * 0.85 + i * 2.399
		var u := fposmod(guardian.clock * 0.38 + float(i) / guardian.mist.size(), 1.0)
		card.position = Vector3(sin(phase) * (0.24 + u * 0.18), u * 1.55 - 0.45, 0.18)
		card.material_override.set_shader_parameter("phase", phase)
		card.material_override.set_shader_parameter("mist_color", Color(0.29, 0.14, 0.085, 0.64 * sin(u * PI)))

func _animate(body: Dictionary, delta: float) -> void:
	if body.has("guardian"): _guardian_pose(body, delta)
	if body.has("look"): _track_pointer(body, delta)
	var taunting: bool = body.taunt >= 0.0
	if stage != null and not taunting and is_nan(body.get("chest", 0.0)) and body.turn_tries < 40:
		body.turn_tries += 1
		_turn(body)
	if taunting: body.taunt += delta
	match body.kind:
		"ggb":
			if taunting: body.posed.present(body.taunt / body.taunt_len)
			else: body.visual.sync_pose(true, Vector3.ZERO, false, 1.0, delta, false)
		"don":
			if taunting: body.don.present(body.taunt, 1.0)
	if taunting and body.taunt >= body.taunt_len: _end_taunt(body)

func _end_taunt(body: Dictionary) -> void:
	if body.taunt < 0.0: return
	body.taunt = -1.0
	match body.kind:
		"lib": body.player.play(body.idle, 0.25)
		"own":
			body.visual.position.y = body.get("saved_y", body.visual.position.y)
			if body.id == "witcheer": body.visual.cane.visible = body.get("cane_was", true); body.visual.accent.visible = body.get("accent_was", false)
			body.player.play(body.idle, 0.25)
			if is_instance_valid(voice): voice.stop()
		"don": body.don.clear(); body.visual.rotation.y = 0.0; body.visual.set_process(true)
		"reel": body.visual.resting = true
		"flownium": body.visual.taunt_clock = -1.0
		"ggb": body.posed.clear(); body.visual.sync_pose(true, Vector3.ZERO, false, 1.0, 0.0, false)

# ---------- framing ----------
# Same rule for everyone: feet on the card's floor line, a fighter of TALL metres fills the height, smaller fighters
# are drawn smaller but never under SMALL of it, and nobody is wider than the card.
static func shown_px(height_m: float, max_h: float) -> float:
	return max_h * lerpf(SMALL, 1.0, clampf((height_m - 1.0) / (TALL - 1.0), 0.0, 1.0))

static func outline_px(id: String, max_h: float, max_w: float) -> Vector2:
	# how large the fighter's outline is drawn on a card, or (0, 0) when it has not been measured (tools/select_tile.gd)
	if not Data.FRAMES.has(id): return Vector2.ZERO
	var o: Dictionary = Data.FRAMES[id]
	var h: float = maxf(float(o.top) - float(o.bottom), 0.3)
	var ppm := shown_px(h, max_h) / h
	ppm = minf(ppm, max_w * 0.5 / maxf(maxf(absf(float(o.left)), absf(float(o.right))), 0.1))
	return Vector2((float(o.right) - float(o.left)) * ppm, h * ppm)

func outline(body: Dictionary) -> Dictionary:
	if Data.FRAMES.has(body.id): return Data.FRAMES[body.id]
	if body.has("outline"): return body.outline
	var out := {"top": 1.8, "bottom": 0.0, "left": -0.5, "right": 0.5}   # not measured and no skeleton: a standing adult
	var skeletons: Array = body.visual.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		var sk: Skeleton3D = skeletons[0]
		var to_body: Transform3D = body.holder.global_transform.affine_inverse() * sk.global_transform
		var lo := Vector3(INF, INF, INF); var hi := -lo
		for i in sk.get_bone_count():
			var p: Vector3 = to_body * sk.get_bone_global_pose(i).origin
			lo = lo.min(p); hi = hi.max(p)
		if hi.y - lo.y > 0.3:
			var half := maxf(maxf(absf(lo.z), absf(hi.z)), 0.3) + 0.12
			out = {"top": hi.y + 0.14 * (hi.y - lo.y), "bottom": maxf(lo.y - 0.06, 0.0), "left": -half, "right": half}
	body.outline = out
	return out

func _aim() -> void:
	if stage != null:
		# on a plinth: the same rule in metres. The body is scaled and its feet put on the plinth's top.
		for body in bodies.values():
			if body.state != "live": continue
			var o := outline(body)
			var h: float = maxf(float(o.top) - float(o.bottom), 0.3)
			var k := shown_px(h, float(view.max_h)) / h
			if body.has("guardian"): k *= 0.89
			k = minf(k, float(view.max_w) * 0.5 / maxf(maxf(absf(float(o.left)), absf(float(o.right))), 0.1))
			var feet: float = float(o.bottom) if float(o.bottom) < 0.3 else float(o.bottom) * 0.65
			body.holder.scale = Vector3.ONE * k
			body.holder.position = Vector3(0, -feet * k, 0)
			if body.has("guardian"):
				body.holder.position.x = -0.14 if stage.global_position.x < 0.0 else 0.14
				_guardian_pose(body, 0.0)
		return
	if fixed_camera or not is_live() or size.y < 2.0: return
	var body: Dictionary = bodies[shown_key]
	var o := outline(body)
	var h: float = maxf(float(o.top) - float(o.bottom), 0.3)
	var ppm := shown_px(h, float(view.max_h)) / h
	ppm = minf(ppm, float(view.max_w) * 0.5 / maxf(maxf(absf(float(o.left)), absf(float(o.right))), 0.1))
	var feet: float = float(o.bottom) if float(o.bottom) < 0.3 else float(o.bottom) * 0.65   # a fighter that floats keeps some air under it
	var dist := (size.y * 0.5) / (ppm * tan(deg_to_rad(FOV * 0.5)))
	camera.fov = FOV
	camera.rotation = Vector3.ZERO
	camera.position = Vector3((size.x * 0.5 - float(view.centre)) / ppm, feet + (float(view.floor) - size.y * 0.5) / ppm, dist)
	camera.near = maxf(dist - 6.0, 0.1); camera.far = dist + 12.0

func _sync() -> void:
	if viewport == null and stage == null: return
	if viewport != null:
		# pixels: the card's size on screen, never more
		var on_screen: float = 1.0
		if is_inside_tree(): on_screen = clampf(get_viewport().get_final_transform().get_scale().x * get_global_transform().get_scale().x, 0.5, 2.0)
		var want := Vector2i(maxi(int(ceil(size.x * on_screen)), 2), maxi(int(ceil(size.y * on_screen)), 2))
		if not fixed_camera and viewport.size != want: viewport.size = want
	for body in bodies.values():
		if body.state != "live": continue
		var on: bool = body.key == shown_key and is_visible_in_tree()
		body.holder.visible = on
		body.holder.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if viewport == null: return
	var draw := is_live() and is_visible_in_tree()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if draw else SubViewport.UPDATE_DISABLED

# ---------- freeing ----------
func _prune() -> void:
	for key in bodies.keys():
		if key == shown_key or key == pick_key: continue
		_drop(bodies[key]); bodies.erase(key)

func _free_nodes(body: Dictionary) -> void:
	if body.has("posed"): body.posed.clear(); body.erase("posed")
	if body.has("don"): body.don.clear(); body.erase("don")
	if body.has("holder") and is_instance_valid(body.holder):
		# unbind instance overrides while their materials are still alive (as victory_screen.gd clear() does)
		for mesh in body.holder.find_children("*", "MeshInstance3D", true, false):
			for i in mesh.get_surface_override_material_count(): mesh.set_surface_override_material(i, null)
		body.holder.get_parent().remove_child(body.holder)
		body.holder.queue_free()
	for k in ["holder", "actor", "visual", "player", "look", "guardian"]: body.erase(k)

func _drop(body: Dictionary) -> void:
	_free_nodes(body)
	orphans.append_array(body.pending)
	body.pending = []
	body.held = {}
	body.state = "none"

func _exit_tree() -> void:
	for body in bodies.values(): _drop(body)
	bodies.clear()
	for path in orphans:   # a load cannot be cancelled: wait for it, take it, let it go
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE: ResourceLoader.load_threaded_get(path)
	orphans.clear()
	if used_don_taunt:   # his taunt keeps three textures in static variables; nothing of this page may outlive it
		var don = load("res://scripts/accepted_don_taunt.gd")
		don.positions = null; don.normals = null; don.masks = null
	if is_instance_valid(maker): maker.free()
	maker = null