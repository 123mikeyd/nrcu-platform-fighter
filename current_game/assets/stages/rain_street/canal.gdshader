shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float clock=0.0;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 // Eight-second periodic harmonics: a slow current, not global TIME or footage.
 float t=clock*0.78539816339;
 vec2 p=wp.xz;
 float swell=sin(p.x*0.8+p.y*1.4-t)*0.45+sin(p.x*1.7-p.y*0.7+t)*0.3;
 float fine=sin(p.y*3.2+sin(p.x*2.3+t)*1.4+sin(p.y*0.9+p.x*1.5-t)-t*2.0);
 float broken=pow(0.5+0.5*fine,5.0)*(0.45+0.55*sin(p.x*5.2+p.y*0.8+t)*sin(p.x*5.2+p.y*0.8+t));
 // Sparse gently cycling rain dimples, fading continuously at the loop seam.
 vec2 cell=floor(p*0.65);vec2 q=fract(p*0.65)-0.5;
 float seed=fract(sin(dot(cell,vec2(127.1,311.7)))*43758.5453);
 float phase=fract(clock*0.5+seed);
 float radius=phase*0.7;
 float ring=exp(-abs(length(q)-radius)*70.0)*sin(phase*3.14159265)*0.002;
 float cool=exp(-pow((abs(p.x+0.32*swell)-11.8)/3.0,2.0));
 float warm=exp(-pow((p.x-15.5+0.4*swell)/1.7,2.0))+0.65*exp(-pow((p.x+15.5+0.4*swell)/2.0,2.0));
 float depth_fade=1.0-smoothstep(65.0,180.0,abs(p.y+12.0));
 vec3 base=vec3(0.009,0.015,0.017)+vec3(0.002,0.003,0.0035)*swell;
 vec3 reflections=(vec3(0.028,0.043,0.047)*cool+vec3(0.032,0.021,0.010)*warm)*broken;
 // Art-directed light colour/location echoes, not screen-space or ray-traced reflections.
 ALBEDO=base*2.0+(reflections*2.4+vec3(ring)*2.0)*depth_fade;
}
