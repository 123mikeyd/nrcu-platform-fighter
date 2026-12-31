shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// The Echo: scan lines of two colours, bright at the edges, brighter when it can act.
uniform float power = 0.0;
uniform vec4 warm : source_color = vec4(1.0, 0.25, 0.85, 1.0);
uniform vec4 cold : source_color = vec4(0.25, 0.95, 1.0, 1.0);
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.4);
	float row = step(0.5, fract(FRAGCOORD.y * 0.20 - TIME * 5.0));
	float slip = step(0.93, fract(FRAGCOORD.y * 0.013 + TIME * 1.7));
	vec3 c = mix(cold.rgb, warm.rgb, clamp(rim * 1.3 + slip, 0.0, 1.0));
	ALBEDO = c;
	ALPHA = clamp(power * (0.16 + 0.84 * rim) * mix(0.45, 1.0, row) + power * slip * 0.35, 0.0, 1.0);
}
