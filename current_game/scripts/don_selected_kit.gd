extends Node

const HURT = preload("res://scripts/body_hurtboxes.gd")

const down_air_variant:String = "160"
func down_air_speed()->float:
    return 1.6
const ROOT = "res://assets/don_kit/"
const NEW_CLIPS = {"neutral":"fox_neutral","up":"sagat_ground","air_up":"sagat_air","air_down":"fox_air_down","air_side":"fox_air_side"}

const STRIKES = {"neutral":[[14,21,"handL"],[30,36,"handL"],[47,58,"footR"]],"up":[[20,36,"handR"]],"air_up":[[1,13,"handR"]],"air_down":[[13,19,"footL"],[23,29,"footR"],[33,39,"footL"],[43,49,"footR"]],"air_side":[[7,8,"footR"],[13,14,"footL"],[19,20,"footR"],[26,27,"footL"],[32,33,"footR"]]}
const WINDOWS = {"neutral":Vector2(12.0/30,18.0/30),"side":Vector2(.20,.95),"up":Vector2(.45,1.8),"air_side":Vector2(.06,.60),"down":Vector2(21.0/30,42.0/30),"air_up":Vector2(5.0/30,11.0/30),"air_down":Vector2(14.0/30,16.0/30),"air_neutral":Vector2(.02,.60)}
var actor

var review_queries:Array=[]
var review_query_tick:int=-1
var clips := {}
var active := false
var move := ""
var elapsed := 0.0
var direction := 1.0
var serial := 0
var targets := []
var contacts := []
var crouch_weight := 0.0
var return_key := ""
var return_time := 0.0
var return_sample := -1.0
var presented_air_sample := 0.0
const RETURN_DURATION := 0.24


const GROUND_UP_PREP_END := 23.0/60.0 # source frame24; rise/turn stay 1x
const GROUND_UP_PREP_RATE := 1.25
const RECOVERY_RATE := 2.0
const QUICK_RECOVERY := ["side", "down"]
const TEMPO := {"neutral":Vector3(5.0/3.0,1.15,2.5),"side":Vector3(1.25,1.35,2.25)}
const TAIL_START := {"neutral":1.9,"up":28.0/30.0,"down":1.4,"air_up":.9,"air_down":1.6}
const TAIL_RATE := 3.0

const COMBO_STARTUP_RATE := 3.0
const COMBO_STRIKE_RATE := 2.5
const COMBO_TAIL_RATE := 6.0
const COMBO_BUFFER := 0.16
const COMBO_GATES := [0.75, 1.25]
var combo_beat := 0
var combo_buffer := 0.0
var combo_commits := 0
func press_combo():
    if active and move=="neutral" and combo_beat<2 and eligible():combo_buffer=COMBO_BUFFER
func neutral_seconds(source:float)->float:
    return minf(source,13.0/30.0)/COMBO_STARTUP_RATE+maxf(0,minf(source,1.9)-13.0/30.0)/COMBO_STRIKE_RATE+maxf(0,source-1.9)/COMBO_TAIL_RATE
func neutral_advance(time:float,delta:float)->float:
    var remaining:float=delta
    var t:float=time
    for segment in [Vector2(13.0/30.0,COMBO_STARTUP_RATE),Vector2(1.9,COMBO_STRIKE_RATE)]:
        var spent:float=minf(remaining,maxf(0,segment.x-t)/segment.y)
        t+=spent*segment.y;remaining-=spent
    return t+remaining*COMBO_TAIL_RATE
func recovery_duration(key:String, duration:float)->float:
    if key=="air_down":return duration/down_air_speed()
    if key=="up":return minf(duration,GROUND_UP_PREP_END)/GROUND_UP_PREP_RATE+maxf(0,duration-GROUND_UP_PREP_END)
    if key=="air_up":return duration
    if key=="neutral":return neutral_seconds(duration)
    if TAIL_START.has(key):return float(TAIL_START[key])+maxf(0,duration-float(TAIL_START[key]))/TAIL_RATE
    if key not in QUICK_RECOVERY:return duration
    var w:Vector2=WINDOWS[key]
    if TEMPO.has(key):
        var r:Vector3=TEMPO[key]
        return w.x/r.x+(w.y-w.x)/r.y+maxf(0.0,duration-w.y)/r.z
    return w.y+maxf(0.0,duration-w.y)/RECOVERY_RATE
func advance_source(key:String, time:float, delta:float)->float:

    if key=="air_down":return time+delta*down_air_speed()
    if key=="up":
        var spent:float=minf(delta,maxf(0,GROUND_UP_PREP_END-time)/GROUND_UP_PREP_RATE)
        return time+spent*GROUND_UP_PREP_RATE+(delta-spent)
    if key=="air_up":return time+delta
    if key=="neutral":return neutral_advance(time,delta)
    if TAIL_START.has(key):
        var spent:float=minf(delta,maxf(0,float(TAIL_START[key])-time))
        return time+spent+(delta-spent)*TAIL_RATE
    if key not in QUICK_RECOVERY:return time+delta
    var w:Vector2=WINDOWS[key]
    var r:Vector3=TEMPO.get(key,Vector3(1,1,RECOVERY_RATE))
    var remaining:float=delta
    var t:float=time
    for segment in [Vector2(w.x,r.x),Vector2(w.y,r.y)]:
        var spent:float=minf(remaining,maxf(0.0,segment.x-t)/segment.y)
        t+=spent*segment.y;remaining-=spent
    return t+remaining*r.z
var beam_visual: MeshInstance3D

var beam_effect_candidate := true
const BEAM_START := 5.45
const BEAM_END := 6.15
const BEAM_FINISH := BEAM_END + .20
const FINAL_MIN := 0.3
const FINAL_MAX := 1.4
var beam_hold := 0.0
var beam_fired := false
var beam_air := false
var air_pose_key := "beam_air"
var entry_pose:Dictionary = {}
var presented_beam_sample := 0.0
func smooth_air()->bool:
    return beam_air and air_pose_key=="beam_air"


func snapshot_presented(view)->Dictionary:
    var mat:ShaderMaterial=view.material
    mat.set_shader_parameter("entry_rko_return_yaw",mat.get_shader_parameter("rko_return_yaw"))

    for field in ["frame_a","frame_b","fraction","return_to_ready"]:
        mat.set_shader_parameter("entry_"+field,mat.get_shader_parameter(field))
    for prefix in ["warrior","fall","walk","jump","return","tumble"]:
        for suffix in ["frame","weight"]:
            mat.set_shader_parameter("entry_"+prefix+"_"+suffix,mat.get_shader_parameter(prefix+"_"+suffix))
        var tex:Texture2D=mat.get_shader_parameter(prefix+"_positions")
        mat.set_shader_parameter("entry_"+prefix+"_last",tex.get_height()/4-1 if tex else 0)
        if prefix in ["warrior","jump","return","tumble"]:
            for kind in ["positions","normals"]:
                var texture:Texture2D=mat.get_shader_parameter(prefix+"_"+kind)
                if texture:mat.set_shader_parameter("entry_"+prefix+"_"+kind,texture)
    return {"captured":true}
func air_release_frame(t:float)->float:
    var times:Array=[0.0,.12,.32,.65,.90]
    var frames:Array=[48.0,53.0,59.0,72.0,90.0]
    var rates:Array=[0.0,34.88372093023256,34.06113537117904,50.92491838955386,0.0]
    for i in 4:
        if t<=float(times[i+1]):
            var h:float=float(times[i+1])-float(times[i])
            var u:float=clampf((t-float(times[i]))/h,0,1)
            return (2*u*u*u-3*u*u+1)*float(frames[i])+(u*u*u-2*u*u+u)*h*float(rates[i])+(-2*u*u*u+3*u*u)*float(frames[i+1])+(u*u*u-u*u)*h*float(rates[i+1])
    return 90.0
func beam_clip_key()->String:
    return air_pose_key if beam_air else "beam"
var beam_fire_count := 0
var beam_fx
func start_beam():
    if active or not eligible() or actor.attack_cooldown>0 or actor.landing_lag>0:return
    beam_hold=0.0;beam_fired=false;beam_air=not actor.is_grounded();beam_anchored=false;beam_endpoint_time=-1.0
    entry_pose={};presented_beam_sample=0.0
    if smooth_air():entry_pose=snapshot_presented(actor._visual_root.get_node("DonPiedroVisual"))
    if beam_fx==null:
        beam_fx=preload("res://scripts/don_charge_fx.gd").new();actor.add_child(beam_fx)
    beam_fx.begin()
    var d:Dictionary=clip("beam")
    move="beam";active=true;elapsed=0;direction=actor.facing;serial+=1;targets.clear();contacts.clear()
    return_key=""
    actor.attack_cooldown=BEAM_FINISH+FINAL_MAX;actor.last_move="BEAM CHARGE AUDITION"
func beam_pose_time()->float:
    if beam_air:
        if not beam_fired:return minf(elapsed,19.0/30.0)
        var t:float=maxf(0,elapsed-BEAM_START)
        if smooth_air():return (air_release_frame(t)-1.0)/30.0
        var f:float=48.0
        if t<.06:f=lerpf(48,53,t/.06)
        elif t<.20:f=lerpf(53,59,(t-.06)/.14)
        elif t<.40:f=lerpf(59,65,(t-.20)/.20)
        elif t<.60:f=lerpf(65,72,(t-.40)/.20)
        else:f=lerpf(72,90,clampf((t-.60)/.30,0,1))
        return (f-1.0)/30.0
    if not beam_fired:return minf(elapsed,1.5)
    return 5.65
func beam_direction()->Vector3:
    return Vector3(direction,0,0)
func beam_origin(view,d:Dictionary)->Vector3:
    var p:=Vector3.ZERO
    for id in d.ids:
        var point:=position_at(d,id,beam_pose_time())
        if beam_fired and not beam_air:point=position_at(d,id,1.5).lerp(point,clampf((elapsed-BEAM_START)/.20,0,1))
        p+=point
    return view.to_global(p/maxi(1,d.ids.size()))


@export_range(4.0, 20.0, 0.5) var beam_range:float = 12.0
var beam_endpoint_time:float = -1.0
@export var beam_travel_speed:float = 30.0
var beam_anchor:=Vector3.ZERO
var beam_bend:=Vector3.ZERO
var beam_tip:=Vector3.ZERO
var beam_anchored:=false
var beam_turn_fx
const BEAM_STEP := 0.15
var beam_points := PackedVector3Array()
var beam_widths := PackedFloat32Array()
func beam_path_length()->float:
    return clampf(beam_range,4.0,20.0)
func beam_path_point(distance:float)->Vector3:
    return beam_anchor+Vector3(direction*clampf(distance,0,beam_path_length()),0,0)
func beam_radius(_distance:float)->float:
    return 0.10
func beam_damage(_distance:float)->float:
    return 8.0
func beam_segment(origin:Vector3,end:Vector3):
    var length:float=origin.distance_to(end)
    if length<.00001:return
    var dir:Vector3=(end-origin)/length
    var radius:float=beam_radius(origin.distance_to(beam_anchor))
    var shape:=BoxShape3D.new();shape.size=Vector3(length,radius*2,radius*2)
    var basis:=Basis(Vector3.FORWARD,-atan2(dir.y,dir.x))
    var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(basis,(origin+end)*.5);q.collision_mask=7;q.margin=0;HURT.prepare(actor,q)
    for hit in actor.get_world_3d().direct_space_state.intersect_shape(q,64):
        var victim=HURT.resolve(hit.collider)
        if actor.can_hit(victim) and victim not in targets:
            var contact:Vector3=origin+dir*clampf((victim.global_position+Vector3.UP*.7-origin).dot(dir),0,length)
            var distance:float=contact.distance_to(beam_anchor)
            var damage:float=beam_damage(distance)
            targets.append(victim);hit.position=contact
            contacts.append({"move":"beam","time":elapsed,"victim":victim.character_id,"serial":serial,"distance":distance,"damage":damage,"radius":radius})
            HURT.deliver(victim,damage,(dir+Vector3.UP*.25).normalized(),4.0*damage/8.0,hit,actor)
func beam_tick(time:float,view,d:Dictionary):
    if not beam_fired or time<BEAM_START or time>BEAM_END:
        if beam_fx and beam_fired:beam_fx.stop()
        if beam_turn_fx:beam_turn_fx.stop()
        return
    if not beam_anchored:
        beam_anchor=beam_origin(view,d);beam_anchored=true
        beam_bend=beam_path_point(beam_path_length())
    var travel:float=minf(beam_path_length(),maxf(.001,(time-BEAM_START)*beam_travel_speed))
    var excluded:Array[RID]=[actor.get_rid()]
    for fighter in actor.get_tree().get_nodes_in_group("fighters"):
        if fighter is CollisionObject3D:excluded.append(fighter.get_rid())
    beam_points=PackedVector3Array([beam_anchor]);beam_widths=PackedFloat32Array([beam_radius(0)])
    var distance:float=0
    while distance<travel-.00001:
        var next:float=minf(travel,distance+BEAM_STEP)
        var origin:Vector3=beam_points[-1];var end:Vector3=beam_path_point(next)
        var ray:=PhysicsRayQueryParameters3D.create(origin,end,1,excluded)
        var wall:Dictionary=actor.get_world_3d().direct_space_state.intersect_ray(ray)
        if not wall.is_empty():end=wall.position
        beam_points.append(end);beam_widths.append(beam_radius(end.distance_to(beam_anchor)))
        beam_segment(origin,end)
        distance=next
        if not wall.is_empty():break
    beam_tip=beam_points[-1]

    beam_fx.release_effect(beam_anchor,beam_anchor+Vector3(direction*.001,0,0),time-BEAM_START)
    beam_fx.shell.hide();beam_fx.core.hide();beam_fx.traces.hide()
    if beam_turn_fx==null:
        beam_turn_fx=preload("res://scripts/don_beam_path_fx.gd").new();actor.add_child(beam_turn_fx)
    beam_turn_fx.draw_path(beam_points,beam_widths)
    var reached:bool=travel>=beam_path_length() or beam_tip.distance_to(beam_anchor)<travel-.001
    if reached and beam_endpoint_time<0:beam_endpoint_time=time
    beam_turn_fx.draw_endpoint(beam_tip,time-beam_endpoint_time if beam_endpoint_time>=0 else -1.0)

func _exit_tree():
    if is_instance_valid(beam_visual):beam_visual.queue_free()
func _ready():
    actor=get_parent()
func clip(key:String)->Dictionary:
    if not clips.has(key):
        var path_key:String=NEW_CLIPS.get(key,key)
        if key=="air_down":path_key="fox_air_down_"+down_air_variant
        var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+path_key+"/meta.json"))
        d.bytes=FileAccess.get_file_as_bytes(ROOT+path_key+"/positions.bin")
        var n:PackedByteArray=FileAccess.get_file_as_bytes(ROOT+path_key+"/normals.bin")
        assert(d.bytes.size()==d.frames.size()*8192*12)
        d.positions=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBF,d.bytes))
        d.normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBH,n))
        d.ids=[]
        var all:Array=d.contact_vertex_ids
        for i in mini(64,all.size()):d.ids.append(all[mini(all.size()-1,int(i*all.size()/64.0))])
        if NEW_CLIPS.has(key):
            d.groups=d.contact_groups
            d.ids=[]
            for limb in d.groups:
                var group:Array=d.groups[limb].map(func(value):return int(value))
                d.groups[limb]=group
                for i in mini(24,group.size()):
                    var id:int=group[mini(group.size()-1,int(i*group.size()/24.0))]
                    if id not in d.ids:d.ids.append(id)
        elif key=="up":d.groups=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"up/contact_groups.json"))
        clips[key]=d
    return clips[key]
func eligible()->bool:
    if not actor.controls_enabled or actor.stocks<=0 or actor.hitstun>0 or actor.freeze_remaining>0 or actor.sleep_remaining>0 or actor.magic_locked() or actor.drop_committed or is_instance_valid(actor.caught_by):return false
    if actor.tumble and actor.tumble.active:return false
    if actor.revival and actor.revival.phase!="idle":return false
    if actor.is_ledge_intangible():return false
    if actor.don_fireball.active or (actor.don_hurricane and actor.don_hurricane.active):return false
    return true
func start(aim:Vector2,air:bool):
    if active or not eligible() or actor.attack_cooldown>0 or actor.landing_lag>0:return

    if air and actor._drop_time>0 and (absf(aim.y)>.1 or absf(aim.x)<=.1):return
    var key:String=""
    if air:
        if aim.y>.1:key="air_down"
        elif aim.y<-.1:key="air_up"
        elif absf(aim.x)>.1:key="air_side"
        else:key="air_neutral"
    elif aim.y>.1:key="down"
    elif aim.y<-.1:key="up"
    elif absf(aim.x)>.1:key="side"
    else:key="neutral"
    if key.is_empty():return
    if absf(aim.x)>.1:actor.facing=signf(aim.x)
    var d:Dictionary=clip(key)
    move=key;active=true;elapsed=0;direction=actor.facing;serial+=1;targets.clear();contacts.clear()
    combo_beat=0;combo_buffer=0;combo_commits=1 if key=="neutral" else 0
    presented_air_sample=0.0
    return_key=""
    actor.attack_cooldown=recovery_duration(key,float(d.duration))
    actor.last_move={"neutral":"PUNCH PUNCH KICK (WIP)","side":"BENCAO","up":"LUNGING UPPERCUT (REVIEW)","down":"LEG SWEEP","air_side":"FIVE KICK (REVIEW)","air_up":"RISING UPPERCUT (PROVISIONAL)","air_down":"DOWNWARD BICYCLE","air_neutral":"SINGLE HURRICANE"}[key]
func cancel():
    uppercut_flight=false;uppercut_step_y=0.0
    entry_pose={}
    combo_buffer=0;combo_beat=0
    beam_anchored=false;beam_points.clear();beam_widths.clear()
    if beam_fx:beam_fx.stop()
    if beam_turn_fx:beam_turn_fx.stop()
    if is_instance_valid(actor) and is_instance_valid(actor._visual_root):
        var v=actor._visual_root.get_node_or_null("DonPiedroVisual")
        if v:v.rotation.z=0
    if active:actor.attack_cooldown=0
    active=false;elapsed=0;move="";targets.clear();crouch_weight=0
    return_key="";return_time=0;return_sample=-1.0
    if beam_visual:beam_visual.hide()
func guard():
    if not eligible():cancel();return
    if active and move.begins_with("air_") and actor.is_grounded():

        var sample:float=presented_air_sample
        var landing_key:String=move
        cancel()
        return_key=landing_key;return_time=0;return_sample=sample
        return
    if active and move=="beam" and beam_air:
        if actor.is_grounded():
            var retained:float=presented_beam_sample
            var keep:bool=smooth_air()
            var retained_key:String=beam_clip_key()
            cancel()
            if keep:return_key=retained_key;return_time=0;return_sample=retained
        return

    if active and move=="up" and uppercut_flight:
        if elapsed>=77.0/60.0 and not actor.is_grounded():cancel()
        return
    if active and not move.begins_with("air_") and (not actor.is_grounded() or actor.velocity.y>.01):cancel()
var uppercut_flight := false
var uppercut_step_y := 0.0
func before_move():
    uppercut_step_y=0.0
    if active:
        actor.facing=direction



        if not move.begins_with("air_"):actor.velocity.x=0
        if move=="up":
            var d:Dictionary=clip(move)
            var dt:float=1.0/Engine.physics_ticks_per_second
            actor.velocity.x=direction*(ground_travel(d,advance_source(move,elapsed,dt))-ground_travel(d,elapsed))/dt
            uppercut_step_y=rise_at(d,advance_source(move,elapsed,dt))-rise_at(d,elapsed)
            if uppercut_step_y>0.000001:uppercut_flight=true
            if uppercut_flight:actor.velocity.y=uppercut_step_y/dt
func rise_at(d:Dictionary,t:float)->float:
    var f:float=clampf(t*120,0,d.root_y.size()-1)
    var i:int=int(f)
    return lerpf(float(d.root_y[i]),float(d.root_y[mini(i+1,d.root_y.size()-1)]),f-i)
func ground_travel(d:Dictionary,t:float)->float:
    var f:float=clampf(t*120,0,d.root_x.size()-1)
    var i:int=int(f)
    return lerpf(float(d.root_x[i]),float(d.root_x[mini(i+1,d.root_x.size()-1)]),f-i)
func sample_index(d:Dictionary,t:float)->float:
    if not d.has("sample_times"):return clampf(t*float(d.get("sample_rate",120)),0,d.frames.size()-1)
    var times:Array=d.sample_times
    if t<=float(times[0]):return 0.0
    if t>=float(times[-1]):return float(times.size()-1)
    var lo:int=0
    var hi:int=times.size()-1
    while hi-lo>1:
        var mid:int=(lo+hi)/2
        if float(times[mid])<=t:lo=mid
        else:hi=mid
    return float(lo)+(t-float(times[lo]))/(float(times[hi])-float(times[lo]))
func position_at(d:Dictionary,id:int,t:float)->Vector3:
    var f:float=sample_index(d,t)
    var lo:int=int(f);var hi:int=mini(lo+1,d.frames.size()-1)
    var a:int=(lo*8192+id)*12;var b:int=(hi*8192+id)*12
    var bytes:PackedByteArray=d.bytes
    return Vector3(bytes.decode_float(a),bytes.decode_float(a+4),bytes.decode_float(a+8)).lerp(Vector3(bytes.decode_float(b),bytes.decode_float(b+4),bytes.decode_float(b+8)),f-lo)


func down_air_bounds(view,d:Dictionary,time:float,limb:String)->Dictionary:
    var low:=Vector3(INF,INF,INF)
    var high:=Vector3(-INF,-INF,-INF)
    for id in d.groups[limb]:
        var point:Vector3=view.to_global(position_at(d,int(id),time))
        low=low.min(point);high=high.max(point)
    var radius:float=.245
    var y:float=low.y-.065
    var z:float=(low.z+high.z)*.5


    var a:=Vector3(low.x+.055,y,z)
    var b:=Vector3(high.x-.055,y,z)
    if b.x<a.x:a.x=(low.x+high.x)*.5;b.x=a.x
    return {"a":a,"b":b,"radius":radius}
func after_tick(delta:float):
    guard()
    if not active:return
    if move=="up" and uppercut_flight:
        if (uppercut_step_y>0 and actor.is_on_ceiling()) or (uppercut_step_y<0 and actor.is_grounded()):

            var retained:float=elapsed*120
            cancel()
            return_key="up";return_sample=retained;return_time=0
            return
    var d:Dictionary=clip(beam_clip_key() if move=="beam" else move)
    var end:float=minf(BEAM_FINISH if move=="beam" else float(d.duration),advance_source(move,elapsed,delta))
    var stop_combo:bool=false
    if move=="neutral" and combo_beat<2 and end>=float(COMBO_GATES[combo_beat]):
        if combo_buffer>0:
            combo_beat+=1;combo_commits+=1;combo_buffer=0
        else:
            end=float(COMBO_GATES[combo_beat]);stop_combo=true
    combo_buffer=maxf(0,combo_buffer-delta)
    var time:float=elapsed
    var view=actor._visual_root.get_node("DonPiedroVisual")
    actor._visual_root.scale=Vector3.ONE
    view.rotation.y=0 if direction>0 else PI
    if move=="beam":
        if not beam_fired:
            end=minf(BEAM_START,elapsed+delta)
            if elapsed>=BEAM_START-.00001:
                beam_hold+=delta
                var held:bool=actor._special_was_down
                if beam_hold>=FINAL_MAX-.00001 or (beam_hold>=FINAL_MIN-.00001 and not held):
                    beam_fired=true;beam_fire_count+=1
            actor.attack_cooldown=BEAM_FINISH-end+FINAL_MAX-beam_hold
        view.rotation.z=0.0
        if not beam_fired:beam_fx.charge(beam_origin(view,d),clampf((end+beam_hold)/(BEAM_START+FINAL_MAX),0,1))
        beam_tick(end,view,d)
        elapsed=end
        if elapsed>=BEAM_FINISH:finish_naturally()
        return
    var window:Vector2=WINDOWS[move]
    while time<end-.000001:
        time=minf(time+1.0/120,end)
        var beat:int=-1
        var limb:String=""
        if STRIKES.has(move):
            var strikes:Array=STRIKES[move]
            for i in strikes.size():
                var strike:Array=strikes[i]
                var source_fps:float=60.0 if move in ["air_side","up","air_up"] else 30.0
                if time>=(float(strike[0])-1.0)/source_fps and time<=(float(strike[1])-1.0)/source_fps:
                    beat=i;limb=strike[2];break
            if beat<0:continue
        elif time<window.x or time>window.y:continue
        for id in d.ids:
            if STRIKES.has(move) and id not in d.groups[limb]:continue
            if move=="up" and not NEW_CLIPS.has(move):


                limb="R" if time>=.96 and time<=1.22 else ""
                if limb.is_empty() or id not in d.groups[limb]:continue
            var point:Vector3=view.to_global(position_at(d,id,time))

            var shape:Shape3D=SphereShape3D.new();shape.radius=.035
            var transform:=Transform3D(Basis.IDENTITY,point)
            var bounds:Dictionary={}
            if move=="air_down":
                if id!=d.ids.filter(func(value):return value in d.groups[limb])[0]:continue
                bounds=down_air_bounds(view,d,time,limb)
                shape=CapsuleShape3D.new();shape.radius=bounds.radius;shape.height=bounds.a.distance_to(bounds.b)+2*bounds.radius
                point=(bounds.a+bounds.b)*.5
                transform.origin=point
                if bounds.a.distance_to(bounds.b)>.000001:transform.basis=Basis(Quaternion(Vector3.UP,(bounds.b-bounds.a).normalized()))
            var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=transform;q.collision_mask=7;q.margin=0
            HURT.prepare(actor,q)
            if move=="air_down":
                var tick:int=Engine.get_physics_frames()
                if review_query_tick!=tick:review_queries.clear();review_query_tick=tick
                review_queries.append({"p":point,"radius":shape.radius,"source":time,"vertex":id,"beat":beat,"limb":limb,"a":bounds.a,"b":bounds.b})
            for hit in actor.get_world_3d().direct_space_state.intersect_shape(q,64):
                var victim=HURT.resolve(hit.collider)
                if not actor.can_hit(victim):continue
                if move=="air_down" and (victim.global_position.x-actor.global_position.x)*direction<-.05:continue
                var token:String=str(victim.get_instance_id())+":"+str(beat)
                if actor.can_hit(victim) and token not in targets:
                    targets.append(token);hit.position=point
                    contacts.append({"move":move,"time":time,"point":[point.x,point.y,point.z],"vertex":id,"beat":beat,"limb":limb,"victim":victim.character_id,"serial":serial})
                    var damage:float=3.0 if move in ["neutral","air_down","air_side"] else 7.0
                    HURT.deliver(victim,damage,Vector3(direction,.85 if move in ["up","air_up"] else (-.65 if move=="air_down" else .35),0).normalized(),1.0 if move in ["neutral","air_down","air_side"] else 3.5,hit,actor)
    elapsed=end
    if stop_combo or elapsed>=float(d.duration):
        finish_naturally()
func finish_naturally():
    uppercut_flight=false;uppercut_step_y=0.0
    if beam_fx:beam_fx.stop()
    if beam_turn_fx:beam_turn_fx.stop()
    actor._visual_root.get_node("DonPiedroVisual").rotation.z=0

    return_key=beam_clip_key() if move=="beam" else move;return_time=0;return_sample=beam_pose_time()*120 if move=="beam" else -1.0
    if move=="neutral":return_sample=elapsed*120
    combo_buffer=0
    if move=="beam" and smooth_air():return_sample=presented_beam_sample
    var held:bool=move=="down" and actor._down_was_down and actor.is_grounded()
    crouch_weight=1.0 if held else 0.0
    if held:return_key=""
    active=false;move="";elapsed=0;actor.attack_cooldown=0;targets.clear()
    beam_anchored=false;beam_points.clear();beam_widths.clear()
    if beam_visual:beam_visual.hide()
func present_return(delta:float,view):
    if return_key.is_empty():return
    var d:Dictionary=clip(return_key)
    view.material.set_shader_parameter("return_positions",d.positions)
    view.material.set_shader_parameter("return_normals",d.normals)
    view.material.set_shader_parameter("return_frame",return_sample if return_sample>=0 else float(d.frames.size()-1))
    view.material.set_shader_parameter("return_last",d.frames.size()-1)
    var t:float=clampf(return_time/RETURN_DURATION,0,1)
    view.material.set_shader_parameter("return_weight",1.0-t*t*(3.0-2.0*t))
    return_time+=delta
    if return_time>=RETURN_DURATION:return_key=""
func present(delta:float,view)->bool:
    guard()
    var held:bool=eligible() and actor.is_grounded() and actor.velocity.y<=.01 and actor._down_was_down and actor.attack_cooldown<=0


    if not active and not held and crouch_weight>0 and eligible():
        return_key="down";return_time=0;return_sample=-1.0;crouch_weight=0
    if active and move.begins_with("air_"):presented_air_sample=sample_index(clip(move),elapsed) if move=="air_down" else elapsed*(480.0 if move=="air_side" else 120.0)
    if active:crouch_weight=1
    elif held:crouch_weight=minf(1,crouch_weight+delta/.12)
    else:crouch_weight=maxf(0,crouch_weight-delta/.12)
    if not active and crouch_weight<=0:return false
    var key:String=move if active else "down"
    var d:Dictionary=clip(beam_clip_key() if key=="beam" else key)
    view.material.set_shader_parameter("warrior_positions",d.positions)
    view.material.set_shader_parameter("warrior_normals",d.normals)
    view.material.set_shader_parameter("warrior_last",d.frames.size()-1)
    var pose_time:float=elapsed
    if key=="beam":
        pose_time=beam_pose_time()
        presented_beam_sample=pose_time*120
        if smooth_air() and elapsed<.14 and not entry_pose.is_empty():
            var u:float=clampf(elapsed/.14,0,1)
            view.material.set_shader_parameter("entry_weight",1.0-u*u*(3.0-2.0*u))
    if key=="beam" and beam_fired and not beam_air:
        view.material.set_shader_parameter("return_positions",d.positions)
        view.material.set_shader_parameter("return_normals",d.normals)
        view.material.set_shader_parameter("return_frame",1.5*120)
        view.material.set_shader_parameter("return_last",d.frames.size()-1)
        view.material.set_shader_parameter("return_weight",1.0-clampf((elapsed-BEAM_START)/.20,0,1))
    view.material.set_shader_parameter("warrior_frame",(sample_index(d,pose_time) if key=="air_down" else pose_time*(480.0 if key=="air_side" else 120.0)) if active else 0.0)
    view.material.set_shader_parameter("warrior_weight",1.0 if active else crouch_weight)
    view.material.set_shader_parameter("fall_weight",0.0)
    view.gathering.hide()
    return true
