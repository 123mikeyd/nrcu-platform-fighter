shader_type canvas_item;
uniform float lift = 4.0;
uniform float delay = 0.0;
void vertex() {
    float phase = TIME * 2.4 - delay;
    VERTEX.y -= lift * UV.x * (0.76*sin(phase) + 0.24*sin(phase*2.0 - 0.6));
}
void fragment() {
    float travel = mod(TIME-delay, 4.8) * 1.08 - 0.25;
    float sheen = 1.0-smoothstep(0.01,0.16,abs(UV.x+UV.y*0.18-travel));
    COLOR.rgb += vec3(0.32,0.28,0.17)*sheen*smoothstep(0.32,0.85,COLOR.r);
}
