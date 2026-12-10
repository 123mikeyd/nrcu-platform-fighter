extends RefCounted

const ROOT := "res://assets/don_piedro/ground_jump/"
static var clips: Dictionary = {}
var phase := ""
var elapsed := 0.0
var weight := 0.0
var sample := 0.0
var armed := false
var ordinary_flight := false
var was_ground := true
var last_jumps := 0
var takeoffs := 0
var landings := 0
func setup(mat: ShaderMaterial) -> void:
    if clips.is_empty():
        var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"jump.json"))
        for key in ["squat","takeoff","land"]:
            var count: int = meta[key].samples
            var p := FileAccess.get_file_as_bytes(ROOT+key+"_positions.bin")
            var n := FileAccess.get_file_as_bytes(ROOT+key+"_normals.bin")
            assert(p.size()==count*8192*12 and n.size()==count*8192*6)
            clips[key]={"last":count-1,"p":preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,count*4,false,Image.FORMAT_RGBF,p)),"n":preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048, count*4,false,Image.FORMAT_RGBH,n))}
    mat.set_shader_parameter("jump_weight",0.0)
func observe(dt:float,a,mat:ShaderMaterial) -> void:
    weight=0.0
    mat.set_shader_parameter("jump_weight",0.0)
    var ground:bool=a.is_grounded() and a.velocity.y<=0
    var busy:bool=not a.controls_enabled or a.stocks<=0 or a.hitstun>0 or a.sleep_remaining>0 or a.charging or a.shielding or a.recovery_active>0 or a.drop_committed or a.is_ledge_intangible() or a.magic_locked()
    busy=busy or (a.tumble and a.tumble.active) or (a.revival and a.revival.phase!="idle") or (a.don_hurricane and a.don_hurricane.active) or a.don_fireball.active or (a.don_selected_kit and a.don_selected_kit.active)
    busy=busy or (a.reaction_recovery and (not a.reaction_recovery.knockdown_phase.is_empty() or not a.reaction_recovery.lab_move.is_empty()))
    busy=busy or (a.don_reflect and a.don_reflect.active)
    if busy:
        phase="";armed=false;ordinary_flight=false
    else:
        var squatting:bool=a.ssb_movement and a.ssb_movement.squat_left>=0
        if squatting and ground:
            armed=true;phase="squat";elapsed=0
            sample=clampf(float(a.ssb_movement.squat_elapsed+1)/3.0,0,1)*float(clips.squat.last);weight=1.0
        elif armed and not ground and a.jumps_used==1 and a.velocity.y>0:
            phase="takeoff";elapsed=0;armed=false;ordinary_flight=true;takeoffs+=1
        elif armed:
            armed=false;phase=""
        if a.jumps_used>1 and last_jumps<=1:

            phase="";ordinary_flight=false
        if ordinary_flight and not was_ground and ground:
            phase="land";elapsed=0;ordinary_flight=false;landings+=1
        if phase=="takeoff":
            elapsed+=dt;sample=minf(elapsed/.14,1.0)*float(clips.takeoff.last);weight=clampf((.14-elapsed)/.06,0,1)
            if elapsed>=.14:phase=""
        elif phase=="land":
            if not ground:phase=""
            else:
                elapsed+=dt;sample=minf(elapsed/.24,1.0)*float(clips.land.last);weight=clampf((.24-elapsed)/.10,0,1)
                if elapsed>=.24:phase=""
    was_ground=ground;last_jumps=a.jumps_used
func finish(mat:ShaderMaterial) -> void:
    if phase.is_empty() or weight<=0:return
    var c:Dictionary=clips[phase]
    mat.set_shader_parameter("jump_positions",c.p);mat.set_shader_parameter("jump_normals",c.n)
    mat.set_shader_parameter("jump_last",c.last);mat.set_shader_parameter("jump_frame",sample);mat.set_shader_parameter("jump_weight",weight)
