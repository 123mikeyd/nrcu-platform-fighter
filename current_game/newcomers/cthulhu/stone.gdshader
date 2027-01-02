shader_type spatial;
// The Figurine: his own texture turned to grey, speckled stone.
// After the statue the stone does not snap off: it wears away from his feet up to the crown of
// his head over the wait. `amount` is how much of him is still stone (1 = the statue, 0 = none).
// Below the line he is drawn as his own material draws him: fighter.gd runs this same code with
// his material's lighting (diffuse_burley) while the stone wears off, and as it stands here, which
// is how the statue has always been drawn, for the statue. Keep the render_mode line as it is:
// fighter.gd looks for it. A look only.
render_mode cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float flash = 0.0;       // the stone whitens: a hit on the statue, a refused press
uniform float amount = 1.0;      // share of him that is still stone
uniform float glint = 0.0;       // the whole body blinks once, in his own green, as the last stone goes
uniform vec3 shake = vec3(0.0);  // the shudder, in the mesh's own frame (nothing but the picture moves)
uniform float foot = 0.0;        // his soles and his crown, in the mesh's own frame
uniform float crown = 1.35;
varying vec3 body;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}
float lumps(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	body = VERTEX;
	VERTEX += shake;
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float l = dot(c, vec3(0.30, 0.59, 0.11));
	float grain = fract(sin(dot(floor(UV * 420.0), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 stone = vec3(0.50, 0.51, 0.54) * (0.45 + 1.15 * l) * (0.90 + 0.20 * grain);
	float on = 1.0;
	if (amount < 0.999) {
		// the line the stone has retreated to, with a broken edge: +-0.09 m of roughness.
		// The line climbs a little behind the clock (amount ^ 0.75), so there is still a plain cap of stone on
		// his crown a third of a second before the end, and the last crumbs go in the final few ticks.
		float rough = (lumps(body * 9.0) - 0.5) * 0.13 + (lumps(body * 27.0) - 0.5) * 0.05;
		float line = mix(crown + 0.10, foot - 0.10, pow(clamp(amount, 0.0, 1.0), 0.75));
		float d = body.y + rough - line;      // above the line: still stone
		on = step(0.0, d);
		// a pale chipped lip along the break, and hairline cracks in the stone just above it
		float lip = 1.0 - smoothstep(0.0, 0.045, d);
		float crack = (1.0 - smoothstep(0.0, 0.035, abs(lumps(body * 15.0) - 0.5))) * (1.0 - smoothstep(0.05, 0.30, d));
		stone = mix(stone * (1.0 - 0.45 * crack), vec3(0.88, 0.89, 0.93), 0.75 * lip);
		// stone dust left on the skin just below it
		float dust = (1.0 - smoothstep(0.0, 0.09, -d)) * 0.45 * smoothstep(0.0, 0.04, amount);
		c = mix(c, vec3(0.62, 0.63, 0.66) * (0.6 + 0.8 * l), dust);
	}
	stone = mix(stone, vec3(0.95, 0.96, 1.0), clamp(flash, 0.0, 1.0));
	// the blink as the last stone goes is in his own colour, so it cannot be mistaken for the stone's cold flash
	ALBEDO = mix(mix(c, stone, on), vec3(0.80, 0.98, 0.55), clamp(glint, 0.0, 1.0));
	ROUGHNESS = mix(0.85, 0.95, on);
	METALLIC = 0.0;
	SPECULAR = mix(0.5, 0.15, on);
}
