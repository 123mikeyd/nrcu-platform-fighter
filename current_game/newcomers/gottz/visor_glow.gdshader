shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
// Street Rider (costume 01). Lights what is amber in his texture: the visor strip, the two discs on the helmet and the
// collar piping. It also puts a thin cool edge on the helmet and the leather, so a black figure keeps an outline on a
// dark stage, and when his mechanic is live the visor's amber spills onto the edges of the helmet (and a little onto the
// leather). fighter.gd drives "power" from his X marks, the full-Haymaker flash and his guard.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float power = 0.0;
uniform float idle = 0.9;      // the visor is always on
uniform float rim = 0.0;       // the cool edge
uniform float helmet = 0.0;    // 1 on the helmet's surface
void vertex() { VERTEX += NORMAL * 0.002; }
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float warm = smoothstep(0.05, 0.22, c.r - c.b);
	float strip = warm * smoothstep(0.10, 0.30, c.g);      // the bright strip and the disc centres
	float ember = warm * smoothstep(0.06, 0.30, c.r);      // the darker orange around them
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float edge = pow(1.0 - facing, 4.0);
	float spill = pow(1.0 - facing, 2.0) * power * mix(0.12, 0.90, helmet);
	ALBEDO = vec3(1.0, 0.55, 0.10) * (strip * (idle + 1.6 * power) + ember * (0.15 * idle + 0.5 * power) + spill) + vec3(0.50, 0.58, 0.72) * edge * rim;
}
