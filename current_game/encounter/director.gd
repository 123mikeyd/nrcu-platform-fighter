extends Node3D
var shot="establish"
var clock=0.0
var caption=Label.new()
var HUD=CanvasLayer.new()
var hud=preload("res://encounter/relay_hud.gd").new()
var bars=[]
var intro=true
var cam
var skip=Label.new()
var arena
var fighters
var player_one
var player_two
var deck
var lamps={}
var saved_fov
var saved_transform
var saved_msaa
var saved_camera_processing
var saved_env={}
var hidden_labels=[]

func _world_env():return arena._world_env()

func _ready():
    arena=get_parent()
    fighters=arena.fighters
    player_one=arena.player_one
    player_two=arena.player_two
    process_priority=5
    cam=get_viewport().get_camera_3d()
    saved_fov=cam.fov
    saved_transform=cam.transform
    saved_camera_processing=cam.is_processing()
    saved_msaa=get_viewport().msaa_3d
    for k in ["background_color","fog_enabled","fog_mode","fog_depth_begin","fog_depth_end","fog_depth_curve","fog_light_color","fog_light_energy","fog_density","fog_sky_affect","ambient_light_energy"]:
        saved_env[k]=_world_env().get(k)
    for lamp in arena.find_children("*","DirectionalLight3D",false,false):
        lamps[lamp]=[lamp.light_energy,lamp.light_cull_mask]
    arena.get_node("FortressStageV2").hide()
    _build_hangar_backdrop()
    _overlay()
    _begin_ready()
    _open()

func dispose():
    if intro:
        intro=false
        _release_effects()
        arena._cancel_ready()
    for sound in find_children("*","AudioStreamPlayer",false,false):
        sound.stop()
    cam.set_process(saved_camera_processing)
    cam.fov=saved_fov
    cam.transform=saved_transform
    deck.hide()
    arena.remove_child(deck)
    deck.queue_free()
    arena.get_node("FortressStageV2").show()
    get_viewport().msaa_3d=saved_msaa
    for k in saved_env:_world_env().set(k,saved_env[k])
    for lamp in lamps:
        lamp.light_energy=lamps[lamp][0]
        lamp.light_cull_mask=lamps[lamp][1]
    for label in hidden_labels:
        if is_instance_valid(label):label.show()
    arena.remove_child(self)
    queue_free()

func _open():pass
func _direct():pass
func _release_effects():pass
func _after_direct():pass

func _build_hangar_backdrop():
    # Ask only the background constructor for the existing high-detail mesh set.
    var setting="release/small_browser"
    var old=ProjectSettings.get_setting(setting,null)
    ProjectSettings.set_setting(setting,false)
    deck=preload("res://scripts/fortress_shootout_stage.gd").new()
    arena.add_child(deck)
    ProjectSettings.set_setting(setting,old)
    deck.get_node("DeckAndMachineryKey").light_color=Color("ffd1a2")
    deck.get_node("ActorWarmRim").light_color=Color("ffc88a")
    deck.cameo.hide()
    deck.cameo.process_mode=Node.PROCESS_MODE_DISABLED
    deck.cameo=null
    deck.environment.fog_light_color=Color("596174")
    deck.environment.fog_density=.45

var range_z:=12.2
var center_y:=1.65
func _frame_action(dt):
    var cam=get_viewport().get_camera_3d()
    if not cam or fighters.size()!=2:return
    var lo=0.0
    var hi=3.2
    var side=9.0
    for f in fighters:
        if not is_instance_valid(f) or f.stocks<=0 or f.has_meta("ssb_ko"):continue
        hi=maxf(hi,f.position.y+2.6)
        lo=minf(lo,f.position.y-.3)
        side=maxf(side,absf(f.position.x)+1.2)
    center_y=lerpf(center_y,(lo+hi)*.5,1-exp(-dt*6))
    var target=maxf(side/.742,maxf((hi-center_y)/.36,(center_y-lo)/.354))
    range_z=maxf(target,lerpf(range_z,target,1-exp(-dt*3.5)))
    var at=Vector3(0,center_y,0)
    # Long lens keeps front corners clear without reducing the two-shot to v1 size.
    _world_env().fog_depth_begin=range_z*2.93+1
    _world_env().fog_depth_end=range_z*2.93+18
    cam.fov=18.0
    cam.position=at+cam.offset_axis*range_z*2.93+cam.shake_offset
    cam.look_at(at+cam.shake_offset)


func _overlay():
    cam.set_process(false)
    HUD.layer=105
    add_child(HUD)
    hud.arena=self
    HUD.add_child(hud)
    hud.hide()
    for y in [0,658]:
        var bar=ColorRect.new()
        bar.color=Color("06090c")
        bar.size=Vector2(1280,62)
        bar.position.y=y
        HUD.add_child(bar)
        bars.append(bar)
    caption.position=Vector2(0,658)
    caption.size=Vector2(1280,60)
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    caption.add_theme_font_size_override("font_size",26)
    caption.add_theme_constant_override("outline_size",8)
    caption.add_theme_color_override("font_outline_color",Color("05090cba"))
    HUD.add_child(caption)
    skip.position=Vector2(1090,676)
    skip.modulate=Color("b7c2c9")
    skip.text="ENTER    /    SKIP"
    HUD.add_child(skip)

func _sound(file,id,looping):
    var player=AudioStreamPlayer.new()
    player.name=id
    var path=get_script().resource_path.get_base_dir().path_join(file+".wav")
    # Raw PCM in preimported native labs; imported resource in editor/export.
    var wav:AudioStreamWAV
    if ResourceLoader.exists(path):
        var source=load(path) as AudioStreamWAV
        if source:wav=source.duplicate()
    elif FileAccess.file_exists(path):
        var raw=FileAccess.get_file_as_bytes(path)
        if raw.size()>=44 and raw.slice(0,4)=="RIFF".to_ascii_buffer() and raw.slice(8,12)=="WAVE".to_ascii_buffer():
            wav=AudioStreamWAV.load_from_buffer(raw)
    var valid=wav!=null and wav.get_length()>0
    if not valid:
        # Cuts address cue nodes directly. Keep play/stop safe without looping silence.
        wav=AudioStreamWAV.new()
        wav.data=PackedByteArray([0,0])
    elif looping:
        wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
        wav.loop_end=int(wav.get_length()*wav.mix_rate)
    player.volume_db=-1.5 if id in ["Reed","Amplifier","Sting"] else -4
    player.stream=wav
    add_child(player)
    if looping and valid:player.play()

func _begin_ready():
    arena.ready_label.hide()
    arena.ready_remaining=0
    arena.go_remaining=0
    for fighter in fighters:
        fighter.controls_enabled=false
        fighter.ready_settling=true
        fighter.summon_warmup=_pose(fighter.character_id)
        fighter.summon_warmup.setup(fighter)

func _pose(_id):return preload("res://scripts/accepted_taunt.gd").new()
func _accent():pass
func _lights():
    var short_stage=player_two.character_id=="doge_man"
    for dir in [-1,1]:
        deck.box(Vector3(dir*17,4,-5),Vector3(.6,29,36 if short_stage else 68),deck.ribs)
        for z in range(-19,9 if short_stage else 28,3):
            deck.box(Vector3(dir*16.5,4,z),Vector3(.5,22,.38),deck.steel)
            deck.box(Vector3(dir*16.2,3,z),Vector3(.1,4,.1),deck.amber if z%2 else deck.cold)
        for h in [-1,5,8]:deck.box(Vector3(dir*16,h,-5),Vector3(.8,.4,34 if short_stage else 65),deck.alloy)
    deck.get_node("ActorFrontFill").light_energy=.64
    deck.get_node("ActorWarmRim").light_energy=.86
    for light in arena.find_children("*","DirectionalLight3D",false,false):
        light.light_energy*=.52
    for i in 2:
        var lamp=OmniLight3D.new()
        lamp.name="GoldEdge" if i==0 else "BlueEdge"
        lamp.position=Vector3(-4.6 if i==0 else 4.52,2.33,-.99)
        lamp.light_color=Color("ff9e42") if i==0 else Color({"doge_man":"73d7ff", "don_piedro":"ffb359", "ggb":"ffce71"}.get(player_two.character_id,"a0deff"))
        lamp.light_energy=1.85 if i==1 and player_two.character_id=="mephisto" else 6.4
        lamp.omni_range=4
        lamp.light_cull_mask=1
        add_child(lamp)
    _accent()
    var fog=_world_env()
    fog.background_color=Color("2f4658")
    fog.fog_enabled=true
    fog.fog_depth_begin=4
    fog.fog_depth_end=28
    fog.fog_light_color=Color("415773")
    fog.fog_density=.76
    _particles()

func _particles():
    var motes=CPUParticles3D.new()
    motes.amount=125
    motes.lifetime=6
    motes.preprocess=5.0
    motes.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
    motes.emission_box_extents=Vector3(9,3.5,2.8)
    motes.gravity=Vector3(.05,.1,0)
    motes.position=Vector3(0,2,-3.1)
    motes.scale_amount_min=.003
    motes.scale_amount_max=.019
    motes.mesh=SphereMesh.new()
    var mat=StandardMaterial3D.new()
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color=Color("ffce84")
    motes.mesh.material=mat
    add_child(motes)

func _start():
    for i in 2:
        var f=fighters[i]
        f.position=Vector3(-4 if i==0 else 4,-.049,0)
        f.facing=1 if i==0 else -1
        for label in f.find_children("*","Label3D",true,false):
            if label.visible:hidden_labels.append(label);label.hide()
    for label in arena.hud_labels:
        if label.visible:hidden_labels.append(label);label.hide()
    _stage_actor()
    _direct()

func _stage_actor():pass
func _input(e):
    if intro and e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_ESCAPE]:
        get_viewport().set_input_as_handled()
        _go()

func _go():
    if not intro:return
    intro=false
    _release_effects()
    $Ignition.play()
    if not $Turbine.playing:return_to_play();return
    var tail=create_tween()
    tail.tween_property($Turbine,"volume_db",-45.,2.5)
    tail.tween_callback($Turbine.stop)
    return_to_play()

func return_to_play():
    shot="live"
    for bar in bars:bar.hide()
    caption.hide()
    skip.hide()
    arena.finish_encounter()
    hud.advance()
    cam.set_process(true)
    _frame_action(0)

func _process(dt):
    if intro:
        _direct()
        _after_direct()
    else:
        if arena.match_over:hud.hide()
        else:_frame_action(dt)

func _view(pos,aim,angle):
    _world_env().fog_depth_begin=pos.distance_to(aim)+1
    _world_env().fog_depth_end=pos.distance_to(aim)+18
    cam.fov=angle
    cam.look_at_from_position(pos,aim)
