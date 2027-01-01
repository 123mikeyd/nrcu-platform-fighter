shader_type spatial;
render_mode cull_back;
// Sahil's two armoured styles, painted over his own body by where each point sits on the resting model.
// kind 0: samurai (black lacquer rows laced in gold, violet silk below).
// kind 1: mecha: the matte pilot suit that shows between the hard plates (looks.gd), and the starfield coat tail.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform int kind = 0;
uniform float clock = 0.0;
uniform float surge = 0.0;      // mecha seams flare while the thrusters fire
uniform vec3 silk_color = vec3(0.17, 0.06, 0.34);
uniform vec3 neon_color = vec3(0.55, 0.22, 1.0);
uniform vec3 night_color = vec3(0.035, 0.02, 0.09);
uniform vec3 dawn_color = vec3(0.13, 0.05, 0.30);
varying vec3 rest;

void vertex() {
	rest = CUSTOM0.xyz;
	if (kind == 1) {
		// The parka is pulled in 1.5 cm under the armour so the plates stand proud of it.
		float body = smoothstep(0.50, 0.62, rest.y) * (1.0 - smoothstep(1.42, 1.48, rest.y)) * (1.0 - smoothstep(0.48, 0.53, abs(rest.x)));
		VERTEX -= NORMAL * 0.015 * body;
	}
}

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float ax = abs(rest.x);
	// His own face, hair and glasses stay.
	float face = smoothstep(1.485, 1.515, rest.y) * (1.0 - smoothstep(0.115, 0.14, ax)) * smoothstep(-0.115, -0.085, rest.z);
	float arm = smoothstep(0.255, 0.285, ax) * step(0.80, rest.y);
	float along = dot(vec2(ax - 0.22, rest.y - 1.372), vec2(0.736, -0.676));   // metres down the sleeve
	vec3 col; float metal; float rough; vec3 glow = vec3(0.0);
	if (kind == 0) {
		vec3 lacquer = vec3(0.022, 0.020, 0.028);
		vec3 gold = vec3(0.86, 0.60, 0.17);
		vec3 silk = silk_color;
		float row; float lace;
		if (arm > 0.5) { row = fract(along / 0.085); lace = step(row, 0.13); }
		else if (rest.y > 0.98) { row = fract(rest.y / 0.085); lace = step(row, 0.13); }
		else if (rest.y > 0.70) { row = fract(rest.y / 0.14); lace = step(row, 0.10); }      // the coat skirt: silk with gold bars
		else if (rest.y > 0.16) { row = fract(rest.y / 0.085); lace = step(row, 0.14) * step(rest.y, 0.50); }   // shin guards
		else { lace = 0.0; }
		vec3 cloth = (rest.y > 0.70 && rest.y <= 0.98 && arm < 0.5) ? silk : ((rest.y <= 0.70 && rest.y > 0.50) ? silk * 0.45 : lacquer);
		col = mix(cloth, gold, lace);
		metal = mix(0.25, 0.9, lace);
		rough = mix(0.22, 0.32, lace);
		glow = gold * lace * 0.22;
	} else {
		vec3 suit = vec3(0.022, 0.024, 0.036);
		float tail = step(rest.y, 0.97) * smoothstep(0.50, 0.54, rest.y) * (1.0 - arm);      // the coat below the belt
		float ribs = (1.0 - tail) * step(0.55, fract(rest.y * 24.0));                           // ribbed flex fabric at the joints
		vec3 cosmos = mix(night_color, dawn_color, hash(floor(rest * 6.0)));
		float star = step(0.975, hash(floor(rest * 46.0)));
		col = mix(suit * mix(1.0, 1.9, ribs), cosmos, tail);
		metal = 0.1; rough = mix(0.75, 0.5, tail);
		float pulse = 0.8 + 0.2 * sin(clock * 9.0);
		glow = neon_color * tail * star * (1.6 * pulse + 3.0 * surge);
	}
	ALBEDO = mix(col, c, face);
	METALLIC = mix(metal, 0.0, face);
	ROUGHNESS = mix(rough, 0.85, face);
	EMISSION = glow * (1.0 - face);
}
