shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
uniform sampler2D albedo_tex : source_color;
uniform float emergence_presence=1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float fade_bottom = -0.19;
uniform float fade_top = 0.14;
uniform float backhand_light=0.0;
uniform float proud_amount=0.0;
uniform float proud_floor=0.0;
// rev003 guardian: his own eyes and normal map. Both default to off, so rev002 draws exactly as before.
uniform sampler2D eye_tex : source_color, hint_default_black;
uniform float eye_glow=0.0;
uniform sampler2D normal_tex : hint_normal;
uniform float normal_depth=0.0;
uniform float backhand_core=0.25; // how much of the backhand glow floods the whole body (the rest is rim only)
uniform float backhand_rim=2.0; // rim falloff of the backhand glow: higher keeps it on the silhouette
// Two-tone recolour (Mike: golden brown and rust). Off by default. Keeps the skin's own detail: dark and shaded parts
// take grade_dark, pale and lit parts take grade_light.
uniform vec4 grade_dark : source_color = vec4(0.0,0.0,0.0,1.0);
uniform vec4 grade_light : source_color = vec4(1.0);
uniform float grade_amount=0.0;
varying float world_height;
varying float native_height;
varying vec3 local_point;
varying vec3 soft_normal;
void vertex(){local_point=VERTEX;world_height=(MODEL_MATRIX*vec4(VERTEX,1.0)).y;native_height=VERTEX.y;soft_normal=normalize(mat3(MODEL_MATRIX)*NORMAL);}
void fragment(){
 vec4 c=texture(albedo_tex,UV)*tint;
 float edge=0.025*sin(UV.x*41.0+TIME*1.5)*sin(UV.y*37.0-TIME);
 vec3 lit_normal=normalize(soft_normal);
 if(normal_depth>0.0){
  vec3 bump=texture(normal_tex,UV).rgb*2.0-1.0;bump.z=sqrt(max(0.0,1.0-dot(bump.xy,bump.xy)));bump.xy*=normal_depth;
  lit_normal=normalize((INV_VIEW_MATRIX*vec4(normalize(TANGENT*bump.x+BINORMAL*bump.y+NORMAL*bump.z),0.0)).xyz);
 }
 float soft_light=0.55+0.35*abs(dot(lit_normal,normalize(vec3(0.3,1.0,0.6))));
 float veil=1.0;
 if(grade_amount>0.0){
  float detail=smoothstep(0.025,0.085,dot(c.rgb,vec3(0.2126,0.7152,0.0722)));
  float facing=abs(dot(lit_normal,normalize(vec3(0.3,1.0,0.6))));
  float tone=clamp(smoothstep(0.34,0.92,facing)*0.75+detail*0.25,0.0,1.0);
  // Drifting wisps across the graded Guardian only; keep eyes clear.
  vec3 p=local_point*vec3(9.0,14.0,8.0);
  float curl=sin(p.x+sin(p.y*0.54-TIME)+p.z);
  float smoke=0.5+0.25*sin(p.y+curl*2.4-TIME*1.3)+0.25*sin(p.x*1.45+p.y*0.7+curl-TIME);
  float fray=1.0-abs(dot(normalize(NORMAL),VIEW));
  veil=0.76+0.23*smoke-0.42*fray*(1.0-smoke);
  tone=clamp(tone*(0.45+0.55*smoke)+0.22*smoothstep(0.60,0.98,smoke),0.0,1.0);
  c.rgb=mix(c.rgb,mix(grade_dark.rgb,grade_light.rgb,tone)*(0.82+0.36*detail),grade_amount);
 }
 ALBEDO=c.rgb*soft_light + vec3(.32,.13,.045)*backhand_light*(backhand_core+.75*pow(1.0-abs(dot(normalize(NORMAL),VIEW)),backhand_rim));ROUGHNESS=0.86;METALLIC=0.0;
 vec3 eye=texture(eye_tex,UV).rgb;
 ALBEDO=mix(ALBEDO,eye*vec3(1.5,1.25,0.7)*(1.0+0.1*sin(TIME*2.3)+0.6*backhand_light),clamp(max(eye.r,eye.g)*2.0,0.0,1.0)*eye_glow);
 ALPHA=c.a*smoothstep(fade_bottom,fade_top,native_height+edge)*(1.0-smoothstep(mix(.45,2.7,emergence_presence)-.15,mix(.45,2.7,emergence_presence),native_height));
 ALPHA*=mix(veil,1.0,clamp(max(eye.r,eye.g)*2.0,0.0,1.0)*eye_glow);
 ALPHA*=smoothstep(proud_floor-.3+3.8*proud_amount-.13,proud_floor-.3+3.8*proud_amount+.13,world_height+edge)*(1.0-smoothstep(.55,.8,proud_amount));
}