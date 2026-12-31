shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// Second pass over his body: the magenta and violet squares printed on the cloak, the chest
// emblem and the tag light up, in bands that crawl up the cloth.
uniform sampler2D tex : source_color, filter_nearest;
uniform float power = 0.0;
void vertex() { VERTEX += NORMAL * 0.002; }
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float top = max(c.r, max(c.g, c.b));
	float low = min(c.r, min(c.g, c.b));
	float pink = smoothstep(0.10, 0.30, top - low) * step(c.g, min(c.r, c.b) + 0.015);
	float band = step(0.5, fract(UV.y * 31.0 - TIME * 2.2));
	float jump = step(0.9, fract(TIME * 3.1 + floor(UV.y * 9.0) * 0.37));
	ALBEDO = c * (2.2 + 1.6 * band) + vec3(0.25, 0.0, 0.3) * jump;
	ALPHA = clamp(pink * power * (0.55 + 0.45 * band), 0.0, 1.0);
}
