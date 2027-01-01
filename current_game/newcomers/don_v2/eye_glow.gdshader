shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D marks : filter_linear_mipmap;
uniform float power = 0.0;
uniform float charge = 0.0;
uniform float pulse = 0.0;
void vertex() { VERTEX += NORMAL * 0.002; }
void fragment() {
    vec3 c = texture(tex, UV).rgb;
    vec3 mask = texture(marks,UV).rgb;
    float lens = smoothstep(0.63,0.9,texture(marks,UV).a);
    float full=step(0.9999,charge);
    float level=step(0.02,mask.g)*(1.0-smoothstep(charge,charge+0.035,mask.g));
    float edge=step(0.03,mask.b)*(1.0-smoothstep(charge,charge+0.03,mask.b));
    float fur=mask.r*full*(1.0-lens)*smoothstep(0.003,0.084,c.r);
    float burnish=smoothstep(0.14,0.69,c.r);
    vec3 gold=mix(vec3(0.72,0.235,0.006),vec3(1.0,0.70,0.066),burnish);
    gold*=0.14+0.96*c.r+0.045*pulse;
    gold+=vec3(0.18,0.105,0.015)*pow(max(0.0,1.0-abs(dot(NORMAL,VIEW))),2.0);
    ALBEDO=vec3(0.82,0.055,0.015)*lens*power+fur*gold+vec3(0.11,0.64,1.0)*(level+0.70*edge)*(0.68+full*(0.4+0.25*pulse));
}
