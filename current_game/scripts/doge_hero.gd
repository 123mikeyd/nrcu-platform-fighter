extends Node3D
# Presentation only. The uppercut has its own vertex animation, not the base skeleton.
var a
var view
var rig:Skeleton3D
var cape := ImmediateMesh.new()
var cloth := StandardMaterial3D.new()
var mode := ""
var age := 0.0
var clock := 0.0
var landing := 0.0
var descending := false
var wind := 0.0
var dust:Array[MeshInstance3D]=[]
var hand_rest:Dictionary={}
var hem := 0.0

func install(owner_actor, body):
    a=owner_actor
    view=body
    rig=view.model.find_children("*","Skeleton3D",true,false)[0]
    name="HeroMotion"
    process_priority=55
    a.add_child(self)
    var drape:=MeshInstance3D.new()
    drape.mesh=cape
    drape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(drape)
    cloth.vertex_color_use_as_albedo=true
    cloth.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
    for i in 12:
        var puff:=MeshInstance3D.new()
        var sphere:=SphereMesh.new()
        sphere.radial_segments=9;sphere.rings=4;puff.mesh=sphere
        var mat:=StandardMaterial3D.new()
        mat.albedo_color=Color("c5b79e") if i%3 else Color("f3e4bc")
        mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        puff.material_override=mat;puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        puff.hide();add_child(puff);dust.append(puff)
    for hand in ["LeftHand","RightHand"]:
        var index:=rig.find_bone(hand)
        hand_rest[index]=rig.get_bone_pose_scale(index)
    view.animation_player.mixer_applied.connect(_style)

func _joint(n:String)->Vector3:
    return rig.get_bone_global_pose(rig.find_bone(n)).origin

func _aim(n:String,tip:String,d:Vector3,w:float=1.0):
    var i:=rig.find_bone(n)
    var from:=_joint(n).direction_to(_joint(tip))
    var parent:=rig.get_bone_global_pose(rig.get_bone_parent(i)).basis.orthonormalized().inverse()
    var rot:=Quaternion(parent*from,parent*d.normalized())
    rig.set_bone_pose_rotation(i,Quaternion.IDENTITY.slerp(rot,w)*rig.get_bone_pose_rotation(i))

func _tilt(n:String, axis:Vector3, angle:float):
    var i:=rig.find_bone(n)
    var parent:=rig.get_bone_global_pose(rig.get_bone_parent(i)).basis.orthonormalized()
    rig.set_bone_pose_rotation(i,Quaternion(parent.inverse()*axis,angle)*rig.get_bone_pose_rotation(i))

func _style():
    for index in hand_rest:rig.set_bone_pose_scale(index,hand_rest[index])
    if not is_instance_valid(a) or not a.controls_enabled or a.hitstun>0 or a.freeze_remaining>0 or a.magic_locked():return
    var clip:String=view.current_clip
    var face:float=a.facing
    if clip=="Dive" and a.torpedo_phase=="tackle":
        _aim("RightArm","RightForeArm",Vector3(.09,-.08,1))
        _aim("RightForeArm","RightHand",Vector3(-.24,-.08,1))
        _aim("LeftArm","LeftForeArm",Vector3(-.35,.2,-1))
        _aim("LeftForeArm","LeftHand",Vector3(.1,-.45,-1))
    elif clip=="GroundRush" and a.doge_ground_rush and a.doge_ground_rush.phase=="rush":
        _tilt("Spine01",Vector3.RIGHT,.36)
        _tilt("Spine",Vector3.UP,.54)
        _aim("RightArm","RightForeArm",Vector3(.38,-1,.13))
        _aim("RightForeArm","RightHand",Vector3(-1,.32,.45))
    elif clip=="Run" and a.is_grounded():
        _tilt("Spine02",Vector3.RIGHT,.31)
        _tilt("Head",Vector3.RIGHT,-.17)
    elif clip=="Idle" and mode=="cape" and a.is_grounded():
        var beat:=fmod(age,4.1)
        var w:=smoothstep(.18,.55,beat)*(1-smoothstep(2.6,3.15,beat))
        var tug:=smoothstep(.34,.68,beat)*(1-smoothstep(.88,1.28,beat))
        view.model.rotation.y=face*(PI/2-.77*w)
        _tilt("Spine",Vector3.RIGHT,-.15*w)
        _tilt("Head",Vector3.RIGHT,-.16*w)
        _tilt("Head",Vector3.UP,.37*w*face)
        for s in ["Left","Right"]:
            var x:=1.0 if s=="Left" else -1.0
            var touch:=tug if x<0 else 0.0
            _aim(s+"Arm",s+"ForeArm",Vector3(x*.72,-.85+.68*touch,-.28+.93*touch),w)
            _aim(s+"ForeArm",s+"Hand",Vector3(-x*.75,-.45+1.45*touch,.46-.81*touch),w)
    elif clip=="AcceptedTaunt" and a.accepted_taunt and a.accepted_taunt.active:
        var t:float=a.accepted_taunt.elapsed
        var w:=smoothstep(.05,.36,t)*(1-smoothstep(a.accepted_taunt.duration-.33,a.accepted_taunt.duration,t))
        var admire:=sin(t*3.85)
        view.model.rotation.y=face*(PI/2-1.29*w)
        _tilt("Head",Vector3.UP,admire*.95*w)
        _tilt("Head",Vector3.RIGHT,.17*w)
        for s in ["Left","Right"]:
            var x:=1.0 if s=="Left" else -1.0
            _aim(s+"Arm",s+"ForeArm",Vector3(x,.05+admire*x*.14,.04),w)
            _aim(s+"ForeArm",s+"Hand",Vector3(-x*.65,1,.19),w)
            var hand:=rig.find_bone(s+"Hand")
            rig.set_bone_pose_scale(hand,hand_rest[hand]*Vector3.ONE.lerp(Vector3(1.12,.54,1.22),w))

func _process(dt:float):
    if not is_instance_valid(a) or not is_instance_valid(view):return
    visible=a.stocks>0 and a._visual_root.visible and (view.visible or (a.doge_flame and a.doge_flame.active))
    if not visible:return
    var free:bool=a.controls_enabled and a.hitstun<=0 and not a.magic_locked() and a.freeze_remaining<=0
    var next: String=""
    if a.counter_hitstop>0 or a.freeze_remaining>0:dt=0
    clock+=dt
    var speed:float=absf(a.velocity.x)
    if free:
        if a.doge_flame and a.doge_flame.active:next="rocket"
        elif a.torpedo_phase=="tackle":next="punch"
        elif a.doge_ground_rush and a.doge_ground_rush.phase=="rush":next="rush"
        elif a.accepted_taunt and a.accepted_taunt.active:next="flex"
        elif view.current_clip=="Run":next="sprint"
        elif view.current_clip=="Idle" and a.is_grounded() and not a.shielding and a.attack_cooldown<=0:next="cape"
    if not free:descending=false;landing=0
    elif not a.is_grounded():
        descending=a.velocity.y < -6 or a.torpedo_phase=="fall"
        landing=0
    elif descending:
        landing=.27;descending=false
    if landing>0:
        landing=maxf(0,landing-dt)
        if next in ["","cape"] and a.is_grounded() and speed<1.0 and not a.shielding and (view.current_clip in ["Landing","Idle"] or view.current_clip.begins_with("AirDoge_")):
            next="land"
    age=age+dt if mode==next else 0.0
    mode=next
    view.set_meta("hero",mode)
    wind=move_toward(wind,clampf(speed/8.0,0,1),dt*7)
    hem=move_toward(hem,1.0 if mode=="rocket" else 0.0,dt*8)
    for i in dust.size():
        var p:=dust[i];p.visible=landing>0
        if not p.visible:continue
        var t:=1.0-landing/.27
        var r:=.08+.7*t*(1+i%4*.38)
        p.position=Vector3(r if i%2 else -r,.035+sin(PI*t)*(.09+.04*(i%3)),.12*(i%3))
        p.scale=Vector3(.38,.13,.25)*(.2+sin(PI*t))
    _drape()

func _drape():
    var side:float=a.facing
    var anchor:=to_local(rig.global_transform*_joint("neck"))
    if mode=="rocket":
        # Follow the rear collar vertex while the normal skeleton is hidden.
        var kit=a.doge_flame
        anchor=to_local(kit.view.to_global(kit.position_at(kit.upper,4919,kit.elapsed)))+Vector3(.16*side,.05,0)
    elif mode=="punch":anchor.y+=.15
    var tug:=smoothstep(.34,.68,age)*(1-smoothstep(.88,1.28,age)) if mode=="cape" else 0.0
    var flowing:=wind*(1-hem)
    var tint:=Color("c01e34")
    var trim:=Color("ffb83d")
    cape.clear_surfaces()
    cape.surface_begin(Mesh.PRIMITIVE_TRIANGLES,cloth)
    var prev:=PackedVector3Array()
    for i in 15:
        var t:=float(i)/14
        var row:=PackedVector3Array()
        for j in 9:
            var k:float=(j-4)/4.0
            var wave:=sin(t*8-clock*(5+wind*8)+k*.78)
            var point:=anchor+Vector3(-side*(.10+t*(.50+flowing*1.07+.20*tug)+.08*sin(PI*t)+k*t*.15),-.05-t*(1.20-.99*flowing)+t*(.06+.1*flowing)*wave,.04+k*(.23+.26*t))
            point.x+=side*(.055*cos(k*PI*2+t*3)+.06*wave)*t
            point.y+=.18*t*k+.16*t*t*absf(k)
            point.y=maxf(.07,point.y)
            row.append(point)
            if i>0 and j>0:
                var color:=trim if i==14 or j==1 or j==8 else tint.darkened(.14*(j%3)+.08*sin(t*5))
                for vertex in [prev[j-1],prev[j],point,prev[j-1],point,row[j-1]]:
                    cape.surface_set_color(color);cape.surface_add_vertex(vertex)
        prev=row
    cape.surface_end()
