shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
// UV.x runs along the headband from her left ear (0) to her right ear (1).
uniform float at = -1.0;
uniform vec4 tint : source_color = vec4(0.36, 0.95, 1.0, 1.0);
void vertex() { VERTEX += NORMAL * 0.0025; }
void fragment() {
	float d = (UV.x - at) + (UV.y - 0.5) * 0.05;
	float tail = d < 0.0 ? 0.17 : 0.05;             // sharp front, soft tail
	float glow = exp(-d * d / (tail * tail));
	float core = exp(-d * d / 0.0009);
	ALBEDO = mix(tint.rgb, vec3(1.0), core);
	ALPHA = clamp(glow * 0.95, 0.0, 1.0);
}
