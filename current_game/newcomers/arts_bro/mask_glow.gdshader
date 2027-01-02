shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// Lights only the painted mask: the one part of his texture that has any colour in it.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float energy = 0.3;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_mix = 0.0;
void vertex() { VERTEX += NORMAL * 0.0015; }
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	float m = smoothstep(0.16, 0.40, sat);
	ALBEDO = mix(c, tint.rgb, tint_mix) * m * energy;
}
