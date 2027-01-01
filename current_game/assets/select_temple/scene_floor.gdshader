shader_type spatial;
// The polished marble floor of the select scene (select_scene.gd). It is dark, and lit only where light falls on it:
// a pool round each plinth, the fire's glow near the braziers. There is no mirrored render: a dim sheen that grows
// towards the back stands for the sky in the polish, and the real lights leave their highlights on it.
uniform sampler2D marble : source_color, repeat_enable, filter_linear_mipmap;
uniform float sheen = 1.0;
uniform vec3 sheen_colour : source_color = vec3(0.10, 0.09, 0.22);
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 m = texture(marble, world.xz * 0.16).rgb;
	m = mix(m, vec3(0.15, 0.16, 0.21), 0.68);   // the veins stay, but do not flash under the key lights
	vec2 slab = abs(fract(world.xz / 2.4) - 0.5);
	float joint = smoothstep(0.492, 0.5, max(slab.x, slab.y));
	ALBEDO = m * 0.85 * (1.0 - 0.6 * joint);
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = mix(0.25, 0.9, pow(1.0 - facing, 2.0));
	float back = smoothstep(6.0, -9.0, world.z);
	EMISSION = sheen_colour * sheen * back * back * (0.5 + m.b) * fresnel * (1.0 - 0.6 * joint);
}
