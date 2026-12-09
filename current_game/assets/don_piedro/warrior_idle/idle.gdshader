shader_type spatial;
render_mode cull_back, diffuse_burley;
uniform sampler2D pose_positions : filter_nearest, repeat_disable;
uniform sampler2D pose_normals : filter_nearest, repeat_disable;
uniform sampler2D painted_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D painted_pbr : filter_linear_mipmap, repeat_enable;
uniform int frame_a = 0;
uniform int frame_b = 0;
uniform float fraction = 0.0;
uniform float return_to_ready = 0.0;
uniform sampler2D warrior_positions : filter_nearest, repeat_disable;
uniform sampler2D warrior_normals : filter_nearest, repeat_disable;
uniform float warrior_frame = 0.0;
uniform float warrior_weight = 0.0;
void vertex() {
    int id = int(UV2.x + 0.5);
    ivec2 a = ivec2(id % 2048, id / 2048 + frame_a * 4);
    ivec2 b = ivec2(id % 2048, id / 2048 + frame_b * 4);
    ivec2 idle = ivec2(id % 2048, id / 2048);
    VERTEX = mix(mix(texelFetch(pose_positions,a,0).rgb,texelFetch(pose_positions,b,0).rgb,fraction),texelFetch(pose_positions,idle,0).rgb,return_to_ready);
    NORMAL = normalize(mix(mix(texelFetch(pose_normals,a,0).rgb,texelFetch(pose_normals,b,0).rgb,fraction),texelFetch(pose_normals,idle,0).rgb,return_to_ready));
    int wi = int(floor(warrior_frame));
    ivec2 wa = ivec2(id % 2048, id / 2048 + wi * 4);
    ivec2 wb = ivec2(id % 2048, id / 2048 + min(wi+1,344) * 4);
    VERTEX = mix(VERTEX,mix(texelFetch(warrior_positions,wa,0).rgb,texelFetch(warrior_positions,wb,0).rgb,fract(warrior_frame)),warrior_weight);
    NORMAL = normalize(mix(NORMAL,mix(texelFetch(warrior_normals,wa,0).rgb,texelFetch(warrior_normals,wb,0).rgb,fract(warrior_frame)),warrior_weight));
}
void fragment() {
    ALBEDO = texture(painted_albedo,UV).rgb;
    vec3 pbr = texture(painted_pbr,UV).rgb;
    ROUGHNESS = pbr.g;
    METALLIC = pbr.b;
}
