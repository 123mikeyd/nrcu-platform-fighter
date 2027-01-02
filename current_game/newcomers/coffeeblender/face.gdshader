shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix, shadows_disabled;
// CoffeeBlender's LED face while Buzzed (1) and in the Crash (2). Drawn on a patch that lies on the glass
// over the painted face. p is in metres on the glass: x toward the spout, y up, (0, 0) the middle of the face.
uniform int mood = 1;
uniform float show = 0.0;
uniform float clock = 0.0;
uniform vec3 band : source_color = vec3(0.17, 0.09, 0.055);
uniform vec3 led : source_color = vec3(0.30, 0.90, 1.0);
uniform float energy = 1.0;

float line(float d, float w) { return 1.0 - smoothstep(w, w + 0.005, abs(d)); }
float dot_(vec2 p, float r) { return 1.0 - smoothstep(r, r + 0.005, length(p)); }

void fragment() {
	vec2 p = (UV - 0.5) * vec2(0.46, 0.27);
	float edge = smoothstep(0.0, 0.035, 0.23 - abs(p.x)) * smoothstep(0.0, 0.025, 0.135 - abs(p.y));
	float g = 0.0;
	if (mood == 1) {
		// wide round eyes with darting pupils, a zig-zag grin, all of it shaking
		p += vec2(sin(clock * 83.0), sin(clock * 67.0)) * 0.004;
		for (int i = 0; i < 2; i++) {
			vec2 e = p - vec2(i == 0 ? -0.105 : 0.105, 0.038);
			g = max(g, line(length(e) - 0.044, 0.011));
			g = max(g, dot_(e - vec2(sin(clock * 29.0) * 0.009, cos(clock * 23.0) * 0.005), 0.018));
		}
		float zig = abs(fract(p.x / 0.05 + 0.25) - 0.5) * 2.0;
		g = max(g, line(p.y - (-0.080 + zig * 0.032), 0.011) * step(abs(p.x), 0.10));
	} else {
		// spiral eyes turning slowly, a wobbly mouth
		for (int i = 0; i < 2; i++) {
			vec2 e = p - vec2(i == 0 ? -0.105 : 0.105, 0.038);
			float r = length(e);
			float a = atan(e.y, e.x) * (i == 0 ? 1.0 : -1.0);
			float f = fract(r / 0.024 - a / 6.2831853 + clock * 0.8);
			g = max(g, (1.0 - smoothstep(0.17, 0.30, abs(f - 0.5))) * (1.0 - smoothstep(0.050, 0.055, r)));
		}
		g = max(g, line(p.y - (-0.070 + 0.011 * sin(p.x * 95.0 + clock * 2.5)), 0.0075) * step(abs(p.x), 0.085));
	}
	ALBEDO = mix(band, led * energy, clamp(g, 0.0, 1.0));
	ALPHA = edge * show;
}
