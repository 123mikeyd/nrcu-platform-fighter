extends "res://encounter/director.gd"
const END=7.85

func _open():
    _lights()
    _start()
    _sound("air","Turbine",true)
    _sound("ignite","Ignition",false)

func _accent():
    var bounce=OmniLight3D.new()
    bounce.position=Vector3(2.6,2.26,.12)
    bounce.light_color=Color("ffebcc")
    bounce.light_energy=1.05
    bounce.omni_range=2.85
    bounce.light_cull_mask=1
    add_child(bounce)

func _release_effects():
    arena.get_node("RightPlatform").get_child(0).show()

func _physics_process(dt):
    if not intro:return
    clock+=dt
    if clock>=END:
        _go()
        return
    for i in 2:
        var pose=fighters[i].summon_warmup
        var time=clock-(.03 if i==0 else 3.37)
        if time>0 and pose.serial==0:
            pose.begin(true)
        if pose.active:
            pose.elapsed=minf(time,pose.duration)
            if time>pose.duration:pose.clear()

func _after_direct():
        if not player_two.summon_warmup.active:
            var v=player_two.get_node("VisualRoot/DonPiedroVisual")
            v.idle_time=fmod(clock,v.IDLE_DURATION)
            v.idle_weight=.14+.06*sin(4.5*clock)
            v.material.set_shader_parameter("warrior_weight",v.idle_weight)
            v.material.set_shader_parameter("warrior_frame",v.idle_time*30.0)
func _direct():
    caption.visible=false
    # Matte the overhead deck mesh for the low reverse only, never the collider.
    arena.get_node("RightPlatform").get_child(0).visible=not (clock>=3.42 and clock<6.22)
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
        caption.text="You always make an entrance?"
        caption.visible=u>.07 and u<.96
    elif clock<6.22:
        shot="don"
        var u=(clock-3.42)/2.8
        # Arc towards the open side of the authored golden-bear gesture.
        var arc=smoothstep(.04,.45,u)-.74*smoothstep(.61,.99,u)
        var lift=smoothstep(.0,.65,u)
        _view(Vector3(.59+.33*u,.54+.76*lift,.21-1.45*arc),Vector3(3.88,1.17+.10*lift,.06),36.0-2.55*u)
        caption.text="Wait till you see the finish."
        caption.visible=u>.07 and u<.96
    else:
        shot="wide"
        var u=smoothstep(6.22,END,clock)
        var aim=Vector3(0,.98+.67*u,0)
        var axis=Vector3(-.27*(1-u),.05+.145*u,1).normalized()
        var f=52-34*u
        _view(aim+axis*lerpf(3.52,5.66,u)/tan(deg_to_rad(f*.5)),aim,f)
        bars[0].position.y=-62*u
        bars[1].position.y=658+62*u
        skip.modulate.a=1-u
