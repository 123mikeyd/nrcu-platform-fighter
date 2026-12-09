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
void vertex() {
    int id = int(UV2.x + 0.5);
    ivec2 a = ivec2(id % 2048, id / 2048 + frame_a * 4);
    ivec2 b = ivec2(id % 2048, id / 2048 + frame_b * 4);
    ivec2 idle = ivec2(id % 2048, id / 2048);
    VERTEX = mix(mix(texelFetch(pose_positions,a,0).rgb,texelFetch(pose_positions,b,0).rgb,fraction),texelFetch(pose_positions,idle,0).rgb,return_to_ready);
    NORMAL = normalize(mix(mix(texelFetch(pose_normals,a,0).rgb,texelFetch(pose_normals,b,0).rgb,fraction),texelFetch(pose_normals,idle,0).rgb,return_to_ready));
}
void fragment() {
    ALBEDO = texture(painted_albedo,UV).rgb;
    vec3 pbr = texture(painted_pbr,UV).rgb;
    ROUGHNESS = pbr.g;
    METALLIC = pbr.b;
}
