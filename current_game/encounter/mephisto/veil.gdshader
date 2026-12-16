shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
uniform float ice=0.;
uniform float reveal=0.;
uniform sampler2D albedo_tex : source_color;
uniform float emergence_presence=1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float fade_bottom = -0.19;
uniform float fade_top = 0.14;
uniform float proud_amount=0.0;
uniform float proud_floor=0.0;
varying float world_height;
varying float native_height;
varying vec3 soft_normal;
void vertex(){world_height=(MODEL_MATRIX*vec4(VERTEX,1.0)).y;native_height=VERTEX.y;soft_normal=normalize(mat3(MODEL_MATRIX)*NORMAL);}
void fragment(){
 vec4 c=texture(albedo_tex,UV)*tint;
 float edge=0.025*sin(UV.x*41.0+TIME*1.5)*sin(UV.y*37.0-TIME);
 float soft_light=0.55+0.35*abs(dot(normalize(soft_normal),normalize(vec3(0.3,1.0,0.6))));
 ALBEDO=c.rgb*soft_light;ROUGHNESS=0.86;METALLIC=0.0;
 ALPHA=c.a*smoothstep(fade_bottom,fade_top,native_height+edge)*(1.0-smoothstep(mix(.45,2.7,emergence_presence)-.15,mix(.45,2.7,emergence_presence),native_height));
 float rim=pow(1.-abs(dot(normalize(NORMAL),VIEW)),2.5);
 ALBEDO=mix(ALBEDO,ALBEDO*vec3(.42,.66,.95)+vec3(.17,.57,.78)*rim+vec3(.025,.045,.07)*soft_light,ice);
 ALPHA*=smoothstep(world_height-.18,world_height+.12,reveal*3.5);
 ALPHA*=smoothstep(proud_floor-.3+3.8*proud_amount-.13,proud_floor-.3+3.8*proud_amount+.13,world_height+edge)*(1.0-smoothstep(.55,.8,proud_amount));
}
