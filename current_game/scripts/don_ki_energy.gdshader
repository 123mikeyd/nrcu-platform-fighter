shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform float facing = 1.0;
uniform float trail = 1.0;
uniform float opacity = 1.0;
uniform float burst = 0.0;
void vertex() {
 MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
 VERTEX *= vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.0);
}
void fragment() {
 vec2 p=(UV-vec2(0.5))*vec2(3.2,1.6);p.x*=facing;
 float r=length(p/vec2(0.27,0.23));
 float core=1.0-smoothstep(0.35,0.94,r);
 float rim=exp(-r*r*1.3);
 float tail=exp(-pow(p.y/(0.12+max(-p.x,0.0)*0.10),2.0)*3.0)*smoothstep(-1.5,-0.18,p.x)*(1.0-smoothstep(-0.18,0.1,p.x))*trail;
 float halo=exp(-r*r*0.38)*0.28;
 float ring=exp(-pow((length(p)-0.22-burst*0.6)*28.0,2.0))*burst;
 vec3 gold=vec3(1.0,0.43,0.035);
 ALBEDO=gold*(rim+tail*0.7+halo+ring)+vec3(1.0,0.94,0.50)*core;
 ALPHA=clamp((rim+tail+halo+ring)*opacity,0.0,1.0);
}
