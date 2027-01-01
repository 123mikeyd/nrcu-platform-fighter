shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
// Emo's Heavy Sigh: a pale cone of breath, thin at the mouth and fading out at the far end, with bands drifting along it.
uniform vec4 tint : source_color = vec4(0.76, 0.84, 0.95, 0.30);
uniform float power = 1.0;
varying float along;
varying float edge;
void vertex() {
	along = 0.5 - VERTEX.y;
	edge = abs(dot(normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), vec3(0.0, 0.0, 1.0)));
}
void fragment() {
	float band = 0.62 + 0.38 * sin(along * 20.0 - TIME * 24.0 + UV.x * 12.566);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * power * smoothstep(0.0, 0.10, along) * (1.0 - smoothstep(0.50, 1.0, along)) * band * (0.35 + 0.65 * edge);
}
