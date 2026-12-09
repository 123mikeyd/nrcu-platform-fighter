shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform vec4 mist_color : source_color = vec4(0.42,0.19,0.065,0.24);
uniform float phase = 0.0;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float cloud_noise(vec2 p){
 vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0)),f.x),f.y);
}
void fragment(){
 vec2 p=(UV-0.5)*2.0;
 vec2 flow=p*3.4+vec2(phase*.24,-phase*.48);
 flow+=vec2(sin(p.y*3.0+phase),cos(p.x*2.0-phase))*.32;
 float clouds=.55*cloud_noise(flow)+.3*cloud_noise(flow*2.1)+.15*cloud_noise(flow*4.0);
 float edge=1.0-smoothstep(.42,1.0,length(p)+(.5-clouds)*.25);
 ALBEDO=mist_color.rgb*mix(.65,1.18,clouds);
 ALPHA=mist_color.a*edge*smoothstep(.15,.8,clouds);
}
