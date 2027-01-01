shader_type spatial;
render_mode unshaded, cull_back;
// Sahil as an ink-pen sketch: paper white, black pen contours and hatching, his violet kept as a wash.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float clock = 0.0;
uniform vec3 wash_color = vec3(0.66, 0.42, 1.0);      // his palette
varying vec3 rest;
varying vec3 wn;

void vertex() {
	rest = CUSTOM0.xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float l = lum(c);
	float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	// Pen lines wherever the painted model changes tone: seams, pockets, patches, his face.
	vec2 px = 2.0 / vec2(textureSize(tex, 0));
	float gx = lum(texture(tex, UV + vec2(px.x, 0.0)).rgb) - lum(texture(tex, UV - vec2(px.x, 0.0)).rgb);
	float gy = lum(texture(tex, UV + vec2(0.0, px.y)).rgb) - lum(texture(tex, UV - vec2(0.0, px.y)).rgb);
	float seam = smoothstep(0.045, 0.13, length(vec2(gx, gy)));
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float contour = smoothstep(0.42, 0.26, facing);
	// Hatching leans one way in half shadow and crosses in full shadow. It boils at 8 drawings a second.
	float boil = floor(clock * 8.0) * 0.37;
	float light = dot(normalize(wn), normalize(vec3(-0.35, 0.75, 0.55))) * 0.5 + 0.5;
	float tone = clamp(light * 0.75 + clamp(l * 3.0, 0.0, 1.0) * 0.35, 0.0, 1.0);
	float a = fract((rest.y + rest.x * 0.75 + rest.z * 0.45) * 26.0 + boil);
	float b = fract((rest.y - rest.x * 0.80 - rest.z * 0.35) * 26.0 - boil);
	float hatch = step(a, mix(0.50, 0.0, smoothstep(0.34, 0.70, tone)));
	hatch = max(hatch, step(b, mix(0.45, 0.0, smoothstep(0.18, 0.46, tone))));
	// Hair, beard, gloves and boots are filled in solid.
	float solid = max(smoothstep(0.20, 0.11, l) * step(1.50, rest.y), smoothstep(0.075, 0.035, l) * (step(rest.y, 0.17) + step(0.50, abs(rest.x))));
	float ink = clamp(max(max(seam * 0.9, contour), max(hatch * 0.85, solid)), 0.0, 1.0);
	vec3 paper = vec3(0.97, 0.95, 0.90);
	vec3 wash = mix(paper, wash_color, smoothstep(0.22, 0.50, sat) * smoothstep(0.10, 0.30, l) * 0.85);
	// Cloth is where the painted model is tinted, below the face and short of the gloves and boots.
	float tint = sat / max(max(c.r, max(c.g, c.b)), 0.001);
	float cloth = smoothstep(0.12, 0.30, tint) * smoothstep(0.15, 0.20, rest.y) * (1.0 - smoothstep(0.48, 0.52, abs(rest.x)));
	cloth *= 1.0 - smoothstep(1.47, 1.51, rest.y) * smoothstep(-0.12, -0.06, rest.z);
	float pool = mix(0.95, 0.50, smoothstep(0.50, 0.92, light + 0.10 * sin(rest.y * 21.0 + rest.x * 13.0)));
	wash = mix(wash, wash_color, cloth * pool);
	ALBEDO = mix(wash, vec3(0.03, 0.03, 0.05), ink);
}
