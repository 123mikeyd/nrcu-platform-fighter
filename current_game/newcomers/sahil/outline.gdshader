shader_type spatial;
render_mode unshaded, cull_front;
// The pen outline around the ink sketch: the body drawn again, slightly larger, inside out.
uniform float grow = 0.016;
uniform vec3 color : source_color = vec3(0.03, 0.03, 0.05);
void vertex() { VERTEX += NORMAL * grow; }
void fragment() { ALBEDO = color; }
