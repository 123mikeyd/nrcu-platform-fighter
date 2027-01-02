shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
// Sidbin's lenses. power: the prismatic Blind Side cue. flash: About Face, white.
uniform float power = 0.0;
uniform float flash = 0.0;
void fragment() {
	float band = fract(UV.x * 2.0 + UV.y * 1.3 + TIME * 0.9);
	vec3 teal = vec3(0.25, 1.0, 0.92);
	vec3 mauve = vec3(0.95, 0.45, 1.0);
	vec3 lav = vec3(0.80, 0.78, 1.0);
	vec3 c = band < 0.33 ? mix(teal, mauve, band * 3.0) : (band < 0.66 ? mix(mauve, lav, (band - 0.33) * 3.0) : mix(lav, teal, (band - 0.66) * 3.0));
	c = mix(c, vec3(1.0), 0.12 + 0.12 * sin(TIME * 9.0));
	ALBEDO = mix(c, vec3(1.0), clamp(flash, 0.0, 1.0));
	ALPHA = clamp(max(power, flash), 0.0, 1.0);
}
