extends "res://scripts/identity_match_setup.gd"
# Temple select screen (2026-12-13): Smash-style layout with the Greek temple / Hermes / Nous look Mike
# Character-select art follows the approved temple layout.
# This layer only restyles and re-lays-out the inherited two-page setup. Slots, validation, unlocks,
# devices, costumes, keys and the match handoff all stay in the scripts it extends.
# Static art is baked from that layout.
const ART := "res://assets/select_temple/"
const STAGE_ART := "res://assets/select_identity/stage_"
const PG := [[Color("e25058"), Color("6d1420")], [Color("4a9bea"), Color("143a78")], [Color("efc044"), Color("8a560c")], [Color("52c07c"), Color("17532f")]]
const TPC := [Color("e0454c"), Color("3f8fe0"), Color("e6b02e"), Color("3fae68")]
const GOLD_HI := Color("f3d58d")
const GOLD_MID := Color("e9c779")
const GOLD_LO := Color("b98a36")
const INK := Color("0a0f1a")
const NAVY := Color("0d2038")
const CYAN := Color("58c7e0")
const CARD_W := {2: 430.0, 3: 330.0, 4: 270.0}
const CLEAR := Color(0, 0, 0, 0)
const ONE_ROW_MAX := 10   # more fighters than this and the roster takes two rows
const TWO_ROW_MAX := 24   # more than this and it takes three rows of face tiles: past twelve to a row the long names
                           # (New Don Piedro, CoffeeBlender, SudoNightwing) no longer fit a tile at a readable size

var temple_built := false
var t_cards: Array = []
var add_button: Button
var go: Button
var go_tween: Tween
var ready_valid := false
var preview_id := ""
var stage_preview: TextureRect
var stage_plate: Label
var squad: Control
var crop_cache := {}
var roster_low: HBoxContainer   # second roster row; null while one row is enough
var roster_more: Array[HBoxContainer] = []   # every roster row after the first
var per_row := 0               # tiles in a full roster row
var f_imp: Font
var f_pal: Font
var empty_box := StyleBoxEmpty.new()
var no_arrow: ImageTexture
const Identity = preload("res://scripts/select_identity.gd")
const LiveFighter = preload("res://scripts/select_live.gd")
const LIVE_MODELS := true   # the one-line switch: false keeps the still picture on every card (no 3D on this page)
var live_models: bool = LIVE_MODELS   # a test may turn it off before the page enters the tree
const SelectData = preload("res://scripts/select_tiles_data.gd")
var picked := [false, false, false, false]   # the player chose a fighter on this visit (kept for a rematch)
var fresh := [false, false, false, false]    # joined with + PLAYER and has not chosen yet
var toast := ["", "", "", ""]                # costume name shown for a moment in the identity row
var toast_tweens: Array = [null, null, null, null]
var dot_cache := {}                          # fighters without baked dot colours: sampled once per page
var coin_drop := ""                          # "<player number><fighter id>" while a pick is being drawn
var quiet_focus := false
var cursor_tile := -1                        # the roster tile the cursor is on (pointer or focus); -1: none
var prompt: Label                            # who still has to pick
var nudge_tween: Tween
const SelectAudio = preload("res://scripts/select_audio.gd")
var audio: Node                              # the page's music bed, announcer, ambience and cues (select_audio.gd)
var plays_own_music: bool:                   # music_director.gd reads this and holds its menu track silent meanwhile
	get: return is_instance_valid(audio) and audio.on and not audio.closing
var sound_tile := -1                         # the tile the hover cue last sounded for
const SelectScene = preload("res://scripts/select_scene.gd")
var scene: SelectScene                       # the lit 3D temple interior under the roster (select_scene.gd)
var scene_quality := "light" if OS.has_feature("web") else "full"   # a test or a probe may set it before the page enters the tree
var shade_bottom: TextureRect                # a plate behind the hint row; the only thing laid over the scene
const CORNICE := 29.0        # the temple's cornice ends this far under the roster's real bottom edge; the scene starts there
const HINT_TOP := 658.0      # the hint strip and the sash
const COLUMN_GAP := 14.0

func _ready():
	super._ready()
	_fonts()
	_build_fighter_page()
	_build_stage_page()
	for btn in tiles.values() + stage_cards + [go, stage_page.get_node("StageGo")]:
		btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	for btn in canvas.find_children("*", "BaseButton", true, false):
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# a face tile's name shows as its tooltip: in the page's own type, not the engine's default
	theme.set_font("font", "TooltipLabel", f_pal); theme.set_font_size("font_size", "TooltipLabel", FS_BODY)
	theme.set_color("font_color", "TooltipLabel", Color.WHITE)
	var tip := sb(Color(INK, 0.94), GOLD_MID, 1, 5); tip.content_margin_left = 8; tip.content_margin_right = 8; tip.content_margin_top = 3; tip.content_margin_bottom = 4
	theme.set_stylebox("panel", "TooltipPanel", tip)
	# the roster tiles and the costume dots have this page's own cues; the game's menu sounds (ui_sound.gd) skip them
	for b in tiles.values(): b.set_meta("ui_sound", true)
	audio = SelectAudio.new(); audio.name = "SelectAudio"; add_child(audio)
	temple_built = true
	visibility_changed.connect(_page_visibility)
	_page_visibility()
	choose_stage(level.selected)
	_refresh()

# ---------- helpers ----------
func _fonts() -> void:
	var impact := SystemFont.new()
	impact.font_names = PackedStringArray(["Impact", "Haettenschweiler", "Arial Narrow", "Arial"])
	var slanted := FontVariation.new()
	slanted.base_font = impact
	slanted.variation_transform = Transform2D(Vector2(1, 0.2), Vector2(0, 1), Vector2.ZERO)
	f_imp = slanted
	var pal := SystemFont.new()
	pal.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Georgia"])
	pal.font_weight = 700
	f_pal = pal
	no_arrow = ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))

func sb(bg: Color, border: Color, width: int, radius, shadow := CLEAR, shadow_size := 0, expand := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = border; s.set_border_width_all(width)
	if radius is Array:
		s.corner_radius_top_left = radius[0]; s.corner_radius_top_right = radius[1]
		s.corner_radius_bottom_right = radius[2]; s.corner_radius_bottom_left = radius[3]
	else: s.set_corner_radius_all(radius)
	s.shadow_color = shadow; s.shadow_size = shadow_size
	s.set_expand_margin_all(expand)
	s.anti_aliasing = true
	return s

func pill(c: Control, bg: Color, border: Color, fg: Color, font_size: int, radius := 13) -> void:
	var normal := sb(bg, border, 1, radius)
	normal.content_margin_left = 9; normal.content_margin_right = 9
	var hover: StyleBoxFlat = normal.duplicate(); hover.bg_color = bg.lightened(0.14)
	for state in ["normal", "disabled"]: c.add_theme_stylebox_override(state, normal)
	for state in ["hover", "pressed", "hover_pressed"]: c.add_theme_stylebox_override(state, hover)
	c.add_theme_stylebox_override("focus", sb(CLEAR, Color.WHITE, 2, radius))
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		c.add_theme_color_override(key, fg)
	c.add_theme_font_override("font", f_pal)
	c.add_theme_font_size_override("font_size", font_size)
	if c is OptionButton: c.clip_text = true; c.fit_to_longest_item = false

func art(parent: Node, file: String, rect: Rect2, node_name := "") -> TextureRect:
	var t := picture(parent, tex(ART + file + ".png"), rect)
	t.stretch_mode = TextureRect.STRETCH_SCALE
	if node_name != "": t.name = node_name
	return t

func skin(b: Button, file: String) -> void:
	var normal := StyleBoxTexture.new(); normal.texture = tex(ART + file + ".png")
	var hover: StyleBoxTexture = normal.duplicate(); hover.modulate_color = Color(1.14, 1.14, 1.14)
	for state in ["normal", "disabled", "pressed"]: b.add_theme_stylebox_override(state, normal)
	for state in ["hover", "hover_pressed"]: b.add_theme_stylebox_override(state, hover)
	b.add_theme_stylebox_override("focus", empty_box)
	b.text = ""

func plate(parent: Node, rect: Rect2, font_size: int, shadow: Color) -> Dictionary:
	var p := Control.new(); p.name = "NamePlate"; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; parent.add_child(p)
	var bg := ColorRect.new(); bg.color = INK; bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(bg)
	var top := ColorRect.new(); top.color = GOLD_MID; top.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(top)
	var bottom := ColorRect.new(); bottom.color = GOLD_MID; bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(bottom)
	var l := Label.new(); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(l)
	var d := {"root": p, "bg": bg, "top": top, "bottom": bottom, "label": l}
	style_plate_label(l, font_size, shadow)
	place_plate(d, rect)
	return d

func style_plate_label(l: Label, font_size: int, shadow: Color) -> void:
	l.add_theme_font_override("font", f_imp); l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_shadow_color", shadow)
	l.add_theme_constant_override("shadow_offset_x", 2); l.add_theme_constant_override("shadow_offset_y", 2)
	l.uppercase = true; l.clip_text = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func fit_plate_label(l: Label, font_size: int) -> void:
	# The largest size, from font_size down, at which the whole name fits its plate. The plates clip, and
	# "Don Piedro Savastano" is wider than a four-player card at the usual size. 8 px spare for the slant and shadow.
	var size := font_size
	while size > 12 and f_imp.get_string_size(l.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > l.size.x - 8.0: size -= 1
	l.add_theme_font_size_override("font_size", size)

func name_lines(text: String, font_size: int, width: float) -> PackedStringArray:
	# The words of a name laid out the way a wrapping label does it: each line takes as many words as fit in `width`.
	var lines := PackedStringArray()
	var line := ""
	for word in text.split(" ", false):
		var longer: String = word if line == "" else line + " " + word
		if line != "" and f_imp.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
			lines.append(line); line = word
		else: line = longer
	if line != "": lines.append(line)
	return lines

func name_width(nm: Label) -> float:
	# The width of a tile's name as it is drawn: its one line, or the widest of its wrapped lines.
	var font_size := nm.get_theme_font_size("font_size")
	var text := nm.text.to_upper()
	var widest := 0.0
	for line in (name_lines(text, font_size, nm.size.x) if nm.autowrap_mode != TextServer.AUTOWRAP_OFF else PackedStringArray([text])):
		widest = maxf(widest, f_imp.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return widest

func place_plate(d: Dictionary, rect: Rect2) -> void:
	d.root.position = rect.position; d.root.size = rect.size
	d.root.pivot_offset = rect.size * 0.5; d.root.rotation = deg_to_rad(-2.2)
	d.bg.position = Vector2.ZERO; d.bg.size = rect.size
	d.top.position = Vector2.ZERO; d.top.size = Vector2(rect.size.x, 3)
	d.bottom.position = Vector2(0, rect.size.y - 3); d.bottom.size = Vector2(rect.size.x, 3)
	d.label.position = Vector2(16, 0); d.label.size = Vector2(rect.size.x - 28, rect.size.y - 2)

func crop(t: Texture2D) -> Texture2D:
	# The figure without its transparent padding, so it can be sized and stood on the name plate.
	if t == null: return null
	var key := t.get_instance_id()
	if crop_cache.has(key): return crop_cache[key]
	var out: Texture2D = t
	# Baked normalized alpha bounds avoid GPU readbacks on first hover.
	if PORTRAIT_BOUNDS.has(t.resource_path):
		var b: Rect2 = PORTRAIT_BOUNDS[t.resource_path]
		var atlas := AtlasTexture.new()
		atlas.atlas = t
		atlas.region = Rect2((b.position*t.get_size()).floor(), (b.size*t.get_size()).ceil())
		crop_cache[key] = atlas
		return atlas
	var img := t.get_image()
	if img != null:
		if img.is_compressed(): img.decompress()
		var used := img.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			var a := AtlasTexture.new(); a.atlas = t; a.region = Rect2(used); out = a
	crop_cache[key] = out
	return out

func head(t: Texture2D) -> Texture2D:
	var c := crop(t)
	if not c is AtlasTexture: return c
	var r: Rect2 = c.region
	var side := minf(r.size.x, r.size.y)
	var a := AtlasTexture.new(); a.atlas = c.atlas
	a.region = Rect2(r.position.x + (r.size.x - side) * 0.5, r.position.y, side, side)
	return a

func bust(t: Texture2D, aspect: float) -> Texture2D:
	# The top of a portrait, cut to a tile's exact shape (width / height), so it is never squashed to fit.
	if t == null: return null
	var base: Texture2D = t; var r := Rect2(Vector2.ZERO, t.get_size())
	if t is AtlasTexture: base = t.atlas; r = t.region
	var w := r.size.x; var h := w / aspect
	if h > r.size.y: h = r.size.y; w = h * aspect
	var a := AtlasTexture.new(); a.atlas = base
	a.region = Rect2(r.position.x + (r.size.x - w) * 0.5, r.position.y, w, h)
	return a

func figure_texture(id: String, costume: String) -> Texture2D:
	var path := Config.costume_portrait(id, costume)
	if not costume_previews.has(path) and ResourceLoader.exists(path): costume_previews[path] = tex(path)
	return costume_previews.get(path, portraits.get(id))

func tile_art(id: String, folder := ART) -> Texture2D:
	# One rendered style for the whole roster (tools/select_tile.gd writes face_<id>.png). A fighter with no rendered
	# tile yet keeps the head crop of its select picture.
	var path := folder + "face_" + id + ".png"
	if ResourceLoader.exists(path): return tex(path)
	return head(figure_texture(id, Config.default_costume(id)))

# The shape of the roster for a number of fighters. Its box between the temple columns is 1056 wide; three rows use 176 px vertically.
static func roster_plan(count: int) -> Dictionary:
	var rows := 1 if count <= ONE_ROW_MAX else (2 if count <= TWO_ROW_MAX else 3)
	var in_row := ceili(count / float(rows))
	var gap := 6.0 if rows > 2 else 8.0
	var row_gap := 4.0 if rows > 2 else 6.0
	return {"rows": rows, "per_row": in_row, "gap": gap, "row_gap": row_gap,
		"width": minf(floorf((1056.0 - gap * (in_row - 1)) / in_row), [125.0, 96.0, 86.0][rows - 1]),
		"height": floorf(((176.0 if rows == 3 else 140.0) - row_gap * (rows - 1)) / rows)}

# ---------- fighter page ----------
func _build_fighter_page() -> void:
	get_child(0).hide()                                  # old menu backdrop
	(get_child(1) as ColorRect).color = Color("050a14")  # letterbox colour around the 16:9 temple
	for child in canvas.get_children():
		if child is Label and child != error_label: child.hide()
		if child is TextureRect and child != glove: child.hide()   # old badge
	var temple := art(canvas, "temple_fighters", Rect2(0, 0, 1280, 720), "TempleBackdrop")
	canvas.move_child(temple, 0)
	preload("res://assets/select_temple/hermes_wings.gd").mount(temple, 640.0, 14.0)
	var under := 1   # how many backdrop pictures lie at the bottom of the canvas, under this page's own layers
	if ORDER.size() > TWO_ROW_MAX:
		# (larger portraits) Stretch only the empty bay and move the cornice. Keep the title and crest at native size.
		for section in [[133, 125, 133, 161], [258, 37, 294, 37]]:
			var part := AtlasTexture.new()
			part.atlas = temple.texture
			part.region = Rect2(0, section[0] * 2, 2560, section[1] * 2)
			var band := picture(canvas, part, Rect2(0, section[2], 1280, section[3]))
			band.name = "TempleBand%d" % under
			band.stretch_mode = TextureRect.STRETCH_SCALE
			canvas.move_child(band, 1)
			under += 1
	# the rays behind the pediment turn slowly: a soft layer over the painted ones, only where the backdrop is sky.
	# They lie under the two bands, whose bay and cornice are not where the sky mask was cut.
	var rays := ColorRect.new(); rays.name = "MovingRays"; rays.position = Vector2.ZERO; rays.size = Vector2(1280, 720)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var light := ShaderMaterial.new(); light.shader = load(ART + "rays.gdshader")
	light.set_shader_parameter("mask", tex(ART + "sky_mask.png"))
	rays.material = light
	canvas.add_child(rays); canvas.move_child(rays, 1)
	# under the roster: one lit 3D scene behind the 2D controls. Nothing is laid over it but a plate behind the hint
	# row, so the key hints and the prompt stay readable; the scene is dark where it is dark by its own lighting.
	scene = SelectScene.new(); scene.name = "TempleScene"; scene.quality = scene_quality
	canvas.add_child(scene); canvas.move_child(scene, under + 1)
	shade_bottom = picture(canvas, _fade_texture(Color(INK, 0.0), Color(INK, 0.82)), Rect2(0, 650, 1280, 70)); shade_bottom.name = "HintPlate"
	shade_bottom.stretch_mode = TextureRect.STRETCH_SCALE; canvas.move_child(shade_bottom, under + 2)
	var back: Button = find_child("BackToMenu", true, false)
	back.text = "BACK"; back.position = Vector2(40, 18); back.size = Vector2(104, 30)
	pill(back, Color("5c2a30"), Color("b9756c"), Color("f6dcd2"), 14, 15)
	mode.position = Vector2(1072, 18); mode.size = Vector2(168, 30)
	pill(mode, NAVY, CYAN, Color("cfeaf2"), 14, 15)
	# roster inside the temple. Mike 12-31: "the char select screen is getting crowded", and later the same day, with eight
	# more fighters on the way, "we might need to fix the char select screen again". The roster box between the columns is
	# 1056 wide; three rows use 176 px vertically; the tiles change shape to fit it:
	#   up to ONE_ROW_MAX fighters   one row of tall tiles, name under the portrait
	#   up to TWO_ROW_MAX            two rows of bust tiles, every name still fits its tile
	#   more                         three rows of face tiles, no names: the fighter under the cursor shows, with its name,
	#                                on the active player's card, and the tile has the name as its tooltip
	var count: int = ORDER.size()
	var plan := roster_plan(count)
	var row_count: int = plan.rows
	per_row = plan.per_row
	var two_rows: bool = row_count > 1          # bust or face tiles
	var faces: bool = row_count > 2             # face tiles, names off the tile
	var gap: float = plan.gap
	var row_gap: float = plan.row_gap
	tile_width = plan.width                     # 125 for eight fighters
	var tile_height: float = plan.height         # 140, 67, 56
	roster.position = Vector2(112, 126); roster.size = Vector2(1056, tile_height)
	roster.add_theme_constant_override("separation", int(gap))
	if two_rows:
		roster.alignment = BoxContainer.ALIGNMENT_CENTER
		for r in range(1, row_count):
			var box := HBoxContainer.new(); box.name = "RosterGridLow" if r == 1 else "RosterGridRow%d" % (r + 1); box.alignment = BoxContainer.ALIGNMENT_CENTER
			box.position = Vector2(112, 126 + (tile_height + row_gap) * r); box.size = Vector2(1056, tile_height)
			box.add_theme_constant_override("separation", int(gap))
			canvas.add_child(box); canvas.move_child(box, roster.get_index() + r)
			for i in range(per_row * r, mini(per_row * (r + 1), count)): tiles[ORDER[i]].reparent(box, false)
			roster_more.append(box)
		roster_low = roster_more[0]
	for id in ORDER:
		var b: Button = tiles[id]
		b.custom_minimum_size = Vector2(tile_width, tile_height)
		var p: TextureRect = b.get_node("Portrait")
		var name_h := 16.0 if two_rows else 26.0
		p.position = Vector2(3, 3); p.size = Vector2(tile_width - 6, tile_height - 6 if two_rows else 108.0); p.stretch_mode = TextureRect.STRETCH_SCALE
		p.texture = bust(tile_art(id), p.size.x / p.size.y)
		var nm: Label = b.get_node("Name")
		var font_size := 15 if count > 8 else 17
		if two_rows:   # the largest size at which the whole name fits its tile
			font_size = 14
			while font_size > 8 and f_imp.get_string_size(nm.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > tile_width - 12: font_size -= 1
		var wrap: bool = two_rows and not faces and font_size < 9 and nm.text.contains(" ")
		if wrap:   # too long for one readable line (Don Piedro Savastano on an 80 px tile): two lines of 10 px, and a bar tall enough for both
			font_size = 10; name_h = 26.0
			nm.add_theme_constant_override("line_spacing", -4)   # a 10 px line is 14 tall; the two lines sit 10 apart
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD if wrap else TextServer.AUTOWRAP_OFF
		nm.add_theme_font_override("font", f_imp); nm.add_theme_font_size_override("font_size", font_size)
		nm.uppercase = true; nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; nm.clip_text = true
		# after the font and the clipping: a label cannot be made narrower than its text until it may clip
		nm.position = Vector2(3, tile_height - 3 - name_h); nm.size = Vector2(tile_width - 6, name_h)
		var bar := StyleBoxFlat.new(); bar.bg_color = Color(INK, 0.86) if two_rows else INK; bar.border_color = GOLD_LO; bar.border_width_top = 1 if two_rows else 2
		nm.add_theme_stylebox_override("normal", bar)
		if faces: nm.hide(); b.tooltip_text = display_name(id)
		b.get_node("Markers").hide()
		var coins := HBoxContainer.new(); coins.name = "Coins"; coins.position = Vector2(0, -1)
		coins.add_theme_constant_override("separation", -5); coins.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coins.set_meta("coin_size", Vector2(19, 20) if faces else (Vector2(25, 26) if two_rows else Vector2(36, 38)))
		b.add_child(coins)
		b.mouse_exited.connect(_tile_exit)
	# Size the rows only now: a box cannot be made smaller than its tiles' old minimum size.
	roster.size = Vector2(1056, tile_height); roster.queue_sort()
	for box in roster_more: box.size = Vector2(1056, tile_height); box.queue_sort()
	# player cards
	for i in 4: _build_card(i)
	rows[2].kind.select(2); rows[3].kind.select(2)   # start as P1 vs P2; + PLAYER brings in P3 and P4
	add_button = Button.new(); add_button.name = "AddPlayer"; add_button.size = Vector2(112, 26)
	add_button.tooltip_text = "Add a player"
	canvas.add_child(add_button)
	add_button.text = "+ PLAYER"
	pill(add_button, Color("2b1d0e"), GOLD_MID, GOLD_HI, FS_SMALL, 4)
	add_button.pressed.connect(_add_player)
	# footer
	_build_hints()
	go = find_child("StartMatchButton", true, false)
	go.position = Vector2(560, 658); go.size = Vector2(720, 54)
	skin(go, "sash_ready")
	preload("res://assets/select_temple/hermes_wings.gd").mount(go, 348.0, 148.0, true)
	go.modulate.a = 0.0   # the sash arrives when everyone has picked (_update_ready)
	go.focus_entered.connect(func(): if not ready_valid: _focus_tile_quietly.call_deferred())
	error_label.position = Vector2(560, 658); error_label.size = Vector2(680, 54)
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; error_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.add_theme_font_override("font", f_pal); error_label.add_theme_font_size_override("font_size", 16)
	error_label.add_theme_color_override("font_color", Color("ffb39c"))
	canvas.move_child(glove, -1)

# ---------- player cards ----------
# Clean cards (Mike 12-31): a card carries the fighter, the name, one line of identity, one thin strip saying who plays
# the slot, and a column of costume dots. The old form controls (kind, device, difficulty, team and costume
# OptionButtons, the costume arrows) stay in the tree as the page's data, because the match handoff and the tests
# read them, but they are never shown.
# Type scale of the page: names in Impact 36 / 32 / 28 (two / three / four players) and 28 for the bottom prompt;
# Palatino 16 (key hints, taunt line), 14 (identity line), 12 (who-plays strip). One accent colour per player: TPC.
const FS_LARGE := 16
const FS_BODY := 14
const FS_SMALL := 12
const ROW_B_Y := 324.0     # the who-plays strip
const ROW_B_H := 24.0
const PLATE_H := 44.0
const DOT := 16.0
const DOT_GAP := 5.0
const SOFT := Color("eadfc2")

func _fade_texture(from: Color, to: Color) -> GradientTexture2D:
	var g := Gradient.new(); g.set_color(0, from); g.set_color(1, to)
	var t := GradientTexture2D.new(); t.gradient = g; t.width = 4; t.height = 64
	t.fill_from = Vector2(0, 0); t.fill_to = Vector2(0, 1)
	return t

func _chip(parent: Node, node_name: String, fg: Color) -> Button:
	var b := Button.new(); b.name = node_name; parent.add_child(b)
	var normal := sb(Color("16263f"), CLEAR, 0, 3)
	normal.content_margin_left = 8; normal.content_margin_right = 8
	var hover: StyleBoxFlat = normal.duplicate(); hover.bg_color = Color("2a4468")
	for state in ["normal", "disabled"]: b.add_theme_stylebox_override(state, normal)
	for state in ["hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(state, hover)
	b.add_theme_stylebox_override("focus", sb(CLEAR, Color.WHITE, 2, 3))
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(key, fg)
	b.add_theme_font_override("font", f_pal); b.add_theme_font_size_override("font_size", FS_SMALL)
	b.custom_minimum_size = Vector2(0, ROW_B_H)
	return b

func _build_card(i: int) -> void:
	# Second pass (Mike 01-01: "Sound. and a better lit, better scene."): the card is no longer a picture. Its box is the
	# clear column over a plinth of the 3D scene, and it still carries every control of the first pass.
	var box: Panel = cards[i].box
	var c := {}
	var tab: Button = cards[i].tab   # an invisible whole-column "make this player active" target
	tab.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]: tab.add_theme_stylebox_override(state, empty_box)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: tab.add_theme_color_override(key, CLEAR)
	var full: TextureRect = cards[i].full
	full.stretch_mode = TextureRect.STRETCH_SCALE
	c.live = null   # the live 3D fighter (select_live.gd), standing on this player's plinth; built only while the column shows
	c.shown = ""    # the body the plinth's lamp last came up for
	c.stage = Control.new(); c.stage.name = "LiveStage"; c.stage.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(c.stage)
	# the name: a bronze plaque on the front of the plinth, with the player's coin at its left end
	var plaque := Panel.new(); plaque.name = "NamePlaque"; plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(plaque)
	var title: Label = cards[i].name
	title.reparent(plaque)
	style_plate_label(title, 36, Color(INK, 0.9))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("fff1d2"))
	c.plate = {"root": plaque, "label": title}
	c.info = Label.new(); c.info.name = "IdentityLine"; c.info.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(c.info)
	c.info.add_theme_font_override("font", f_pal); c.info.add_theme_font_size_override("font_size", FS_BODY)
	c.info.add_theme_constant_override("line_spacing", -1)
	c.info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var info_plate := sb(Color(INK, 0.62), CLEAR, 0, 5); info_plate.content_margin_left = 8; info_plate.content_margin_right = 8
	c.info.add_theme_stylebox_override("normal", info_plate)
	c.strip = HBoxContainer.new(); c.strip.name = "WhoStrip"; c.strip.add_theme_constant_override("separation", 1); box.add_child(c.strip)
	c.kind = _chip(c.strip, "KindChip", Color.WHITE)
	c.kind.pressed.connect(func(): rows[i].kind.select(1 if rows[i].kind.selected == 0 else 0); active_slot = i; _refresh())
	c.who = _chip(c.strip, "WhoChip", Color("cfeaf2"))
	c.who.pressed.connect(_cycle_who.bind(i))
	c.team = _chip(c.strip, "TeamChip", GOLD_HI)
	c.team.pressed.connect(func(): rows[i].team.select(1 - rows[i].team.selected); _refresh())
	c.dots_plate = Panel.new(); c.dots_plate.name = "DotsPlate"; c.dots_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(c.dots_plate)
	c.dots_plate.add_theme_stylebox_override("panel", sb(Color(INK, 0.5), CLEAR, 0, 13))
	c.dots = Control.new(); c.dots.name = "CostumeDots"; c.dots.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(c.dots)
	c.dots_key = ""; c.dots_chosen = ""
	c.quote = Label.new(); c.quote.name = "TauntLine"; c.quote.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(c.quote)
	c.quote.add_theme_font_override("font", f_pal); c.quote.add_theme_font_size_override("font_size", FS_LARGE)
	c.quote.add_theme_color_override("font_color", Color.WHITE)
	var bubble := sb(Color(INK, 0.88), GOLD_MID, 1, 9); bubble.content_margin_left = 10; bubble.content_margin_right = 10
	bubble.content_margin_top = 3; bubble.content_margin_bottom = 4
	c.quote.add_theme_stylebox_override("normal", bubble)
	c.quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.quote.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.quote.hide()
	var order := [tab, full, c.stage, plaque, c.info, c.strip, c.dots_plate, c.dots, c.quote]
	for k in order.size(): box.move_child(order[k], k)
	box.get_node("CharacterMotif").hide()
	c.tag = art(box, "coin_p%d" % (i + 1), Rect2(0, 0, 40, 42), "PlayerTag")
	c.remove = null
	if i > 1:
		c.remove = Button.new(); c.remove.name = "RemovePlayer"; c.remove.text = "X"; box.add_child(c.remove)
		pill(c.remove, Color(INK, 0.8), GOLD_MID, Color.WHITE, 12, 12)
		c.remove.add_theme_font_override("font", ThemeDB.fallback_font)
		c.remove.pressed.connect(_remove_player.bind(i))
	t_cards.append(c)

func _hide_form(i: int) -> void:
	for key in ["kind", "team", "device", "difficulty", "costume"]: rows[i][key].hide()
	for n in ["CostumePrevious", "CostumeNext"]: cards[i].box.get_node(n).hide()

func _cycle_who(i: int) -> void:
	# one press steps to the next keyboard or gamepad of a human, or the next difficulty of a CPU
	if settings.visible or is_instance_valid(help_page): return
	var sel: OptionButton = rows[i].device if rows[i].kind.selected == 0 else rows[i].difficulty
	if sel.item_count > 1: sel.select(posmod(sel.selected + 1, sel.item_count))
	_refresh()

func who_text(i: int) -> String:
	if rows[i].kind.selected != 0: return rows[i].difficulty.get_item_text(rows[i].difficulty.selected).to_upper()
	var label: String = rows[i].device.get_item_text(rows[i].device.selected)
	if label.begins_with("Pad "): return label.get_slice(":", 0).to_upper()
	if label.begins_with("Gamepad"): return "NO GAMEPAD"
	return label.to_upper()

# The one fighter a card describes: the player's pick, or for the active player the fighter under the cursor.
func shown_fighter(i: int) -> String:
	var own = rows[i].character.get_selected_metadata()
	if not own is String: return ""
	if i == active_slot and preview_id != "" and preview_id != own: return preview_id
	return own

func shown_costume(i: int) -> String:
	var id := shown_fighter(i)
	if id == "": return ""
	if id == rows[i].character.get_selected_metadata(): return str(rows[i].costume.get_selected_metadata())
	return str(costume_memory[i].get(id, Config.default_costume(id)))

# Sample the changing fabric, not the unchanged hair, armour or Guardian in a preview.
const FABRIC_SWATCHES := {
	"mephisto": {"01": "ee783d", "02": "ce143f", "03": "83e5ee", "04": "8852e4"},
	"flownium": {"01": "5046a0", "02": "f44232", "03": "1acda0", "04": "fbb832"},
	"gottz": {"01": "bc842e", "02": "84514a", "03": "eb591c", "04": "90dcff"},
	"quark": {"01": "c5ac91", "02": "2bb06d", "03": "d94437", "04": "3e8cf9"},
	"adolan": {"01": "e8be98", "02": "e5314e", "03": "46bfef", "04": "62db99"},
	"arts_bro": {"01": "302939", "02": "e9314d", "03": "18bf9e", "04": "9152dd"},
	"glitchwave": {"01": "453847", "02": "e43d35", "03": "43cfea", "04": "99d244"},
	"tinuviel": {"01": "2c344a", "02": "d73553", "03": "37b177", "04": "9957dd"},
	"sidbin": {"01": "343854", "02": "db452e", "03": "50b7dc", "04": "56ae57"},
	"doge_v2": {"01": "cf2937", "02": "8458cf", "03": "31c48d", "04": "dba339"},
	"don_v2": {"01": "385bb2", "02": "8954cd", "03": "332d42", "04": "f6e9d4"},
	"gille": {"01": "603845", "02": "d34583", "03": "5da5ef", "04": "36aa63"},
	"coffeeblender": {"01": "b87843", "02": "99cc4c", "03": "f06b96", "04": "73469e"},
	"cthulhu": {"01": "a79b50", "02": "304a72", "03": "bf5fdf", "04": "eaae29"},
	"sudonightwing": {"01": "3168bf", "02": "f042a0", "03": "f28122", "04": "d5d9eb"},
	"emo": {"01": "f7bc22", "02": "93d931", "03": "f85716", "04": "80d6ff"},
}

func dot_colour(id: String, costume: String) -> Color:
	var fabric: Dictionary = FABRIC_SWATCHES.get(id, {})
	if fabric.has(costume): return Color(str(fabric[costume]))
	var look: Dictionary = preload("res://newcomers/index.gd").costume(id, costume)
	if look.has("dot"): return look.dot                       # a fighter may declare its own
	var baked: Dictionary = SelectData.DOTS.get(id, {})
	if baked.has(costume): return Color(str(baked[costume]))
	var key := id + "/" + costume
	if not dot_cache.has(key): dot_cache[key] = _sample_dot(figure_texture(id, costume))
	return dot_cache[key]

func _sample_dot(t: Texture2D) -> Color:
	# A fighter whose dots were never baked (tools/select_tile.gd): the most colourful part of the costume's own preview.
	if t == null: return Color("8d98a8")
	var img := t.get_image()
	if img == null: return Color("8d98a8")
	if img.is_compressed(): img.decompress()
	img.resize(24, 24, Image.INTERPOLATE_BILINEAR)
	var sum := Vector3.ZERO; var weight := 0.0
	for y in 24:
		for x in 24:
			var p := img.get_pixel(x, y)
			var k := p.a * (0.05 + p.s * p.s) * (0.2 + p.v)
			sum += Vector3(p.r, p.g, p.b) * k; weight += k
	return Color(sum.x / weight, sum.y / weight, sum.z / weight) if weight > 0.001 else Color("8d98a8")

func _set_costume(i: int, costume: String) -> void:
	var id := shown_fighter(i)
	if id == "" or costume not in Config.costume_ids(id): return
	if id == rows[i].character.get_selected_metadata():
		for k in rows[i].costume.item_count:
			if rows[i].costume.get_item_metadata(k) == costume: rows[i].costume.select(k)
	else: costume_memory[i][id] = costume          # the fighter under the cursor: kept for when it is picked
	toast[i] = Config.costume_name(id, costume)   # the name shows for a moment where the identity line is
	audio.cue("ui_costume")
	if toast_tweens[i]: toast_tweens[i].kill()
	toast_tweens[i] = create_tween()
	toast_tweens[i].tween_interval(1.6)
	toast_tweens[i].tween_callback(func(): toast[i] = ""; _apply_cards())
	_refresh()

func _dot_pressed(i: int, costume: String) -> void:
	if settings.visible or is_instance_valid(help_page): return
	if active_slot != i: preview_id = ""; active_slot = i
	_set_costume(i, costume)

func cycle_costume(slot: int, step: int):
	if not temple_built: super.cycle_costume(slot, step); return
	if not ready_ui or not is_visible_in_tree() or settings.visible or is_instance_valid(help_page): return
	if stage_page.visible or rows[slot].kind.selected == 2: return
	var ids: Array = costume_list(shown_fighter(slot))
	if ids.size() < 2: return
	_set_costume(slot, str(ids[posmod(ids.find(shown_costume(slot)) + step, ids.size())]))

# The costumes a fighter's dots offer. One place, so the page copes with whatever number a fighter has (one today for
# some, six once more are added), and a probe can try numbers that no fighter has yet.
func costume_list(id: String) -> Array:
	return Config.costume_ids(id)

func _dots(i: int, c: Dictionary, id: String, chosen: String, w: float, plate_y: float) -> void:
	var ids: Array = costume_list(id)
	# One column down the column's right edge, from under the remove cross to above the plinth. More dots than fit
	# there (seven or more on the shortest scene) start a second column to its left.
	var per_column := maxi(int(floor((plate_y - 18.0 - 40.0 + DOT_GAP) / (DOT + DOT_GAP))), 1)
	var columns := int(ceil(ids.size() / float(per_column)))
	var in_column := int(ceil(ids.size() / float(maxi(columns, 1))))
	var layout := "%s/%d/%d" % [id, ids.size(), in_column]
	if c.dots_key != layout:
		c.dots_key = layout; c.dots_chosen = ""
		for old in c.dots.get_children(): c.dots.remove_child(old); old.queue_free()
		if ids.size() > 1:
			for k in ids.size():
				var d := Button.new(); d.name = "Dot_" + str(ids[k]); d.focus_mode = Control.FOCUS_NONE
				d.set_meta("ui_sound", true)
				d.position = Vector2((columns - 1 - k / in_column) * (DOT + DOT_GAP), (k % in_column) * (DOT + DOT_GAP)); d.size = Vector2(DOT, DOT)
				d.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				d.set_meta("costume", str(ids[k])); d.set_meta("colour", dot_colour(id, str(ids[k])))
				d.pressed.connect(_dot_pressed.bind(i, str(ids[k])))
				c.dots.add_child(d)
	c.dots.visible = ids.size() > 1
	var h := in_column * DOT + (in_column - 1) * DOT_GAP
	var across := columns * DOT + (columns - 1) * DOT_GAP
	c.dots.position = Vector2(w - 12.0 - across, plate_y - 18.0 - h); c.dots.size = Vector2(across, h)
	c.dots_plate.visible = c.dots.visible
	c.dots_plate.position = c.dots.position - Vector2(5, 5); c.dots_plate.size = c.dots.size + Vector2(10, 10)
	if c.dots_chosen == chosen: return
	c.dots_chosen = chosen
	for d in c.dots.get_children():
		var on: bool = d.get_meta("costume") == chosen
		var s := sb(d.get_meta("colour"), Color.WHITE if on else Color(INK, 0.9), 2 if on else 1, 9, Color(1, 1, 1, 0.5) if on else CLEAR, 2 if on else 0, 2.0 if on else 0.0)
		for state in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]: d.add_theme_stylebox_override(state, s)

func _add_player() -> void:
	if settings.visible or is_instance_valid(help_page): return
	for i in 4:
		if rows[i].kind.selected == 2:
			# a player who has just joined has not chosen yet, so the READY sash leaves until they pick
			picked[i] = false; fresh[i] = true
			rows[i].kind.select(1); active_slot = i; preview_id = ""; _refresh(); return

func _remove_player(i: int) -> void:
	rows[i].kind.select(2)
	picked[i] = false; fresh[i] = false
	if active_slot == i: active_slot = 0
	_refresh()

func activate_slot(i: int):
	# Q/E and the shoulder buttons step through the players who are in; hidden open slots are skipped.
	i = clampi(i, 0, 3)
	if temple_built and rows[i].kind.selected == 2:
		var step := 1 if i == posmod(active_slot + 1, 4) else -1
		for n in 4:
			if rows[i].kind.selected != 2: break
			i = posmod(i + step, 4)
		if rows[i].kind.selected == 2: return
	preview_id = ""
	super.activate_slot(i)

func focus_portrait(i: int, keyboard: bool):
	if temple_built and not quiet_focus: cursor_tile = i   # before the tiles are redrawn: this one pops
	super.focus_portrait(i, keyboard)
	if not temple_built or quiet_focus: return
	if sound_tile != i:   # the cursor has reached a new tile
		sound_tile = i
		if ready_ui and is_visible_in_tree() and not stage_page.visible: audio.cue("ui_hover")
	var id: String = ORDER[i]
	preview_id = "" if Unlocks.is_locked(id) else id
	_apply_cards()

func _tile_exit() -> void:
	if using_pointer and cursor_tile >= 0:   # the pointer left the roster: nothing is under the cursor, nothing pops
		cursor_tile = -1
		refresh_tiles()
	if preview_id == "": return
	preview_id = ""
	_apply_cards()

func select_fighter(id: String):
	var before: int = confirmations
	var slot: int = active_slot
	preview_id = ""
	if temple_built and not (settings.visible or is_instance_valid(help_page)) and not Unlocks.is_locked(id):
		picked[slot] = true; fresh[slot] = false   # counted before the page redraws, so the sash can arrive with this pick
		coin_drop = str(slot + 1) + id
		if is_visible_in_tree() and not stage_page.visible:
			audio.cue("ui_pick"); audio.cue("ui_ring_flare")
			audio.say(id)   # the announcer calls the name on a confirmed pick (never for the fighter under the cursor); "ready" waits for it
	super.select_fighter(id)
	coin_drop = ""
	if not temple_built: return
	if confirmations == before:
		_update_ready(error_label.text)   # locked fighter: the reason takes the sash's place
		return
	if confirm_tween: confirm_tween.kill()
	for c in t_cards: c.plate.root.scale = Vector2.ONE   # a pick made mid-animation must not leave the last plaque enlarged
	# the ring on that plinth flares, the nearer brazier surges, the plaque lands, the fighter taunts
	scene.flare(slot)
	var root: Control = t_cards[slot].plate.root
	root.scale = Vector2(1.16, 1.16)
	confirm_tween = create_tween()
	confirm_tween.tween_property(root, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_taunt(slot)

func refresh_motifs():
	for m in motifs: m.hide()   # the old per-fighter motifs are not part of the temple look

func _pop(b: Button, hot: bool) -> void:
	# The tile under the cursor grows about its own centre, over its neighbours; nothing else moves.
	var want := 1.0 + (clampf(9.0 / maxf(b.size.x, 1.0), 0.06, 0.15) if hot else 0.0)
	if is_equal_approx(float(b.get_meta("pop", 1.0)), want): return
	b.set_meta("pop", want)
	b.pivot_offset = b.size * 0.5
	if b.has_meta("pop_tween") and b.get_meta("pop_tween").is_valid(): b.get_meta("pop_tween").kill()
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2.ONE * want, 0.13 if hot else 0.09).set_trans(Tween.TRANS_BACK if hot else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	b.set_meta("pop_tween", tw)

func refresh_tiles():
	if not temple_built: super.refresh_tiles(); return
	if not ready_ui: return
	# Only a tile whose state changed is restyled (restyling all of them on every cursor move cost 4.5 ms a move).
	var scope = preload("res://scripts/release_scope.gd")
	for i in ORDER.size():
		var id: String = ORDER[i]; var b: Button = tiles[id]; var hot: bool = hover_index == i
		_pop(b, hot and cursor_tile == i)
		var locked: bool = Unlocks.is_locked(id)
		var soon: bool = scope.coming_soon(id)
		var owners := ""
		for j in rows.size():
			if rows[j].kind.selected != 2 and rows[j].character.get_selected_metadata() == id: owners += str(j + 1)
		var state := "%s %s %d %s" % [locked, soon, active_slot if hot else -1, owners]
		if b.get_meta("drawn", "") == state: continue
		b.set_meta("drawn", state)
		# what the inherited page sets on a tile (portrait_match_setup.gd refresh_tiles)
		var nm: Label = b.get_node("Name")
		b.get_node("Portrait").modulate = Color(0.06, 0.12, 0.13, 1) if locked else Color.WHITE
		nm.text = "???" if locked else display_name(id)
		b.disabled = soon
		if soon:
			nm.text = "Bobo · Coming soon"; nm.add_theme_font_size_override("font_size", 12)
			b.get_node("Portrait").modulate = Color(0.6, 0.6, 0.6, 1)
		# the temple look
		var s := sb(Color("12294a"), TPC[active_slot] if hot else GOLD_LO, 3, 4, Color(TPC[active_slot].lightened(0.45), 0.85) if hot else CLEAR, 7 if hot else 0, 2.0 if hot else 0.0)
		for state_name in ["normal", "hover", "pressed", "disabled", "hover_pressed"]: b.add_theme_stylebox_override(state_name, s)
		b.add_theme_stylebox_override("focus", empty_box)
		b.z_index = 1 if hot else 0
		nm.add_theme_color_override("font_color", Color("8d98a8") if locked else Color.WHITE)
		var coins: HBoxContainer = b.get_node("Coins")
		if coins.get_meta("owners", "") == owners: continue
		coins.set_meta("owners", owners)
		for old in coins.get_children(): coins.remove_child(old); old.queue_free()
		var coin_size: Vector2 = coins.get_meta("coin_size", Vector2(36, 38))
		for ch in owners:
			var seat := Control.new(); seat.custom_minimum_size = coin_size; seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var coin := TextureRect.new(); coin.texture = tex(ART + "coin_p" + ch + ".png")
			coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; coin.stretch_mode = TextureRect.STRETCH_SCALE
			coin.size = coin_size; coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			seat.add_child(coin); coins.add_child(seat)
			if coin_drop == ch + id and is_visible_in_tree():   # this player has just picked this fighter: the coin drops onto the tile
				coin.pivot_offset = coin_size * 0.5; coin.position.y = -coin_size.y * 1.5; coin.scale = Vector2.ONE * 1.6; coin.modulate.a = 0.0
				var tw := coin.create_tween().set_parallel(true)
				tw.tween_property(coin, "position:y", 0.0, 0.34).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				tw.tween_property(coin, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				tw.tween_property(coin, "modulate:a", 1.0, 0.07)

func _refresh():
	super._refresh()
	if not temple_built: return
	_apply_cards()
	if not stage_page.visible: _update_ready()

func _apply_cards() -> void:
	if scene == null or scene.plinths.size() < 4: return   # the page is leaving the tree (a tile's mouse-exit can still arrive then)
	var on: Array = []
	for i in 4:
		if rows[i].kind.selected != 2: on.append(i)
	var n := clampi(on.size(), 2, 4)
	var w: float = CARD_W[n]   # a player's column: as wide as the first pass's card
	var teams: bool = mode.selected == 1
	# The scene starts under the cornice, wherever the roster's bottom edge really is (it may grow taller), and the
	# rows under a plinth are counted up from the hint strip: the who-plays strip, the identity line (one line with
	# two players, two on the narrower columns), the name plaque on the plinth's front.
	var last_row: Control = roster if roster_more.is_empty() else roster_more[roster_more.size() - 1]
	var top: float = last_row.position.y + last_row.size.y + CORNICE
	var strip_y := HINT_TOP - ROW_B_H             # the strip ends on the hint row's top edge
	var row_a_h := 18.0 if n == 2 else 32.0
	var plaque_h: float = {2: 40.0, 3: 36.0, 4: 36.0}[n]
	var row_a_y := strip_y - 1.0 - row_a_h
	var plaque_y := row_a_y - 2.0 - plaque_h
	# the tallest fighter's head stops 5 px under the cornice; the plaque's top edge is the foot of the plinth's ring
	var ppm: float = scene.fit(Rect2(0, top, 1280, 720.0 - top), plaque_y + 1.0, top + 5.0, w + COLUMN_GAP, on, TPC, active_slot)
	var floor_y: float = scene.on_page(Vector3(0, scene.PLINTH_H, 0)).y - top   # the fighter's feet, in the column's own pixels
	var plate_y := plaque_y - top
	var last_x := 0.0
	for i in 4:
		var box: Panel = cards[i].box
		box.visible = i in on
		_hide_form(i)
		var c: Dictionary = t_cards[i]
		if not box.visible:
			if c.live: c.live.queue_free(); c.live = null   # a column that is not shown keeps no body
			c.shown = ""
			continue
		var act: bool = i == active_slot
		var x: float = scene.on_page(scene.plinth_at(i) + Vector3(0, scene.PLINTH_H, 0)).x - w * 0.5
		last_x = maxf(last_x, x + w)
		box.position = Vector2(x, top); box.size = Vector2(w, HINT_TOP - top)
		box.add_theme_stylebox_override("panel", empty_box)
		box.modulate = Color.WHITE if act else Color(0.84, 0.84, 0.86)
		cards[i].tab.position = Vector2.ZERO; cards[i].tab.size = box.size
		# the one fighter this column describes: the pick, or for the active player the fighter under the cursor
		var id := shown_fighter(i)
		if id == "": continue   # a harness can leave a slot with no fighter; the inherited check reports it
		var previewing: bool = id != rows[i].character.get_selected_metadata()
		var costume := shown_costume(i)
		var t := crop(figure_texture(id, costume))
		var full: TextureRect = cards[i].full
		full.texture = t
		full.self_modulate = Color(0.62, 0.64, 0.74, 0.9) if previewing else Color.WHITE
		var max_h := scene.TALL * ppm
		var max_w := w - 2.0 * (12.0 + DOT + 10.0)   # the fighter stands in the middle and stays clear of the costume dots
		var centre := w * 0.5
		if t != null:
			# the still picture is drawn at the size the live body will have, so the swap does not jump
			var ts := t.get_size()
			var measured := LiveFighter.outline_px(id, max_h, max_w)
			var k := minf(max_h / ts.y, max_w / ts.x) if measured == Vector2.ZERO else minf(measured.y / ts.y, max_w / ts.x)
			full.size = ts * k
			full.position = Vector2(centre - full.size.x * 0.5, floor_y - full.size.y)
		_live(i, c, id, costume, previewing, scene.TALL, max_w * 0.9 / ppm)   # a turned body is wider than its outline from the front
		# the plaque: as wide as the name needs, never wider than the column. A name too long for the column at this
		# size (20 characters with four players) is set smaller until it fits, and squeezed a little as the last resort.
		var font_size: int = {2: 36, 3: 32, 4: 28}[n]
		var label: Label = c.plate.label
		label.text = display_name(id)
		var coin_w := plaque_h + 2.0
		var room := w - 8.0 - coin_w - 34.0
		var name_w := f_imp.get_string_size(label.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		while name_w > room and font_size > 20:
			font_size -= 1
			name_w = f_imp.get_string_size(label.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		label.add_theme_font_size_override("font_size", font_size)
		label.self_modulate.a = 0.6 if previewing else 1.0
		var plaque: Panel = c.plate.root
		var pw := clampf(name_w + coin_w + 34.0, 170.0, w - 8.0)
		plaque.position = Vector2(centre - pw * 0.5, plate_y); plaque.size = Vector2(pw, plaque_h)
		plaque.pivot_offset = plaque.size * 0.5
		plaque.add_theme_stylebox_override("panel", sb(Color("2b1d0e"), GOLD_HI if act else Color("9a7434"), 2, 4, Color(INK, 0.7), 4))
		var squeeze := minf(room / maxf(name_w, 1.0), 1.0)
		label.scale = Vector2(squeeze, 1.0)
		label.position = Vector2(coin_w - 4.0, 0); label.size = Vector2((pw - coin_w - 4.0) / squeeze, plaque_h - 1.0)
		c.tag.position = plaque.position + Vector2(-8.0, -3.0); c.tag.size = Vector2(coin_w + 4.0, plaque_h + 6.0)
		# identity line, or for a moment the name of the costume that was just chosen
		c.info.position = Vector2(8, row_a_y - top); c.info.size = Vector2(w - 16.0, row_a_h)
		c.info.text = toast[i] if toast[i] != "" else Identity.line(id)
		c.info.visible = c.info.text != ""
		c.info.add_theme_color_override("font_color", GOLD_HI if toast[i] != "" else SOFT)
		c.info.self_modulate.a = 0.75 if previewing and toast[i] == "" else 1.0
		# who plays this slot
		c.kind.text = "HUMAN" if rows[i].kind.selected == 0 else "CPU"
		c.who.text = who_text(i)
		c.team.text = "TEAM " + "AB"[rows[i].team.selected]
		c.team.visible = teams
		c.strip.size = Vector2(0, ROW_B_H)
		var strip_w: float = c.strip.get_combined_minimum_size().x
		c.strip.position = Vector2(maxf(centre - strip_w * 0.5, 6.0), strip_y - top)
		_dots(i, c, id, costume, w, floor_y)
		c["quote_at"] = Vector2(centre, floor_y - 10.0)   # the taunt line sits over the fighter's shins, centred under it
		_place_quote(c, w)
		if c.remove: c.remove.position = Vector2(w - 32, 10); c.remove.size = Vector2(24, 24)
	add_button.visible = on.size() < 4 and not stage_page.visible
	add_button.size = Vector2(112, ROW_B_H + 2.0)
	add_button.position = Vector2(minf(last_x + 8.0, 1240.0 - add_button.size.x), strip_y - 1.0)
	# keyboard and gamepad: down from the roster is the active player's strip, up from a strip is the roster again
	var here: Button = tiles[ORDER[clampi(hover_index, 0, ORDER.size() - 1)]]
	if last_row.get_meta("down_to", -1) != active_slot:
		last_row.set_meta("down_to", active_slot)
		for b in last_row.get_children(): b.focus_neighbor_bottom = b.get_path_to(t_cards[active_slot].kind)
	for i in on:
		for chip in [t_cards[i].kind, t_cards[i].who, t_cards[i].team]: chip.focus_neighbor_top = chip.get_path_to(here)
	go.focus_neighbor_top = go.get_path_to(here); go.focus_neighbor_left = go.get_path_to(t_cards[active_slot].kind)

# ---------- live fighters ----------
func _live(i: int, c: Dictionary, id: String, costume: String, previewing: bool, tall_m: float, wide_m: float) -> void:
	if not live_models: return   # the last fallback: still pictures on the plinths
	if c.live == null:
		c.live = LiveFighter.new(); c.live.name = "LiveFighter"; c.live.slot = i
		c.live.stage = scene.anchor(i)   # the bodies stand in the page's one scene, on this player's plinth
		c.stage.add_child(c.live)
		c.live.changed.connect(_live_changed.bind(i))
	c.live.view = {"max_h": tall_m, "max_w": wide_m}
	# everyone stands three-quarters to the camera, turned towards the middle of the room
	var where: float = scene.plinth_at(i).x
	c.live.turn_to = 0.55 if where < -0.01 else (-0.55 if where > 0.01 else 0.25)
	c.live.show_fighter(id, costume, not previewing)
	c.live._sync(); c.live._aim()
	_live_changed(i)

func _live_changed(i: int) -> void:
	# the still picture shows until the body is in, and again whenever it is not
	var c: Dictionary = t_cards[i]
	if c.live == null: return
	var on: bool = c.live.is_live()
	var previewing: bool = shown_fighter(i) != rows[i].character.get_selected_metadata()   # under the cursor, not picked yet
	c.live.visible = on
	cards[i].full.visible = not on and rows[i].kind.selected != 2
	if on:
		c.live._aim()
		scene.mark(i)   # the rim lights light only what is marked as a fighter
		var state: String = c.live.shown_key + ("?" if previewing else "")
		if c.shown != state:
			# a fighter that appears rises out of shadow: its lamp comes up over 0.3 s. One that is only being looked at
			# keeps a little shadow; a pick has none.
			if c.shown.trim_suffix("?") != c.live.shown_key: scene.reveal(i, 0.3, 0.28 if previewing else 0.0)
			else: scene.reveal(i, 0.15, 0.28 if previewing else 0.0, 0.0)
			c.shown = state
	else:
		c.shown = ""
		scene.settle(i, 0.0)
	if on and c.get("taunt_for", "") == c.live.shown_key: _taunt(i)

func _taunt(i: int) -> void:
	# A pick: the fighter taunts once and its line shows, as in a match. A body that is still loading taunts when it arrives.
	var c: Dictionary = t_cards[i]
	if not live_models or c.live == null: return
	if not c.live.is_live(): c.taunt_for = c.live.pick_key; return
	c.taunt_for = ""
	var said: Dictionary = c.live.taunt()
	if c.get("quote_tween"): c.quote_tween.kill()
	c.quote.visible = said.line != ""
	if not c.quote.visible: return
	c.quote.text = "\u201c" + str(said.line) + "\u201d"
	_place_quote(c, cards[i].box.size.x)
	c.quote.scale = Vector2(0.6, 0.6); c.quote.modulate.a = 0.0
	c.quote_tween = create_tween()
	c.quote_tween.tween_property(c.quote, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	c.quote_tween.parallel().tween_property(c.quote, "modulate:a", 1.0, 0.1)
	c.quote_tween.tween_interval(maxf(float(said.seconds) - 0.4, 0.8))
	c.quote_tween.tween_property(c.quote, "modulate:a", 0.0, 0.2)
	c.quote_tween.tween_callback(c.quote.hide)

func _place_quote(c: Dictionary, w: float) -> void:
	# the bubble hugs its line (two lines on a narrow card) and stays inside the card
	var at: Vector2 = c.get("quote_at", Vector2(w * 0.5, 200.0))
	c.quote.autowrap_mode = TextServer.AUTOWRAP_OFF
	c.quote.size = Vector2.ZERO; c.quote.reset_size()
	if c.quote.size.x > w - 16.0:
		c.quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.quote.size = Vector2(w - 16.0, 0); c.quote.reset_size(); c.quote.size.x = w - 16.0
	c.quote.position = Vector2(clampf(at.x - c.quote.size.x * 0.5, 8.0, w - 8.0 - c.quote.size.x), at.y - c.quote.size.y)
	c.quote.pivot_offset = Vector2(c.quote.size.x * 0.5, c.quote.size.y)

func live_count() -> int:
	var n := 0
	for c in t_cards:
		if c.live and c.live.is_live(): n += 1
	return n

func live_ready() -> bool:   # every card that shows has its body in, or has none to wait for
	for c in t_cards:
		if c.live and not c.live.is_settled(): return false
	return true

func _page_visibility() -> void:
	# The page is kept, hidden, through a match: it gives its bodies back while it is away.
	if is_visible_in_tree():
		if audio.open(): audio.say("choose_your_fighter")   # once a visit; not again on the way back from the stage page
		return
	audio.close()   # fades out in under half a second, then every player is stopped: nothing carries into a match
	for c in t_cards:
		if c.live: c.live.queue_free(); c.live = null
		c.shown = ""
		c.quote.hide()

# ---------- ready ----------
# READY is an event (Mike 12-31). A CPU slot is ready as it stands; a human slot once its player has picked on this
# visit (the page is kept through a match, so a rematch arrives ready); a slot that has just been added with + PLAYER
# once it has picked. Until then the bottom strip says who still has to pick, and the gold sash is not there.
# Only what the player presses is held back: _start() itself, which tests and other code call, starts as before.
func waiting() -> Array:
	var out := []
	for i in 4:
		if rows[i].kind.selected == 2 or picked[i]: continue
		if rows[i].kind.selected == 0 or fresh[i]: out.append(i)
	return out

func _update_ready(message := "") -> void:
	var error: String = message if message != "" else _lineup_error()
	var wait := waiting()
	error_label.text = error
	var ok := error.is_empty() and wait.is_empty()
	go.disabled = not ok
	go.mouse_filter = Control.MOUSE_FILTER_STOP if ok else Control.MOUSE_FILTER_IGNORE
	prompt.visible = error.is_empty() and not wait.is_empty()
	if prompt.visible:
		var names := PackedStringArray()
		for i in wait: names.append("P%d" % (i + 1))
		prompt.text = " + ".join(names) + "   PICK YOUR FIGHTER" + ("S" if wait.size() > 1 else "")
		prompt.add_theme_color_override("font_color", TPC[wait[0]].lightened(0.35))
	var confirmed := 0; var players := 0
	for i in 4:
		if rows[i].kind.selected != 2:
			players += 1
			if picked[i]: confirmed += 1
	audio.set_progress(confirmed, players, ok)
	var was: bool = ready_valid
	ready_valid = ok
	if ok and not was: _sash_in()
	elif not ok and was: _sash_out()
	if not ok and is_inside_tree() and get_viewport().gui_get_focus_owner() == go: _focus_tile_quietly()

func _sash_in() -> void:
	if go_tween: go_tween.kill()
	go.pivot_offset = go.size * 0.5
	go.position = Vector2(560, 658); go.scale = Vector2.ONE; go.modulate.a = 1.0; go.self_modulate = Color.WHITE
	if not is_visible_in_tree(): return
	go.modulate.a = 0.0; go.scale = Vector2(1.4, 1.4); go.position.x = 780.0; go.self_modulate = Color(2.6, 2.6, 2.6)
	go_tween = create_tween().set_parallel(true)
	go_tween.tween_property(go, "modulate:a", 1.0, 0.07)
	go_tween.tween_property(go, "position:x", 560.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	go_tween.tween_property(go, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	go_tween.tween_property(go, "self_modulate", Color.WHITE, 0.32).set_delay(0.08)
	audio.cue("ui_ready")
	audio.say("ready", true)   # after the fighter's name, if one is being called
	if not using_pointer: go.grab_focus()   # keyboard and gamepad: the hand goes to the sash, one more press starts

func _sash_out() -> void:
	audio.hush("ready")
	if go_tween: go_tween.kill()
	go.scale = Vector2.ONE; go.self_modulate = Color.WHITE
	if not is_visible_in_tree(): go.modulate.a = 0.0; go.position.x = 560.0; return
	go_tween = create_tween().set_parallel(true)
	go_tween.tween_property(go, "modulate:a", 0.0, 0.12)
	go_tween.tween_property(go, "position:x", 700.0, 0.12)

func _focus_tile_quietly() -> void:
	# The sash is not there, so the keyboard focus goes back to the roster without moving the cursor or the cards.
	var tile: Button = tiles[ORDER[clampi(hover_index, 0, ORDER.size() - 1)]]
	if not is_inside_tree() or not tile.is_inside_tree() or not tile.is_visible_in_tree(): return   # called a frame late: the page may be gone
	var pointer: bool = using_pointer
	quiet_focus = true
	tile.grab_focus()
	quiet_focus = false
	using_pointer = pointer

func _nudge() -> void:
	# Start pressed before everyone has picked: nothing starts. The first player still to pick becomes the active one
	# and the prompt flashes.
	var wait := waiting()
	if wait.is_empty(): return
	if active_slot != wait[0]: activate_slot(wait[0])
	if nudge_tween: nudge_tween.kill()
	prompt.pivot_offset = Vector2(prompt.size.x, prompt.size.y * 0.5)
	prompt.scale = Vector2(1.18, 1.18); prompt.self_modulate = Color(1.6, 1.6, 1.6)
	nudge_tween = create_tween().set_parallel(true)
	nudge_tween.tween_property(prompt, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	nudge_tween.tween_property(prompt, "self_modulate", Color.WHITE, 0.3)
	var sound = get_node_or_null("/root/UiSound")
	if sound: sound.say("ui_back")

func _input(event):
	if temple_built and ready_ui and stage_page.is_visible_in_tree() and not settings.visible and not is_instance_valid(help_page):
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER] and not _popup_open():
			# The focused stage is already selected; accepting it should fight, not reselect it.
			var focus := get_viewport().gui_get_focus_owner()
			if focus == null or focus in stage_cards:
				get_viewport().set_input_as_handled()
				launch_match()
				return
	if temple_built and ready_ui and is_visible_in_tree() and not stage_page.visible and not settings.visible and not is_instance_valid(help_page):
		if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START and not waiting().is_empty():
			get_viewport().set_input_as_handled(); _nudge(); return
	super._input(event)

func _key_hints(parent: Control, hints: Array) -> void:
	# Key hints at a readable size (the baked picture was 36 px high with 11 px letters).
	var bar := HBoxContainer.new(); bar.name = "KeyHints"; bar.position = Vector2(40, 670); bar.size = Vector2(500, 30)
	bar.add_theme_constant_override("separation", 5); bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bar)
	for hint in hints:
		for cap in hint[0]:
			var key := Label.new(); key.text = cap; key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			key.custom_minimum_size = Vector2(28, 26); key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var cap_box := sb(Color("16263f"), Color("8fb4d9"), 1, 5); cap_box.content_margin_left = 7; cap_box.content_margin_right = 7
			cap_box.border_width_bottom = 3
			key.add_theme_stylebox_override("normal", cap_box)
			key.add_theme_font_override("font", ThemeDB.fallback_font); key.add_theme_font_size_override("font_size", FS_BODY)
			key.add_theme_color_override("font_color", Color.WHITE)
			bar.add_child(key)
		var word := Label.new(); word.text = hint[1] + "   "; word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		word.add_theme_font_override("font", f_pal); word.add_theme_font_size_override("font_size", FS_LARGE)
		word.add_theme_color_override("font_color", Color("cfeaf2"))
		bar.add_child(word)

func _build_hints() -> void:
	_key_hints(canvas, [[["<", ">"], "move"], [["Enter"], "pick"], [["Q", "E"], "player"], [["C", "V"], "costume"]])
	prompt = Label.new(); prompt.name = "ReadyPrompt"; prompt.position = Vector2(560, 658); prompt.size = Vector2(680, 54)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt.add_theme_font_override("font", f_imp); prompt.add_theme_font_size_override("font_size", 28)
	prompt.add_theme_color_override("font_shadow_color", Color(INK, 0.9))
	prompt.add_theme_constant_override("shadow_offset_x", 2); prompt.add_theme_constant_override("shadow_offset_y", 2)
	canvas.add_child(prompt)

# ---------- stage page ----------
func _build_stage_page() -> void:
	for child in stage_page.get_children():
		if child is Label or child is TextureRect: child.hide()
	var temple := art(stage_page, "temple_stage", Rect2(0, 0, 1280, 720), "TempleBackdrop")
	stage_page.move_child(temple, 0)
	preload("res://assets/select_temple/hermes_wings.gd").mount(temple, 640.0, 14.0)
	var frame := Panel.new(); frame.name = "StagePreview"; frame.position = Vector2(112, 126); frame.size = Vector2(600, 338)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", sb(INK, GOLD_LO, 4, 4, Color(0.98, 0.96, 0.91, 0.95), 2))
	stage_page.add_child(frame)
	var clip := Control.new(); clip.position = Vector2(4, 4); clip.size = Vector2(592, 330); clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE; frame.add_child(clip)
	stage_preview = picture(clip, null, Rect2(0, 0, 592, 330)); stage_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var p := plate(clip, Rect2(-8, 258, 608, 52), 40, GOLD_LO)
	stage_plate = p.label; stage_plate.name = "StageName"
	squad = Control.new(); squad.name = "LineupSummary"; squad.position = Vector2(728, 126); squad.size = Vector2(440, 338)
	squad.mouse_filter = Control.MOUSE_FILTER_IGNORE; stage_page.add_child(squad)
	var tw := (1056.0 - 9.0 * (stage_cards.size() - 1)) / stage_cards.size()
	for i in stage_cards.size():
		var card: Button = stage_cards[i]
		card.position = Vector2(112 + i * (tw + 9), 474); card.size = Vector2(tw, 126)
		for child in card.get_children():
			if child is TextureRect:
				child.show(); child.position = Vector2(3, 3); child.size = Vector2(tw - 6, 94)
				child.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; child.clip_contents = true
			elif child is Label:
				child.show(); child.name = "Name"; child.position = Vector2(3, 97); child.size = Vector2(tw - 6, 26)
				child.add_theme_font_override("font", f_imp); child.add_theme_font_size_override("font_size", 17)
				child.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var back: Button = stage_page.get_node("StageBack")
	back.text = "BACK"; back.position = Vector2(40, 18); back.size = Vector2(104, 30)
	pill(back, Color("5c2a30"), Color("b9756c"), Color("f6dcd2"), 14, 15)
	_key_hints(stage_page, [[["<", ">"], "stage"], [["Enter"], "fight"], [["Esc"], "back"]])
	var fight: Button = stage_page.get_node("StageGo")
	fight.position = Vector2(560, 658); fight.size = Vector2(720, 54)
	skin(fight, "sash_go")
	preload("res://assets/select_temple/hermes_wings.gd").mount(fight, 346.0, 91.0, true)

func choose_stage(i):
	super.choose_stage(i)
	if not temple_built: return
	for j in stage_cards.size():
		var chosen: bool = i == j
		var s := sb(INK, GOLD_HI if chosen else GOLD_LO, 3, 4, Color(1, 1, 1, 0.95) if chosen else CLEAR, 2 if chosen else 0, 3.0 if chosen else 0.0)
		for state in ["normal", "pressed", "disabled"]: stage_cards[j].add_theme_stylebox_override(state, s)
		var hover: StyleBoxFlat = s.duplicate()
		if not chosen: hover.border_color = Color.WHITE
		for state in ["hover", "hover_pressed"]: stage_cards[j].add_theme_stylebox_override(state, hover)
		stage_cards[j].add_theme_stylebox_override("focus", empty_box)
		stage_cards[j].z_index = 1 if chosen else 0
		var nm: Label = stage_cards[j].get_node("Name")
		var bar := StyleBoxFlat.new(); bar.bg_color = GOLD_MID if chosen else INK; bar.border_color = GOLD_LO; bar.border_width_top = 2
		nm.add_theme_stylebox_override("normal", bar)
		nm.add_theme_color_override("font_color", INK if chosen else Color.WHITE)
	stage_preview.texture = tex(STAGE_ART + LEVEL_IDS[i] + ".png")
	stage_plate.text = LEVEL_NAMES[i]

func _start():
	super._start()
	if temple_built and stage_page.visible: _build_squad()

func _build_squad() -> void:
	for old in squad.get_children(): squad.remove_child(old); old.queue_free()
	art(squad, "lineup_header", Rect2(0, 0, 440, 26), "Header")
	var on: Array = []
	for i in 4:
		if rows[i].kind.selected != 2: on.append(i)
	if on.is_empty(): return
	var h := minf(98.0, (338.0 - 26.0 - 6.0 * on.size()) / on.size())
	var y := 32.0
	for i in on:
		var row := Panel.new(); row.name = "Lineup%d" % (i + 1); row.position = Vector2(0, y); row.size = Vector2(440, h); y += h + 6.0
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.clip_contents = true
		row.add_theme_stylebox_override("panel", sb(PG[i][1], GOLD_LO, 2, 6))
		squad.add_child(row)
		var g := Gradient.new(); g.set_color(0, PG[i][0]); g.set_color(1, PG[i][1])
		var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 64; gt.height = 8
		gt.fill_from = Vector2(0, 0.3); gt.fill_to = Vector2(1, 0.7)
		var fill := picture(row, gt, Rect2(2, 2, 436, h - 4)); fill.stretch_mode = TextureRect.STRETCH_SCALE
		art(row, "tag_p%d" % (i + 1), Rect2(4, (h - 43.0) * 0.5, 79, 43))
		var picked = rows[i].character.get_selected_metadata()
		if not picked is String: continue
		var id: String = picked
		var costume: String = rows[i].costume.get_selected_metadata()
		var side := floorf(h * 0.86)
		var portrait_frame := Panel.new(); portrait_frame.position = Vector2(92, (h - side) * 0.5); portrait_frame.size = Vector2(side, side)
		portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE; portrait_frame.clip_contents = true
		portrait_frame.add_theme_stylebox_override("panel", sb(Color(INK, 0.4), GOLD_MID, 2, 4))
		row.add_child(portrait_frame)
		var face := picture(portrait_frame, head(figure_texture(id, costume)), Rect2(2, 2, side - 4, side - 4)); face.stretch_mode = TextureRect.STRETCH_SCALE
		var tx := 92.0 + side + 12.0
		var big := h >= 80.0
		var title := Label.new(); title.text = display_name(id); title.position = Vector2(tx, (h * 0.5 - 37.0) if big else (h * 0.5 - 30.0))
		# Enable clipping before sizing so the fallback font's minimum width cannot expand the label.
		style_plate_label(title, 28 if big else 24, PG[i][1])
		title.size = Vector2(440 - tx - 10, 34)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_child(title)
		fit_plate_label(title, 28 if big else 24)
		var human: bool = rows[i].kind.selected == 0
		var who: String = ("HUMAN · " + rows[i].device.get_item_text(rows[i].device.selected)) if human else ("CPU · " + rows[i].difficulty.get_item_text(rows[i].difficulty.selected))
		if mode.selected == 1: who += " · TEAM " + "AB"[rows[i].team.selected]
		who += "   " + Config.costume_name(id, costume)
		var small := text(row, who, Rect2(tx, (h * 0.5 + 1.0) if big else (h * 0.5 + 2.0), 440 - tx - 10, 20), 12, Color("f6efdc"))
		small.add_theme_font_override("font", f_pal); small.clip_text = true

const PORTRAIT_BOUNDS := {
	"res://assets/character_select/bobo_full.png":Rect2(0.11875000,0.15755208,0.76718750,0.68489583),
	"res://assets/character_select/doge_man_full.png":Rect2(0.21562500,0.08072917,0.54218750,0.83984375),
	"res://assets/character_select/don_piedro_full.png":Rect2(0.16250000,0.05859375,0.67500000,0.88151042),
	"res://assets/character_select/ggb_full.png":Rect2(0.12500000,0.22005208,0.75000000,0.55989583),
	"res://assets/character_select/mephisto_full.png":Rect2(0.32343750,0.07942708,0.35156250,0.84114583),
	"res://assets/character_select/teknium_full.png":Rect2(0.23828125,0.05078125,0.52343750,0.89843750),
	"res://assets/character_select/turbofit_full.png":Rect2(0.31054688,0.05078125,0.37890625,0.89843750),
	"res://assets/character_select/witcheer_full.png":Rect2(0.21875000,0.05078125,0.56054688,0.89843750),
	"res://assets/costume_previews/bobo_01.png":Rect2(0.15429688,0.05078125,0.69140625,0.89843750),
	"res://assets/costume_previews/bobo_01_icon.png":Rect2(0.16562500,0.04000000,0.66875000,0.92000000),
	"res://assets/costume_previews/bobo_02.png":Rect2(0.15429688,0.05078125,0.69140625,0.89843750),
	"res://assets/costume_previews/bobo_03.png":Rect2(0.15429688,0.05078125,0.69140625,0.89843750),
	"res://assets/costume_previews/bobo_04.png":Rect2(0.15429688,0.05078125,0.69140625,0.89843750),
	"res://assets/costume_previews/bobo_flownium.png":Rect2(0.00000000,0.00000000,1.00000000,1.00000000),
	"res://assets/costume_previews/bobo_jacket.png":Rect2(0.00000000,0.00000000,1.00000000,1.00000000),
	"res://assets/costume_previews/bobo_suit.png":Rect2(0.00000000,0.00000000,1.00000000,1.00000000),
	"res://assets/costume_previews/doge_man_01.png":Rect2(0.25585938,0.05078125,0.48828125,0.89843750),
	"res://assets/costume_previews/doge_man_02.png":Rect2(0.25585938,0.05078125,0.48828125,0.89843750),
	"res://assets/costume_previews/doge_man_04.png":Rect2(0.25585938,0.05078125,0.48828125,0.89843750),
	"res://assets/costume_previews/doge_man_07.png":Rect2(0.25585938,0.05078125,0.48828125,0.89843750),
	"res://assets/costume_previews/ggb_01.png":Rect2(0.05078125,0.22656250,0.89843750,0.54492188),
	"res://assets/costume_previews/ggb_02.png":Rect2(0.05078125,0.22656250,0.89843750,0.54492188),
	"res://assets/costume_previews/ggb_03.png":Rect2(0.05078125,0.22656250,0.89843750,0.54492188),
	"res://assets/costume_previews/ggb_05.png":Rect2(0.08984375,0.16032609,0.82031250,0.67934783),
	"res://assets/costume_previews/ggb_06.png":Rect2(0.05078125,0.22656250,0.89843750,0.54492188),
	"res://assets/costume_previews/ggb_07.png":Rect2(0.05078125,0.22656250,0.89843750,0.54492188),
	"res://assets/costume_previews/teknium_01.png":Rect2(0.23828125,0.05078125,0.52343750,0.89843750),
	"res://assets/costume_previews/teknium_02.png":Rect2(0.23828125,0.05078125,0.52343750,0.89843750),
	"res://assets/costume_previews/teknium_03.png":Rect2(0.23828125,0.05078125,0.52343750,0.89843750),
	"res://assets/costume_previews/teknium_04.png":Rect2(0.23828125,0.05078125,0.52343750,0.89843750),
	"res://assets/costume_previews/turbofit_01.png":Rect2(0.31054688,0.05078125,0.37890625,0.89843750),
	"res://assets/costume_previews/turbofit_02.png":Rect2(0.31054688,0.05078125,0.37890625,0.89843750),
	"res://assets/costume_previews/turbofit_03.png":Rect2(0.31054688,0.05078125,0.37890625,0.89843750),
	"res://assets/costume_previews/turbofit_04.png":Rect2(0.31054688,0.05078125,0.37890625,0.89843750),
	"res://assets/costume_previews/witcheer_01.png":Rect2(0.21875000,0.05078125,0.56054688,0.89843750),
	"res://assets/costume_previews/witcheer_02.png":Rect2(0.21875000,0.05078125,0.56054688,0.89843750),
	"res://assets/costume_previews/witcheer_03.png":Rect2(0.21875000,0.05078125,0.56054688,0.89843750),
	"res://assets/costume_previews/witcheer_04.png":Rect2(0.21875000,0.05078125,0.56054688,0.89843750),
}