shader_type spatial;
uniform sampler2D rko_hand_mask : filter_nearest, repeat_disable;
uniform float rko_hands_active = 0.0;
varying float active_hand;
render_mode cull_back, diffuse_burley;


uniform sampler2D painted_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D painted_pbr : filter_linear_mipmap, repeat_enable;
uniform int frame_a = 0;
uniform int frame_b = 0;
uniform float fraction = 0.0;
uniform float return_to_ready = 0.0;


uniform int warrior_last = 344;
uniform float warrior_frame = 0.0;
uniform float warrior_weight = 0.0;


uniform float fall_frame = 0.0;
uniform float fall_weight = 0.0;


uniform float return_frame = 0.0;
uniform int return_last = 0;
uniform float return_weight = 0.0;
// RKO-only root orientation is blended rigidly, not by opposing vertices.
uniform float rko_return_yaw = 0.0;
uniform float entry_rko_return_yaw = 0.0;
vec3 rko_yaw(vec3 p, float angle) {
    float c=cos(angle); float s=sin(angle);
    return vec3(c*p.x+s*p.z,p.y,-s*p.x+c*p.z);
}


uniform float walk_frame = 0.0;
uniform float walk_weight = 0.0;


uniform float tumble_frame = 0.0;
uniform float tumble_weight = 0.0;


uniform float jump_frame = 0.0;
uniform int jump_last = 0;
uniform float jump_weight = 0.0;
uniform float entry_weight = 0.0;
uniform int entry_frame_a = 0;
uniform int entry_frame_b = 0;
uniform float entry_fraction = 0.0;
uniform float entry_return_to_ready = 0.0;
uniform float entry_warrior_frame = 0.0;
uniform float entry_warrior_weight = 0.0;
uniform int entry_warrior_last = 0;


uniform float entry_fall_frame = 0.0;
uniform float entry_fall_weight = 0.0;
uniform int entry_fall_last = 0;
uniform float entry_walk_frame = 0.0;
uniform float entry_walk_weight = 0.0;
uniform int entry_walk_last = 0;
uniform float entry_jump_frame = 0.0;
uniform float entry_jump_weight = 0.0;
uniform int entry_jump_last = 0;


uniform float entry_return_frame = 0.0;
uniform float entry_return_weight = 0.0;
uniform int entry_return_last = 0;


uniform float entry_tumble_frame = 0.0;
uniform float entry_tumble_weight = 0.0;
uniform int entry_tumble_last = 0;


uniform sampler2D web_samples : filter_nearest, repeat_disable;
uniform ivec4 pose_rows;
uniform int pose_row4;
vec4 fetch_pose_positions(ivec2 coord,int lod){int row=coord.y/4;int slot=0+(row==pose_rows.x?0:row==pose_rows.y?1:row==pose_rows.z?2:row==pose_rows.w?3:4);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_pose_positions(int id,float f,int last){int lo=int(floor(f));return mix(fetch_pose_positions(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_pose_positions(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
vec4 fetch_pose_normals(ivec2 coord,int lod){int row=coord.y/4;int slot=5+(row==pose_rows.x?0:row==pose_rows.y?1:row==pose_rows.z?2:row==pose_rows.w?3:4);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_pose_normals(int id,float f,int last){int lo=int(floor(f));return mix(fetch_pose_normals(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_pose_normals(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
uniform ivec2 warrior_rows;
vec4 fetch_warrior_positions(ivec2 coord,int lod){int row=coord.y/4;int slot=10+(row==warrior_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_warrior_positions(int id,float f,int last){int lo=int(floor(f));return mix(fetch_warrior_positions(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_warrior_positions(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
vec4 fetch_warrior_normals(ivec2 coord,int lod){int row=coord.y/4;int slot=12+(row==warrior_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_warrior_normals(int id,float f,int last){int lo=int(floor(f));return mix(fetch_warrior_normals(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_warrior_normals(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
uniform ivec4 fall_rows;
vec4 fetch_fall_positions(ivec2 coord,int lod){int row=coord.y/4;int slot=14+(row==fall_rows.x?0:row==fall_rows.y?1:row==fall_rows.z?2:3);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_fall_positions(int id,float f,int last){int lo=int(floor(f));return mix(fetch_fall_positions(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_fall_positions(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
vec4 fetch_fall_normals(ivec2 coord,int lod){int row=coord.y/4;int slot=18+(row==fall_rows.x?0:row==fall_rows.y?1:row==fall_rows.z?2:3);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_fall_normals(int id,float f,int last){int lo=int(floor(f));return mix(fetch_fall_normals(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_fall_normals(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
uniform ivec2 return_rows;
vec4 fetch_return_positions(ivec2 coord,int lod){int row=coord.y/4;int slot=22+(row==return_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_return_positions(int id,float f,int last){int lo=int(floor(f));return mix(fetch_return_positions(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_return_positions(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
vec4 fetch_return_normals(ivec2 coord,int lod){int row=coord.y/4;int slot=24+(row==return_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_return_normals(int id,float f,int last){int lo=int(floor(f));return mix(fetch_return_normals(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_return_normals(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
uniform ivec4 walk_rows;
vec4 fetch_walk_positions(ivec2 coord,int lod){int row=coord.y/4;int slot=26+(row==walk_rows.x?0:row==walk_rows.y?1:row==walk_rows.z?2:3);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_walk_positions(int id,float f,int last){int lo=int(floor(f));return mix(fetch_walk_positions(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_walk_positions(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
vec4 fetch_walk_normals(ivec2 coord,int lod){int row=coord.y/4;int slot=30+(row==walk_rows.x?0:row==walk_rows.y?1:row==walk_rows.z?2:3);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_walk_normals(int id,float f,int last){int lo=int(floor(f));return mix(fetch_walk_normals(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_walk_normals(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
uniform ivec2 tumble_rows;
vec4 fetch_tumble_positions(ivec2 coord,int lod){int row=coord.y/4;int slot=34+(row==tumble_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_tumble_positions(int id,float f,int last){int lo=int(floor(f));return mix(fetch_tumble_positions(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_tumble_positions(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
vec4 fetch_tumble_normals(ivec2 coord,int lod){int row=coord.y/4;int slot=36+(row==tumble_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_tumble_normals(int id,float f,int last){int lo=int(floor(f));return mix(fetch_tumble_normals(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_tumble_normals(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
uniform ivec2 jump_rows;
vec4 fetch_jump_positions(ivec2 coord,int lod){int row=coord.y/4;int slot=38+(row==jump_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_jump_positions(int id,float f,int last){int lo=int(floor(f));return mix(fetch_jump_positions(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_jump_positions(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
vec4 fetch_jump_normals(ivec2 coord,int lod){int row=coord.y/4;int slot=40+(row==jump_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_jump_normals(int id,float f,int last){int lo=int(floor(f));return mix(fetch_jump_normals(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_jump_normals(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
uniform ivec2 entry_warrior_rows;
vec4 fetch_entry_warrior_positions(ivec2 coord,int lod){int row=coord.y/4;int slot=42+(row==entry_warrior_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_entry_warrior_positions(int id,float f,int last){int lo=int(floor(f));return mix(fetch_entry_warrior_positions(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_entry_warrior_positions(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
vec4 fetch_entry_warrior_normals(ivec2 coord,int lod){int row=coord.y/4;int slot=44+(row==entry_warrior_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_entry_warrior_normals(int id,float f,int last){int lo=int(floor(f));return mix(fetch_entry_warrior_normals(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_entry_warrior_normals(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
uniform ivec2 entry_jump_rows;
vec4 fetch_entry_jump_positions(ivec2 coord,int lod){int row=coord.y/4;int slot=46+(row==entry_jump_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_entry_jump_positions(int id,float f,int last){int lo=int(floor(f));return mix(fetch_entry_jump_positions(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_entry_jump_positions(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
vec4 fetch_entry_jump_normals(ivec2 coord,int lod){int row=coord.y/4;int slot=48+(row==entry_jump_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_entry_jump_normals(int id,float f,int last){int lo=int(floor(f));return mix(fetch_entry_jump_normals(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_entry_jump_normals(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
uniform ivec2 entry_return_rows;
vec4 fetch_entry_return_positions(ivec2 coord,int lod){int row=coord.y/4;int slot=50+(row==entry_return_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_entry_return_positions(int id,float f,int last){int lo=int(floor(f));return mix(fetch_entry_return_positions(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_entry_return_positions(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
vec4 fetch_entry_return_normals(ivec2 coord,int lod){int row=coord.y/4;int slot=52+(row==entry_return_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_entry_return_normals(int id,float f,int last){int lo=int(floor(f));return mix(fetch_entry_return_normals(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_entry_return_normals(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
uniform ivec2 entry_tumble_rows;
vec4 fetch_entry_tumble_positions(ivec2 coord,int lod){int row=coord.y/4;int slot=54+(row==entry_tumble_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_entry_tumble_positions(int id,float f,int last){int lo=int(floor(f));return mix(fetch_entry_tumble_positions(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_entry_tumble_positions(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
vec4 fetch_entry_tumble_normals(ivec2 coord,int lod){int row=coord.y/4;int slot=56+(row==entry_tumble_rows.x?0:1);return texelFetch(web_samples,ivec2(coord.x,slot*4+coord.y%4),lod);}
vec3 frozen_entry_tumble_normals(int id,float f,int last){int lo=int(floor(f));return mix(fetch_entry_tumble_normals(ivec2(id%2048,id/2048+lo*4),0).rgb,fetch_entry_tumble_normals(ivec2(id%2048,id/2048+min(lo+1,last)*4),0).rgb,fract(f));}
void vertex() {
    int id = int(UV2.x + 0.5);
    active_hand=texelFetch(rko_hand_mask,ivec2(id%2048,id/2048),0).r*rko_hands_active;
    ivec2 a = ivec2(id % 2048, id / 2048 + frame_a * 4);
    ivec2 b = ivec2(id % 2048, id / 2048 + frame_b * 4);
    ivec2 idle = ivec2(id % 2048, id / 2048);
    VERTEX = mix(mix(fetch_pose_positions(a,0).rgb,fetch_pose_positions(b,0).rgb,fraction),fetch_pose_positions(idle,0).rgb,return_to_ready);
    NORMAL = normalize(mix(mix(fetch_pose_normals(a,0).rgb,fetch_pose_normals(b,0).rgb,fraction),fetch_pose_normals(idle,0).rgb,return_to_ready));
    int wi = int(floor(warrior_frame));
    ivec2 wa = ivec2(id % 2048, id / 2048 + wi * 4);
    ivec2 wb = ivec2(id % 2048, id / 2048 + min(wi+1,warrior_last) * 4);
    VERTEX = mix(VERTEX,mix(fetch_warrior_positions(wa,0).rgb,fetch_warrior_positions(wb,0).rgb,fract(warrior_frame)),warrior_weight);
    NORMAL = normalize(mix(NORMAL,mix(fetch_warrior_normals(wa,0).rgb,fetch_warrior_normals(wb,0).rgb,fract(warrior_frame)),warrior_weight));
    int fi = int(floor(fall_frame));
    ivec2 fa = ivec2(id % 2048, id / 2048 + fi * 4);
    ivec2 fb = ivec2(id % 2048, id / 2048 + min(fi+1,128) * 4);
    VERTEX = mix(VERTEX,mix(fetch_fall_positions(fa,0).rgb,fetch_fall_positions(fb,0).rgb,fract(fall_frame)),fall_weight);
    NORMAL = normalize(mix(NORMAL,mix(fetch_fall_normals(fa,0).rgb,fetch_fall_normals(fb,0).rgb,fract(fall_frame)),fall_weight));
    int si = int(floor(walk_frame));
    ivec2 sa = ivec2(id % 2048, id / 2048 + si * 4);
    ivec2 sb = ivec2(id % 2048, id / 2048 + min(si+1,200) * 4);
    VERTEX = mix(VERTEX,mix(fetch_walk_positions(sa,0).rgb,fetch_walk_positions(sb,0).rgb,fract(walk_frame)),walk_weight);
    NORMAL = normalize(mix(NORMAL,mix(fetch_walk_normals(sa,0).rgb,fetch_walk_normals(sb,0).rgb,fract(walk_frame)),walk_weight));
    if (jump_weight > 0.0) {
        int ji = int(floor(jump_frame));
        ivec2 ja = ivec2(id % 2048, id / 2048 + ji * 4);
        ivec2 jb = ivec2(id % 2048, id / 2048 + min(ji+1,jump_last) * 4);
        VERTEX = mix(VERTEX,mix(fetch_jump_positions(ja,0).rgb,fetch_jump_positions(jb,0).rgb,fract(jump_frame)),jump_weight);
        NORMAL = normalize(mix(NORMAL,mix(fetch_jump_normals(ja,0).rgb,fetch_jump_normals(jb,0).rgb,fract(jump_frame)),jump_weight));
    }
    if (return_weight > 0.0) {
        int ri = int(floor(return_frame));
        ivec2 endpoint = ivec2(id % 2048, id / 2048 + ri * 4);
        ivec2 nextpoint = ivec2(id % 2048, id / 2048 + min(ri+1,return_last) * 4);
        vec3 endpoint_position=mix(fetch_return_positions(endpoint,0).rgb,fetch_return_positions(nextpoint,0).rgb,fract(return_frame));
        vec3 endpoint_normal=mix(fetch_return_normals(endpoint,0).rgb,fetch_return_normals(nextpoint,0).rgb,fract(return_frame));
        VERTEX = rko_yaw(mix(VERTEX,rko_yaw(endpoint_position,-rko_return_yaw),return_weight),rko_return_yaw*return_weight);
        NORMAL = normalize(rko_yaw(mix(NORMAL,rko_yaw(endpoint_normal,-rko_return_yaw),return_weight),rko_return_yaw*return_weight));
    }
    if (entry_weight > 0.0) {
        ivec2 ea=ivec2(id%2048,id/2048+entry_frame_a*4);
        ivec2 eb=ivec2(id%2048,id/2048+entry_frame_b*4);
        vec3 ep=mix(mix(fetch_pose_positions(ea,0).rgb,fetch_pose_positions(eb,0).rgb,entry_fraction),fetch_pose_positions(idle,0).rgb,entry_return_to_ready);
        vec3 en=normalize(mix(mix(fetch_pose_normals(ea,0).rgb,fetch_pose_normals(eb,0).rgb,entry_fraction),fetch_pose_normals(idle,0).rgb,entry_return_to_ready));
        if (entry_warrior_weight > 0.0) {
            ep=mix(ep,frozen_entry_warrior_positions(id,entry_warrior_frame,entry_warrior_last),entry_warrior_weight);
            en=normalize(mix(en,frozen_entry_warrior_normals(id,entry_warrior_frame,entry_warrior_last),entry_warrior_weight));
        }
        if (entry_fall_weight > 0.0) {
            ep=mix(ep,frozen_fall_positions(id,entry_fall_frame,entry_fall_last),entry_fall_weight);
            en=normalize(mix(en,frozen_fall_normals(id,entry_fall_frame,entry_fall_last),entry_fall_weight));
        }
        if (entry_walk_weight > 0.0) {
            ep=mix(ep,frozen_walk_positions(id,entry_walk_frame,entry_walk_last),entry_walk_weight);
            en=normalize(mix(en,frozen_walk_normals(id,entry_walk_frame,entry_walk_last),entry_walk_weight));
        }
        if (entry_jump_weight > 0.0) {
            ep=mix(ep,frozen_entry_jump_positions(id,entry_jump_frame,entry_jump_last),entry_jump_weight);
            en=normalize(mix(en,frozen_entry_jump_normals(id,entry_jump_frame,entry_jump_last),entry_jump_weight));
        }
        if (entry_return_weight > 0.0) {
            ep=rko_yaw(mix(ep,rko_yaw(frozen_entry_return_positions(id,entry_return_frame,entry_return_last),-entry_rko_return_yaw),entry_return_weight),entry_rko_return_yaw*entry_return_weight);
            en=normalize(rko_yaw(mix(en,rko_yaw(frozen_entry_return_normals(id,entry_return_frame,entry_return_last),-entry_rko_return_yaw),entry_return_weight),entry_rko_return_yaw*entry_return_weight));
        }
        if (entry_tumble_weight > 0.0) {
            ep=mix(ep,frozen_entry_tumble_positions(id,entry_tumble_frame,entry_tumble_last),entry_tumble_weight);
            en=normalize(mix(en,frozen_entry_tumble_normals(id,entry_tumble_frame,entry_tumble_last),entry_tumble_weight));
        }
        VERTEX=mix(VERTEX,ep,entry_weight);
        NORMAL=normalize(mix(NORMAL,en,entry_weight));
    }
    if (tumble_weight > 0.0) {
        int ti = int(floor(tumble_frame));
        ivec2 ta = ivec2(id % 2048, id / 2048 + ti*4);
        ivec2 tb = ivec2(id % 2048, id / 2048 + min(ti+1,96)*4);
        VERTEX = mix(VERTEX,mix(fetch_tumble_positions(ta,0).rgb,fetch_tumble_positions(tb,0).rgb,fract(tumble_frame)),tumble_weight);
        NORMAL = normalize(mix(NORMAL,mix(fetch_tumble_normals(ta,0).rgb,fetch_tumble_normals(tb,0).rgb,fract(tumble_frame)),tumble_weight));
    }
}
void fragment() {
    ALBEDO = texture(painted_albedo,UV).rgb;
    ALBEDO=mix(ALBEDO,vec3(0.25,0.95,1.0),active_hand*0.85);
    EMISSION=vec3(0.1,0.85,1.0)*active_hand*1.8;
    vec3 pbr = texture(painted_pbr,UV).rgb;
    ROUGHNESS = pbr.g;
    METALLIC = pbr.b;
}
