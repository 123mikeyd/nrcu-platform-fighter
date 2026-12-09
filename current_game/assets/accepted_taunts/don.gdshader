shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform sampler2D positions_tex:filter_nearest,repeat_disable;
uniform sampler2D normals_tex:filter_nearest,repeat_disable;
uniform sampler2D mask_tex:filter_nearest,repeat_disable;
uniform sampler2D albedo_tex:source_color,filter_linear_mipmap;
uniform sampler2D pbr_tex:filter_linear_mipmap;
uniform float sample_frame=0.0;
uniform float source_frame=1.0;
varying vec3 gold_data;
vec3 hsv(vec3 c){vec4 K=vec4(0.,-1./3.,2./3.,-1.);vec4 p=mix(vec4(c.bg,K.wz),vec4(c.gb,K.xy),step(c.b,c.g));vec4 q=mix(vec4(p.xyw,c.r),vec4(c.r,p.yzx),step(p.x,c.r));float d=q.x-min(q.w,q.y);return vec3(abs(q.z+(q.w-q.y)/(6.*d+1.e-10)),d/(q.x+1.e-10),q.x);}
void vertex(){
 int id=int(UV2.x+0.5);int a=int(floor(sample_frame));int b=min(a+1,170);
 VERTEX=mix(texelFetch(positions_tex,ivec2(id%2048,id/2048+a*4),0).rgb,texelFetch(positions_tex,ivec2(id%2048,id/2048+b*4),0).rgb,fract(sample_frame));
 NORMAL=normalize(mix(texelFetch(normals_tex,ivec2(id%2048,id/2048+a*4),0).rgb,texelFetch(normals_tex,ivec2(id%2048,id/2048+b*4),0).rgb,fract(sample_frame)));
 VERTEX=VERTEX*1.1513537594120151+vec3(.018645069540329864,.009760443183420398,-.0004209269078660049);
 gold_data=texelFetch(mask_tex,ivec2(id%2048,id/2048),0).rgb;
}
void fragment(){
 vec3 c=texture(albedo_tex,UV).rgb;vec3 h=hsv(c);
 float mask=step(.035,h.x)*(1.-step(.14,h.x))*step(.30,h.y)*step(.065,h.z)*gold_data.r;
 float locked=step(25.,source_frame);
 float flash=(step(17.,source_frame)*(1.-step(20.,source_frame))+step(22.,source_frame)*(1.-step(25.,source_frame)));
 float gray=dot(c,vec3(.2126,.7152,.0722));
 ALBEDO=mix(c,gray*vec3(4.6,2.5,.12),mask*locked);
 vec3 pbr=texture(pbr_tex,UV).rgb;METALLIC=pbr.b;ROUGHNESS=pbr.g;
 float phase=(source_frame-1.)/85.*9.;
 float current=(sin(gold_data.b*28.-phase)+1.)*.16+.12;
 EMISSION=vec3(1.,.50,.025)*(mask*flash*.85+gold_data.g*mask*locked*current);
}
