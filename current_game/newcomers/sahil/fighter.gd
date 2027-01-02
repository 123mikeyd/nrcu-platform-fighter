extends "res://newcomers/kit_fighter.gd"
# Sahil, the artist of the Multiverse collection. Each special redraws his whole body in one of his
# art styles for a few seconds, and his F attacks change with it. One style at a time.
const LOOKS = preload("res://newcomers/sahil/looks.gd")
const MATH = preload("res://scripts/combat_math.gd")
const STROKE = preload("res://newcomers/sahil/stroke.gd")
const STYLE_TIME := 4.5        # seconds a style lasts, counted from the moment he changes
const HIT_COST := 1.0          # seconds of style a hit knocks off
const LOCK_TIME := 3.0         # seconds a style stays crossed out after it ends, however it ended
const SKETCH := 0.5            # a crossed-out style's special only sketches the move: this share of its damage and push
const LIGHT_HIT := 9.0         # mecha plating shrugs off one hit weaker than this (every jab in the roster)
const SMALL := 0.42            # chibi body size
const BIG_HEAD := 3.2
const VIOLET := Color("bf79ff")
var tint := VIOLET      # his palette's accent; replaces VIOLET everywhere he draws
const INK := Color(0.03, 0.03, 0.05)
const PAPER := Color(0.97, 0.95, 0.90)
# speed on foot, damage of F attacks, how far hits send him
const STYLE := {
	"": {"name": "", "color": VIOLET, "speed": 1.0, "power": 1.0, "launch": 1.0},
	"ink": {"name": "INK", "color": Color(0.05, 0.05, 0.07), "speed": 1.0, "power": 1.0, "launch": 1.15},
	"samurai": {"name": "SAMURAI", "color": Color("ffbe3d"), "speed": 0.9, "power": 1.0, "launch": 1.0},
	"mecha": {"name": "MECHA", "color": Color("6fe8ff"), "speed": 0.72, "power": 1.3, "launch": 0.9},
	"chibi": {"name": "CHIBI", "color": Color("ff8fd0"), "speed": 1.22, "power": 1.0, "launch": 1.25}}
const SPARK := {"": Color("a96bff"), "ink": Color(0.03, 0.03, 0.04), "samurai": Color("ffc24a"), "mecha": Color("ff9a3d"), "chibi": Color("ff8fd0")}
# special -> [style it turns him into, the instant the change is locked in]
const CHANGE := {"Ink Stroke": ["ink", 0.12], "Samurai Draw": ["samurai", 0.10], "Mecha Boost": ["mecha", 0.08], "Chibi Pop": ["chibi", 0.08]}

var form := ""
var form_left := 0.0
var plating := false           # mecha: one light hit still to shrug off
var sword_out := false         # samurai: drawn (in hand) or still in the scabbard
var size := 1.0                # 1 himself, SMALL as a chibi
var worn := ""                 # the look on screen; differs from `form` only while the taunt flips through them
var locks := {}                # style -> seconds until he can turn into it again
var sketching := false         # this special is the weak pencil sketch of a crossed-out style
var boost_air := false         # he rose on Mecha Boost and has not landed since: the armour's heavy fall waits
var lock_row: Node3D
var lock_chips := {}           # style -> {node, bar, strike}
var lock_flash := 0.0
var lock_flash_style := ""
var looks
var visor: MeshInstance3D
var tag: Node3D
var tag_name: Label3D
var tag_bar: MeshInstance3D
var tag_plate: MeshInstance3D
var tag_pip: MeshInstance3D
var marks: Array = []          # ink strokes left hanging in the air: {at, way, age, struck, nodes}
var strokes: Array = []        # ink drawn for show: {node, age, life, width}
var passing: Array = []        # bodies the draw cut is passing through
var air_draw_spent := false
var draw_from_floor := false
var origin_at := Vector3.ZERO
var base_slots := {}
var base_body := {}
var _head := -1
var _brush: ArrayMesh   # per fighter, not static: a mesh held by a static var is still alive at exit and fails the release gate's leak check

func _setup_poses() -> void:
	base_slots = kit.slots.duplicate()
	base_body = kit.body.duplicate()
	poses = preload("res://newcomers/sahil/poses.gd").new()
	poses.setup(self)
	_head = skeleton.find_bone(H + "Head")
	visor = MeshInstance3D.new()
	# Match the lens curvature; a straight strip floats at the temples.
	var edge := ImmediateMesh.new()
	edge.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for point in [Vector2(-.076,.129),Vector2(-.058,.148),Vector2(-.032,.16),Vector2(0,.163),Vector2(.032,.16),Vector2(.058,.148),Vector2(.076,.129)]:
		var width := .007 if absf(point.x) < .07 else .002
		for y in [-width, width]: edge.surface_add_vertex(Vector3(point.x, 1.661 + y, point.y))
	edge.surface_end()
	visor.mesh = edge
	tint = LOOKS.PALETTES.of(costume_id).accent
	visor.material_override = FX.material(tint, false)
	visor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skeleton.add_child(visor)
	looks = LOOKS.new()
	looks.setup(self)
	_build_tag()
	_build_locks()
	set_form("", false)

# ---------------- the style and its rules ----------------
func set_form(next: String, announce := true) -> void:
	var was := form
	if was != "" and was != next: locks[was] = LOCK_TIME      # the style he leaves is crossed out for a while
	form = next
	form_left = STYLE_TIME if next != "" else 0.0
	plating = next == "mecha"
	sword_out = false
	accent = style_color(next)
	accent2 = accent.lightened(0.5)
	kit.slots = base_slots.duplicate()
	if next != "": kit.slots.merge(kit.forms[next].slots, true)
	kit.body = kit.forms.chibi.body if next == "chibi" else base_body
	_fit_body(next == "chibi")
	if looks: looks.show(next)
	worn = next
	_show_tag()
	if announce and was != next: _announce(next if next != "" else was, next == "")

func _fit_body(small: bool) -> void:
	var pill := _body_capsule(self)
	if pill == null: return
	var cap := pill.shape as CapsuleShape3D
	var want := Vector2(0.3, 1.0) if small else BODY_PILL_DEFAULT
	if is_equal_approx(cap.radius, want.x): return
	cap.radius = want.x; cap.height = want.y
	pill.position.y = want.y * 0.5

func _announce(style: String, leaving: bool) -> void:
	var mid := global_position + Vector3(0, 0.9 * size + 0.1, 0.3)
	var c: Color = style_color(style)
	var k := 0.6 if leaving else 1.0
	match style:
		"ink":          # pen strokes flung outward
			for i in 6:
				var way := Vector3(cos(i * TAU / 6.0 + 0.4), sin(i * TAU / 6.0 + 0.4), 0)
				_draw(mid + way * 0.45, mid + way * (0.45 + 0.55 * k), 0.09, 0.3)
		"samurai":      # two crossed cuts
			for s in [-1.0, 1.0]:
				fx.streak(mid + Vector3(-1.0, 0.75 * s, 0) * k, mid + Vector3(1.0, -0.75 * s, 0) * k, 0.07, 0.3, c)
				fx.streak(mid + Vector3(-0.8, 0.6 * s, 0) * k, mid + Vector3(0.8, -0.6 * s, 0) * k, 0.02, 0.36, Color.WHITE)
		"mecha":        # plates locking on, row by row
			for i in 5:
				var y := -0.75 + 0.38 * i
				fx.streak(mid + Vector3(-0.55 * k, y, 0), mid + Vector3(0.55 * k, y, 0), 0.11, 0.2 + 0.05 * i, c)
			fx.ring(global_position + Vector3.UP * 0.06, 0.2, 0.9 * k, 0.26, Color(1.0, 0.7, 0.3), true)
		"chibi":        # pop
			fx.ring(mid, 0.2, 0.9 * k, 0.24, c)
			for i in 5:
				var way := Vector3(cos(i * TAU / 5.0 + 1.57), sin(i * TAU / 5.0 + 1.57), 0)
				fx.streak(mid + way * 0.7 * k, mid + way * 1.05 * k, 0.09, 0.28, Color.WHITE)
	SOUND.play(self, "quark_spark", -16 if leaving else -10)

func _kit_reset() -> void:
	if looks == null: return
	set_form("", false)
	locks.clear()
	sketching = false
	boost_air = false
	size = 1.0
	air_draw_spent = false
	_stop_passing(true)
	for m in marks:
		for n in m.nodes: n.queue_free()
	marks.clear()
	for s in strokes: s.node.queue_free()
	strokes.clear()

func _exit_tree() -> void:
	for m in marks:
		for n in m.nodes:
			if is_instance_valid(n): n.queue_free()
	for s in strokes:
		if is_instance_valid(s.node): s.node.queue_free()
	super()

func _kit_tick(dt: float) -> void:
	if is_grounded(): air_draw_spent = false
	if boost_air and is_grounded() and velocity.y <= 0.0 and move_name != "Mecha Boost": boost_air = false
	if form != "":
		form_left = maxf(0.0, form_left - dt)
		# A move that is already under way finishes in the style; then he is himself again.
		if form_left <= 0.0 and move_name == "": set_form("")
	# The taunt flips through all four universes. It is a look only: his attacks and timer do not change.
	var look := form
	if accepted_taunt and accepted_taunt.active and accepted_taunt.posed:
		var page := int(floor((accepted_taunt.elapsed - 0.45) / 0.4))
		if accepted_taunt.elapsed >= 0.45 and page < 4: look = ["ink", "samurai", "mecha", "chibi"][page]
	if look != worn:
		worn = look
		looks.show(look)
		if look != form or form == "": fx.ring(global_position + Vector3(0, 0.9, 0.3), 0.3, 0.9, 0.2, style_color(look) if look != "ink" else tint)
	size = move_toward(size, SMALL if worn == "chibi" else 1.0, dt * 8.0)
	if move_name != "Samurai Draw": _stop_passing(false)
	var d := normal()
	if form == "samurai" and sword_out and d.get("blade", false) and move_clock >= float(d.hits[0][0]) - 0.06 and move_clock <= float(d.hits[-1][1]) + 0.03:
		fx.ribbon_point(_flat(bone_at("RightHand")) + Vector3(0, 0, 0.3), _flat(looks.tip()) + Vector3(0, 0, 0.3), accent, 0.13)
	_tick_marks(dt)
	_tick_strokes(dt)
	_tick_tag()
	looks.tick(dt)

# The timer has run out but an attack kept the style alive: drop it before the next one starts.
func basic_attack(aim: Vector2, air: bool) -> void:
	if form != "" and form_left <= 0.0 and move_name == "": set_form("")
	super(aim, air)

func start_special(aim: Vector2) -> void:
	if form != "" and form_left <= 0.0 and move_name == "": set_form("")
	super(aim)

func _end_move() -> void:
	super()
	sketching = false
	if form != "samurai": sword_out = false

func cancel_for_ledge() -> void:      # hanging from a ledge he is himself, full size at once
	super()
	if form != "": set_form("")
	boost_air = false
	size = 1.0
	model.scale = Vector3.ONE
	skeleton.set_bone_pose_scale(_head, Vector3.ONE)
	# The ledge grab cross-fades from the pose he was in. Give it that pose at full size, or the
	# chibi's scale is blended back in and he hangs small, below the lip.
	if ledge_grab and ledge_grab.get("fade_model") != null:
		var was: Transform3D = ledge_grab.fade_model
		ledge_grab.fade_model = Transform3D(was.basis.orthonormalized(), was.origin)

func ground_speed_multiplier() -> float:
	return super() * float(STYLE[form].speed)

func _on_move_started() -> void:
	if not normal().is_empty():
		move_power = float(STYLE[form].power)
		if move_name == "BOING" and is_grounded(): velocity.y = 6.5

func _on_struck(_target: Node, _damage: float) -> void:
	if move_name == "BELLY FLOP": velocity.y = 9.0        # he bounces off whoever he lands on

func receive_hit(hit_damage: float, direction: Vector3, base_knockback: float) -> void:
	if form == "mecha" and plating and hit_damage > 0.0 and hit_damage < LIGHT_HIT and controls_enabled and stocks > 0 and not is_revival_protected() and not is_ledge_intangible():
		# The plating takes it: the damage counts, but he does not flinch and his move carries on.
		hit_source = null
		collateral_hit = false
		plating = false
		damage_percent = MATH.apply_damage(damage_percent, hit_damage)
		var at := global_position + Vector3(0, 1.1, 0.35)
		fx.ring(at, 0.25, 0.8, 0.22, accent)
		fx.burst(at, 9, 0.7, 0.22, Color(1.0, 0.75, 0.35), Vector3(-direction.x, 0.4, 0), 2.2)
		SOUND.play(self, "quark_spark", -8)
		_show_tag()
		state_changed.emit()
		return
	var before := damage_percent
	super(hit_damage, direction, base_knockback * float(STYLE[form].launch))
	if damage_percent > before and form != "":
		form_left = maxf(0.0, form_left - HIT_COST)
		if form_left <= 0.0: set_form("")

func _physics_process(dt: float) -> void:
	super(dt)
	for style in locks.keys():
		locks[style] = float(locks[style]) - dt
		if locks[style] <= 0.0: locks.erase(style)
	lock_flash = maxf(0.0, lock_flash - dt)
	_tick_locks()
	# Mecha is heavy: it drops like armour. Not after a Mecha Boost, until he has landed: the recovery keeps its full float.
	if form == "mecha" and not boost_air and not is_grounded() and velocity.y < 0.0 and hitstun <= 0.0 and move_name != "Mecha Boost" and counter_hitstop <= 0.0 and not (ledge_grab and ledge_grab.active()):
		move_and_collide(Vector3(0, velocity.y * 0.5 * dt, 0))
	fit_look()

func fit_look() -> void:
	if _head < 0: return
	if size < 0.999:
		skeleton.set_bone_pose_scale(_head, Vector3.ONE * lerpf(1.0, BIG_HEAD, (1.0 - size) / (1.0 - SMALL)))
		skeleton.force_update_all_bone_transforms()
	visor.transform = skeleton.get_bone_global_pose(_head) * (poses.rest.Head as Transform3D).affine_inverse()
	if looks: looks.fit()

static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, p.y, 0.0)

# ---------------- the readout over his head ----------------
func _tag_quad(w: float, h: float, color: Color, order: int, parent: Node3D = null) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(w, h)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true; m.albedo_color = color; m.render_priority = order
	var node := MeshInstance3D.new(); node.mesh = q; node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else tag).add_child(node)
	return node

# One chip per style, shown while that style is crossed out: its name struck through in red and a red bar that
# drains over the lock. They stack over his head, above the style plate when one is up.
func _build_locks() -> void:
	lock_row = Node3D.new(); lock_row.name = "StyleLocks"; add_child(lock_row)
	for style in ["ink", "samurai", "mecha", "chibi"]:
		var chip := Node3D.new(); chip.visible = false; lock_row.add_child(chip)
		_tag_quad(1.00, 0.31, Color(1.0, 0.22, 0.22, 0.95), 5, chip)                                   # red rim
		var plate := _tag_quad(0.95, 0.26, Color(0.05, 0.03, 0.07, 0.95), 6, chip); plate.position.z = 0.001
		var label := Label3D.new()
		label.text = STYLE[style].name
		label.pixel_size = 0.0044; label.font_size = 44; label.outline_size = 10
		label.no_depth_test = true; label.render_priority = 8; label.outline_render_priority = 7
		label.modulate = (PAPER if style == "ink" else STYLE[style].color as Color).lerp(Color(0.6, 0.6, 0.65), 0.3)
		label.position = Vector3(0, 0.035, 0.003)
		chip.add_child(label)
		var strike := _tag_quad(0.86, 0.045, Color(1.0, 0.22, 0.22), 9, chip); strike.position = Vector3(0, 0.035, 0.004); strike.rotation.z = -0.07
		var bar := _tag_quad(0.86, 0.04, Color(1.0, 0.22, 0.22), 9, chip); bar.position = Vector3(0, -0.085, 0.004)
		lock_chips[style] = {"node": chip, "bar": bar, "strike": strike}

func _tick_locks() -> void:
	if lock_row == null: return
	var grown := lerpf(BIG_HEAD, 1.0, (size - SMALL) / (1.0 - SMALL)) * size
	var base: float = bone_at("Head").y - global_position.y + 0.22 * grown + 0.42
	lock_row.position = Vector3(0, base + (0.41 if form != "" else 0.0), 0.6)
	var row := 0
	for style in lock_chips:
		var chip: Dictionary = lock_chips[style]
		var left := float(locks.get(style, 0.0))
		chip.node.visible = left > 0.0
		if left <= 0.0: continue
		var share := clampf(left / LOCK_TIME, 0.0, 1.0)
		chip.bar.scale.x = maxf(share, 0.001)
		chip.bar.position.x = -0.43 * (1.0 - share)
		var hot: bool = lock_flash > 0.0 and lock_flash_style == style
		chip.node.position = Vector3(0, 0.34 * row, 0)
		chip.node.scale = Vector3.ONE * (1.0 + 0.7 * lock_flash if hot else 1.0)
		(chip.strike.material_override as StandardMaterial3D).albedo_color = Color.WHITE if hot and fmod(lock_flash, 0.12) > 0.06 else Color(1.0, 0.22, 0.22)
		row += 1

# He pressed the special of a crossed-out style: its chip jumps and a red cross is struck over him.
func _refuse(style: String) -> void:
	lock_flash = 0.4
	lock_flash_style = style
	var mid := global_position + Vector3(0, 0.95 * size + 0.1, 0.42)
	for s in [-1.0, 1.0]: fx.streak(mid + Vector3(-0.3, 0.3 * s, 0), mid + Vector3(0.3, -0.3 * s, 0), 0.045, 0.3, Color(1.0, 0.22, 0.22))
	SOUND.play(self, "swing_light", -14)

func _build_tag() -> void:
	tag = Node3D.new(); tag.name = "StyleTag"; add_child(tag)
	tag_plate = _tag_quad(1.0, 0.44, Color(0.04, 0.03, 0.08, 0.82), 1)
	var slot := _tag_quad(0.84, 0.09, Color(0, 0, 0, 0.75), 2); slot.position = Vector3(0, -0.12, 0.001)
	tag_bar = _tag_quad(0.80, 0.055, Color.WHITE, 3); tag_bar.position = Vector3(0, -0.12, 0.002)
	tag_pip = _tag_quad(0.09, 0.09, Color.WHITE, 3); tag_pip.position = Vector3(0.41, 0.08, 0.002); tag_pip.rotation.z = PI * 0.25
	tag_name = Label3D.new()
	tag_name.pixel_size = 0.0052; tag_name.font_size = 44; tag_name.outline_size = 10
	tag_name.no_depth_test = true; tag_name.render_priority = 4; tag_name.outline_render_priority = 3
	tag_name.position = Vector3(0, 0.07, 0.003)
	tag.add_child(tag_name)
	tag.visible = false

func _show_tag() -> void:
	if tag == null: return
	tag.visible = form != ""
	if form == "": return
	var c: Color = style_color(form)
	var paper := form == "ink"
	tag_name.text = STYLE[form].name
	tag_name.modulate = INK if paper else c
	tag_name.outline_modulate = PAPER if paper else Color.BLACK
	(tag_plate.material_override as StandardMaterial3D).albedo_color = Color(PAPER, 0.92) if paper else Color(0.04, 0.03, 0.08, 0.82)
	(tag_bar.material_override as StandardMaterial3D).albedo_color = INK if paper else c
	(tag_pip.material_override as StandardMaterial3D).albedo_color = c
	tag_pip.visible = form == "mecha" and plating

func _tick_tag() -> void:
	if not tag.visible: return
	var grown := lerpf(BIG_HEAD, 1.0, (size - SMALL) / (1.0 - SMALL)) * size
	tag.position = Vector3(0, bone_at("Head").y - global_position.y + 0.22 * grown + 0.42, 0.6)
	var left := clampf(form_left / STYLE_TIME, 0.0, 1.0)
	tag_bar.scale.x = maxf(left, 0.001)
	tag_bar.position.x = -0.40 * (1.0 - left)
	# The last second blinks.
	tag_bar.visible = form_left > 1.0 or fmod(frame_clock, 0.2) < 0.12
	tag_pip.visible = form == "mecha" and plating

# ---------------- ink ----------------
func brush() -> ArrayMesh:
	if _brush: return _brush
	_brush = ArrayMesh.new()
	for pass_id in 2:      # paper underneath so black reads on a dark stage, then the ink
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var grow := 1.45 if pass_id == 0 else 1.0
		for i in 15:
			var u := i / 14.0
			var half := 0.5 * pow(sin(PI * clampf(u * 0.96 + 0.02, 0.0, 1.0)), 0.55) * (0.75 + 0.25 * sin(u * 23.0)) * grow
			var bow := 0.22 * sin(PI * u)
			st.add_vertex(Vector3(u - 0.5, bow + half, 0.01 * pass_id))
			st.add_vertex(Vector3(u - 0.5, bow - half, 0.01 * pass_id))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = PAPER if pass_id == 0 else INK
		_brush.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, st.commit_to_arrays())
		_brush.surface_set_material(pass_id, m)
	return _brush

func _stroke_node(from: Vector3, to: Vector3, width: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = brush()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(node)
	var along := to - from
	node.global_transform = Transform3D(Basis(Vector3.BACK, atan2(along.y, along.x)) * Basis.from_scale(Vector3(maxf(along.length(), 0.05), width, 1.0)), (from + to) * 0.5 + Vector3(0, 0, 0.36))
	return node

# A brush stroke drawn in the air, for show only.
func _draw(from: Vector3, to: Vector3, width: float, life: float) -> void:
	strokes.append({"node": _stroke_node(from, to, width), "age": 0.0, "life": life, "width": width})

func _tick_strokes(dt: float) -> void:
	for i in range(strokes.size() - 1, -1, -1):
		var s: Dictionary = strokes[i]
		s.age += dt
		if s.age >= s.life:
			s.node.queue_free(); strokes.remove_at(i)
		else: s.node.scale.y = s.width * (1.0 - pow(s.age / s.life, 3.0))

# In ink, every F strike leaves its stroke hanging where it was drawn. It hits once, then it is spent.
func _leave_mark(at: Vector3, way: float) -> void:
	var v: Dictionary = kit.mark
	while marks.size() >= int(v.most): _spend_mark(0, false)
	var a := at + Vector3(-0.42 * way, -0.16, 0); var b := at + Vector3(0.42 * way, 0.16, 0)
	marks.append({"at": at, "way": way, "age": 0.0, "struck": [], "nodes": [_stroke_node(a, b, 0.24), _stroke_node(at + Vector3(0.1 * way, -0.2, 0), at + Vector3(0.1 * way, -0.52, 0), 0.05)]})

func _spend_mark(i: int, splash: bool) -> void:
	var m: Dictionary = marks[i]
	for n in m.nodes: n.queue_free()
	if splash: _splat(m.at)
	marks.remove_at(i)

func _splat(at: Vector3) -> void:
	for i in 7:
		var way := Vector3(cos(i * 0.9 + 0.3), sin(i * 0.9 + 0.3), 0)
		_draw(at + way * 0.10, at + way * (0.38 + 0.16 * (i % 3)), 0.06 + 0.03 * (i % 2), 0.28)

func _tick_marks(dt: float) -> void:
	var v: Dictionary = kit.mark
	for i in range(marks.size() - 1, -1, -1):
		var m: Dictionary = marks[i]
		m.age += dt
		if m.age >= float(v.life):
			_spend_mark(i, false); continue
		for n in m.nodes: n.scale.y *= 1.0 - 0.35 * dt * smoothstep(float(v.life) - 0.5, float(v.life), m.age) * 6.0
		if m.age < float(v.wait) or hitstun > 0.0: continue
		var mine := struck; var was_connected := move_connected
		struck = m.struck
		var landed := hit_capsule(m.at - Vector3(0.3, 0, 0), m.at + Vector3(0.3, 0, 0), float(v.radius), float(v.damage), float(v.push), float(v.lift), m.way, true)
		struck = mine; move_connected = was_connected
		if landed > 0: _spend_mark(i, true)

# ---------------- what each strike draws ----------------
func _strike_point(d: Dictionary) -> Vector3:
	if move_name == "HORIZON": return global_position + Vector3(move_heading * 1.04, .42, 0)
	if move_name == "QUAKE": return global_position + Vector3(0, .3, 0)
	if d.get("blade", false) and form == "samurai": return _flat(bone_at("RightHand").lerp(looks.tip(), 0.75))
	return super(d)

func _strike(d: Dictionary, hit: Array) -> void:
	if d.get("blade", false) and form == "samurai":
		var way := move_heading
		hit_capsule(_flat(bone_at("RightHand")), _flat(looks.tip()), float(d.radius), float(hit[2]) * move_power, float(hit[3]), float(hit[4]), way, d.get("around", false))
		return
	super(d, hit)

func _show_strike(d: Dictionary, at: Vector3) -> void:
	var p := at + Vector3(0, 0, .31)
	var r := float(d.radius)
	var way := -move_heading if d.get("back", false) else move_heading
	var hand := _flat(bone_at(str(d.limb))) + Vector3(0, 0, .31)
	match form:
		"ink":
			var slant := -0.25 if move_name in ["HIGHLIGHT", "ZENITH"] else 0.12
			if move_name == "HORIZON": _draw(global_position + Vector3(way * 0.3, 0.09, 0), global_position + Vector3(way * 1.5, 0.09, 0), 0.12, 0.3)
			elif move_name in ["HIGHLIGHT", "ZENITH"]: _draw(at + Vector3(-0.05 * way, -0.6, 0), at + Vector3(0.05 * way, 0.45, 0), 0.2, 0.26)
			else: _draw(at - Vector3(way * r, slant, 0), at + Vector3(way * r, slant, 0), 0.22, 0.24)
			if move_beat == d.hits.size() - 1: _leave_mark(at + Vector3(0, 0.1 if move_name == "HORIZON" else 0.0, 0), way)      # one stroke per attack
			return
		"samurai":
			return      # the blade's own ribbon is the drawing
		"chibi":
			fx.ring(p, 0.08, r * 0.9, 0.16, accent)
			if is_grounded(): fx.dust(global_position, 0.0, 4)
			return
	if move_name == "PISTON":
		var elbow := _flat(bone_at("RightForeArm")) + Vector3(0, 0, .31)
		fx.streak(elbow - Vector3(way * 0.75, 0, 0), elbow, .16, .16, Color(1.0, 0.7, 0.3))
		fx.streak(elbow - Vector3(way * 0.5, 0, 0), elbow, .07, .2, accent)
		fx.ring(p, r * 0.3, r * 0.9, .16, accent)
		return
	if move_name == "QUAKE":
		fx.ring(global_position + Vector3.UP * .06, .3, 1.5, .3, accent, true)
		fx.ring(global_position + Vector3.UP * .06, .2, 1.0, .22, Color(1.0, 0.7, 0.3), true)
		fx.dust(global_position + Vector3(0.5, 0, 0), 1.0, 5); fx.dust(global_position - Vector3(0.5, 0, 0), -1.0, 5)
		return
	# Himself: pencil construction lines, a different drawing for each move.
	match move_name:
		"SIGHT":        # a plumb line at arm's length
			fx.streak(p + Vector3(0, -0.34, 0), p + Vector3(0, 0.34, 0), .022, .16, accent)
			fx.streak(p + Vector3(-0.1, 0, 0), p + Vector3(0.1, 0, 0), .022, .16, accent)
		"FRAME":        # the viewfinder rectangle closing on the subject
			var w := 0.46; var h := 0.34
			for s in [-1.0, 1.0]:
				fx.streak(p + Vector3(-w, h * s, 0), p + Vector3(w, h * s, 0), .03, .24, accent)
				fx.streak(p + Vector3(w * s, -h, 0), p + Vector3(w * s, h, 0), .03, .24, accent)
		"CROSS OUT":    # two strokes through a bad drawing
			var rise := -0.8 if move_beat == 0 else 0.8
			fx.streak(p + Vector3(-r * way, -r * rise, 0), p + Vector3(r * way, r * rise, 0), .06, .34, accent)
		"HIGHLIGHT":    # one upstroke and the glint at its top
			fx.streak(Vector3(p.x, global_position.y + .7, p.z), p + Vector3(0, .25, 0), .05, .2, accent)
			fx.streak(p + Vector3(-.16, .25, 0), p + Vector3(.16, .25, 0), .03, .2, accent2)
		"HORIZON":      # the horizon line, ruled along the floor
			var low := global_position + Vector3(0, .065, .3)
			fx.streak(hand, low + Vector3(way * 1.04, 0, 0), .03, .15, accent)
			fx.streak(low + Vector3(way * 0.2, 0, 0), low + Vector3(way * 1.5, 0, 0), .06, .2, accent)
		"SMUDGE":       # dragged along behind his shoulder
			fx.streak(p - Vector3(way * 1.1, 0.05, 0), p, .2, .22, Color(accent, 0.45))
			fx.dust(global_position, -way, 4)
		"SPREAD":       # a double-page spread, opened flat
			for s in [-1.0, 1.0]: fx.streak(p + Vector3(s * 0.25, 0, 0), p + Vector3(s * r, 0.12, 0), .04, .18, accent)
		"VANISHING POINT":      # perspective lines meeting where he strikes
			for k in [-0.5, 0.0, 0.5]: fx.streak(p - Vector3(way * 0.75, k, 0), p, .024, .2, accent)
		"BLIND SPOT":
			fx.streak(hand, p, .05, .18, accent)
		"ZENITH":
			fx.streak(p + Vector3(-.3, -.1, 0), p + Vector3(0, .22, 0), .035, .18, accent)
			fx.streak(p + Vector3(.3, -.1, 0), p + Vector3(0, .22, 0), .035, .18, accent)
		"DROP SHADOW":  # the shadow he is about to land on
			fx.ring(Vector3(p.x, maxf(global_position.y - 0.02, 0.0) + .06, p.z), .15, r, .22, Color(accent.darkened(0.5), 0.9), true)
		_:
			fx.ring(p, r * .3, r * .8, .16, accent)

# The mark a landed hit leaves. Each style has its own.
func _mark_hit(at: Vector3) -> void:
	var p := at + Vector3(0, 0, 0.4)
	match form:
		"ink": _splat(at)
		"samurai":
			fx.streak(p + Vector3(-0.7, 0.42, 0) * move_heading, p + Vector3(0.7, -0.42, 0) * move_heading, 0.035, 0.2, Color.WHITE)
			fx.streak(p + Vector3(-0.5, 0.3, 0) * move_heading, p + Vector3(0.5, -0.3, 0) * move_heading, 0.09, 0.16, accent)
		"mecha":
			fx.flash(p, 0.22, 0.12, Color(1.0, 0.8, 0.45))
			fx.burst(p, 6, 0.6, 0.2, Color(1.0, 0.7, 0.3))
		"chibi":
			fx.ring(p, 0.06, 0.3, 0.16, accent)
			for k in 4: fx.streak(p, p + Vector3(cos(k * PI * 0.5 + 0.78), sin(k * PI * 0.5 + 0.78), 0) * 0.3, 0.05, 0.16, Color.WHITE)
		_:
			fx.streak(p + Vector3(-0.2, 0.2, 0), p + Vector3(0.2, -0.2, 0), 0.04, 0.18, accent2)
			fx.streak(p + Vector3(-0.2, -0.2, 0), p + Vector3(0.2, 0.2, 0), 0.04, 0.18, accent2)

# kit_fighter's sweep, with this fighter's own hit marks in place of the shared burst.
func hit_capsule(from: Vector3, to: Vector3, radius: float, damage: float, push: float, lift: float, way: float, around := false) -> int:
	var landed := 0
	for target in get_tree().get_nodes_in_group("fighters"):
		if target in struck or not can_hit(target): continue
		var side: float = target.global_position.x - global_position.x
		if not around and side * way <= 0: continue
		for shape in target.get_hurtbox_shapes():
			if not shape is CollisionShape3D or shape.disabled or not shape.shape is CapsuleShape3D: continue
			var cap := shape.shape as CapsuleShape3D
			var half := Vector3.UP * maxf(0.0, cap.height * 0.5 - cap.radius)
			var pair := Geometry3D.get_closest_points_between_segments(from, to, shape.to_global(-half), shape.to_global(half))
			if pair[0].distance_to(pair[1]) > radius + cap.radius * maxf(shape.global_basis.x.length(), shape.global_basis.z.length()): continue
			struck.append(target)
			move_connected = true
			landed += 1
			var toward := (signf(side) if absf(side) > 0.05 else move_heading) if around else way
			var before: float = target.damage_percent
			# The game's shared hit spark takes the fighter's colour: each style gets its own, ink gets none.
			var own := body_color
			body_color = SPARK[form] if form != "" else tint
			BODY.deliver_capsule(target, damage, Vector3(toward, lift, 0), push, shape, pair[1], pair[0], self)
			body_color = own
			_mark_hit(pair[0].lerp(pair[1], 0.5))
			if target.damage_percent > before: _on_struck(target, damage)
			break
	return landed

# ---------------- the four changes ----------------
func special(slot: String, _aim: Vector2) -> void:
	origin_at = global_position
	match slot:
		"neutral": begin_special("Ink Stroke", .5)
		"side":
			if not is_grounded():
				if air_draw_spent: return
				air_draw_spent = true
			draw_from_floor = is_grounded()
			sword_out = false      # already a samurai: it goes back in the scabbard and is drawn again
			begin_special("Samurai Draw", .62)
		"up": begin_special("Mecha Boost", .66)
		"down": begin_special("Chibi Pop", .36)

func _tick_special(_dt: float) -> void:
	facing = move_heading
	if not CHANGE.has(move_name): return
	if move_beat < 0 and move_clock >= float(CHANGE[move_name][1]):
		move_beat = 0
		var style: String = CHANGE[move_name][0]
		if style == form: pass                      # already in it: the attack happens, the bar is not refilled
		elif float(locks.get(style, 0.0)) > 0.0:    # crossed out: he can only sketch the move
			sketching = true
			_refuse(style)
		else: set_form(style)
		match move_name:
			"Mecha Boost":      # the rise is his recovery and always happens, armour or not
				var v: Dictionary = kit.boost
				recovery_spent = true
				jumps_used = 2
				boost_air = true
				origin_at = global_position
				velocity = Vector3(facing * float(v.drift), float(v.rise), 0)
				SOUND.play(self, "sound_wave", -14 if sketching else -9)
				fx.ring(global_position + Vector3.UP * .06, .2, 0.7 if sketching else 1.2, .3, tint if sketching else Color(1.0, 0.7, 0.3), true)
				fx.dust(global_position, 0.0, 6)
			"Chibi Pop":
				if is_grounded(): velocity.y = float(kit.pop.hop)
				if sketching: fx.ring(global_position + Vector3(0, 0.6, 0.3), 0.15, 0.6, 0.2, tint)
	var weak := SKETCH if sketching else 1.0
	match move_name:
		"Ink Stroke":
			if move_clock >= .2 and move_beat < 1:
				move_beat = 1
				var glyph := Node3D.new()
				var line := MeshInstance3D.new()
				if sketching:       # a thin pencil line where the brush stroke would be
					var thin := QuadMesh.new(); thin.size = Vector2(1.0, 0.045)
					line.mesh = thin
					line.material_override = FX.material(tint, false)
					line.transform = Transform3D(Basis(Vector3.BACK, -0.9 * facing), Vector3(0, 0, 0.3))
				else:
					line.mesh = brush()
					line.transform = Transform3D(Basis(Vector3.BACK, -0.9 * facing) * Basis.from_scale(Vector3(1.15, 0.3, 1.0)), Vector3(0, 0, 0.3))
				glyph.add_child(line)
				var shot = STROKE.new()
				shot.source = self; shot.direction = facing; shot.color = accent
				shot.speed = float(kit.ink.speed); shot.damage = float(kit.ink.damage) * weak; shot.push = float(kit.ink.push) * weak; shot.lifetime = float(kit.ink.lifetime)
				shot.inked = not sketching
				shot.drawing = glyph
				get_parent().add_child(shot)
				shot.global_position = Vector3(global_position.x + .75 * facing, global_position.y + 1.0 * size + 0.05, 0)
				if sketching: fx.streak(global_position + Vector3(-.1 * facing, 1.75, .3), global_position + Vector3(.95 * facing, 0.75, .3), .03, .22, tint)
				else: _draw(global_position + Vector3(-.1 * facing, 1.75, 0), global_position + Vector3(.95 * facing, 0.75, 0), .2, .22)
				SOUND.play(self, "swing_heavy", -16 if sketching else -10)
		"Samurai Draw":
			var v: Dictionary = kit.draw
			if move_clock >= float(v.from) and not sword_out:
				sword_out = true        # only a samurai has the sword to show; a sketch draws a pencil line
				SOUND.play(self, "dash", -9)
				SOUND.play(self, "swing_heavy", -14 if sketching else -8)
			if hitstun > 0 or not sword_out: return
			var dashing := move_clock < float(v.to)
			var inside := false
			for other in passing:
				if is_instance_valid(other) and _sunk_into(other): inside = true
			if dashing or (inside and move_clock < 0.5):
				var edge := draw_from_floor and not _floor_ahead(move_heading)
				velocity.x = 0.0 if edge else move_heading * (float(v.speed) if dashing else 9.0)
				if not draw_from_floor: velocity.y = 0.0
				for other in get_tree().get_nodes_in_group("fighters"):
					if other != self and other is CharacterBody3D and not other in passing:
						passing.append(other)
						add_collision_exception_with(other); other.add_collision_exception_with(self)
				fx.ribbon_point(_flat(bone_at("RightHand")) + Vector3(0, 0, .3), _flat(looks.tip()) + Vector3(0, 0, .3), tint if sketching else accent, .04 if sketching else .16)
				# Whoever he has passed is cut as he goes by, and is thrown back the way he came.
				var here := global_position + Vector3(0, 0.95, 0)
				hit_capsule(Vector3(origin_at.x, here.y, 0), here, .45, float(v.damage) * weak, float(v.push) * weak, float(v.lift), -move_heading)
			else:
				velocity.x = move_toward(velocity.x, 0.0, 3.0)
				# The end of the stroke still reaches anyone just ahead of him.
				if move_clock < float(v.to) + 0.1: hit_capsule(_flat(bone_at("RightHand")), _flat(looks.tip()), .3, float(v.damage) * weak, float(v.push) * weak, float(v.lift), move_heading)
		"Mecha Boost":
			if move_beat == 0 and move_clock < .36:
				var v: Dictionary = kit.boost
				hit_capsule(origin_at + Vector3.UP * .6, global_position + Vector3.UP * 1.33, 1.02, float(v.damage) * weak, float(v.push) * weak, float(v.lift), facing, true)
				if sketching:       # no thrusters to fire: two pencil lines under his boots
					for side in [-0.12, 0.12]: fx.streak(global_position + Vector3(side, 0.05, 0.3), global_position + Vector3(side, -0.45, 0.3), 0.025, 0.12, tint)
		"Chibi Pop":
			if move_beat == 0 and move_clock < .2:
				var v: Dictionary = kit.pop
				var mid := global_position + Vector3.UP * 0.5
				hit_capsule(mid, mid, float(v.radius), float(v.damage) * weak, float(v.push) * weak, float(v.lift), facing, true)

# Bodies stay passable until he is clear of them, then are solid again.
func _stop_passing(now: bool) -> void:
	for i in range(passing.size() - 1, -1, -1):
		var other = passing[i]
		if not now and is_instance_valid(other) and _sunk_into(other): continue
		if is_instance_valid(other):
			remove_collision_exception_with(other); other.remove_collision_exception_with(self)
		passing.remove_at(i)

func style_color(style: String) -> Color: return tint if style == "" else STYLE[style].color
