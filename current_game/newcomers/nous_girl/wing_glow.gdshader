shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// Hermes armour (costume 05). The model's second UV set marks what lights up:
// UV2.y = how strongly (0 on most of the body), UV2.x = where along the cap the vertex is, from her left wing (0)
// to her right wing (1), or -1 on the parts that pulse instead (boot wings, the wings of the caduceus).
uniform float at = -1.0;        // the light on its way across her cap on every beat, as it crossed her headband
uniform vec4 tint : source_color = vec4(0.36, 0.95, 1.0, 1.0);
uniform float pulse = 0.0;      // as her hip lights pulsed
void vertex() { VERTEX += NORMAL * 0.002; }
void fragment() {
	float d = UV2.x - at;
	float tail = d < 0.0 ? 0.30 : 0.10;
	float sweep = step(-0.5, UV2.x) * exp(-d * d / (tail * tail));
	float glow = step(UV2.x, -0.5) * pulse;
	ALBEDO = tint.rgb * UV2.y * (sweep * 1.5 + glow);
}
