shader_type spatial;
render_mode cull_back;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
// Counter the horizontal fighter reflection only inside the two printed marks.
void fragment(){
    vec2 p=UV*2048.0;
    if(abs(p.x-1364.0)<51.0 && abs(p.y-450.0)<51.0) p.x=2728.0-p.x;
    if(abs(p.x-829.5)<79.0 && abs(p.y-1547.0)<111.0) p.x=1659.0-p.x;
    ALBEDO=textureGrad(atlas,p/2048.0,dFdx(UV),dFdy(UV)).rgb;
    ROUGHNESS=0.85;
}
