shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Light that is added to the picture (the renderer has no fog to catch it):
//   ring == 0   a shaft of light from above: soft edges, streaks along its length, slowly drifting
//   ring > 0    a glowing ring on a flat quad, the ring's radius as a share of the quad
//   ring < 0    a soft round glow that fills the quad (the bloom round a fire or a ring, a pool on the floor)
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec3 colour : source_color = vec3(0.55, 0.62, 1.0);
uniform float strength = 0.2;
uniform float seed = 0.0;
uniform float ring = 0.0;
void fragment() {
	float a;
	if (ring > 0.0) {
		float d = length(UV - 0.5) * 2.0;
		a = smoothstep(0.16, 0.0, abs(d - ring)) + 0.35 * smoothstep(1.0, 0.1, d);
	} else if (ring < 0.0) {
		float d = length(UV - 0.5) * 2.0;
		a = smoothstep(1.0, 0.0, d);
		a *= a;
	} else {
		float across = smoothstep(0.5, 0.0, abs(UV.x - 0.5));
		float along = smoothstep(1.0, 0.3, UV.y) * smoothstep(0.0, 0.1, UV.y);
		float streak = texture(noise, vec2(UV.x * 1.6 + seed, UV.y * 0.08 + seed + TIME * 0.004)).r;
		float drift = texture(noise, vec2(UV.x * 0.4 + seed * 2.0 + TIME * 0.01, UV.y * 0.3 - TIME * 0.015)).r;
		a = pow(across, 1.5) * along * (0.35 + 0.9 * streak) * (0.7 + 0.5 * drift);
	}
	ALBEDO = colour * a * strength;
}
