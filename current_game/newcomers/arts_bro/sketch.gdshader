shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque, shadows_disabled;
// The Living Sketch: Arts Bro as a line drawing in the colours of his mask. Outlines, loose
// hatching, lines that never sit still, and the mask painted in full.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float clock = 0.0;
uniform float fade = 1.0;
uniform float flash = 0.0;
varying float height;
void vertex() {
	float t = floor(clock * 9.0);
	VERTEX += NORMAL * 0.006 * sin(dot(VERTEX, vec3(37.0, 17.0, 29.0)) + t * 1.7);
	height = VERTEX.y;
}
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	float mask = smoothstep(0.16, 0.40, sat);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.5);
	float t = floor(clock * 9.0);
	float hatch = step(0.70, fract((FRAGCOORD.x + FRAGCOORD.y * 0.55 + t * 3.0) / 8.0));
	vec3 low = vec3(0.25, 0.85, 1.0); vec3 mid = vec3(0.62, 0.38, 1.0); vec3 high = vec3(1.0, 0.32, 0.80);
	float g = clamp(height / 1.7, 0.0, 1.0);
	vec3 line = g < 0.5 ? mix(low, mid, g * 2.0) : mix(mid, high, g * 2.0 - 1.0);
	float a = clamp(smoothstep(0.25, 0.75, rim) * 0.95 + hatch * 0.16 + 0.05, 0.0, 1.0);
	ALBEDO = mix(line, c * 1.8, mask) + vec3(flash);
	ALPHA = clamp(mix(a, 1.0, mask) + flash * 0.5, 0.0, 1.0) * fade;
}
