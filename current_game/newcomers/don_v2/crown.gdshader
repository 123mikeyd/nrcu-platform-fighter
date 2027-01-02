shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D flame : filter_linear, repeat_disable;
uniform float clock;
uniform float surge;
void fragment() {
    vec2 p=UV;
    float t=clock;
    float rise=1.0-p.y;
    float eddy=sin(16.0*p.y+8.2*t+5.0*p.x)+0.42*sin(33.0*p.y+12.7*t-8.0*p.x);
    float swell=0.5+0.5*sin(5.4*t+0.75*sin(t*3.2));
    p.x=0.5+(p.x-0.5)*(1.02-0.12*swell)+eddy*(0.015+0.033*rise);
    p.y+=0.024*sin(17.0*p.x+3.1*t)+0.023*cos(p.y*11.0+t*8.1);
    float core=texture(flame,p).r;
    vec2 veil=vec2(1.0-p.x,p.y);
    veil.x+=0.026*sin(27.0*veil.y+12.0*t);
    veil.y+=0.039*sin(20.0*p.x-4.6*t);
    float wisp=texture(flame,veil).r;
    float streak=texture(flame,vec2(0.5+(p.x-0.5)*0.84,p.y*1.07+0.034*sin(t*7.8+12.0*p.x))).r;
    float light=clamp(max(core,wisp*0.80)+0.25*streak,0.0,1.0);
    vec3 ice=mix(vec3(0.035,0.145,0.73),vec3(0.30,0.66,1.0),smoothstep(0.10,0.6,light));
    ALBEDO=mix(ice,vec3(0.92,0.98,1.0),smoothstep(0.54,0.96,light))*(1.0+0.10*swell+surge*0.22);
    vec2 rim=smoothstep(vec2(0.0),vec2(0.12,0.09),min(UV,vec2(1.0)-UV));
    ALPHA=smoothstep(0.035,0.78,light)*rim.x*rim.y*(1.0-smoothstep(0.83,1.0,UV.y));
}
