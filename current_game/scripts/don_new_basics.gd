extends "res://scripts/don_selected_kit.gd"


const CLOCK = preload("res://scripts/don_chop_clock.gd")
var travel_debt := 0.0
var requested_step := 0.0
var slap_count := 0
var slap_events:Array=[]
var slap_player:AudioStreamPlayer

var woo_player:AudioStreamPlayer
var woo_count := 0
var woo_events:Array=[]
var woo_beats:Array=[]
const WOO_CLIPS:=["res://assets/don_chop_audio/don_woo_a.mp3","res://assets/don_chop_audio/don_woo_b.mp3"]
var woo_next := 0
func confirmed_chop_woo():
    if not active or move!="neutral" or combo_beat in woo_beats:return
    woo_beats.append(combo_beat)
    if woo_player==null:
        woo_player=AudioStreamPlayer.new();woo_player.name="DonChopWoo"
        woo_player.bus="SFX";woo_player.volume_db=-6;woo_player.max_polyphony=1
        actor.add_child(woo_player)
    # Owned Suno woos (see steam/CREDITS_AND_LICENSES.md); alternate A, B, A, B...
    woo_player.stream=load(WOO_CLIPS[woo_next])
    woo_next=(woo_next+1)%WOO_CLIPS.size()
    woo_player.play()
    woo_count+=1
    woo_events.append({"serial":serial,"beat":combo_beat,"source_time":elapsed,"tick":Engine.get_physics_frames()})


const BASIC_PHASES = {} # Preserve current occupied slots; only selected chops use the new clock.
func phase_seconds(source:float,p:Array)->float:
    return minf(source,p[0])/p[2]+maxf(0,minf(source,p[1])-p[0])/p[3]+maxf(0,source-p[1])/p[4]
func phase_advance(time:float,delta:float,p:Array)->float:
    var remaining:float=delta
    var t:float=time
    for segment in [Vector2(p[0],p[2]),Vector2(p[1],p[3])]:
        var spent:float=minf(remaining,maxf(0,segment.x-t)/segment.y)
        t+=spent*segment.y;remaining-=spent
    return t+remaining*p[4]
func recovery_duration(key:String,duration:float)->float:
    if BASIC_PHASES.has(key):return phase_seconds(duration,BASIC_PHASES[key])
    return super.recovery_duration(key,duration)
func advance_source(key:String,time:float,delta:float)->float:
    if BASIC_PHASES.has(key):return phase_advance(time,delta,BASIC_PHASES[key])
    return super.advance_source(key,time,delta)
const CHOP_PHASES = [31.0/30,36.0/30,5.0,1.5,5.0]
func next_source(dt:float)->float:
    return minf((combo_beat+1)*CHOP_SECONDS,combo_beat*CHOP_SECONDS+phase_advance(elapsed-combo_beat*CHOP_SECONDS,dt,CHOP_PHASES))
func strike_seconds(_beat:int)->float:
    return phase_seconds(CHOP_SECONDS,CHOP_PHASES)
func contact_slap():
    if slap_player==null:
        slap_player=AudioStreamPlayer.new();actor.add_child(slap_player)
    slap_player.stream=load("res://assets/don_chop_audio/slap_%d.wav"%[combo_beat+1])
    slap_player.volume_db=-3
    slap_player.play()
    slap_count+=1
    slap_events.append({"beat":combo_beat,"source_time":elapsed,"tick":Engine.get_physics_frames()})
const CHOP_RATE := 1.0
const CHOP_SECONDS := 2.0
var tick_origin := Vector3.ZERO
func root_at(t:float)->float:
    var values:Array=clip("neutral").root_x
    var f:float=clampf(t*120,0,values.size()-1)
    var lo:int=int(f)
    return lerpf(float(values[lo]),float(values[mini(lo+1,values.size()-1)]),f-lo)
func before_move():
    super.before_move()
    if active and move=="neutral":
        var dt:float=actor.get_physics_process_delta_time()
        var end:float=next_source(dt)
        tick_origin=actor.global_position

        var authored:float=(root_at(end)-root_at(elapsed))*.85
        var follow:float=0.0

        var connected:bool=false
        for hit in contacts:
            if hit.beat==combo_beat:connected=true
        if connected:follow=minf(travel_debt,dt*.9)
        requested_step=authored+follow
        travel_debt-=follow
        actor.velocity.x=direction*requested_step/maxf(dt,.000001)
var next_chop := false
func clip(key:String)->Dictionary:
    if key in ["down","up"]:
        var d:Dictionary=super.clip(key)
        if not d.has("contact_bytes"):
            var folder:String="down" if key=="down" else "sagat_ground"
            d.contact_bytes=FileAccess.get_file_as_bytes(ROOT+folder+"/contact_positions.bin")
            d.contact_lookup={}
            for i in d.contact_vertex_ids.size():d.contact_lookup[int(d.contact_vertex_ids[i])]=i
            clips[key]=d
        return d
    if key!="neutral":return super.clip(key)
    if not clips.has(key):

        var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"chop_support_review/meta.json"))
        d.bytes=FileAccess.get_file_as_bytes(ROOT+"chop_support_review/positions.bin")
        d.positions=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBF,d.bytes))
        d.normals=preload("res://scripts/web_vat_samples.gd").create_source_texture(Image.create_from_data(2048,d.frames.size()*4,false,Image.FORMAT_RGBH,FileAccess.get_file_as_bytes(ROOT+"chop_support_review/normals.bin")))
        d.ids=d.contact_vertex_ids
        d.contact_bytes=FileAccess.get_file_as_bytes(ROOT+"chop_support_review/contact_positions.bin")
        d.contact_lookup={}
        for i in d.ids.size():d.contact_lookup[int(d.ids[i])]=i
        assert(d.bytes.size()==d.frames.size()*8192*12)
        assert(d.contact_bytes.size()==721*int(d.contact_stride)*12)
        clips[key]=d
    return clips[key]

func sparse_index(d:Dictionary,t:float)->float:
    var ts:Array=d.source_times
    var lo:int=0
    var hi:int=ts.size()-1
    while hi-lo>1:
        var mid:int=(lo+hi)/2
        if float(ts[mid])<=t:lo=mid
        else:hi=mid
    return lo+clampf((t-float(ts[lo]))/maxf(float(ts[hi])-float(ts[lo]),.000001),0,1)
func position_at(d:Dictionary,id:int,t:float)->Vector3:
    if not d.has("source_times"):return super.position_at(d,id,t)
    var last:int=int(d.get("contact_frame_count",721))-1
    var f:float=clampf(t*120,0,last)
    var lo:int=int(f);var hi:int=mini(lo+1,last)
    var index:int=int(d.contact_lookup[id]);var stride:int=int(d.contact_stride)
    var a:int=(lo*stride+index)*12;var b:int=(hi*stride+index)*12
    var bytes:PackedByteArray=d.contact_bytes
    return Vector3(bytes.decode_float(a),bytes.decode_float(a+4),bytes.decode_float(a+8)).lerp(Vector3(bytes.decode_float(b),bytes.decode_float(b+4),bytes.decode_float(b+8)),f-lo)
func present(delta:float,view)->bool:
    var result:bool=super.present(delta,view)
    if active and move in ["neutral","down","up"]:view.material.set_shader_parameter("warrior_frame",sparse_index(clip(move),elapsed))
    return result
func finish_naturally():
    var was_neutral:bool=move=="neutral"
    var end:float=elapsed
    super.finish_naturally()
    if was_neutral:return_sample=sparse_index(clip("neutral"),end)
func press_combo():
    if active and move=="neutral" and combo_beat<2 and eligible():next_chop=true
func start(aim:Vector2,air:bool):
    if active:return
    super.start(aim,air)
    if active and move=="neutral":
        next_chop=false;travel_debt=0;requested_step=0;slap_count=0;slap_events.clear()
        woo_count=0;woo_events.clear();woo_beats.clear()
        actor.attack_cooldown=strike_seconds(0)
        actor.last_move="BEND STEP THREE CHEST CHOPS"
func cancel():
    next_chop=false;travel_debt=0;requested_step=0
    if slap_player:slap_player.stop()
    if woo_player:woo_player.stop()
    woo_beats.clear()
    super.cancel()
func after_tick(delta:float):
    if not active or move!="neutral":
        var was_up:bool=active and move=="up"
        super.after_tick(delta)
        if was_up and not active and return_key=="up" and return_sample>=0:
            return_sample=sparse_index(clip("up"),return_sample/120.0)
        return
    guard()
    if not active:return
    var d:Dictionary=clip("neutral")
    var end:float=next_source(delta)
    var achieved:float=maxf(0,(actor.global_position.x-tick_origin.x)*direction)
    travel_debt=clampf(travel_debt+requested_step-achieved,0,.949)
    var time:float=elapsed
    var view=actor._visual_root.get_node("DonPiedroVisual")
    actor._visual_root.scale=Vector3.ONE
    view.rotation.y=0 if direction>0 else PI
    while time<end-.000001:
        time=minf(time+1.0/120,end)

        var local_time:float=time-combo_beat*CHOP_SECONDS
        if local_time<31.0/30 or local_time>36.0/30:continue

        var shape:=SphereShape3D.new();shape.radius=.035
        var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=7;q.margin=0
        HURT.prepare(actor,q)

        for id in d.ids:
            var point:Vector3=view.to_global(position_at(d,int(id),time))
            var u:float=clampf((time-elapsed)/maxf(end-elapsed,.000001),0,1)
            point+=tick_origin.lerp(actor.global_position,u)-actor.global_position
            q.transform=Transform3D(Basis.IDENTITY,point)
            for hit in actor.get_world_3d().direct_space_state.intersect_shape(q,64):
                var victim=HURT.resolve(hit.collider)
                if not actor.can_hit(victim):continue
                var token:String=str(victim.get_instance_id())+":"+str(combo_beat)
                if token in targets:continue
                targets.append(token);hit.position=point
                contacts.append({"move":"chop","beat":combo_beat,"point":point,"time":time,"victim":victim.character_id})
                var damage_before:float=victim.damage_percent
                HURT.deliver(victim,3.0,Vector3(direction,.35,0).normalized(),1.0,hit,actor)
                contact_slap()

                if victim.damage_percent>damage_before:confirmed_chop_woo()

                q.exclude=[];HURT.prepare(actor,q)
    elapsed=end
    if elapsed>=(combo_beat+1)*CHOP_SECONDS-.000001:
        if next_chop and combo_beat<2:
            combo_beat+=1;combo_commits+=1;next_chop=false
            actor.attack_cooldown=strike_seconds(combo_beat)
        else:
            next_chop=false
            finish_naturally()
