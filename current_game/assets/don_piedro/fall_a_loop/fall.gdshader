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
uniform int warrior_last = 344;
uniform float warrior_frame = 0.0;
uniform float warrior_weight = 0.0;
uniform sampler2D fall_positions : filter_nearest, repeat_disable;
uniform sampler2D fall_normals : filter_nearest, repeat_disable;
uniform float fall_frame = 0.0;
uniform float fall_weight = 0.0;
uniform sampler2D return_positions : filter_nearest, repeat_disable;
uniform sampler2D return_normals : filter_nearest, repeat_disable;
uniform float return_frame = 0.0;
uniform int return_last = 0;
uniform float return_weight = 0.0;
uniform sampler2D walk_positions : filter_nearest, repeat_disable;
uniform sampler2D walk_normals : filter_nearest, repeat_disable;
uniform float walk_frame = 0.0;
uniform float walk_weight = 0.0;
uniform sampler2D jump_positions : filter_nearest, repeat_disable;
uniform sampler2D jump_normals : filter_nearest, repeat_disable;
uniform float jump_frame = 0.0;
uniform int jump_last = 0;
uniform float jump_weight = 0.0;
void vertex() {
    int id = int(UV2.x + 0.5);
    ivec2 a = ivec2(id % 2048, id / 2048 + frame_a * 4);
    ivec2 b = ivec2(id % 2048, id / 2048 + frame_b * 4);
    ivec2 idle = ivec2(id % 2048, id / 2048);
    VERTEX = mix(mix(texelFetch(pose_positions,a,0).rgb,texelFetch(pose_positions,b,0).rgb,fraction),texelFetch(pose_positions,idle,0).rgb,return_to_ready);
    NORMAL = normalize(mix(mix(texelFetch(pose_normals,a,0).rgb,texelFetch(pose_normals,b,0).rgb,fraction),texelFetch(pose_normals,idle,0).rgb,return_to_ready));
    int wi = int(floor(warrior_frame));
    ivec2 wa = ivec2(id % 2048, id / 2048 + wi * 4);
    ivec2 wb = ivec2(id % 2048, id / 2048 + min(wi+1,warrior_last) * 4);
    VERTEX = mix(VERTEX,mix(texelFetch(warrior_positions,wa,0).rgb,texelFetch(warrior_positions,wb,0).rgb,fract(warrior_frame)),warrior_weight);
    NORMAL = normalize(mix(NORMAL,mix(texelFetch(warrior_normals,wa,0).rgb,texelFetch(warrior_normals,wb,0).rgb,fract(warrior_frame)),warrior_weight));
    int fi = int(floor(fall_frame));
    ivec2 fa = ivec2(id % 2048, id / 2048 + fi * 4);
    ivec2 fb = ivec2(id % 2048, id / 2048 + min(fi+1,128) * 4);
    VERTEX = mix(VERTEX,mix(texelFetch(fall_positions,fa,0).rgb,texelFetch(fall_positions,fb,0).rgb,fract(fall_frame)),fall_weight);
    NORMAL = normalize(mix(NORMAL,mix(texelFetch(fall_normals,fa,0).rgb,texelFetch(fall_normals,fb,0).rgb,fract(fall_frame)),fall_weight));
    int si = int(floor(walk_frame));
    ivec2 sa = ivec2(id % 2048, id / 2048 + si * 4);
    ivec2 sb = ivec2(id % 2048, id / 2048 + min(si+1,200) * 4);
    VERTEX = mix(VERTEX,mix(texelFetch(walk_positions,sa,0).rgb,texelFetch(walk_positions,sb,0).rgb,fract(walk_frame)),walk_weight);
    NORMAL = normalize(mix(NORMAL,mix(texelFetch(walk_normals,sa,0).rgb,texelFetch(walk_normals,sb,0).rgb,fract(walk_frame)),walk_weight));
    if (jump_weight > 0.0) {
        int ji = int(floor(jump_frame));
        ivec2 ja = ivec2(id % 2048, id / 2048 + ji * 4);
        ivec2 jb = ivec2(id % 2048, id / 2048 + min(ji+1,jump_last) * 4);
        VERTEX = mix(VERTEX,mix(texelFetch(jump_positions,ja,0).rgb,texelFetch(jump_positions,jb,0).rgb,fract(jump_frame)),jump_weight);
        NORMAL = normalize(mix(NORMAL,mix(texelFetch(jump_normals,ja,0).rgb,texelFetch(jump_normals,jb,0).rgb,fract(jump_frame)),jump_weight));
    }
    if (return_weight > 0.0) {
        int ri = int(floor(return_frame));
        ivec2 endpoint = ivec2(id % 2048, id / 2048 + ri * 4);
        ivec2 nextpoint = ivec2(id % 2048, id / 2048 + min(ri+1,return_last) * 4);
        VERTEX = mix(VERTEX,mix(texelFetch(return_positions,endpoint,0).rgb,texelFetch(return_positions,nextpoint,0).rgb,fract(return_frame)),return_weight);
        NORMAL = normalize(mix(NORMAL,mix(texelFetch(return_normals,endpoint,0).rgb,texelFetch(return_normals,nextpoint,0).rgb,fract(return_frame)),return_weight));
    }
}
void fragment() {
    ALBEDO = texture(painted_albedo,UV).rgb;
    vec3 pbr = texture(painted_pbr,UV).rgb;
    ROUGHNESS = pbr.g;
    METALLIC = pbr.b;
}
