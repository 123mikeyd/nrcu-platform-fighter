shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// Lights the gold star-flowers printed on Tinuviel's gown. `print` is her own texture; gold is
// picked out by colour, so skin, hair and the blue cloth stay dark.
uniform sampler2D print : source_color, filter_linear_mipmap;
uniform float level = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 0.78, 0.36, 1.0);
void vertex() { VERTEX += NORMAL * 0.0015; }
void fragment() {
	vec3 c = texture(print, UV).rgb;
	float gold = smoothstep(1.30, 1.62, c.g / max(c.b, 0.02)) * smoothstep(0.10, 0.24, c.r - c.b);
	ALBEDO = tint.rgb * gold * level;
}
