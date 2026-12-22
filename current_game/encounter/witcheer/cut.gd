extends "res://encounter/director.gd"
var cue_start=-1.0
const Act=preload("res://encounter/witcheer/witcheer.gd")
const END=Act.END

func _open():
    var rings=Act.EFFECT.new()
    rings.name="Ripples"
    add_child(rings)
    _lights()
    _start()
    _sound("air","Turbine",true)
    _sound(Act.MUSIC,"Reed",false)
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
        wash.name="TealWash" if i==0 else "IceWash"
        wash.position=Vector3(4.87,2.54,-1.31 if i==0 else 1.42)
        wash.light_color=Color("14efce") if i==0 else Color("36c8eb")
        wash.omni_range=5.8
        wash.light_energy=0
        add_child(wash)

func _release_effects():
    arena.get_node("RightPlatform").get_child(0).show()
    $Ripples.hide()
    $Reed.stop()
    $TealWash.light_energy=0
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
        var time=clock-(.03 if i==0 else Act.START)
        if time>0 and pose.serial==0:
            pose.begin(true)
            if i==1:
                cue_start=clock
                $Reed.play()
        if pose.active:
            pose.elapsed=minf(time,pose.duration)
            if time>pose.duration:pose.clear()

func _direct():
    $Ripples.sample(clock-Act.START)
    var gate=smoothstep(3.28,3.65,clock)*(1-smoothstep(8.03,9.49,clock))
    var beat=maxf(0,clock-Act.START)
    var pulse=exp(-9*absf(beat-2.90))
    $TealWash.light_energy=gate*(4.2+2.4*pulse)
    $IceWash.light_energy=gate*(2.4+1.1*exp(-9*absf(beat-.91)))
    _world_env().fog_light_color=Color("415773").lerp(Color("147782"),gate*(.77+.20*pulse))
    caption.visible=false
    # Matte the overhead deck mesh for the low reverse only, never the collider.
    arena.get_node("RightPlatform").get_child(0).visible=not (clock>=Act.START and clock<Act.PULLBACK)
    if clock<.95:
        shot="establish"
        var u=clock/.95
        _view(Vector3(-7.8+2*u,4.1-u,11.5-u),Vector3(0,1.9-.6*u,0),49-5*u)
    elif clock<Act.START:
        shot="tek"
        var u=(clock-.95)/2.47
        _view(Vector3(-1.26-.5*u,1.5-.27*u,2.07-.34*u),Vector3(-3.58,1.42,0),34-4*u)
        if clock>2.76:
            shot="visor"
            var q=(clock-2.76)/.79
            _view(Vector3(-2.15,1.46,1.49-.16*q),Vector3(-3.55,1.67,0),30-2*q)
        caption.text=Act.QUESTION
        caption.visible=u>.07 and u<.96
    elif clock<Act.PULLBACK:
        shot=Act.ID
        var u=(clock-Act.START)/4.50
        var turn=lerpf(.72,-.16,smoothstep(0.,1.,u))
        var dist=4.32-1.04*smoothstep(.0,.44,u)+.42*smoothstep(.59,.80,u)
        _view(Vector3(4-cos(turn)*dist,.52+.63*u,sin(turn)*dist),Vector3(3.84,1.38+.13*smoothstep(.0,.44,u)-.24*smoothstep(.57,.72,u),0),36-4*u)
        caption.text=Act.ANSWER
        caption.visible=beat>2.45 and beat<4.22
    else:
        shot="wide"
        var u=smoothstep(Act.PULLBACK,END,clock)
        var aim=Vector3(0,.98+.67*u,0)
        var axis=Vector3(-.27*(1-u),.05+.145*u,1).normalized()
        var f=52-34*u
        _view(aim+axis*lerpf(3.52,5.66,u)/tan(deg_to_rad(f*.5)),aim,f)
        bars[0].position.y=-62*u
        bars[1].position.y=658+62*u
        skip.modulate.a=1-u

# Ordinary ready uses the lite cane idle. Only the scripted reply uses the live taunt.
func _pose(id):
    if id=="witcheer":return preload("res://encounter/witcheer/intro_taunt.gd").new()
    return super._pose(id)
