shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// Lights the gold painted into his suit: the hood ring, the belt, the boot trim and the stripes.
// The fur is the same hue but paler, so it is keyed out by saturation.
uniform sampler2D tex : filter_linear_mipmap;
uniform float power = 0.0;
void vertex() { VERTEX += NORMAL * 0.002; }
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float sat = (c.r - c.b) / max(c.r, 0.001);
	float gold = smoothstep(0.76, 0.88, sat) * smoothstep(0.50, 0.66, c.g / max(c.r, 0.001)) * smoothstep(0.55, 0.75, c.r);
	ALBEDO = vec3(1.0, 0.90, 0.55) * gold * power;
}
