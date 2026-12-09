extends RefCounted

const CACHE = preload("res://scripts/don_approved_cache.gd")
var phase := ""
var clip_key := "fox_jump"
var elapsed := 0.0
var weight := 0.0
var sample := 0.0
var armed := false
var ordinary_flight := false
var was_ground := true
var last_jumps := 0
var takeoffs := 0
var double_takeoffs := 0
var landings := 0
var locomotion_release := 0.0
var entry_age := 1.0
const ENTRY_BLEND := 0.10
func capture_transition(a,view)->void:
    var ground:bool=a.is_grounded() and a.velocity.y<=0
    var squatting:bool=a.ssb_movement and a.ssb_movement.squat_left>=0
    if (squatting and ground and phase!="squat") or (ordinary_flight and not was_ground and ground):
        a.don_selected_kit.snapshot_presented(view)
        entry_age=0.0
func cancel()->void:
    phase="";armed=false;ordinary_flight=false;weight=0.0;elapsed=0.0
    was_ground=true;last_jumps=0
func setup(mat:ShaderMaterial)->void:
    CACHE.clip("fox_jump");CACHE.clip("jump_double")
    mat.set_shader_parameter("jump_weight",0.0)
func observe(dt:float,a,mat:ShaderMaterial)->void:
    weight=0.0
    mat.set_shader_parameter("jump_weight",0.0)
    var ground:bool=a.is_grounded() and a.velocity.y<=0
    var busy:bool=not a.controls_enabled or a.stocks<=0 or a.hitstun>0 or a.sleep_remaining>0 or a.charging or a.shielding or a.recovery_active>0 or a.drop_committed or a.is_ledge_intangible() or a.magic_locked()
    busy=busy or (a.tumble and a.tumble.active) or (a.revival and a.revival.phase!="idle") or (a.don_hurricane and a.don_hurricane.active) or a.don_fireball.active or (a.don_selected_kit and a.don_selected_kit.active)
    busy=busy or (a.reaction_recovery and (not a.reaction_recovery.knockdown_phase.is_empty() or not a.reaction_recovery.lab_move.is_empty()))
    busy=busy or (a.don_reflect and a.don_reflect.active) or is_instance_valid(a.caught_by)
    if busy:
        phase="";armed=false;ordinary_flight=false
    else:
        var squatting:bool=a.ssb_movement and a.ssb_movement.squat_left>=0
        if squatting and ground:
            armed=true;phase="squat";clip_key="fox_jump";elapsed=0
            sample=lerpf(1,8,clampf(float(a.ssb_movement.squat_elapsed+1)/3.0,0,1));weight=1.0
        elif not ground and a.jumps_used==1 and (armed or (was_ground and a.velocity.y>0)):
            phase="flight";clip_key="fox_jump";elapsed=0;armed=false;ordinary_flight=true;takeoffs+=1
        elif armed:
            armed=false;phase=""
        if not ground and a.jumps_used>1 and last_jumps<=1:
            phase="flight";clip_key="jump_double";elapsed=0;ordinary_flight=true;double_takeoffs+=1
        if ordinary_flight and not was_ground and ground:
            phase="land";elapsed=0;ordinary_flight=false;landings+=1;locomotion_release=0.0
        if phase=="flight":
            elapsed+=dt
            if clip_key=="fox_jump":
                sample=minf(8.0+elapsed*30.0,29.0);weight=1.0
                if sample>=29.0:weight=1.0-smoothstep(.70,.85,elapsed)
            else:
                sample=minf(20.0+elapsed*30.0,50.0);weight=1.0
        elif phase=="land":
            if not ground:phase=""
            else:
                elapsed+=dt
                var terminal:float=72.0 if clip_key=="fox_jump" else 90.0
                sample=minf((50.0 if clip_key=="fox_jump" else 55.0)+elapsed*30.0,terminal)
                weight=clampf((terminal-sample)/8.0,0,1)


                if absf(a.velocity.x)>.05 or locomotion_release>0:
                    locomotion_release+=dt
                    weight*=1.0-smoothstep(0.0,0.10,locomotion_release)
                if sample>=terminal or locomotion_release>=.10:phase=""
    was_ground=ground;last_jumps=a.jumps_used
    if busy:entry_age=1.0
    else:entry_age+=dt
func finish(mat:ShaderMaterial)->void:
    if phase.is_empty() or weight<=0:return
    CACHE.present(mat,"jump",clip_key,(sample-1.0)*4.0,weight)
    if entry_age<ENTRY_BLEND:
        mat.set_shader_parameter("entry_weight",1.0-smoothstep(0.0,ENTRY_BLEND,entry_age))
