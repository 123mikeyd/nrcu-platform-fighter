shader_type spatial;
// The Figurine: his own texture turned to grey, speckled stone.
render_mode cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float flash = 0.0;
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float l = dot(c, vec3(0.30, 0.59, 0.11));
	float grain = fract(sin(dot(floor(UV * 420.0), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 stone = vec3(0.50, 0.51, 0.54) * (0.45 + 1.15 * l) * (0.90 + 0.20 * grain);
	ALBEDO = mix(stone, vec3(0.95, 0.96, 1.0), clamp(flash, 0.0, 1.0));
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
	SPECULAR = 0.15;
}
