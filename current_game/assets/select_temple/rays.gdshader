shader_type canvas_item;
render_mode blend_add, unshaded;
// A soft layer of light rays that turns slowly behind the temple (the backdrop's own rays are painted and still).
// sky_mask.png is white where the backdrop is sky, so nothing is added over the marble.
uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec2 centre = vec2(0.5, 0.132);
uniform float turn = 0.03;       // radians a second
uniform float strength = 0.075;
void fragment() {
	vec2 p = (UV - centre) * vec2(16.0 / 9.0, 1.0);
	float a = atan(p.y, p.x) + TIME * turn;
	float rays = smoothstep(0.35, 1.0, 0.5 + 0.5 * sin(a * 11.0)) * (0.65 + 0.35 * sin(a * 3.0 + 1.7));
	float reach = smoothstep(1.25, 0.05, length(p));
	COLOR = vec4(vec3(0.62, 0.86, 1.0) * rays * reach * strength * texture(mask, UV).r, 1.0);
}
