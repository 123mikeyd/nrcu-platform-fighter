shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// A brazier's fire is three of these sheets laid over each other: a wide red outer one, a middle one and a small hot
// core, each cut from scrolling noise at its own speed. Added together the middle burns yellow-white.
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float power = 1.0;    // 1 at rest; more while the brazier surges
uniform float seed = 0.0;
uniform float speed = 1.0;
uniform float heat = 0.0;     // 0: the outer sheet; 1: the core
void fragment() {
	float y = 1.0 - UV.y;      // 0 at the bowl, 1 at the tip
	float t = TIME * speed;
	float n = texture(noise, vec2(UV.x * 0.6 + seed, UV.y * 0.7 + t * 0.9)).r;
	float n2 = texture(noise, vec2(UV.x * 1.3 - seed * 1.7, UV.y * 1.2 + t * 1.6)).r;
	float sway = (n - 0.5) * 0.55 * y + sin(t * 2.3 + seed * 20.0) * 0.06 * y;
	float x = (UV.x - 0.5) * 2.0 + sway;
	float width = mix(0.86, 0.10, pow(y, 0.9));
	float body = smoothstep(width, width * 0.2, abs(x));
	float lick = smoothstep(0.0, 0.45, n2 * 1.45 + 0.08 - y * (1.15 - 0.3 * power));   // the tongues break up towards the tip
	float f = body * lick * smoothstep(0.0, 0.06, y);
	vec3 red = vec3(0.85, 0.16, 0.02);
	vec3 orange = vec3(1.0, 0.50, 0.08);
	vec3 hot = vec3(1.0, 0.92, 0.62);
	float temp = clamp(f * (0.6 + heat) - y * 0.5 + heat * 0.35, 0.0, 1.0);
	vec3 col = mix(red, orange, smoothstep(0.0, 0.5, temp));
	col = mix(col, hot, smoothstep(0.5, 1.0, temp));
	ALBEDO = col * f * (0.55 + 0.45 * power) * mix(0.75, 1.15, heat);
}
