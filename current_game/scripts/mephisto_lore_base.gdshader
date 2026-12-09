shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;
varying vec4 shadow_color;
varying vec3 base_position;
void vertex(){
 shadow_color=COLOR;
 base_position=VERTEX;
}
void fragment(){
 // Fade grazing-angle edges instead of outlining an opaque tapered cone.
 float facing=clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0);
 float soft_edge=smoothstep(0.0,0.72,facing);
 float drift=0.94+0.06*sin(base_position.y*9.0+base_position.x*5.0-TIME*.65);
 ALBEDO=shadow_color.rgb;
 ALPHA=shadow_color.a*soft_edge*drift;
 ROUGHNESS=1.0;
}
