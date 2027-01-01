extends RefCounted
# Gille's status light is something he wears: the folded cuff of his beanie. It is dull grey while he is
# "away", the green comes round it from the back of his head to his brow over the second he stands still,
# and it is lit green while he is "online". Nothing floats: both pieces below are his own body mesh drawn a
# second time through a shader that keeps only a part of it, so they bend, turn and hide with him.
#   Cuff   the triangles of his head, drawn only inside the band of the cuff (rest height and the dark knit
#          of the texture decide; skin and hair are left out). The vertices are the body's own, unmoved: the
#          few millimetres that lift it clear of the beanie are added in the shader, not in the mesh.
#   Wave   his whole body, drawn only in a thin level band. It climbs him in the last third of the second
#          and meets the cuff as it lights; when a special spends the green it runs down him and is gone.
# Built per fighter; nothing here is kept in a static.

const BAND_LOW := 1.266      # rest height of the cuff's lower edge at the middle of his head, metres
const BAND_HIGH := 1.368     # and of the fold above it
const BAND_TILT := Vector2(0.40, 0.36)      # how much each edge rises toward his brow, per metre forward (measured on the knit)
const SPAN := Vector2(-0.155, 0.200)        # rest depth of the back and the front of the cuff: the fill runs between
const CROWN := Vector3(0.0, 1.50, 0.015)    # the top of the beanie at rest
const KNIT_CUT := 0.26       # texture brighter than this is skin, not beanie
const RISE_FROM := 0.68      # share of the second after which the wave starts up him
const DRAIN_TIME := 0.17     # seconds the spent green takes to run down him
const WHITE := Color(0.86, 1.0, 0.90)
const AWAY := Color(0.44, 0.45, 0.46)      # the cuff while he is grey: a dull knit grey, lit like the rest of him

const CUFF_CODE := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D knit : source_color, filter_linear_mipmap;
uniform vec4 band;
uniform vec2 span;
uniform float knit_cut = 0.26;
uniform float grow = 0.004;
uniform float fill = 0.0;
uniform float lit = 0.0;
uniform float flash = 0.0;
uniform float beat = 0.0;
uniform vec3 grey : source_color;
uniform vec3 green : source_color;
uniform vec3 white : source_color;
varying vec2 rest;
void vertex() {
	rest = UV2;
	VERTEX += NORMAL * grow;
}
void fragment() {
	float low = band.x + band.z * rest.y;
	float high = band.y + band.w * rest.y;
	if (rest.x < low || rest.x > high) discard;
	vec3 cloth = texture(knit, UV).rgb;
	float shade = dot(cloth, vec3(0.299, 0.587, 0.114));
	if (shade > knit_cut || cloth.r - cloth.b > 0.07) discard;      // skin, brow and hair are warm; the knit is not
	float rib = mix(0.70, 1.12, smoothstep(0.015, 0.14, shade));
	float round_him = clamp((rest.y - span.x) / (span.y - span.x), 0.0, 1.0);
	float on = step(0.001, fill) * (1.0 - smoothstep(fill - 0.05, fill + 0.02, round_him * 0.98));
	on = max(on, lit);
	vec3 half_lit = mix(grey, green, 0.55);
	// Lit, it is nearly all its own light, and kept under full brightness: brighter than this the green
	// burns out towards white and blue-green, and reads less as green from far away.
	ALBEDO = mix(grey, mix(half_lit, green * 0.12, lit), on) * rib;
	ROUGHNESS = 0.92;
	SPECULAR = 0.1;
	EMISSION = green * rib * on * mix(0.14, 0.80 + 0.10 * beat, lit) + white * flash * 1.2;
}
"""

const HALO_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform sampler2D knit : source_color, filter_linear_mipmap;
uniform vec4 band;
uniform float knit_cut = 0.26;
uniform float grow = 0.022;
uniform float lit = 0.0;
uniform float flash = 0.0;
uniform float beat = 0.0;
uniform vec3 green : source_color;
varying vec2 rest;
void vertex() {
	rest = UV2;
	VERTEX += NORMAL * grow;
}
void fragment() {
	float low = band.x + band.z * rest.y;
	float high = band.y + band.w * rest.y;
	float glow = max(lit * (0.10 + 0.05 * beat), flash * 0.5);
	if (rest.x < low || rest.x > high || glow < 0.01) discard;
	vec3 cloth = texture(knit, UV).rgb;
	if (dot(cloth, vec3(0.299, 0.587, 0.114)) > knit_cut || cloth.r - cloth.b > 0.07) discard;
	ALBEDO = green;
	ALPHA = glow;
}
"""

const WAVE_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform float level = 0.0;
uniform float width = 0.13;
uniform float strength = 0.0;
uniform float grow = 0.007;
uniform vec3 green : source_color;
varying float height;
void vertex() {
	VERTEX += NORMAL * grow;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	float d = abs(height - level) / width;
	if (d > 1.0 || strength < 0.01) discard;
	ALBEDO = green;
	ALPHA = (1.0 - d * d) * strength;
}
"""

var actor
var cuff: MeshInstance3D
var wave: MeshInstance3D
var paint: ShaderMaterial        # the cuff
var halo: ShaderMaterial         # its glow
var band: ShaderMaterial         # the wave
var fill := 0.0                  # 0-1: how far round the cuff the green has come
var lit := false                 # the cuff is fully green
var flash := 0.0                 # the white kick as it lights or empties
var drain := -1.0                # seconds since a special spent the green, or -1
var level := 0.0                 # world height of the wave
var strength := 0.0
var triangles := 0               # triangles of his head the cuff is cut from
var _head := -1
var _head_rest := Transform3D.IDENTITY

func _material(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var m := ShaderMaterial.new()
	m.shader = shader
	return m

# Cuts the cuff out of his own body mesh. Returns false (and he has no light) only if the mesh cannot be read.
func build(a, green: Color) -> bool:
	actor = a
	var sk: Skeleton3D = a.skeleton
	var body: MeshInstance3D
	for m in a.model.find_children("*", "MeshInstance3D", true, false):
		if m.skin != null and m.mesh != null and m.mesh.get_surface_count() > 0: body = m; break
	if body == null: return false
	_head = sk.find_bone(a.H + "Head")
	_head_rest = sk.get_bone_global_rest(_head)
	var bind := -1
	for i in body.skin.get_bind_count():
		if body.skin.get_bind_name(i) == a.H + "Head" or (body.skin.get_bind_name(i) == "" and body.skin.get_bind_bone(i) == _head): bind = i
	var src: Array = body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	if v.is_empty() or bind < 0 or src[Mesh.ARRAY_INDEX] == null or src[Mesh.ARRAY_BONES] == null: return false
	var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array = src[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = src[Mesh.ARRAY_WEIGHTS]
	var per: int = bones.size() / v.size()
	# which vertices belong to his head
	var on_head := PackedByteArray(); on_head.resize(v.size())
	for i in v.size():
		var w := 0.0
		for k in per:
			if bones[i * per + k] == bind: w += weights[i * per + k]
		on_head[i] = 1 if w > 0.5 else 0
	var remap := {}
	var out_v := PackedVector3Array(); var out_n := PackedVector3Array(); var out_uv := PackedVector2Array(); var out_rest := PackedVector2Array()
	var out_b := PackedInt32Array(); var out_w := PackedFloat32Array(); var out_i := PackedInt32Array()
	var normals: PackedVector3Array = src[Mesh.ARRAY_NORMAL]; var uvs: PackedVector2Array = src[Mesh.ARRAY_TEX_UV]
	for t in range(0, idx.size(), 3):
		if on_head[idx[t]] + on_head[idx[t + 1]] + on_head[idx[t + 2]] < 3: continue
		if maxf(v[idx[t]].y, maxf(v[idx[t + 1]].y, v[idx[t + 2]].y)) < BAND_LOW - 0.05: continue      # chin and neck: never in the band
		for c in 3:
			var i: int = idx[t + c]
			if not remap.has(i):
				remap[i] = out_v.size()
				out_v.append(v[i]); out_n.append(normals[i]); out_uv.append(uvs[i]); out_rest.append(Vector2(v[i].y, v[i].z))
				for k in per:
					out_b.append(bones[i * per + k]); out_w.append(weights[i * per + k])
			out_i.append(remap[i])
	if out_i.is_empty(): return false
	triangles = out_i.size() / 3
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out_v; arrays[Mesh.ARRAY_NORMAL] = out_n; arrays[Mesh.ARRAY_TEX_UV] = out_uv; arrays[Mesh.ARRAY_TEX_UV2] = out_rest
	arrays[Mesh.ARRAY_BONES] = out_b; arrays[Mesh.ARRAY_WEIGHTS] = out_w; arrays[Mesh.ARRAY_INDEX] = out_i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	var knit: Texture2D
	var skin_mat = body.get_active_material(0)
	if skin_mat is BaseMaterial3D: knit = skin_mat.albedo_texture
	paint = _material(CUFF_CODE); halo = _material(HALO_CODE); band = _material(WAVE_CODE)
	var edges := Vector4(BAND_LOW, BAND_HIGH, BAND_TILT.x, BAND_TILT.y)
	for m in [paint, halo]:
		m.set_shader_parameter("knit", knit)
		m.set_shader_parameter("band", edges)
		m.set_shader_parameter("knit_cut", KNIT_CUT if knit != null else 9.0)
		m.set_shader_parameter("green", green)
	paint.set_shader_parameter("span", SPAN)
	paint.set_shader_parameter("grey", AWAY)
	paint.set_shader_parameter("white", WHITE)
	paint.next_pass = halo
	band.set_shader_parameter("green", green)
	cuff = _piece("StatusCuff", mesh, paint, body)
	wave = _piece("StatusWave", body.mesh, band, body)
	wave.visible = false
	show_state(0.0, false, 0.0)
	return true

func _piece(id: String, mesh: Mesh, mat: Material, body: MeshInstance3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = id
	node.mesh = mesh
	node.skin = body.skin
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = body.layers
	body.get_parent().add_child(node)
	node.transform = body.transform
	node.skeleton = body.skeleton
	return node

# The top of his beanie, in the world.
func crown() -> Vector3:
	var sk: Skeleton3D = actor.skeleton
	return sk.global_transform * (sk.get_bone_global_pose(_head) * _head_rest.affine_inverse() * CROWN)

# Once a tick. part: 0-1 of the second he has stood still; green: he is online.
func show_state(part: float, green: bool, dt: float) -> void:
	if cuff == null: return
	flash = maxf(0.0, flash - dt * 5.0)
	lit = green
	fill = 1.0 if green else clampf(part, 0.0, 1.0) * 0.92      # never all the way round before he is green
	var beat: float = 0.5 + 0.5 * sin(actor.frame_clock * 5.0)
	paint.set_shader_parameter("fill", fill)
	paint.set_shader_parameter("lit", 1.0 if lit else 0.0)
	paint.set_shader_parameter("flash", flash)
	paint.set_shader_parameter("beat", beat)
	halo.set_shader_parameter("lit", 1.0 if lit else 0.0)
	halo.set_shader_parameter("flash", flash)
	halo.set_shader_parameter("beat", beat)
	var feet: float = actor.global_position.y
	var top: float = crown().y - 0.07
	strength = 0.0
	if drain >= 0.0:
		drain += dt
		var u := drain / DRAIN_TIME
		if u >= 1.0: drain = -1.0
		else:
			level = lerpf(top, feet + 0.05, u); strength = 1.0 - 0.45 * u
	elif not green and part > RISE_FROM:
		var u := (part - RISE_FROM) / (1.0 - RISE_FROM)
		level = lerpf(feet + 0.05, top, u); strength = 0.40 + 0.40 * u
	wave.visible = strength > 0.0
	if wave.visible:
		band.set_shader_parameter("level", level)
		band.set_shader_parameter("strength", strength)

func kick() -> void:      # the instant it lights
	flash = 1.0

func spend() -> void:     # a special took the green: the cuff empties with a white kick and the green runs down him
	flash = 1.0
	drain = 0.0

func clear() -> void:     # hit, stock lost, new match: nothing is left running
	flash = 0.0
	drain = -1.0
	strength = 0.0
	if wave != null: wave.visible = false
