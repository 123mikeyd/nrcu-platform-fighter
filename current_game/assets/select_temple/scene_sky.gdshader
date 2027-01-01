shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The sky behind the colonnade at dusk: nearly black-blue overhead, a dim violet band at the horizon, stars, far hills.
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	float h = 1.0 - UV.y;
	vec3 low = vec3(0.30, 0.17, 0.33);
	vec3 mid = vec3(0.075, 0.075, 0.25);
	vec3 top = vec3(0.012, 0.018, 0.075);
	vec3 c = mix(low, mid, smoothstep(0.10, 0.34, h));
	c = mix(c, top, smoothstep(0.3, 0.9, h));
	vec2 g = UV * vec2(150.0, 60.0);
	vec2 id = floor(g);
	float r = hash(id);
	vec2 at = fract(g) - 0.5 - (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.6;
	float star = step(0.965, r) * smoothstep(0.17, 0.0, length(at));
	star *= (0.6 + 0.4 * sin(TIME * (0.6 + r * 2.0) + r * 40.0)) * smoothstep(0.18, 0.45, h);
	c += vec3(0.85, 0.9, 1.0) * star;
	float hill = 0.105 + 0.03 * sin(UV.x * 9.0) + 0.016 * sin(UV.x * 23.0 + 1.3) + 0.008 * sin(UV.x * 61.0);
	c = mix(vec3(0.008, 0.01, 0.03), c, smoothstep(hill - 0.003, hill + 0.003, h));
	ALBEDO = c;
}
