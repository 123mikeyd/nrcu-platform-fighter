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

func _ready():
	super._ready()
	_fonts()
	_build_fighter_page()
	_build_stage_page()
	for btn in tiles.values() + stage_cards + [go, stage_page.get_node("StageGo")]:
		btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	for btn in canvas.find_children("*", "BaseButton", true, false):
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	temple_built = true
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
	if ORDER.size() > TWO_ROW_MAX:
		# Stretch only the empty bay and move the cornice. Keep the title and crest at native size.
		for section in [[133, 125, 133, 161], [258, 37, 294, 37]]:
			var part := AtlasTexture.new()
			part.atlas = temple.texture
			part.region = Rect2(0, section[0] * 2, 2560, section[1] * 2)
			var band := picture(canvas, part, Rect2(0, section[2], 1280, section[3]))
			band.stretch_mode = TextureRect.STRETCH_SCALE
			canvas.move_child(band, 1)
	var back: Button = find_child("BackToMenu", true, false)
	back.text = "◄ BACK"; back.position = Vector2(40, 18); back.size = Vector2(104, 30)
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
		var source: Texture2D = head(figure_texture(id, Config.default_costume(id))) if id in ["flownium", "fleety", "quark"] or preload("res://newcomers/index.gd").has(id) else tex(ART + "tile_" + id + ".png")
		p.texture = bust(source, p.size.x / p.size.y) if two_rows else source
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
	add_button = Button.new(); add_button.name = "AddPlayer"; add_button.size = Vector2(112, 312)
	add_button.tooltip_text = "Add a player"
	canvas.add_child(add_button); skin(add_button, "add_player")
	add_button.pressed.connect(_add_player)
	# footer
	art(canvas, "hints_fighters", Rect2(40, 668, 387, 36), "KeyHints")
	go = find_child("StartMatchButton", true, false)
	go.position = Vector2(560, 658); go.size = Vector2(720, 54)
	skin(go, "sash_ready")
	error_label.position = Vector2(560, 658); error_label.size = Vector2(680, 54)
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; error_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.add_theme_font_override("font", f_pal); error_label.add_theme_font_size_override("font_size", 16)
	error_label.add_theme_color_override("font_color", Color("ffb39c"))
	canvas.move_child(glove, -1)

func _build_card(i: int) -> void:
	var box: Panel = cards[i].box
	var c := {}
	var tab: Button = cards[i].tab   # now an invisible whole-card "make this player active" target
	tab.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]: tab.add_theme_stylebox_override(state, empty_box)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: tab.add_theme_color_override(key, CLEAR)
	c.body = picture(box, null, Rect2()); c.body.name = "TempleBody"; c.body.stretch_mode = TextureRect.STRETCH_SCALE
	c.frame = Panel.new(); c.frame.name = "TempleFrame"; c.frame.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(c.frame)
	var full: TextureRect = cards[i].full
	full.stretch_mode = TextureRect.STRETCH_SCALE
	c.plate = plate(box, Rect2(0, 0, 100, 46), 38, PG[i][1])
	c.plate.label.queue_free()
	var title: Label = cards[i].name
	title.reparent(c.plate.root); c.plate.label = title
	style_plate_label(title, 38, PG[i][1])
	c.foot = ColorRect.new(); c.foot.name = "CostumeBar"; c.foot.color = Color(INK, 0.85); c.foot.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(c.foot)
	c.foot2 = ColorRect.new(); c.foot2.name = "ControlBar"; c.foot2.color = Color(INK, 0.95); c.foot2.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(c.foot2)
	var order := [tab, c.body, c.frame, full, c.plate.root, c.foot, c.foot2]
	for k in order.size(): box.move_child(order[k], k)
	box.get_node("CharacterMotif").hide()
	# existing controls, restyled
	var costume: OptionButton = rows[i].costume
	costume.flat = true; costume.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]: costume.add_theme_stylebox_override(state, empty_box)
	costume.add_theme_stylebox_override("focus", sb(CLEAR, Color.WHITE, 1, 4))
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
		costume.add_theme_color_override(key, Color("eadfc2"))
	costume.add_theme_font_override("font", f_pal); costume.add_theme_font_size_override("font_size", 13)
	costume.add_theme_icon_override("arrow", no_arrow); costume.add_theme_constant_override("arrow_margin", 0)
	for n in ["CostumePrevious", "CostumeNext"]:
		var arrow: Button = box.get_node(n)
		pill(arrow, Color("16263f"), GOLD_MID, Color.WHITE, 16, 4)
		arrow.add_theme_font_override("font", ThemeDB.fallback_font)
	rows[i].kind.hide(); rows[i].team.hide()
	pill(rows[i].difficulty, Color(INK, 0.8), CYAN, Color("cfeaf2"), 12)
	pill(rows[i].device, Color(INK, 0.8), CYAN, Color("cfeaf2"), 12)
	c.kind = Button.new(); c.kind.name = "KindChip"; box.add_child(c.kind)
	pill(c.kind, Color(INK, 0.8), GOLD_MID, Color.WHITE, 12)
	c.kind.tooltip_text = "Switch between Human and CPU"
	c.kind.pressed.connect(func(): rows[i].kind.select(1 if rows[i].kind.selected == 0 else 0); active_slot = i; _refresh())
	c.team = Button.new(); c.team.name = "TeamChip"; box.add_child(c.team)
	pill(c.team, Color(INK, 0.8), GOLD_MID, Color.WHITE, 12)
	c.team.pressed.connect(func(): rows[i].team.select(1 - rows[i].team.selected); _refresh())
	c.tag = art(box, "tag_p%d" % (i + 1), Rect2(2, 19, 110, 60), "PlayerTag")
	c.remove = null
	if i > 1:
		c.remove = Button.new(); c.remove.name = "RemovePlayer"; c.remove.text = "✕"; box.add_child(c.remove)
		pill(c.remove, Color(INK, 0.8), GOLD_MID, Color.WHITE, 12, 12)
		c.remove.add_theme_font_override("font", ThemeDB.fallback_font)
		c.remove.tooltip_text = "Remove player"
		c.remove.pressed.connect(_remove_player.bind(i))
	t_cards.append(c)

func _add_player() -> void:
	if settings.visible or is_instance_valid(help_page): return
	for i in 4:
		if rows[i].kind.selected == 2:
			rows[i].kind.select(1); active_slot = i; preview_id = ""; _refresh(); return

func _remove_player(i: int) -> void:
	rows[i].kind.select(2)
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
	super.focus_portrait(i, keyboard)
	if not temple_built: return
	var id: String = ORDER[i]
	preview_id = "" if Unlocks.is_locked(id) else id
	_apply_cards()

func _tile_exit() -> void:
	if preview_id == "": return
	preview_id = ""
	_apply_cards()

func select_fighter(id: String):
	var before: int = confirmations
	preview_id = ""
	super.select_fighter(id)
	if not temple_built: return
	if confirmations == before:
		_update_ready(error_label.text)   # locked fighter: the reason takes the sash's place
		return
	if confirm_tween: confirm_tween.kill()
	for c in t_cards: c.plate.root.modulate.a = 1.0   # a pick made mid-animation must not leave the last card's plate faded out
	var full: TextureRect = cards[active_slot].full
	var root: Control = t_cards[active_slot].plate.root
	var y := full.position.y; var x := root.position.x
	full.modulate.a = 0.0; full.position.y = y - 46.0
	root.modulate.a = 0.0; root.position.x = x - 50.0
	confirm_tween = create_tween().set_parallel(true)
	confirm_tween.tween_property(full, "modulate:a", 1.0, 0.2)
	confirm_tween.tween_property(full, "position:y", y, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	confirm_tween.tween_property(root, "modulate:a", 1.0, 0.18).set_delay(0.08)
	confirm_tween.tween_property(root, "position:x", x, 0.22).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func refresh_motifs():
	for m in motifs: m.hide()   # the old per-fighter motifs are not part of the temple look

func refresh_tiles():
	super.refresh_tiles()
	if not temple_built: return
	for i in ORDER.size():
		var id: String = ORDER[i]; var b: Button = tiles[id]; var hot: bool = hover_index == i
		var s := sb(Color("12294a"), TPC[active_slot] if hot else GOLD_LO, 3, 4, Color(1, 1, 1, 0.95) if hot else CLEAR, 2 if hot else 0, 3.0 if hot else 0.0)
		for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]: b.add_theme_stylebox_override(state, s)
		b.add_theme_stylebox_override("focus", empty_box)
		b.z_index = 1 if hot else 0
		b.get_node("Name").add_theme_color_override("font_color", Color("8d98a8") if Unlocks.is_locked(id) else Color.WHITE)
		var owners := ""
		for j in rows.size():
			if rows[j].kind.selected != 2 and rows[j].character.get_selected_metadata() == id: owners += str(j + 1)
		var coins: HBoxContainer = b.get_node("Coins")
		if coins.get_meta("owners", "") == owners: continue
		coins.set_meta("owners", owners)
		for old in coins.get_children(): coins.remove_child(old); old.queue_free()
		for ch in owners:
			var coin := TextureRect.new(); coin.texture = tex(ART + "coin_p" + ch + ".png")
			coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; coin.stretch_mode = TextureRect.STRETCH_SCALE
			coin.custom_minimum_size = coins.get_meta("coin_size", Vector2(36, 38)); coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			coins.add_child(coin)

func _refresh():
	super._refresh()
	if not temple_built: return
	_apply_cards()
	if not stage_page.visible: _update_ready()

func _apply_cards() -> void:
	var on: Array = []
	for i in 4:
		if rows[i].kind.selected != 2: on.append(i)
	var n := clampi(on.size(), 2, 4)
	var w: float = CARD_W[n]
	var two := n > 2   # three or four players: controls drop to a second footer row so the fighter owns the card
	var total := on.size() * w + maxi(on.size() - 1, 0) * 14.0 + (126.0 if on.size() < 4 else 0.0)
	var x := 40.0 + (1200.0 - total) * 0.5
	var teams: bool = mode.selected == 1
	for i in 4:
		var box: Panel = cards[i].box
		box.visible = i in on
		if not box.visible: continue
		var c: Dictionary = t_cards[i]
		var act: bool = i == active_slot
		box.position = Vector2(x, 292.0 if act else 296.0); box.size = Vector2(w, 352); x += w + 14.0
		box.add_theme_stylebox_override("panel", empty_box)
		box.modulate = Color.WHITE if act else Color(0.82, 0.82, 0.84)
		cards[i].tab.position = Vector2.ZERO; cards[i].tab.size = Vector2(w, 352)
		c.body.position = Vector2(0, 40); c.body.size = Vector2(w, 312)
		c.body.texture = tex(ART + "card_n%d_p%d.png" % [n, i + 1])
		c.frame.position = Vector2(0, 40); c.frame.size = Vector2(w, 312)
		c.frame.add_theme_stylebox_override("panel", sb(CLEAR, GOLD_HI if act else Color("7d6228"), 3, [10, 10, 6, 6], Color(PG[i][0], 0.55) if act else CLEAR, 8 if act else 0))
		# fighter (or the hover preview of another fighter for the active player)
		var picked = rows[i].character.get_selected_metadata()
		if not picked is String: continue   # a harness can leave a slot with no fighter; the inherited check reports it
		var id: String = picked
		var shown := id
		if act and preview_id != "" and preview_id != id: shown = preview_id
		var costume: String = rows[i].costume.get_selected_metadata() if shown == id else costume_memory[i].get(shown, Config.default_costume(shown))
		var t := crop(figure_texture(shown, costume))
		var full: TextureRect = cards[i].full
		full.texture = t
		full.self_modulate.a = 1.0 if shown == id else 0.7
		var floor_y := 242.0 if two else 272.0
		var max_h := (240.0 if two else 268.0) - (36.0 if ORDER.size() > TWO_ROW_MAX else 0.0)
		var max_w := w * (0.96 if two else 0.88)
		var centre := w * (0.5 if two else 0.58)
		if t != null:
			var ts := t.get_size()
			var k := minf(max_h / ts.y, max_w / ts.x)
			full.size = ts * k
			full.position = Vector2(centre - full.size.x * 0.5, floor_y - full.size.y)
		place_plate(c.plate, Rect2(-3, 239.0 if two else 270.0, w + 6, 46))
		c.plate.label.text = display_name(shown)
		fit_plate_label(c.plate.label, {2: 36, 3: 32, 4: 28}[n])
		c.plate.label.self_modulate.a = 1.0 if shown == id else 0.6
		# costume row
		var cy := 288.0 if two else 319.0
		c.foot.position = Vector2(0, cy); c.foot.size = Vector2(w, 33)
		box.get_node("CostumePrevious").position = Vector2(1, cy); box.get_node("CostumePrevious").size = Vector2(39, 33)
		box.get_node("CostumeNext").position = Vector2(w - 40, cy); box.get_node("CostumeNext").size = Vector2(39, 33)
		rows[i].costume.position = Vector2(40, cy); rows[i].costume.size = Vector2(w - 80, 33)
		# human/cpu, device or difficulty, team
		var human: bool = rows[i].kind.selected == 0
		c.kind.text = "HUMAN" if human else "CPU"
		c.team.text = "TEAM " + "AB"[rows[i].team.selected]
		c.team.visible = teams
		rows[i].kind.hide(); rows[i].team.hide()
		rows[i].device.visible = human; rows[i].difficulty.visible = not human
		c.foot2.visible = two
		if two:
			c.foot2.position = Vector2(0, 321); c.foot2.size = Vector2(w, 31)
			# Buttons refuse to be narrower than their text, so the row is measured, not assumed.
			var kind_w := maxf(58.0, c.kind.get_combined_minimum_size().x); var team_w := maxf(64.0, c.team.get_combined_minimum_size().x)
			var sel_w := minf(98.0, w - 16.0 - kind_w - 6.0 - ((6.0 + team_w) if teams else 0.0))
			var row_w := kind_w + 6 + sel_w + ((6 + team_w) if teams else 0.0)
			var rx := (w - row_w) * 0.5
			c.kind.position = Vector2(rx, 321); c.kind.size = Vector2(kind_w, 31)
			for sel in [rows[i].device, rows[i].difficulty]:
				sel.position = Vector2(rx + kind_w + 6, 321); sel.size = Vector2(sel_w, 31)
			c.team.position = Vector2(rx + kind_w + 6 + sel_w + 6, 321); c.team.size = Vector2(team_w, 31)
		else:
			c.kind.position = Vector2(8, 82); c.kind.size = Vector2(74, 25)
			for sel in [rows[i].device, rows[i].difficulty]:
				sel.position = Vector2(8, 113); sel.size = Vector2(104, 25)
			c.team.position = Vector2(8, 144); c.team.size = Vector2(74, 25)
		if c.remove: c.remove.position = Vector2(w - 32, 48); c.remove.size = Vector2(24, 24)
	add_button.visible = on.size() < 4 and not stage_page.visible
	add_button.position = Vector2(x, 336)

func _update_ready(message := "") -> void:
	# The gold sash is only there when the lineup can start; otherwise the reason sits in its place.
	var error: String = message if message != "" else _lineup_error()
	error_label.text = error
	var ok := error.is_empty()
	go.disabled = not ok
	go.mouse_filter = Control.MOUSE_FILTER_STOP if ok else Control.MOUSE_FILTER_IGNORE
	if ok and not ready_valid:
		if go_tween: go_tween.kill()
		go.modulate.a = 0.65; go.position.x = 560.0
		go_tween = create_tween().set_parallel(true)
		go_tween.tween_property(go, "modulate:a", 1.0, 0.18)

	elif not ok:
		if go_tween: go_tween.kill()
		go.modulate.a = 0.0; go.position.x = 560.0
	ready_valid = ok

# ---------- stage page ----------
func _build_stage_page() -> void:
	for child in stage_page.get_children():
		if child is Label or child is TextureRect: child.hide()
	var temple := art(stage_page, "temple_stage", Rect2(0, 0, 1280, 720), "TempleBackdrop")
	stage_page.move_child(temple, 0)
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
	back.text = "◄ BACK"; back.position = Vector2(40, 18); back.size = Vector2(104, 30)
	pill(back, Color("5c2a30"), Color("b9756c"), Color("f6dcd2"), 14, 15)
	art(stage_page, "hints_stage", Rect2(40, 668, 251, 36), "KeyHints")
	var fight: Button = stage_page.get_node("StageGo")
	fight.position = Vector2(560, 658); fight.size = Vector2(720, 54)
	skin(fight, "sash_go")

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
		var title := Label.new(); title.text = display_name(id); title.position = Vector2(tx, (h * 0.5 - 37.0) if big else (h * 0.5 - 30.0)); title.size = Vector2(440 - tx - 10, 34)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_child(title)
		style_plate_label(title, 28 if big else 24, PG[i][1]); fit_plate_label(title, 28 if big else 24)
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
