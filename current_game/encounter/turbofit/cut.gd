extends "res://encounter/director.gd"
var riff_start=-1.0
const END=7.25

func _open():
    _lights()
    _start()
    _sound("air","Turbine",true)
    _sound("opening_act","Amplifier",false)
    _sound("ignite","Ignition",false)

func _accent():
    var bounce=OmniLight3D.new()
    bounce.position=Vector3(2.6,2.26,.12)
    bounce.light_color=Color("ffebcc")
    bounce.light_energy=1.05
    bounce.omni_range=2.85
    bounce.light_cull_mask=1
    add_child(bounce)
    for i in 2:
        var wash=OmniLight3D.new()
        wash.name="VioletWash" if i==0 else "IceWash"
        wash.position=Vector3(4.87,2.54,-1.31 if i==0 else 1.42)
        wash.light_color=Color("c14aff") if i==0 else Color("47dfff")
        wash.omni_range=5.8
        wash.light_energy=0
        add_child(wash)

func _release_effects():
    arena.get_node("RightPlatform").get_child(0).show()
    $Amplifier.stop()
    $VioletWash.light_energy=0
    $IceWash.light_energy=0
    _world_env().fog_light_color=Color("415773")

func _physics_process(dt):
    if not intro:return
    clock+=dt
    if clock>=END:
        _go()
        return
    for i in 2:
        var pose=fighters[i].summon_warmup
        var time=clock-(.03 if i==0 else 3.62)
        if time>0 and pose.serial==0:
            pose.begin(true)
            if i==1:
                riff_start=clock
                $Amplifier.play()
        if pose.active:
            pose.elapsed=minf(time,pose.duration)
            if time>pose.duration:pose.clear()

func _direct():
    var gate=smoothstep(3.28,3.65,clock)*(1-smoothstep(6.03,7.19,clock))
    var beat=maxf(0,clock-3.62)
    var pulse=exp(-9*fmod(beat,.70))
    $VioletWash.light_energy=gate*(6.2+3.4*pulse)
    $IceWash.light_energy=gate*(4.2+2.1*exp(-9*fmod(beat+.35,.70)))
    _world_env().fog_light_color=Color("415773").lerp(Color("694492"),gate*(.77+.20*pulse))
    caption.visible=false
    # Matte the overhead deck mesh for the low reverse only, never the collider.
    arena.get_node("RightPlatform").get_child(0).visible=not (clock>=3.42 and clock<5.72)
    if clock<.95:
        shot="establish"
        var u=clock/.95
        _view(Vector3(-7.8+2*u,4.1-u,11.5-u),Vector3(0,1.9-.6*u,0),49-5*u)
    elif clock<3.42:
        shot="tek"
        var u=(clock-.95)/2.47
        _view(Vector3(-1.26-.5*u,1.5-.27*u,2.07-.34*u),Vector3(-3.58,1.42,0),34-4*u)
        if clock>2.76:
            shot="visor"
            var q=(clock-2.76)/.66
            _view(Vector3(-2.15,1.46,1.49-.16*q),Vector3(-3.55,1.67,0),30-2*q)
        caption.text="You here to fight or play a show?"
        caption.visible=u>.07 and u<.96
    elif clock<5.72:
        shot="turbo"
        var u=(clock-3.42)/2.30
        var turn=lerpf(.84,-.29,smoothstep(0.,1.,u))
        var dist=3.92-.65*u
        _view(Vector3(4-cos(turn)*dist,.52+.63*u,sin(turn)*dist),Vector3(3.84,1.56+.08*sin(u*PI),0),36-6*u)
        caption.text="You’re the opening act."
        caption.visible=u>.07 and u<.96
    else:
        shot="wide"
        var u=smoothstep(5.72,END,clock)
        var aim=Vector3(0,.98+.67*u,0)
        var axis=Vector3(-.27*(1-u),.05+.145*u,1).normalized()
        var f=52-34*u
        _view(aim+axis*lerpf(3.52,5.66,u)/tan(deg_to_rad(f*.5)),aim,f)
        bars[0].position.y=-62*u
        bars[1].position.y=658+62*u
        skip.modulate.a=1-u
