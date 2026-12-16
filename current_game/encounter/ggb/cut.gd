extends "res://encounter/director.gd"
var scored=false
const END=7.82

func _open():
    _lights()
    var bed=preload("res://encounter/ggb/garden.gd").new()
    bed.name="Garden"
    add_child(bed)
    _start()
    _sound("air","Turbine",true)
    _sound("petal_steps","Chimes",false)
    $Chimes.volume_db=-.8
    _sound("ignite","Ignition",false)

func _accent():
    var bounce=OmniLight3D.new()
    bounce.position=Vector3(2.6,2.26,.12)
    bounce.light_color=Color("ffebcc")
    bounce.light_energy=1.05
    bounce.omni_range=2.85
    bounce.light_cull_mask=1
    add_child(bounce)
func _pose(id):
    return preload("res://encounter/ggb/pollinate.gd").new() if id=="ggb" else preload("res://scripts/accepted_taunt.gd").new()

func _release_effects():
    arena.get_node("RightPlatform").get_child(0).show()
    $Chimes.stop()
    $Garden.free()
    _world_env().fog_light_color=Color("415773")

func _physics_process(dt):
    if not intro:return
    clock+=dt
    if clock>=3.58 and not scored:
        scored=true
        $Chimes.play()
    if clock>=END:
        _go()
        return
    for i in 2:
        var pose=fighters[i].summon_warmup
        var time=clock-(.03 if i==0 else 3.62)
        if time>0 and pose.serial==0:
            pose.begin(true)
        if pose.active:
            pose.elapsed=minf(time,pose.duration)
            if time>pose.duration:pose.clear()

func _direct():
    $Garden.sample_at(clock)
    var glow=smoothstep(3.2,3.9,clock)*(1.-smoothstep(6.4,7.49,clock))
    _world_env().fog_light_color=Color("415773").lerp(Color("786040"),glow*.7)
    caption.visible=false
    # Matte the overhead deck mesh for the low reverse only, never the collider.
    arena.get_node("RightPlatform").get_child(0).visible=not (clock>=3.42 and clock<6.18)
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
        caption.text="What’s growing on my platform?"
        caption.visible=u>.07 and u<.96
    elif clock<6.18:
        shot="ggb"
        var u=(clock-3.42)/2.76
        var turn=lerpf(1.40,.90,smoothstep(0.,1.,u))
        var dist=4.86-.14*u
        _view(Vector3(4-cos(turn)*dist,1.50+.47*u,sin(turn)*dist),Vector3(3.98,0.885+.028*sin(u*PI),0),40-1*u)
        caption.text="Your problem."
        caption.visible=u>.50 and u<.985
    else:
        shot="wide"
        var u=smoothstep(6.18,END,clock)
        var aim=Vector3(0,.98+.67*u,0)
        var axis=Vector3(-.27*(1-u),.05+.145*u,1).normalized()
        var f=52-34*u
        _view(aim+axis*lerpf(3.52,5.66,u)/tan(deg_to_rad(f*.5)),aim,f)
        bars[0].position.y=-62*u
        bars[1].position.y=658+62*u
        skip.modulate.a=1-u
