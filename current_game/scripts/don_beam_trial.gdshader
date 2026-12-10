shader_type spatial;
render_mode unshaded, cull_disabled;
// Visual-only warm plasma candidate; no gameplay time or collision ownership.
uniform float phase = 0.0;
void fragment() {
    float ribbon = pow(0.5 + 0.5*cos(UV.x*18.849556 + UV.y*9.0-phase*8.0), 4.0);
    float end_soft = smoothstep(0.0,0.06,UV.y)*smoothstep(0.0,0.06,1.0-UV.y);
    vec3 amber = vec3(1.0,0.24,0.035);
    vec3 gold = vec3(1.0,0.86,0.40);
    ALBEDO = mix(amber,gold,0.55+0.35*ribbon)*mix(0.7,1.0,end_soft);
    EMISSION = ALBEDO * 0.5;
}
