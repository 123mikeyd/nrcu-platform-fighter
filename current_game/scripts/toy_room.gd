extends Node3D
## Toy Room (Mike 12-23: "more cinematic and like a childs play place, or like andy's room... using only fighters from
## the game as toys on the shelves"). A bedroom seen at toy height: the fight is on a ruler the kid has laid across two
## stacks of blocks and books, and the ten fighters stand on the shelves as action figures.
## Presentation only: no collision, no shadows, no live fighter rigs. The toys are frozen, reduced meshes
## (assets/stages/toy_room, made from each fighter's own match model). Everything is unshaded and lit by one sun
## worked out in the shader, so it costs a few draws and never changes how fighters are lit.

const FLOOR := -24.0
const WALL := -30.0
const TOYS := ["teknium", "doge_man", "ggb", "turbofit", "don_piedro", "witcheer", "mephisto", "flownium", "fleety", "quark"]
const ART := "res://assets/stages/toy_room/"

# One low sun through a tall window out of frame, front left. Its panes land across the shelves, the bed and the floor.
const LIGHT := """
const vec3 SUN = vec3(0.800, -0.360, -0.480);
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vnoise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float band(float x, float a, float b, float s) { return smoothstep(a - s, a + s, x) * smoothstep(b + s, b - s, x); }
float panes(vec3 p) {
	vec2 u = p.xy - SUN.xy / SUN.z * (p.z + 30.0);
	u.x += u.y * 0.16;
	float s = 0.45;
	float a = band(u.x, -3.0, 9.0, s) + band(u.x, 10.6, 22.6, s) + band(u.x, 24.2, 36.2, s);
	float b = band(u.y, -46.0, -19.5, s) + band(u.y, -18.0, 0.6, s) + band(u.y, 2.2, 20.5, s);
	return a * b;
}
vec3 lit(vec3 base, vec3 p, vec3 nn) {
	float key = panes(p) * max(dot(nn, -SUN), 0.0) * 1.9;
	float up = nn.y * 0.5 + 0.5;
	vec3 soft = mix(vec3(0.185, 0.185, 0.245), vec3(0.370, 0.385, 0.450), up);
	soft += vec3(0.150, 0.170, 0.190) * max(dot(nn, normalize(vec3(0.35, 0.1, 0.9))), 0.0);
	// light bounced off the sunny wall
	float near_sun = exp(-length((p.xy - vec2(21.0, 2.0)) * vec2(0.027, 0.034)));
	soft += vec3(0.300, 0.185, 0.085) * near_sun;
	soft *= 0.55 + 0.45 * smoothstep(-24.0, 2.0, p.y);
	return base * (soft + key * vec3(1.35, 1.02, 0.62));
}
vec3 dusty(vec3 c, vec3 p) {
	float d = clamp((-p.z - 2.0) / 28.0, 0.0, 1.0);
	return mix(c, vec3(0.235, 0.225, 0.235), d * 0.17);
}
"""

# Everything made of boxes. INSTANCE_CUSTOM: rgb colour, w kind (0 paint, 1 wood, 2 books, 3 quilt, 4 lettered block + face/100)
const SOLID := """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform sampler2D prints : source_color, filter_linear_mipmap;
varying vec3 wp; varying vec3 n; varying vec3 lp; varying vec3 ln;
varying flat vec4 info; varying flat vec3 size;
""" + LIGHT + """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	n = normalize(mat3(MODEL_MATRIX) * (NORMAL / (size * size)));
	lp = VERTEX; ln = NORMAL; info = INSTANCE_CUSTOM;
}
void fragment() {
	vec3 c = info.rgb; vec3 q = lp * size; vec3 a = abs(ln);
	vec2 face = a.x > 0.5 ? q.zy : (a.y > 0.5 ? q.xz : q.xy);
	vec2 half_face = 0.5 * (a.x > 0.5 ? size.zy : (a.y > 0.5 ? size.xz : size.xy));
	float kind = floor(info.w + 0.001);
	if (kind == 1.0) {
		bool wide = half_face.x > half_face.y;
		vec2 g = wide ? face : face.yx;
		float ring = vnoise(vec2(g.x * 0.22, g.y * 2.4) + info.r * 40.0);
		c *= 0.72 + 0.42 * ring + 0.10 * sin(g.y * 16.0 + ring * 9.0);
	} else if (kind == 2.0) {
		float v = lp.y + 0.5;
		c *= 1.0 - 0.45 * step(0.5, a.y);
		c = mix(c, vec3(0.80, 0.60, 0.26), step(0.5, a.z) * (band(v, 0.12, 0.15, 0.004) + band(v, 0.80, 0.83, 0.004)));
	} else if (kind == 3.0) {
		vec2 cell = floor(wp.xz / 3.1 + vec2(0.0, wp.y * 0.32)); if (a.z > 0.5) cell = floor(vec2(wp.x, wp.y) / 3.1);
		vec2 f = fract((a.z > 0.5 ? wp.xy : wp.xz) / 3.1);
		float r = hash(cell + 7.0);
		c = r < 0.28 ? vec3(0.09, 0.22, 0.44) : (r < 0.52 ? vec3(0.60, 0.13, 0.10) : (r < 0.76 ? vec3(0.78, 0.62, 0.36) : vec3(0.12, 0.34, 0.31)));
		float star = step(length(f - 0.5), 0.23) * step(0.5, hash(cell + 31.0));
		c = mix(c, vec3(0.86, 0.78, 0.60), star);
		c *= 0.66 + 0.34 * smoothstep(0.0, 0.10, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	} else if (kind == 4.0) {
		float id = floor(fract(info.w) * 100.0 + 0.5);
		id = mod(id + (a.x > 0.5 ? 5.0 : 0.0), 16.0);
		vec2 uv = (a.x > 0.5 ? vec2(lp.z * -sign(ln.x), -lp.y) : (a.y > 0.5 ? lp.xz : vec2(lp.x, -lp.y))) + 0.5;
		uv = clamp(uv, 0.01, 0.99);
		vec3 t = textureLod(prints, (vec2(mod(id, 8.0), floor(id / 8.0)) * 128.0 + uv * 128.0 + vec2(0.0, 640.0)) / 1024.0, 0.0).rgb;
		c = t * 0.92;
	}
	// Rounded, slightly worn edges
	vec2 rim = half_face - abs(face);
	float e = min(rim.x, rim.y);
	c *= 0.72 + 0.28 * smoothstep(0.0, 0.16, e);
	c = lit(c, wp, n);
	ALBEDO = dusty(c, wp);
}
"""

# Painted wall: a kid's sky, with white panelling below. Side walls and ceiling use it too.
const PAPER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec3 wp; varying vec3 n;
""" + LIGHT + """
float puff(vec2 p, vec2 c, float r) { return length(p - c) - r; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	float along = abs(n.x) > 0.5 ? wp.z : wp.x;
	vec2 p = vec2(along, wp.y);
	vec3 c = mix(vec3(0.115, 0.330, 0.520), vec3(0.070, 0.220, 0.420), smoothstep(-8.0, 38.0, p.y));
	if (abs(n.y) > 0.5) c = vec3(0.50, 0.49, 0.46);
	else {
		vec2 grid = vec2(13.0, 9.5);
		vec2 id = floor(p / grid); p.x += mod(id.y, 2.0) * 6.5; id = floor(p / grid);
		vec2 f = (fract(p / grid) - 0.5) * grid;
		f -= (vec2(hash(id), hash(id + 9.0)) - 0.5) * vec2(3.5, 2.6);
		f /= 0.75 + 0.45 * hash(id + 4.0);
		float d = min(min(puff(f, vec2(-1.9, -0.1), 1.05), puff(f, vec2(-0.4, 0.55), 1.55)), min(puff(f, vec2(1.35, 0.1), 1.2), puff(f, vec2(2.6, -0.35), 0.75)));
		d = max(d, -f.y - 0.95);
		float s = fwidth(p.x) * 0.8 + 0.02;
		c = mix(c, vec3(0.62, 0.70, 0.76), smoothstep(s, -s, d) * 0.80);
		c = mix(c, vec3(0.76, 0.80, 0.82), smoothstep(s, -s, d + 0.28 + 0.15 * f.y) * 0.75);
		float low = smoothstep(-9.9, -10.0, wp.y);
		if (low > 0.0) {
			vec3 board = vec3(0.60, 0.58, 0.53);
			float g = abs(fract(along / 2.4) - 0.5) * 2.4;
			board *= 0.62 + 0.38 * smoothstep(1.20, 1.10, g);
			board *= 1.0 - 0.45 * band(wp.y, -11.35, -11.20, 0.05);
			board *= 1.0 - 0.35 * band(wp.y, -21.10, -20.95, 0.05);
			c = mix(c, board, low);
		}
	}
	// Corners gather shade
	float corner = min(min(58.0 - abs(wp.x), wp.y + 24.0), 40.0 - wp.y);
	c *= 0.55 + 0.45 * smoothstep(0.0, 9.0, corner);
	c = lit(c, wp, n);
	ALBEDO = dusty(c, wp);
}
"""

const BOARDS := """
shader_type spatial;
render_mode unshaded, fog_disabled;
varying vec3 wp;
""" + LIGHT + """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float row = floor(wp.z / 2.6); float x = wp.x + hash(vec2(row, 3.0)) * 30.0;
	float seam = min(fract(wp.z / 2.6), fract(x / 17.0) * 6.5);
	vec3 c = vec3(0.330, 0.170, 0.075) * (0.70 + 0.30 * hash(vec2(row, floor(x / 17.0)))) * (0.80 + 0.35 * vnoise(vec2(x * 0.3, wp.z * 3.0)));
	c *= 0.55 + 0.45 * smoothstep(0.0, 0.05, seam);
	// The rug: a road for toy cars
	vec2 r = (wp.xz - vec2(-4.0, -9.0)) / vec2(1.0, 0.62);
	float d = length(r);
	if (d < 23.0) {
		c = mix(vec3(0.080, 0.215, 0.150), vec3(0.105, 0.270, 0.190), step(0.5, fract(d / 5.0)));
		float road = band(d, 12.0, 17.0, 0.08);
		c = mix(c, vec3(0.115, 0.120, 0.145), road);
		float dash_ = band(d, 14.35, 14.65, 0.05) * step(0.5, fract(atan(r.y, r.x) * 7.0));
		c = mix(c, vec3(0.78, 0.70, 0.45), dash_);
		c = mix(c, vec3(0.62, 0.30, 0.14), band(d, 21.6, 23.1, 0.06));
	}
	c *= 0.45 + 0.55 * smoothstep(0.0, 7.0, wp.z + 30.0);
	ALBEDO = dusty(lit(c, wp, vec3(0.0, 1.0, 0.0)), wp);
}
"""

const TOY := """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
varying vec3 wp; varying vec3 n; varying float worn;
""" + LIGHT + """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL); worn = VERTEX.y; }
void fragment() {
	vec3 c = mix(COLOR.rgb, texture(atlas, UV).rgb, COLOR.a);
	float grey = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(vec3(grey), c, 1.15) * 1.25 + 0.012;
	vec3 N = normalize(n); vec3 V = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 o = lit(c, wp, N);
	// Moulded plastic: a soft window glint and a bright edge
	float sun = pow(max(dot(N, normalize(V - SUN)), 0.0), 38.0) * (0.10 + 0.9 * panes(wp));
	float sky = pow(max(dot(N, normalize(V + vec3(-0.5, 0.8, 0.5))), 0.0), 22.0);
	o += vec3(0.55, 0.44, 0.30) * sun + vec3(0.085, 0.100, 0.120) * sky;
	o += vec3(0.090, 0.085, 0.085) * pow(1.0 - max(dot(N, V), 0.0), 3.0);
	ALBEDO = dusty(o, wp);
}
"""

# Flat prints cut from prints.png. INSTANCE_CUSTOM: x y w h of the piece, in 1024ths.
const PRINT := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D prints : source_color, filter_linear_mipmap;
varying vec3 wp; varying flat vec4 cut;
""" + LIGHT + """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; cut = INSTANCE_CUSTOM; }
void fragment() {
	vec3 c = texture(prints, cut.xy + clamp(UV, 0.004, 0.996) * cut.zw).rgb;
	ALBEDO = dusty(lit(c * 0.95, wp, vec3(0.0, 0.0, 1.0)), wp);
}
"""

# Soft darkness: under toys, under shelves, behind furniture. INSTANCE_CUSTOM: x strength, y 0 round / 1 falls away downward
const SHADE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
varying flat vec4 info;
void vertex() { info = INSTANCE_CUSTOM; }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float round_ = smoothstep(1.0, 0.1, length(q));
	float drop = pow(1.0 - UV.y, 1.6) * smoothstep(1.0, 0.94, abs(q.x));
	ALBEDO = vec3(0.020, 0.018, 0.040);
	ALPHA = info.x * mix(round_, drop, info.y);
}
"""

const OUTSIDE := """
shader_type spatial;
render_mode unshaded, fog_disabled;
""" + LIGHT + """
void fragment() {
	vec2 p = vec2(UV.x * 1.25, 1.0 - UV.y);
	vec3 c = mix(vec3(0.72, 0.88, 1.00), vec3(0.20, 0.50, 0.92), smoothstep(0.15, 1.0, p.y));
	vec2 m = p * vec2(3.2, 5.5) + vec2(TIME * 0.010, 0.0);
	float cloud = vnoise(m) * 0.55 + vnoise(m * 2.1 + 5.0) * 0.28 + vnoise(m * 4.3 + 9.0) * 0.17;
	c = mix(c, vec3(1.05, 1.02, 0.97), smoothstep(0.50, 0.72, cloud));
	float tree = 0.20 + 0.10 * vnoise(vec2(p.x * 6.0, 1.0)) + 0.035 * vnoise(vec2(p.x * 22.0, 4.3)) + 0.018 * vnoise(vec2(p.x * 61.0, 2.7)) + 0.16 * exp(-pow((p.x - 1.05) * 4.2, 2.0));
	vec3 leaf = mix(vec3(0.10, 0.27, 0.10), vec3(0.34, 0.50, 0.16), 0.5 * vnoise(p * 17.0 + 3.3) + 0.3 * vnoise(p.yx * 41.0) + 0.2 * vnoise(p * 97.0));
	c = mix(c, leaf, smoothstep(0.012, -0.012, p.y - tree));
	ALBEDO = c * 0.92;
}
"""

const CURTAIN := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec3 wp; varying flat float side;
""" + LIGHT + """
void vertex() {
	side = INSTANCE_CUSTOM.x;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float x = UV.x + 0.012 * sin(TIME * 0.7 + UV.y * 3.0) * UV.y;
	float gather = 1.0 - 0.36 * exp(-pow((UV.y - 0.62) * 4.5, 2.0));
	float edge = side > 0.0 ? 1.0 - x : x;      // measured from the outer hem
	if (edge > gather) discard;
	float fold = sin(edge / gather * 34.0);
	vec3 base = mix(vec3(0.62, 0.15, 0.10), vec3(0.74, 0.60, 0.40), step(0.955, UV.y));
	vec3 c = lit(base * (0.72 + 0.30 * fold), wp, vec3(0.0, 0.0, 1.0));
	c += base * vec3(0.55, 0.42, 0.30) * smoothstep(0.45, 1.0, edge / gather) * (0.8 + 0.2 * fold); // daylight through the cloth
	ALBEDO = dusty(c, wp);
}
"""

# Sunbeams, one per pane column. UV.x runs along the beam from the wall, UV.y across it.
const BEAM := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
varying vec3 wp;
""" + LIGHT + """
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float along = smoothstep(0.0, 0.10, UV.x) * pow(1.0 - UV.x, 0.8);
	float across = smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.90, UV.y);
	float dust = 0.66 + 0.34 * vnoise(vec2(UV.x * 6.0 - TIME * 0.05, UV.y * 9.0 + TIME * 0.03));
	ALBEDO = vec3(0.175, 0.118, 0.056) * along * across * dust;
}
"""

# Dust in the sun. INSTANCE_CUSTOM: phase, speed, size, unused
const MOTES := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
varying float glow;
""" + LIGHT + """
void vertex() {
	float a = INSTANCE_CUSTOM.x * 6.2831853; float t = TIME * (0.12 + INSTANCE_CUSTOM.y * 0.16);
	vec3 at = MODEL_MATRIX[3].xyz + vec3(sin(t + a) * 1.6, sin(t * 0.7 + a * 3.0) * 1.9, cos(t * 0.8 + a) * 0.8);
	glow = (0.16 + 0.84 * panes(at)) * (0.6 + 0.4 * sin(TIME * 0.9 + a * 5.0));
	vec3 p = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * INSTANCE_CUSTOM.z;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.95, 0.74, 0.42) * smoothstep(1.0, 0.0, d) * glow * 0.75;
}
"""

# String lights
const BULB := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
varying flat vec3 tint; varying flat float phase;
void vertex() { tint = INSTANCE_CUSTOM.rgb; phase = INSTANCE_CUSTOM.w; }
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float g = exp(-d * d * 34.0) * 1.7 + pow(max(1.0 - d, 0.0), 2.4) * 0.30;
	ALBEDO = tint * g * (0.80 + 0.20 * sin(TIME * 1.3 + phase * 40.0));
}
"""

# The ruler they fight on. Same box as the arena's floor.
const RULER := """
shader_type spatial;
render_mode fog_disabled;
uniform sampler2D prints : source_color, filter_linear_mipmap;
varying vec3 q; varying vec3 ln;
""" + LIGHT + """
void vertex() { q = VERTEX; ln = NORMAL; }
void fragment() {
	float grain = vnoise(vec2(q.x * 0.35, (abs(ln.y) > 0.5 ? q.z : q.y) * 5.0));
	vec3 c = vec3(0.520, 0.350, 0.165) * (0.78 + 0.34 * grain + 0.05 * sin(q.z * 24.0 + grain * 8.0));
	if (ln.z > 0.5) {
		float x = q.x + 12.0; float top = 0.5 - q.y;
		float w = fwidth(x) + 0.012;
		float whole = abs(fract(x / 1.5 + 0.5) - 0.5) * 1.5; float tenth = abs(fract(x / 0.15 + 0.5) - 0.5) * 0.15; float half_ = abs(fract(x / 0.75 + 0.5) - 0.5) * 0.75;
		float ink = smoothstep(w, 0.0, whole - 0.012) * step(top, 0.44);
		ink = max(ink, smoothstep(w, 0.0, half_ - 0.008) * step(top, 0.32));
		ink = max(ink, smoothstep(w, 0.0, tenth - 0.006) * step(top, 0.20) * 0.8 * (1.0 - smoothstep(0.03, 0.07, w)));
		float i = floor(x / 1.5 + 0.5); vec2 f = vec2((x - i * 1.5) / 0.52 + 0.5, (top - 0.46) / 0.46);
		if (i > 0.5 && i < 15.5 && f.x > 0.0 && f.x < 1.0 && f.y > 0.0 && f.y < 1.0)
			ink = max(ink, 1.0 - texture(prints, (vec2((i - 1.0) * 64.0, 896.0) + f * vec2(64.0, 60.0)) / 1024.0).r);
		c = mix(c, vec3(0.045, 0.030, 0.022), ink * 0.92);
		c = mix(c, vec3(0.60, 0.50, 0.30), smoothstep(0.045, 0.02, top));   // brass strip on the top edge
	}
	ALBEDO = c; ROUGHNESS = 0.55; METALLIC = 0.0; SPECULAR = 0.4;
}
"""

var rng := RandomNumberGenerator.new()
var prints: Texture2D = preload("res://assets/stages/toy_room/prints.png")

func shader_material(code: String, values := {}) -> ShaderMaterial:
	var shader := Shader.new(); shader.code = code
	var m := ShaderMaterial.new(); m.shader = shader
	for key in values: m.set_shader_parameter(key, values[key])
	return m

func add_mesh(title: String, mesh: Mesh, at: Transform3D, material: Material, order := 0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = title; n.mesh = mesh; n.transform = at; n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if order != 0: material.render_priority = order
	add_child(n)
	return n

func quad(title: String, size: Vector2, at: Transform3D, material: Material, order := 0) -> MeshInstance3D:
	var m := QuadMesh.new(); m.size = size
	return add_mesh(title, m, at, material, order)

## rows: [Transform3D, Color custom data]
func many(title: String, mesh: Mesh, rows: Array, material: Material, order := 0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
	mm.mesh = mesh; mm.instance_count = rows.size()
	for i in rows.size():
		mm.set_instance_transform(i, rows[i][0]); mm.set_instance_custom_data(i, rows[i][1])
	var n := MultiMeshInstance3D.new()
	n.name = title; n.multimesh = mm; n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if order != 0: material.render_priority = order
	add_child(n)
	return n

static func at(x: float, y: float, z: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
static func sized(center: Vector3, size: Vector3, yaw := 0.0, roll := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll) * Basis.from_scale(size), center)
static func paint(html: String, kind := 0.0) -> Color:
	var c := Color(html).srgb_to_linear()
	return Color(c.r, c.g, c.b, kind)

var solids: Array = []
var shades: Array = []
var papers: Array = []
func solid(center: Vector3, size: Vector3, html: String, kind := 0.0, yaw := 0.0, roll := 0.0) -> void:
	solids.append([sized(center, size, yaw, roll), paint(html, kind)])
func shade(center: Vector3, size: Vector2, strength: float, lying := true) -> void:
	var b := Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(size.x, size.y, 1)) if lying else Basis.from_scale(Vector3(size.x, size.y, 1))
	shades.append([Transform3D(b, center), Color(strength, 0.0 if lying else 1.0, 0, 0)])
func printed(center: Vector3, size: Vector2, cut: Rect2, roll := 0.0) -> void:
	papers.append([Transform3D(Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(size.x, size.y, 1)), center), Color(cut.position.x / 1024.0, cut.position.y / 1024.0, cut.size.x / 1024.0, cut.size.y / 1024.0)])

func _ready() -> void:
	name = "ToyRoom"
	rng.seed = 1995
	_room()
	_window()
	_shelves()
	_furniture()
	_arena()
	many("Solids", BoxMesh.new(), solids, shader_material(SOLID, {"prints": prints}))
	many("Prints", QuadMesh.new(), papers, shader_material(PRINT, {"prints": prints}))
	many("Shade", QuadMesh.new(), shades, shader_material(SHADE), 1)
	_air()
	_hud_fade()

## Player names and damage sit over the blocks, so the bottom of the picture falls into shade.
func _hud_fade() -> void:
	var g := Gradient.new(); g.set_color(0, Color(0.02, 0.02, 0.05, 0.0)); g.set_color(1, Color(0.02, 0.02, 0.05, 0.86)); g.add_point(0.45, Color(0.02, 0.02, 0.05, 0.66))
	var t := GradientTexture2D.new(); t.gradient = g; t.fill_from = Vector2(0, 0); t.fill_to = Vector2(0, 1); t.width = 4; t.height = 64
	var layer := CanvasLayer.new(); layer.name = "HUDContrast"; layer.layer = 0; add_child(layer)
	var r := TextureRect.new(); r.texture = t; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.stretch_mode = TextureRect.STRETCH_SCALE; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); r.offset_top = -165.0
	layer.add_child(r)

func _room() -> void:
	var paper := shader_material(PAPER)
	quad("BackWall", Vector2(116, 64), at(0, 8, WALL), paper)
	quad("LeftWall", Vector2(110, 64), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-58, 8, 25)), paper)
	quad("RightWall", Vector2(110, 64), Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(58, 8, 25)), paper)
	quad("Ceiling", Vector2(116, 110), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 40, 25)), paper)
	quad("Floor", Vector2(116, 110), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, FLOOR, 25)), shader_material(BOARDS))
	solid(Vector3(0, -9.8, WALL + 0.35), Vector3(116, 0.7, 0.9), "e4ddcd")
	solid(Vector3(0, FLOOR + 1.1, WALL + 0.25), Vector3(116, 2.2, 0.6), "e4ddcd")
	solid(Vector3(0, 39.0, WALL + 0.5), Vector3(116, 2.0, 1.2), "e4ddcd")

func _window() -> void:
	var x := -26.0; var y := 7.0; var w := 19.0; var h := 21.0; var z := WALL + 0.4
	quad("Outside", Vector2(w, h), at(x, y, WALL + 0.15), shader_material(OUTSIDE))
	for side in [-1.0, 1.0]:
		solid(Vector3(x + side * (w * 0.5 + 0.5), y, z), Vector3(1.2, h + 2.4, 1.0), "f0eadc")
		solid(Vector3(x, y + side * (h * 0.5 + 0.5), z), Vector3(w + 2.2, 1.2, 1.0), "f0eadc")
	solid(Vector3(x, y, z), Vector3(0.6, h, 0.6), "f0eadc")
	for dy in [-3.6, 3.6]: solid(Vector3(x, y + dy, z), Vector3(w, 0.5, 0.6), "f0eadc")
	solid(Vector3(x, y - h * 0.5 - 1.2, z + 0.9), Vector3(w + 4.0, 0.6, 3.0), "f0eadc")
	solid(Vector3(x, y + h * 0.5 + 2.6, z + 1.0), Vector3(w + 12.0, 0.45, 0.45), "8a5a2c", 1.0)
	var cloth: Array = []
	for side in [-1.0, 1.0]:
		cloth.append([Transform3D(Basis.from_scale(Vector3(7.5, h + 6.5, 1)), Vector3(x + side * (w * 0.5 + 1.4), y - 0.7, z + 1.1)), Color(side, 0, 0, 0)])
	many("Curtains", QuadMesh.new(), cloth, shader_material(CURTAIN))

## Ten fighters as toys: five to a shelf, each on its own stand with its name on the shelf edge.
func _shelves() -> void:
	var plastic := shader_material(TOY, {"atlas": preload("res://assets/stages/toy_room/toys_atlas.png")})
	var left := -9.0; var right := 41.0; var mid := (left + right) * 0.5
	var stands: Array = []
	var tints := ["2f9c7d", "d6402f", "58a83a", "8b4a2a", "2f5fae", "9c2430", "e07a2a", "7a4bc0", "2f8a52", "c9a35a"]
	for row in 2:
		var y := 1.0 + row * 9.4
		solid(Vector3(mid, y - 0.35, WALL + 2.6), Vector3(right - left, 0.7, 5.0), "a8784a", 1.0)
		shade(Vector3(mid, y - 3.1, WALL + 0.12), Vector2(right - left + 0.6, 4.8), 0.62, false)
		for bx in [left + 2.0, mid, right - 2.0]:
			solid(Vector3(bx, y - 1.5, WALL + 1.6), Vector3(0.5, 1.9, 2.6), "7d4820", 1.0)
		for i in 5:
			var id: String = TOYS[row * 5 + i]
			var x := left + 7.4 + i * 8.9
			var k := 2.55 if id != "ggb" else 2.9
			var turn: float = [0.22, -0.16, 0.30, -0.24, 0.12][(i + row * 2) % 5]
			var tr := Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3.ONE * k), Vector3(x, y + 0.36, WALL + 2.8))
			add_mesh("Toy_" + id, load(ART + id + ".res"), tr, plastic)
			stands.append([Transform3D(Basis.from_scale(Vector3(1.95, 0.36, 1.75)), Vector3(x, y + 0.18, WALL + 2.8)), paint(tints[row * 5 + i])])
			shade(Vector3(x, y + 0.03, WALL + 2.9), Vector2(5.6, 4.6), 0.75)
			shade(Vector3(x + 0.6, y + 0.385, WALL + 2.8), Vector2(3.0, 2.6), 0.55)
			var n := row * 5 + i
			printed(Vector3(x, y - 0.35, WALL + 5.13), Vector2(4.6, 0.62), Rect2((n % 2) * 512, 320 + (n / 2) * 64, 512, 64))
	var disc := CylinderMesh.new(); disc.top_radius = 1.0; disc.bottom_radius = 1.08; disc.height = 1.0; disc.radial_segments = 24; disc.rings = 1
	many("Stands", disc, stands, shader_material(SOLID, {"prints": prints}))
	# Books at the shelf ends
	var spines := ["7c2f28", "2c5a7a", "c08a2c", "3f6a45", "5a3f74", "b9562c"]
	for row in 2:
		var x := left + 0.7
		for i in 4:
			var h := rng.randf_range(3.6, 5.4); var w := rng.randf_range(0.6, 0.95)
			solid(Vector3(x + w * 0.5, 1.0 + row * 9.4 + h * 0.5, WALL + 2.4), Vector3(w, h, 3.2), spines[(i + row * 3) % 6], 2.0)
			x += w + 0.04

func _furniture() -> void:
	# Bed along the right wall
	solid(Vector3(37, -19.6, -17.5), Vector3(40, 3.0, 23), "8d5426", 1.0)
	solid(Vector3(37, -16.2, -17.5), Vector3(39, 4.0, 22), "d8cdb6")
	solid(Vector3(35, -14.3, -17.3), Vector3(36, 1.6, 23.2), "ffffff", 3.0)
	solid(Vector3(35, -16.6, -5.6), Vector3(36, 5.4, 0.6), "ffffff", 3.0)
	solid(Vector3(17.0, -15.5, -17.5), Vector3(1.6, 13.0, 24), "8d5426", 1.0)
	solid(Vector3(51, -12.0, -20), Vector3(7, 3.0, 12), "e9e2d2", 0.0, 0.1)
	shade(Vector3(36, -23.9, -5.0), Vector2(46, 9), 0.75)
	# Toy chest under the window, lid open
	solid(Vector3(-32, -19.4, -23.5), Vector3(19, 9.0, 10), "2f6f8f")
	solid(Vector3(-32, -14.6, -23.5), Vector3(19.6, 0.7, 10.6), "e0b04a")
	solid(Vector3(-32, -10.6, -28.6), Vector3(19.6, 8.2, 0.8), "2f6f8f")
	shade(Vector3(-32, -23.9, -19.0), Vector2(27, 14), 0.75)
	for i in 4: solids.append([sized(Vector3(-37.4 + i * 3.6, -19.2, -18.3), Vector3(3.0, 3.0, 0.5), 0.0, [0.05, -0.06, 0.04, -0.03][i]), Color(1, 1, 1, 4.0 + i / 100.0)])
	# Blocks and crayons left on the floor
	for row in [[-13.0, 0.0, -20.5, 0.4, 8], [-9.2, 0.0, -21.5, -0.3, 9], [-11.2, 4.0, -21.0, 0.15, 10], [6.0, 0.0, -22.5, 0.6, 11]]:
		solids.append([sized(Vector3(row[0], FLOOR + 1.9 + row[1], row[2]), Vector3(3.8, 3.8, 3.8), row[3]), Color(1, 1, 1, 4.0 + row[4] / 100.0)])
		if row[1] == 0.0: shade(Vector3(row[0], -23.9, row[2] + 0.4), Vector2(7.0, 6.6), 0.7)
	for row in [[0.5, -14.0, 0.5, "d8402e"], [3.2, -12.0, -0.7, "2f7fc4"], [-3.0, -11.0, 1.2, "e8b030"]]:
		solid(Vector3(row[0], FLOOR + 0.45, row[1]), Vector3(6.0, 0.8, 0.8), row[3], 0.0, row[2])
	# The kid's drawings, taped over the bed
	for i in 4:
		var px := 21.0 + i * 6.0; var roll: float = [0.06, -0.05, 0.03, -0.07][i]
		printed(Vector3(px, -5.1 + [0.2, -0.3, 0.1, -0.2][i], WALL + 0.14), Vector2(4.7, 5.9), Rect2(i * 256, 0, 256, 320), roll)
		solid(Vector3(px, -2.3 + [0.2, -0.3, 0.1, -0.2][i], WALL + 0.17), Vector3(1.4, 0.5, 0.04), "e6d79a", 0.0, 0.0, roll * 3.0)

## The arena floor drawn as a ruler, and what holds it up.
func _arena() -> void:
	for row in preload("res://scripts/stage_layouts.gd").surfaces("toy_room"):
		var b := BoxMesh.new(); b.size = row[1]
		add_mesh("Ruler", b, at(row[0].x, row[0].y, row[0].z), shader_material(RULER, {"prints": prints}))
	for side in [-1.0, 1.0]:
		var x: float = side * 7.6; var y := -1.07
		var letters := [0, 1, 2, 3] if side < 0 else [4, 5, 6, 7]     # NOUS on the left; the right starts LEGENDS
		for i in 4:
			var s := 3.5
			solids.append([sized(Vector3(x + [0.0, 0.22, -0.18, 0.1][i] * side, y - s * 0.5, -0.5), Vector3(s, s, s), [0.10, -0.16, 0.22, -0.08][i] * side), Color(1, 1, 1, 4.0 + letters[i] / 100.0)])
			y -= s
		for i in 5:
			var h := (y - FLOOR) / float(5 - i)
			solid(Vector3(x + [0.3, -0.4, 0.2, -0.2, 0.0][i], y - h * 0.5, -0.6), Vector3(7.4 + i * 0.35, h - 0.05, 5.4), ["7c2f28", "2c5a7a", "c08a2c", "3f6a45", "5a3f74"][(i + (2 if side > 0 else 0)) % 5], 0.0, [0.12, -0.1, 0.06, -0.05, 0.02][i])
			y -= h

func _air() -> void:
	# Sunbeams from the pane shapes on the wall back toward the window
	var sun := Vector3(0.800, -0.360, -0.480)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for col in [-3.0, 10.6, 24.2]:
		for half in 2:
			var x: float = col + 3.0 + half * 6.0
			var a := Vector3(x - 20.0 * 0.16, 20.0, WALL + 0.5); var b := Vector3(x + 18.0 * 0.16, -18.0, WALL + 0.5)
			var back := -sun * 54.0
			for p in [[a, Vector2(0, 0)], [b, Vector2(0, 1)], [b + back, Vector2(1, 1)], [a, Vector2(0, 0)], [b + back, Vector2(1, 1)], [a + back, Vector2(1, 0)]]:
				st.set_uv(p[1]); st.add_vertex(p[0])
	add_mesh("Sunbeams", st.commit(), Transform3D.IDENTITY, shader_material(BEAM), 3)
	var dust: Array = []
	for i in 90:
		dust.append([at(rng.randf_range(-30, 40), rng.randf_range(-16, 20), rng.randf_range(-26, -3)), Color(rng.randf(), rng.randf(), rng.randf_range(0.10, 0.26), 0)])
	var motes := many("Dust", QuadMesh.new(), dust, shader_material(MOTES), 4)
	motes.custom_aabb = AABB(Vector3(-40, -24, -32), Vector3(90, 54, 36))
	# String lights along the top shelf and up to the corner
	var bulbs: Array = []; var tints := [Color(1.0, 0.62, 0.22), Color(1.0, 0.30, 0.20), Color(0.35, 0.75, 1.0), Color(0.55, 1.0, 0.45)]
	for i in 26:
		var u := i / 25.0; var x := lerpf(-13.0, 45.0, u)
		var y := 21.5 - 2.6 * absf(sin(u * PI * 4.0))
		var c: Color = tints[i % 4]
		bulbs.append([Transform3D(Basis.from_scale(Vector3.ONE * 2.1), Vector3(x, y, WALL + 1.2)), Color(c.r, c.g, c.b, rng.randf())])
	many("StringLights", QuadMesh.new(), bulbs, shader_material(BULB), 2)
