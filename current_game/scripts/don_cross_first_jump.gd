extends "res://scripts/don_approved_jumps.gd"


var launch_y:float=0.0
var source_frame:float=1.0
var cross_index:float=0.0
var cross_key:String="cross_squat"
var flight_key:String="cross_short"
var flight_age:float=0.0
func setup(mat:ShaderMaterial)->void:
    super.setup(mat)
    for key in ["cross_squat","cross_short","cross_full","cross_land"]:CACHE.clip(key)
func observe(dt:float,a,mat:ShaderMaterial)->void:
    var old_takeoffs:int=takeoffs
    super.observe(dt,a,mat)
    if clip_key!="fox_jump" or phase.is_empty():return
    if takeoffs>old_takeoffs:
        launch_y=a.position.y-a.velocity.y*dt
        flight_age=0.0
        flight_key="cross_short" if a.velocity.y<a.ssb_movement.arc_full_hop_speed()*.9 else "cross_full"
    elif phase=="flight":flight_age+=dt
    if phase=="squat":
        cross_key="cross_squat"
        cross_index=clampf(float(a.ssb_movement.squat_elapsed)/2.0,0,1)
    elif phase=="flight":
        cross_key=flight_key
        cross_index=flight_age*30.0
        weight=1.0

        if a.position.y<launch_y-.1 and a.velocity.y<0:
            weight=1.0-smoothstep(.1,1.0,launch_y-a.position.y)
    elif phase=="land":
        cross_key="cross_land"
        cross_index=elapsed*30.0
        weight=1.0-smoothstep(0.0,.1,elapsed)
        if elapsed>=.1:phase="";weight=0.0
    var data:Dictionary=CACHE.clip(cross_key)
    cross_index=clampf(cross_index,0,data.frames.size()-1)
    var low:int=int(cross_index);var high:int=mini(low+1,data.frames.size()-1)
    source_frame=lerpf(float(data.frames[low]),float(data.frames[high]),cross_index-low)
func finish(mat:ShaderMaterial)->void:
    if clip_key!="fox_jump":
        super.finish(mat)
        return
    if phase.is_empty() or weight<=0:return
    CACHE.present(mat,"jump",cross_key,cross_index,weight)
    if entry_age<ENTRY_BLEND:
        mat.set_shader_parameter("entry_weight",1.0-smoothstep(0.0,ENTRY_BLEND,entry_age))
