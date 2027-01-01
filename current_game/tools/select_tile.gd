extends SceneTree
# Renders the roster tile of a fighter from the game's own model, and measures what the select card needs.
#   godot --path <game> -s res://tools/select_tile.gd -- <id> [<id> ...]      (or: all)      needs a window, not --headless
#   godot --path <game> --headless --import                                   afterwards, so the new pictures are imported
# For every id it writes
#   assets/select_temple/face_<id>.png     the tile: costume 01, idle pose, head and shoulders, one camera rule, one light
#                                          rig (the select card's), one background
#   scripts/select_tiles_data.gd           FRAMES[id]: the fighter's outline in its idle, in metres (how the card frames it)
#                                          DOTS[id]: one colour per costume, from the costume's own preview picture
# Camera rule: the head sits at the top of the tile with its whole height and the shoulder line inside the upper 70 per
# cent (that is what the smallest, 58 x 38 tile keeps); the chest fills the rest. A body without a head bone and
# shoulders is framed by its outline: the upper third of a standing figure, or the whole of a body listed in WHOLE.
const Live = preload("res://scripts/select_live.gd")
const Config = preload("res://scripts/match_config.gd")
const Index = preload("res://newcomers/index.gd")
const OUT := "res://assets/select_temple/"
const DATA := "res://scripts/select_tiles_data.gd"
const TILE := Vector2i(330, 300)          # 1.1 : 1, the shape of the largest tile; smaller tiles cut it from the top
const WHOLE := ["ggb"]                    # no head apart from the body: show all of it
const UPPER := {"bobo": 0.80, "don_piedro": 0.40}   # no usable head bone: the share of the outline, from the top, to show
# Tiles made by hand, which this tool must not render over. Mephisto's is a close-up of her AND her Shadow Guardian;
# this tool would render her alone. Their outline, dots and preloads in select_tiles_data.gd are left as they are too.
const HAND_MADE := ["mephisto"]
const BG_TOP := Color("24477a")
const BG_LOW := Color("0d1f3a")

var live
var frames := {}
var dots := {}
var preloads := {}

func _initialize() -> void: call_deferred("run")
func wait(n: int) -> void:
	for i in n: await process_frame

func run() -> void:
	var ids: Array = Array(OS.get_cmdline_user_args())
	if ids.is_empty(): print("usage: -s res://tools/select_tile.gd -- <id> [<id> ...] | all"); quit(1); return
	if ids == ["all"]:
		ids = []
		for id in Config.CHARACTERS:
			if not load("res://scripts/release_scope.gd").hidden(id): ids.append(id)
	if DisplayServer.get_name() == "headless": print("select_tile needs a window: run it without --headless"); quit(1); return
	var data = load(DATA)
	frames = data.FRAMES.duplicate(true); dots = data.DOTS.duplicate(true); preloads = data.PRELOADS.duplicate(true)
	live = Live.new(); live.fixed_camera = true
	live.size = Vector2(64, 64); live.position = Vector2(-200, -200)
	root.add_child(live)
	for id in ids:
		if id not in Config.CHARACTERS: print("TILE ", id, ": not a fighter id"); continue
		if id in HAND_MADE: print("TILE ", id, ": its tile is hand-made and is kept; nothing rendered, nothing measured"); continue
		var list := script_loads(str(id))
		if list.is_empty(): preloads.erase(str(id))
		else: preloads[str(id)] = list
		await tile(str(id))
		var row := costume_dots(str(id))
		if not row.is_empty(): dots[str(id)] = row
	save_data()
	live.queue_free()
	await wait(4)
	quit()

func shot() -> Image:
	live.viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await wait(3)
	await RenderingServer.frame_post_draw
	return live.viewport.get_texture().get_image()

func tile(id: String) -> void:
	var costume: String = Config.default_costume(id)
	live.show_fighter(id, costume, true)
	var deadline := Time.get_ticks_msec() + 30000
	while not live.is_settled() and Time.get_ticks_msec() < deadline: await process_frame
	var holder: Node3D
	var from_idle: bool = live.is_live()
	if from_idle:
		var body: Dictionary = live.bodies[live.shown_key]
		holder = body.holder
		if body.get("player") and body.has("idle"): body.player.seek(0.0, true)
	elif Index.FIGHTERS.has(id) and ResourceLoader.exists(Index.FIGHTERS[id].model):
		# not playable yet (no idle recorded): the model as it stands, so the tile exists before the kit does
		holder = Node3D.new(); holder.rotation.y = Live.TURN
		holder.add_child(load(Index.FIGHTERS[id].model).instantiate()); live.world.add_child(holder)
	else:
		print("TILE ", id, ": no body to render (no results visual and no model)"); return
	await wait(12)
	# 1. the whole outline, straight on
	var cam: Camera3D = live.camera
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.rotation = Vector3.ZERO; cam.near = 0.1; cam.far = 60.0
	var span := 3.6
	var box := Rect2()
	var img: Image
	for attempt in 3:
		live.viewport.size = Vector2i(512, 512)
		cam.size = span; cam.position = Vector3(0, span * 0.5 - 0.3, 20)
		img = await shot()
		var used := img.get_used_rect()
		var ppm := 512.0 / span
		box = Rect2(Vector2((used.position.x - 256.0) / ppm, cam.position.y + (256.0 - used.end.y) / ppm), Vector2(used.size) / ppm)
		if used.position.x > 2 and used.end.x < 510 and used.position.y > 2 and used.end.y < 510: break
		span *= 1.5
	if box.size.y < 0.1: print("TILE ", id, ": nothing was drawn"); return
	var top := box.end.y; var bottom := box.position.y
	if from_idle: frames[id] = {"top": snappedf(top, 0.001), "bottom": snappedf(maxf(bottom, 0.0), 0.001), "left": snappedf(box.position.x, 0.001), "right": snappedf(box.end.x, 0.001)}
	# 2. where the head is
	var centre_x := box.get_center().x
	var frame_h := 0.0
	var head_top := top
	var rule := "outline"
	var marks := head_marks(holder)
	if id in WHOLE:
		frame_h = maxf(box.size.y, box.size.x / 1.1) * 1.12; head_top = top + (frame_h - box.size.y) * 0.5 - frame_h * 0.06
		rule = "whole body"
	elif UPPER.has(id) or marks.is_empty():
		var share: float = UPPER.get(id, 0.36)
		frame_h = box.size.y * share
		centre_x = column_centre(img, span, cam.position.y, top, top - frame_h * 0.6)
		rule = "upper %d%% of the outline" % int(share * 100.0)
	else:
		centre_x = marks.head.x
		head_top = column_top(img, span, cam.position.y, centre_x, 0.22, top)
		frame_h = maxf(head_top - marks.shoulders, 0.2) * 1.6
		rule = "head and shoulders"
	# 3. the tile
	live.viewport.size = TILE * 2
	cam.size = frame_h
	cam.position = Vector3(centre_x, head_top + frame_h * 0.06 - frame_h * 0.5, 20)
	var body_img: Image = await shot()
	body_img.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
	var out := Image.create(TILE.x, TILE.y, false, Image.FORMAT_RGBA8)
	for y in TILE.y:
		var t := float(y) / (TILE.y - 1)
		for x in TILE.x:
			var edge := absf(float(x) / (TILE.x - 1) - 0.5) * 2.0
			out.set_pixel(x, y, BG_TOP.lerp(BG_LOW, clampf(t * 0.85 + edge * edge * 0.3, 0.0, 1.0)))
	body_img.convert(Image.FORMAT_RGBA8)
	out.blend_rect(body_img, Rect2i(Vector2i.ZERO, TILE), Vector2i.ZERO)
	var path := OUT + "face_" + id + ".png"
	out.save_png(ProjectSettings.globalize_path(path))
	print("TILE ", id, ": ", rule, ", ", "idle pose" if from_idle else "model as it stands (no idle yet)", ", outline %.2f m tall -> %s" % [box.size.y, path])
	if not from_idle: holder.queue_free()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE

# Head and shoulder bones, as seen by the camera. Empty when the body has none (or is not built like a person).
func head_marks(holder: Node3D) -> Dictionary:
	for sk in holder.find_children("*", "Skeleton3D", true, false):
		var head := -1; var arms: Array = []; var collars: Array = []
		for i in sk.get_bone_count():
			var n: String = sk.get_bone_name(i).to_lower()
			if head < 0 and n.contains("head") and not n.contains("top") and not n.contains("end"): head = i
			if (n.ends_with("leftarm") or n.ends_with("rightarm") or n.ends_with("upperarm_l") or n.ends_with("upperarm_r") or n.ends_with("upperarm.l") or n.ends_with("upperarm.r")): arms.append(i)
			elif n.contains("shoulder") or n.contains("clavicle"): collars.append(i)
		if head < 0: continue
		var joints: Array = arms if arms.size() >= 2 else collars
		if joints.size() < 2: continue
		var y := 0.0
		for i in joints: y += (sk.global_transform * sk.get_bone_global_pose(i).origin).y
		return {"head": sk.global_transform * sk.get_bone_global_pose(head).origin, "shoulders": y / joints.size()}
	return {}

# The highest drawn pixel within `reach` metres either side of x (so a raised spear does not count as the head).
func column_top(img: Image, span: float, cam_y: float, x: float, reach: float, fallback: float) -> float:
	var ppm := 512.0 / span
	var x0 := clampi(int(256.0 + (x - reach) * ppm), 0, 511); var x1 := clampi(int(256.0 + (x + reach) * ppm), 0, 511)
	for py in 512:
		for px in range(x0, x1 + 1):
			if img.get_pixel(px, py).a > 0.2: return cam_y + (256.0 - py) / ppm
	return fallback

# The middle of what is drawn between two heights.
func column_centre(img: Image, span: float, cam_y: float, y_top: float, y_low: float) -> float:
	var ppm := 512.0 / span
	var sum := 0.0; var count := 0
	for py in range(clampi(int(256.0 - (y_top - cam_y) * ppm), 0, 511), clampi(int(256.0 - (y_low - cam_y) * ppm), 0, 511) + 1):
		for px in 512:
			if img.get_pixel(px, py).a > 0.2: sum += px; count += 1
	return (sum / count - 256.0) / ppm if count > 0 else 0.0

# What the fighter's results-screen script (and the scripts it extends or preloads) loads by name: the card asks the
# loader thread for these before it builds the body. Read from the source here because an exported game has none.
func script_loads(id: String) -> Array:
	var visuals: Dictionary = load("res://scripts/victory_screen.gd").VISUALS
	if not visuals.has(id): return []
	var out: Array = []
	var seen: Array = []
	var queue: Array = [Live.FLOWNIUM if id == "flownium" else visuals[id]]
	var pattern := RegEx.new(); pattern.compile("(?:load\\(\\s*|extends\\s+)\"(res://[^\"]+)\"")
	while not queue.is_empty():
		var script: String = queue.pop_back()
		if script in seen or not FileAccess.file_exists(script): continue
		seen.append(script)
		for found in pattern.search_all(FileAccess.get_file_as_string(script)):
			var path: String = found.get_string(1)
			if path.get_extension() == "gd":
				# shared tables every fighter reads are not this fighter's files
				if path.get_file() not in ["index.gd", "victory_screen.gd", "match_config.gd"]: queue.append(path)
			elif path not in out and ResourceLoader.exists(path) and path.get_extension() in ["glb", "gltf", "tscn", "scn", "res", "tres", "png", "jpg", "webp"]: out.append(path)
	return out

# One colour per costume. The previews of one fighter are the same pose in other colours, so the pixels that change
# most from costume to costume are the costume itself; their average is the dot. A fighter with one costume has no dots.
func costume_dots(id: String) -> Dictionary:
	var ids: Array = Config.costume_ids(id)
	if ids.size() < 2: return {}
	var images: Array = []
	for c in ids:
		var file := ProjectSettings.globalize_path(Config.costume_portrait(id, str(c)))
		if not FileAccess.file_exists(file): print("DOTS ", id, ": no preview picture for costume ", c); return {}
		var img := Image.load_from_file(file)
		img.convert(Image.FORMAT_RGBA8); img.resize(96, 96, Image.INTERPOLATE_BILINEAR)
		images.append(img)
	var spread: Array = []   # [how much this pixel changes between costumes, x, y]
	for y in 96:
		for x in 96:
			var lo := Vector3.ONE; var hi := Vector3.ZERO; var a := 1.0
			for img in images:
				var p: Color = img.get_pixel(x, y)
				a = minf(a, p.a); lo = lo.min(Vector3(p.r, p.g, p.b)); hi = hi.max(Vector3(p.r, p.g, p.b))
			if a > 0.5: spread.append([(hi - lo).length(), x, y])
	spread.sort_custom(func(p, q): return p[0] > q[0])
	var keep: Array = spread.slice(0, maxi(spread.size() / 5, 1))
	var same_pose: bool = not keep.is_empty() and keep[0][0] > 0.12 and keep[keep.size() - 1][0] > 0.04
	var out := {}
	for k in ids.size():
		var sum := Vector3.ZERO; var weight := 0.0
		if same_pose:
			for row in keep:   # of the part that changes, the colourful and lit pixels count most (not its shadows)
				var p: Color = images[k].get_pixel(row[1], row[2])
				var w: float = row[0] * pow(0.12 + p.s, 2.0) * (0.25 + p.v)
				sum += Vector3(p.r, p.g, p.b) * w; weight += w
		else:   # different bodies (GottZ's two models): the most colourful part of each picture
			for y in 96:
				for x in 96:
					var p: Color = images[k].get_pixel(x, y)
					var w := p.a * (0.05 + p.s * p.s) * (0.2 + p.v)
					sum += Vector3(p.r, p.g, p.b) * w; weight += w
		var c := Color(sum.x / weight, sum.y / weight, sum.z / weight) if weight > 0.0 else Color("8d98a8")
		c = Color.from_hsv(c.h, clampf(c.s * 1.3, 0.0, 1.0), clampf(c.v * 1.3, 0.24, 0.96))   # a dot has to read at 16 px
		out[str(ids[k])] = c.to_html(false)
	print("DOTS ", id, ": ", out, "  (", "same pose" if same_pose else "different bodies", ")")
	return out

func save_data() -> void:
	var text := "extends RefCounted\n# Written by tools/select_tile.gd. Do not edit by hand: run the tool again for a fighter instead.\n"
	text += "#   FRAMES  the fighter's outline in its idle, in metres, as the select card frames it (top, bottom, left, right)\n"
	text += "#   DOTS    one colour per costume, sampled from the costume's own preview picture\n"
	text += "#   PRELOADS  what the fighter's results-screen script loads by name; the card loads it ahead, off the main thread\n"
	text += "const FRAMES := {\n"
	var keys: Array = frames.keys(); keys.sort()
	for id in keys:
		var o: Dictionary = frames[id]
		text += "\t\"%s\": {\"top\": %.3f, \"bottom\": %.3f, \"left\": %.3f, \"right\": %.3f},\n" % [id, o.top, o.bottom, o.left, o.right]
	text += "}\nconst DOTS := {\n"
	keys = dots.keys(); keys.sort()
	for id in keys:
		var parts := PackedStringArray()
		for c in dots[id]: parts.append("\"%s\": \"%s\"" % [c, dots[id][c]])
		text += "\t\"%s\": {%s},\n" % [id, ", ".join(parts)]
	text += "}\nconst PRELOADS := {\n"
	keys = preloads.keys(); keys.sort()
	for id in keys: text += "\t\"%s\": %s,\n" % [id, JSON.stringify(preloads[id])]
	text += "}\n"
	var file := FileAccess.open(ProjectSettings.globalize_path(DATA), FileAccess.WRITE)
	file.store_string(text); file.close()
	print("WROTE ", DATA, ": ", frames.size(), " outlines, ", dots.size(), " fighters with dots")
