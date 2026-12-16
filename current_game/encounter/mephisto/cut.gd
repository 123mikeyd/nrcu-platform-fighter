extends "res://encounter/director.gd"
var sting_start=-1.0
const END=7.25

func _open():
    _lights()
    _start()
    _sound("air","Turbine",true)
    _sound("winter","Sting",false)
    _sound("frost","Ignition",false)

func _accent():
    var bounce=OmniLight3D.new()
    bounce.position=Vector3(2.6,2.26,.12)
    bounce.light_color=Color("ffebcc")
    bounce.light_energy=.45
    bounce.omni_range=2.85
    bounce.light_cull_mask=1
    add_child(bounce)
    for i in 2:
        var wash=OmniLight3D.new()
        wash.name="MoonWash" if i==0 else "IceWash"
        wash.position=Vector3(4.87,2.54,-1.31 if i==0 else 1.42)
        wash.light_color=Color("4b6bcc") if i==0 else Color("88e6ff")
        wash.omni_range=5.8
        wash.light_energy=0
        add_child(wash)
func _particles():
    var motes=CPUParticles3D.new()
    motes.name="Snow"
    motes.amount=430
    motes.lifetime=6
    motes.preprocess=5.0
    motes.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
    motes.emission_box_extents=Vector3(9,3.5,2.8)
    motes.gravity=Vector3(.08,-.24,0)
    motes.position=Vector3(0,4,-1.5)
    motes.scale_amount_min=.003
    motes.scale_amount_max=.019
    motes.mesh=SphereMesh.new()
    var mat=StandardMaterial3D.new()
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color=Color("cceeff")
    motes.mesh.material=mat
    add_child(motes)

func _stage_actor():
    guardian=player_two._visual_root.get_node("MephistoVisual").companion
    for mat in guardian.lore.skin_materials:
        original.append(mat.shader)
        mat.shader=preload("res://encounter/mephisto/veil.gdshader")

var original=[]
var guardian
func _pose(id):
    return preload("res://encounter/mephisto/challenge.gd").new() if id=="mephisto" else preload("res://scripts/accepted_taunt.gd").new()

func _release_effects():
    _deck_alpha(1.0)
    $Sting.stop()
    for fx in [$MoonWash,$IceWash,$Snow]:fx.hide();fx.queue_free()
    guardian.show()
    for i in original.size():guardian.lore.skin_materials[i].shader=original[i]
    _world_env().fog_light_color=Color("415773")
    $Turbine.stop()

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
                sting_start=clock
                $Sting.play()
        if pose.active:
            pose.elapsed=minf(time,pose.duration)
            if time>pose.duration:pose.clear()

func _deck_alpha(alpha):
    var panel=arena.get_node("RightPlatform").get_child(0)
    panel.visible=alpha>0
    panel.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA if alpha<1 else BaseMaterial3D.TRANSPARENCY_DISABLED
    panel.material_override.albedo_color.a=alpha

func _direct():
    var gate=smoothstep(3.28,3.65,clock)*(1-smoothstep(5.5,7.19,clock))
    guardian.visible=clock>=3.84
    for mat in guardian.lore.skin_materials:
        mat.set_shader_parameter("ice",gate)
        mat.set_shader_parameter("reveal",smoothstep(3.98,4.48,clock))
    $MoonWash.light_energy=gate*1.8
    $IceWash.light_energy=gate*.47
    _world_env().fog_light_color=Color("415773").lerp(Color("101a31"),gate)
    caption.visible=false
    _deck_alpha(1.0 if clock<3.42 else smoothstep(6.17,6.84,clock))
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
        caption.text="I thought this was one on one."
        caption.visible=u>.07 and u<.96
    else:
        var u=smoothstep(3.78,4.55,clock)
        var w=smoothstep(5.42,END,clock)
        shot="mephisto" if clock<5.42 else "wide"
        var aim=Vector3(4,1.53,0).lerp(Vector3(3.53,1.62,-.84),u).lerp(Vector3(0,1.65,0),w)
        var axis=Vector3(-1.1,-.03,1).lerp(Vector3(-1.30,-.06,1),u).lerp(cam.offset_axis,w).normalized()
        var f=lerpf(32,40,u)*(1-w)+18*w
        var size=lerpf(.66,1.85,u)*(1-w)+5.66*w
        _view(aim+axis*size/tan(deg_to_rad(f*.5)),aim,f)
        caption.text="So did I."
        caption.visible=clock>3.96 and clock<5.49
        bars[0].position.y=-62*w
        bars[1].position.y=658+62*w
        skip.modulate.a=1-w
