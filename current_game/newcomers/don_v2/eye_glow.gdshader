shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// Lights the red lens of his eyepiece, which is painted into the body texture. Nothing else on him is that red.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float power = 0.0;
void vertex() { VERTEX += NORMAL * 0.003; }
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float red = smoothstep(0.16, 0.36, c.r - 4.0 * max(c.g, c.b));
	ALBEDO = vec3(1.0, 0.22, 0.10) * red * power;
}
