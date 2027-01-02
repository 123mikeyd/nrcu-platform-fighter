shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// Lights the magenta piping and the cyan collar mark that are painted into his clothes.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float power = 0.0;
void vertex() { VERTEX += NORMAL * 0.002; }
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float pink = smoothstep(0.10, 0.32, c.r - c.g) * smoothstep(0.02, 0.16, c.b - c.g);
	float blue = smoothstep(0.12, 0.30, c.b - c.r) * smoothstep(0.10, 0.28, c.g - c.r);
	ALBEDO = (vec3(1.0, 0.12, 0.50) * pink + vec3(0.25, 0.85, 1.0) * blue) * power;
}
