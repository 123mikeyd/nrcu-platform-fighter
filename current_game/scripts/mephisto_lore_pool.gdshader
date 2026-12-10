shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
uniform float clock=0.0;
void fragment(){
 vec2 p=(UV-vec2(.5))*2.0;
 float a=atan(p.y,p.x);
 float r=length(p);
 float edge=.80+.035*sin(a*5.0+clock*.7)+.02*sin(a*9.0-clock*.9);
 float alpha=(1.0-smoothstep(edge*.45,edge,r))*.72;
 float flow=.5+.5*sin(r*22.0-clock*1.4+a*2.0);
 ALBEDO=vec3(.016,.011,.021)+vec3(.018,.006,.004)*flow;
 ALPHA=alpha;ROUGHNESS=1.0;
}
