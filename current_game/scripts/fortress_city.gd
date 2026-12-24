extends Node3D
## Fortress backdrop: the city beneath Olympus (Mike 12-23: "a deep dark mega city beneath Olympus... but light weight").
## You fight on the stump of a colossal column. A colonnade that carries the mountain runs to a citadel lit by one shaft
## of daylight; the city drops into a canyon below and hangs from the roof above.
## Presentation only: no collision, no textures, no shadows. Everything is unshaded, so stage lights never touch it.
## One MultiMesh per kind of thing keeps the whole city to a few draw calls on desktop and in the browser.

const ROOF := 44.0
const SHAFT_Z := -150.0

# Shared haze: every distant thing fades into the same air, warm near the shaft and teal in the canyon.
const HAZE := """
uniform vec3 air_low; uniform vec3 air_mid; uniform vec3 air_top;
uniform vec3 beam_tint; uniform vec3 key_tint; uniform vec3 lamp_a; uniform vec3 lamp_b;
uniform float under = 0.0;             // 0 light falls from the roof, 1 light rises from the canyon
uniform vec3 mood = vec3(0.0);         // an intro may colour the air for a moment
vec3 air(vec3 p) {
	float up = smoothstep(-95.0, 45.0, p.y);
	vec3 c = mix(air_low, air_mid, smoothstep(0.0, 0.66, up));
	c = mix(c, air_top, smoothstep(0.66, 1.0, up));
	float depth = smoothstep(20.0, 175.0, -p.z);
	float beam = exp(-abs(p.x) * 0.030) * depth;
	float tall = mix(smoothstep(-80.0, 30.0, p.y), smoothstep(40.0, -70.0, p.y), under);
	return max(c + beam_tint * beam * (0.35 + 0.65 * tall) + mood * (0.35 + 0.65 * depth), vec3(0.0));
}
float key_reach(float y) { return mix(smoothstep(-72.0, 28.0, y), smoothstep(22.0, -62.0, y), under); }
float haze_amount(vec3 p) {
	float d = clamp((-p.z - 16.0) / 165.0, 0.0, 1.0);
	float low = smoothstep(-14.0, -90.0, p.y);
	return clamp(1.0 - exp(-d * 2.6) + low * 0.50, 0.0, 0.93);
}
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
"""

## Same city, two lights. It opens in "day", one shaft of daylight, and ends in "forge", the fires of Hephaestus in the canyon.
const LOOKS := {
	"day": {"air_low": Vector3(0.040, 0.310, 0.335), "air_mid": Vector3(0.070, 0.128, 0.225), "air_top": Vector3(0.044, 0.056, 0.100),
		"beam_tint": Vector3(0.285, 0.180, 0.070), "key_tint": Vector3(0.150, 0.098, 0.045), "lamp_a": Vector3(1.0, 0.62, 0.24), "lamp_b": Vector3(0.25, 0.80, 0.90),
		"under": 0.0, "sun_tint": Vector3(0.52, 0.36, 0.16), "sun_y": 34.0, "fall_tint": Vector3(0.62, 1.05, 1.20),
		"rim": Color("ffd59a"), "rim_energy": 0.9, "rim_pitch": -34.0, "ambient": Color(0.42, 0.40, 0.42)},
	"forge": {"air_low": Vector3(0.560, 0.135, 0.022), "air_mid": Vector3(0.150, 0.052, 0.058), "air_top": Vector3(0.026, 0.022, 0.042),
		"beam_tint": Vector3(0.560, 0.145, 0.026), "key_tint": Vector3(0.300, 0.082, 0.018), "lamp_a": Vector3(1.0, 0.50, 0.14), "lamp_b": Vector3(1.0, 0.80, 0.46),
		"under": 1.0, "sun_tint": Vector3(0.75, 0.23, 0.04), "sun_y": -46.0, "fall_tint": Vector3(2.10, 0.62, 0.10),
		"rim": Color("ff9250"), "rim_energy": 1.0, "rim_pitch": -12.0, "ambient": Color(0.46, 0.37, 0.38)},
}
var materials: Array[ShaderMaterial] = []

## Mike 12-23: one stage; "after five min or so, it turns red". The clock counts fighting time only: it stands still in
## menus, pauses, intros and the ready count, and starts again with every match.
const TURN_AT := 300.0
const TURN_TAKES := 24.0
signal turned(amount: float)
var turn_at := TURN_AT
var fought := 0.0
var turn := 0.0            # 0 daylight, 1 forge
var rays: Array = []       # [node, strength, belongs to the forge]
var match_id := 0

func _process(delta: float) -> void:
	var stage = get_parent()
	var arena = stage.get_parent() if stage else null
	if arena == null or not is_visible_in_tree(): return
	var now: int = arena.player_one.get_instance_id() if is_instance_valid(arena.player_one) else 0
	if now != match_id:
		match_id = now; restart()
	if _fighting(arena): fought += delta
	var want := smoothstep(0.0, 1.0, clampf((fought - turn_at) / TURN_TAKES, 0.0, 1.0))
	if want != turn: set_turn(want)

func _fighting(arena) -> bool:
	if now_empty(arena) or arena.match_over or arena.ready_remaining > 0.0: return false
	if is_instance_valid(arena.encounter) and arena.encounter.intro: return false
	return not (is_instance_valid(arena.setup) and arena.setup.visible)
func now_empty(arena) -> bool: return not is_instance_valid(arena.player_one)

func restart() -> void:
	fought = 0.0
	set_turn(0.0)

func blend(key: String): return lerp(LOOKS.day[key], LOOKS.forge[key], turn)
func set_turn(amount: float) -> void:
	turn = amount
	for m in materials:
		for key in LOOKS.day:
			if key in m.shader.code: m.set_shader_parameter(key, blend(key))
	for row in rays:
		var share: float = turn if row[2] else 1.0 - turn
		row[0].material_override.set_shader_parameter("strength", row[1] * share)
		row[0].visible = share > 0.001
	turned.emit(turn)

## Colour the air (an intro's stage lighting). Black puts it back.
func set_mood(tint: Vector3) -> void:
	for m in materials: m.set_shader_parameter("mood", tint)

const SKY := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec3 wp;
uniform vec3 sun_tint; uniform float sun_y = 34.0;
""" + HAZE + """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = air(wp);
	// The mouth of the shaft: a soft sun behind the citadel.
	vec2 q = (wp.xy - vec2(0.0, sun_y)) * vec2(1.0, 0.72);
	c += sun_tint * exp(-dot(q, q) * 0.0011) * step(wp.z, 0.0);
	c += (hash(FRAGCOORD.xy) - 0.5) * 0.006; // dither: dark gradients band without it
	ALBEDO = c;
}
"""

# INSTANCE_CUSTOM: x seed, y share of lit windows, z kind (0 tower, 1 plain stone), w lamp warmth
const TOWER := """
shader_type spatial;
render_mode unshaded, fog_disabled;
varying vec3 wp;
varying flat vec4 info;
varying flat vec3 n;
""" + HAZE + """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	info = INSTANCE_CUSTOM;
}
void fragment() {
	bool side = abs(n.x) > 0.5;
	float along = side ? wp.z : wp.x;
	// Faces turned to the shaft catch it; the rest is nearly black.
	float toward = side ? step(0.0, -n.x * sign(wp.x)) : 0.0;
	vec3 stone = mix(vec3(0.018, 0.026, 0.042), vec3(0.042, 0.050, 0.068), info.x);
	stone *= 0.72 + 0.28 * step(0.10, fract(wp.y / 5.0 + info.x)); // ledges
	stone += key_tint * toward * key_reach(wp.y) * (0.35 + 0.65 * smoothstep(20.0, 150.0, -wp.z));
	stone += vec3(0.040, 0.044, 0.052) * step(0.5, abs(n.y)) * step(0.0, n.y);
	vec3 c = stone;
	if (info.z < 0.5 && abs(n.y) < 0.5) {
		vec2 grid = vec2(along / mix(0.62, 0.95, info.x), wp.y / 1.25) + info.x * 37.0;
		vec2 cell = floor(grid); vec2 f = fract(grid);
		vec2 w = fwidth(grid);
		float sharp = 1.0 - smoothstep(0.35, 0.95, max(w.x, w.y));
		float pane = smoothstep(0.20, 0.20 + w.x, f.x) * smoothstep(0.80, 0.80 - w.x, f.x) * smoothstep(0.26, 0.26 + w.y, f.y) * smoothstep(0.74, 0.74 - w.y, f.y);
		float r = hash(cell + info.x * 91.0);
		float storey = step(0.22, hash(vec2(cell.y, info.x * 53.0)));
		float lit = step(1.0 - info.y, r) * storey;
		// Far away the panes blur into an even glow instead of shimmering.
		float level = fract(r * 17.0); level = 0.10 + 0.95 * level * level;
		float glow = mix(info.y * 0.13, lit * pane * level, sharp);
		vec3 lamp = mix(lamp_b, lamp_a, step(0.13, info.w));
		c += lamp * glow * 1.15;
	}
	ALBEDO = mix(c, air(wp), haze_amount(wp));
}
"""

# Colossal fluted columns with slit windows down the flutes. INSTANCE_CUSTOM.x seed
const COLUMN := """
shader_type spatial;
render_mode unshaded, fog_disabled;
varying vec3 wp;
varying vec3 op;
varying vec3 on;
varying flat float seed;
""" + HAZE + """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; op = VERTEX; on = NORMAL; seed = INSTANCE_CUSTOM.x;
}
void fragment() {
	float turn = atan(op.x, op.z) / 6.2831853 * 28.0;
	float f = fract(turn) - 0.5;
	float w = fwidth(turn); if (w > 0.5) w = 0.02;
	float groove = 1.0 - 4.0 * f * f;
	float flute = mix(0.55 + 0.75 * f * -sign(wp.x) + 0.25 * groove, 0.7, smoothstep(0.3, 0.9, w));
	float lightside = clamp(-on.x * sign(wp.x) * 0.85 - on.z * 0.30, 0.0, 1.0);
	vec3 c = vec3(0.034, 0.042, 0.064) * (0.6 + flute);
	c += key_tint * 2.2 * lightside * flute * key_reach(wp.y);
	c += air_low * 0.25 * smoothstep(5.0, -70.0, wp.y) * flute;
	// Drum joints and a few lived-in storeys.
	float drum = fract(wp.y / 11.0 + seed);
	c *= 1.0 - 0.55 * smoothstep(0.030, 0.0, abs(drum - 0.5) - 0.004);
	float storey = floor(wp.y / 1.4); float slot = floor(turn);
	float r = hash(vec2(slot + seed * 61.0, storey));
	float inhabited = step(0.52, hash(vec2(floor(storey / 7.0), seed * 29.0 + 3.0)));
	float pane = step(abs(f), 0.15) * step(abs(fract(wp.y / 1.4) - 0.5), 0.25);
	c += vec3(1.0, 0.60, 0.22) * pane * step(0.74, r) * inhabited * (0.25 + 0.6 * fract(r * 23.0)) * (1.0 - smoothstep(0.25, 0.7, w));
	ALBEDO = mix(c, air(wp), haze_amount(wp) * 0.92);
}
"""

# Aqueduct streets. INSTANCE_CUSTOM: x arch width, y seed
const ARCH := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec3 wp;
varying vec2 local;
varying flat vec4 info;
""" + HAZE + """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; info = INSTANCE_CUSTOM;
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 0.0);
	local = vec2((UV.x - 0.5) * size.x, -UV.y * size.y);
}
void fragment() {
	float span = info.x;
	float x = (fract(local.x / span + 0.5) - 0.5) * span;
	float r = span * 0.38;
	float spring = -2.2 - r;
	float d = local.y > spring ? length(vec2(x, local.y - spring)) : abs(x);
	if (d < r) discard;
	vec3 c = vec3(0.026, 0.034, 0.052) + vec3(0.075, 0.050, 0.024) * smoothstep(r + 0.9, r, d);
	c += vec3(0.95, 0.58, 0.22) * step(abs(local.y + 0.75), 0.13) * step(abs(fract(local.x / 2.6) - 0.5), 0.17) * 0.9;
	c += vec3(0.050, 0.044, 0.036) * step(-0.35, local.y);
	ALBEDO = mix(c, air(wp), haze_amount(wp));
}
"""

# Traffic. INSTANCE_CUSTOM: x phase, y speed, z travel, w 0 warm / 1 cold. Moves along its own X axis.
const TRAFFIC := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
varying vec3 wp;
varying flat float cold;
""" + HAZE + """
void vertex() {
	float t = fract(INSTANCE_CUSTOM.x + TIME * INSTANCE_CUSTOM.y);
	vec3 axis = normalize(MODEL_MATRIX[0].xyz);
	vec4 p = MODEL_MATRIX * vec4(VERTEX, 1.0);
	p.xyz += axis * (t - 0.5) * INSTANCE_CUSTOM.z;
	wp = p.xyz; cold = INSTANCE_CUSTOM.w;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * p;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a = exp(-q.x * q.x * 2.2 - q.y * q.y * 3.6) - 0.06;
	ALBEDO = mix(lamp_a, lamp_b * 1.15, cold) * max(a, 0.0) * 3.2 * (1.0 - haze_amount(wp) * 0.60);
}
"""

# Daylight falling through the roof. UV.y 0 = top
const RAY := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform vec3 tint = vec3(1.0, 0.76, 0.42);
uniform float strength = 0.3;
uniform float spread = 0.45;
float h1(float x) { return fract(sin(x * 12.9898) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); return mix(h1(i), h1(i + 1.0), f * f * (3.0 - 2.0 * f)); }
void fragment() {
	float half_w = mix(spread, 1.0, UV.y);
	float x = (UV.x * 2.0 - 1.0) / half_w;
	float edge = max(0.0, 1.0 - x * x);
	float strands = 0.55 + 0.45 * n1(x * 7.0 + TIME * 0.05) + 0.25 * n1(x * 19.0 - TIME * 0.08);
	ALBEDO = tint * strength * edge * edge * strands * smoothstep(0.0, 0.10, UV.y) * pow(1.0 - UV.y, 1.25);
}
"""

const FALL := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform vec3 fall_tint;
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float edge = max(0.0, 1.0 - x * x);
	float water = n2(vec2(UV.x * 9.0, UV.y * 16.0 - TIME * 0.85)) * 0.6 + n2(vec2(UV.x * 23.0, UV.y * 34.0 - TIME * 1.5)) * 0.4;
	ALBEDO = fall_tint * edge * water * water * smoothstep(0.0, 0.04, UV.y) * (1.0 - UV.y * 0.85);
}
"""

# Mist lying in the canyon. Kept below the deck so it never washes over a fighter.
const MIST := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
varying vec3 wp;
uniform float density = 0.5;
""" + HAZE + """
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xy * 0.045 + wp.z;
	float m = vn(p + vec2(TIME * 0.020, 0.0)) * 0.65 + vn(p * 2.3 - vec2(TIME * 0.035, 0.0)) * 0.35;
	ALBEDO = air(wp) * 1.25 + air_low * 0.08;
	ALPHA = density * smoothstep(0.0, 0.55, UV.y) * smoothstep(0.18, 0.75, m);
}
"""

# Bronze Greek key along the front edge of each platform, in metres.
const MEANDER := """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec2 size = vec2(18.0, 0.5);
uniform float unit = 0.5;
float bar(vec2 p, vec2 a, vec2 b) { vec2 q = step(a, p) * step(p, b); return q.x * q.y; }
void fragment() {
	vec2 m = vec2((UV.x - 0.5) * size.x, (1.0 - UV.y) * size.y);
	vec2 g = vec2(fract(m.x / unit) * 8.0, m.y / size.y * 8.0);
	float k = bar(g, vec2(0, 6), vec2(8, 7)) + bar(g, vec2(0, 1), vec2(1, 7)) + bar(g, vec2(0, 1), vec2(6, 2)) + bar(g, vec2(5, 1), vec2(6, 5)) + bar(g, vec2(2.5, 4), vec2(6, 5));
	float blur = clamp(fwidth(g.x) * 0.5, 0.0, 1.0);
	k = mix(min(k, 1.0), 0.45, blur);
	ALBEDO = mix(vec3(0.014, 0.015, 0.019), vec3(0.56, 0.35, 0.13), k);
}
"""

var rng := RandomNumberGenerator.new()

func shader_material(code: String, values := {}) -> ShaderMaterial:
	var shader := Shader.new(); shader.code = code
	var m := ShaderMaterial.new(); m.shader = shader
	for key in LOOKS.day:
		if key in code: m.set_shader_parameter(key, LOOKS.day[key])
	materials.append(m)
	for key in values: m.set_shader_parameter(key, values[key])
	return m

func add_mesh(title: String, mesh: Mesh, at: Vector3, material: Material, order := 0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = title; n.mesh = mesh; n.position = at; n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if order != 0 and material: material.render_priority = order
	add_child(n)
	return n

func quad(title: String, size: Vector2, at: Vector3, material: Material, order := 0) -> MeshInstance3D:
	var m := QuadMesh.new(); m.size = size
	return add_mesh(title, m, at, material, order)

## rows: [Transform3D, Color custom data]
func many(title: String, mesh: Mesh, rows: Array, material: Material, reach := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
	mm.mesh = mesh; mm.instance_count = rows.size()
	for i in rows.size():
		mm.set_instance_transform(i, rows[i][0]); mm.set_instance_custom_data(i, rows[i][1])
	var n := MultiMeshInstance3D.new()
	n.name = title; n.multimesh = mm; n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if reach > 0.0: n.custom_aabb = AABB(Vector3(-reach, -reach, -reach), Vector3.ONE * reach * 2.0) # moved in the shader
	add_child(n)
	return n

func slab(center: Vector3, size: Vector3) -> Transform3D: return Transform3D(Basis.from_scale(size), center)
func block(rows: Array, x: float, z: float, wide: float, deep: float, low: float, high: float, lit: float) -> void:
	rows.append([slab(Vector3(x, (low + high) * 0.5, z), Vector3(wide, high - low, deep)), Color(rng.randf(), lit, 0.0, rng.randf())])
func stone(rows: Array, center: Vector3, size: Vector3) -> void:
	rows.append([slab(center, size), Color(rng.randf_range(0.3, 0.9), 0.0, 1.0, 0.0)])

func _ready() -> void:
	name = "CityBeneathOlympus"
	rng.seed = 1307
	var dome := SphereMesh.new(); dome.radius = 240.0; dome.height = 480.0; dome.radial_segments = 32; dome.rings = 16
	add_mesh("Air", dome, Vector3(0, -10, 0), shader_material(SKY))
	_city()
	_colonnade()
	_streets()
	_citadel_light()
	_deck()
	set_turn(0.0)

func _city() -> void:
	var rows: Array = []
	# The canyon: towers step down toward the middle, so the fight is always in front of open air.
	for side: float in [-1.0, 1.0]:
		for row in 11:
			var z := -34.0 - row * 13.0
			var x := 15.0 + row * 0.6
			while x < 62.0 + row * 11.0:
				var wide := rng.randf_range(5.0, 11.0)
				var slope := clampf((x - 14.0) / 62.0, 0.0, 1.0)
				var top := lerpf(-34.0, 17.0, pow(slope, 0.8)) + rng.randf_range(-9.0, 9.0)
				var at := side * (x + wide * 0.5)
				var deep := rng.randf_range(6.0, 11.0)
				var lit := rng.randf_range(0.16, 0.46)
				var zz := z + rng.randf_range(-3.0, 3.0)
				block(rows, at, zz, wide, deep, -130.0, top, lit)
				# Setbacks and a spire give each roof its own outline.
				if rng.randf() < 0.75:
					var second := top + rng.randf_range(3.0, 9.0)
					block(rows, at + rng.randf_range(-0.8, 0.8), zz, wide * 0.62, deep * 0.62, top, second, lit)
					if rng.randf() < 0.45: stone(rows, Vector3(at, second + 3.0, zz), Vector3(0.35, 6.0, 0.35))
				x += wide + rng.randf_range(0.8, 3.4)
	# Beside and behind the arena, seen only when an intro camera swings round.
	for side: float in [-1.0, 1.0]:
		for i in 26:
			var z := -26.0 + float(i % 13) * 9.0
			var x := (46.0 if i < 13 else 66.0) + rng.randf_range(-4.0, 4.0)
			block(rows, side * x, z, rng.randf_range(8, 13), rng.randf_range(6, 9), -130.0, rng.randf_range(-8.0, 26.0), rng.randf_range(0.16, 0.4))
	# Low roofs along the bottom of the canyon.
	for i in 46:
		var z := rng.randf_range(-170.0, -46.0)
		var top := rng.randf_range(-66.0, -44.0)
		block(rows, rng.randf_range(-17.0, 17.0), z, rng.randf_range(5, 10), rng.randf_range(5, 9), -130.0, top, rng.randf_range(0.2, 0.5))
	# The city that grew down from the mountain.
	for i in 96:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := rng.randf_range(-176.0, -62.0)
		var x := rng.randf_range(20.0, 118.0)
		var tip := rng.randf_range(15.0, 34.0) - 4.0 * smoothstep(40.0, 100.0, x)
		var wide := rng.randf_range(5.0, 12.0)
		var lit := rng.randf_range(0.12, 0.34)
		block(rows, side * x, z, wide, wide, tip + 6.0, ROOF + 6.0, lit)
		block(rows, side * x, z, wide * 0.55, wide * 0.55, tip, tip + 6.0, lit)
	# The roof itself, split by a long opening that ends at the shaft.
	for side: float in [-1.0, 1.0]:
		stone(rows, Vector3(side * 104.0, ROOF + 7.0, -100.0), Vector3(176.0, 8.0, 190.0))
		for i in 6: stone(rows, Vector3(side * 17.0, ROOF + 1.4, -30.0 - i * 26.0), Vector3(3.2, 3.4, 3.0))
	# The citadel: a mountain of terraces with a temple on top.
	var z0 := SHAFT_Z + 4.0
	for i in 6:
		var wide := 74.0 - i * 9.5
		var low := -62.0 + i * 11.0
		block(rows, 0, z0 - i * 1.0, wide, 34.0 - i * 3.0, low - 60.0 if i == 0 else low, low + 11.0, 0.40)
		stone(rows, Vector3(0, low + 11.4, z0 - i * 1.0), Vector3(wide + 1.6, 0.8, 35.0 - i * 3.0))
	for i in 3: stone(rows, Vector3(0, 5.2 + i * 0.9, z0), Vector3(27.0 - i * 1.4, 0.9, 16.0))
	for i in 8: stone(rows, Vector3(-10.5 + i * 3.0, 12.6, z0 + 6.0), Vector3(1.15, 10.0, 1.15))
	stone(rows, Vector3(0, 18.5, z0), Vector3(25.0, 1.9, 15.0))
	for i in 7: stone(rows, Vector3(0, 19.9 + i * 0.85, z0), Vector3(25.5 - i * 3.7, 0.86, 15.0))
	many("Towers", BoxMesh.new(), rows, shader_material(TOWER))

func _colonnade() -> void:
	var rows: Array = []; var caps: Array = []
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.86; shaft.bottom_radius = 1.0; shaft.height = 1.0; shaft.radial_segments = 40; shaft.rings = 1; shaft.cap_top = false; shaft.cap_bottom = false
	for i in 5:
		var z := -24.0 - i * 29.0
		for side: float in [-1.0, 1.0]:
			var x: float = side * (31.0 + i * 1.5)
			var r := 5.6
			rows.append([Transform3D(Basis.from_scale(Vector3(r, 166.0, r)), Vector3(x, -46.0, z)), Color(rng.randf(), 0, 0, 0)])
			stone(caps, Vector3(x, 38.2, z), Vector3(11.4, 1.6, 11.4))
			stone(caps, Vector3(x, 40.2, z), Vector3(13.6, 2.4, 13.6))
	many("Colonnade", shaft, rows, shader_material(COLUMN))
	many("Capitals", BoxMesh.new(), caps, shader_material(TOWER))

func _streets() -> void:
	var arches: Array = []; var cars: Array = []
	for row in [[-14.5, -52.0, 66.0, 34.0, 8.0], [-29.0, -72.0, 70.0, 40.0, 10.0], [-9.0, -104.0, 78.0, 30.0, 7.0], [-37.0, -122.0, 84.0, 40.0, 11.0]]:
		arches.append([slab(Vector3(0, row[0] - row[3] * 0.5, row[1]), Vector3(row[2], row[3], 1.0)), Color(row[4], rng.randf(), 0, 0)])
		for i in 13:
			var way := 1.0 if i % 2 == 0 else -1.0
			var basis := Basis.from_scale(Vector3(way * 2.4, 0.62, 1.0))
			cars.append([Transform3D(basis, Vector3(0, row[0] + 0.45 + (0.35 if way > 0 else 0.0), row[1] + 0.6)), Color(rng.randf(), rng.randf_range(0.018, 0.034), row[2], 0.0 if way > 0 else 1.0)])
	# Long lanes running up the canyon to the citadel.
	for lane in 6:
		var x := -15.0 + lane * 6.0
		var y := -24.0 - 5.0 * float(lane % 3)
		for i in 13:
			var way := 1.0 if lane % 2 == 0 else -1.0
			var basis := Basis(Vector3(0, 0, way * 1.0), Vector3(0, 0.95, 0), Vector3(1.3, 0, 0))
			# Quads face the camera: their width is world X, and they travel along Z.
			cars.append([Transform3D(basis, Vector3(x, y, -92.0)), Color(rng.randf(), rng.randf_range(0.012, 0.022), 120.0, 0.0 if way > 0 else 1.0)])
	many("Aqueducts", QuadMesh.new(), arches, shader_material(ARCH))
	many("Traffic", _spark(), cars, shader_material(TRAFFIC), 220.0)
	quad("MistFar", Vector2(260, 74), Vector3(0, -58, -98), shader_material(MIST, {"density": 0.62}), 1)
	quad("MistNear", Vector2(170, 46), Vector3(0, -40, -40), shader_material(MIST, {"density": 0.50}), 2)

## Two crossed quads, so a light reads from the front whichever way it travels.
func _spark() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in [Vector3.RIGHT, Vector3.BACK]:
		for i in [0, 1, 2, 0, 2, 3]:
			var c: Vector2 = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][i]
			st.set_uv(c); st.add_vertex(axis * (c.x - 0.5) + Vector3.UP * (0.5 - c.y))
	return st.commit()

func _citadel_light() -> void:
	var day := quad("Daylight", Vector2(92, 150), Vector3(0, -4, SHAFT_Z + 20.0), shader_material(RAY, {"spread": 0.30}), 3)
	var slant := quad("DaylightNear", Vector2(34, 96), Vector3(-15, 14, -86), shader_material(RAY, {"spread": 0.5}), 4)
	slant.rotation.z = -0.16
	var fire := quad("FurnaceGlow", Vector2(120, 110), Vector3(0, -44, SHAFT_Z + 20.0), shader_material(RAY, {"spread": 0.45, "tint": Vector3(1.0, 0.33, 0.06)}), 3)
	fire.rotation.z = PI   # the same rays, rising
	rays = [[day, 0.34, false], [slant, 0.11, false], [fire, 0.55, true]]
	for row in [[-25.5, -118.0, 6.0], [24.0, -92.0, 4.6]]:
		quad("Waterfall", Vector2(row[2], 128), Vector3(row[0], -26, row[1]), shader_material(FALL), 3)

## What the fighters stand on: a slab on the stump of a column like the ones behind it. Drawn only; the arena owns collision.
func _deck() -> void:
	var stump := CylinderMesh.new()
	stump.top_radius = 1.0; stump.bottom_radius = 1.06; stump.height = 1.0; stump.radial_segments = 48; stump.rings = 1; stump.cap_top = false; stump.cap_bottom = false
	many("DeckColumn", stump, [[Transform3D(Basis.from_scale(Vector3(3.7, 70.0, 2.4)), Vector3(0, -37.6, -2.4)), Color(0.81, 0, 0, 0)]], shader_material(COLUMN))
	var rows: Array = []
	for i in 3: stone(rows, Vector3(0, -1.32 - i * 0.55, -1.2), Vector3(13.0 - i * 2.6, 0.55, 3.6 - i * 0.3))
	# Kainan's terminal (main.gd) stands on its own pier instead of hanging in the air.
	stone(rows, Vector3(-13.0, -0.35, -6.9), Vector3(3.4, 0.5, 2.2)); stone(rows, Vector3(-13.0, -30.6, -7.2), Vector3(1.9, 60.0, 1.5))
	many("DeckCapital", BoxMesh.new(), rows, shader_material(TOWER))
	for row in preload("res://scripts/stage_layouts.gd").surfaces("debug"):
		var at: Vector3 = row[0]; var size: Vector3 = row[1]
		var tall := minf(size.y * 0.72, 0.46)
		quad("Meander", Vector2(size.x - 0.12, tall), at + Vector3(0, size.y * 0.5 - tall * 0.5 - 0.09, size.z * 0.5 + 0.012), shader_material(MEANDER, {"size": Vector2(size.x - 0.12, tall), "unit": tall * 1.05}))
