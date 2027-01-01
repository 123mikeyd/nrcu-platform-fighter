shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
// The cool edge of light on a fighter from the moon behind it. It is drawn over the fighter as a second pass
// (GeometryInstance3D.material_overlay, set by select_scene.gd on a body while it stands on a plinth), so it shows
// on every fighter, whatever its own materials are: a black coat gives nothing back to a real light, but it still
// gets this edge. Only edges whose surface turns away to the back, the side or upwards are lit, as from two lights
// behind the fighter's shoulders.
uniform vec3 colour : source_color = vec3(0.50, 0.72, 1.0);
uniform float strength = 1.0;
uniform float amount = 1.0;    // 0 while the fighter is in shadow
void fragment() {
	vec3 n = normalize(NORMAL);
	float edge = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 1.8);
	vec3 w = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float behind = max(dot(w, normalize(vec3(-0.78, 0.42, -0.46))), dot(w, normalize(vec3(0.78, 0.42, -0.46))));
	ALBEDO = colour * edge * smoothstep(0.05, 0.7, behind) * strength * amount;
}
