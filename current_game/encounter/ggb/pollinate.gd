extends "res://scripts/accepted_taunt.gd"
# One authored gesture for GGB's rigid native mesh hierarchy. No controller motion.
func setup(a):
    actor=a
    view=a._visual_root.get_node("GGBVisual")
    player=AnimationPlayer.new()
    player.name="PollinatePlayer"
    view.model.add_child(player)
    var clip=Animation.new()
    duration=2.18
    clip.length=duration
    # Dip to sow, rise and wheel round, finish with a pointed bow.
    var body=clip.add_track(Animation.TYPE_POSITION_3D)
    var roll=clip.add_track(Animation.TYPE_ROTATION_3D)
    clip.track_set_path(body,NodePath("."))
    clip.track_set_path(roll,NodePath("."))
    clip.track_set_interpolation_type(body,Animation.INTERPOLATION_CUBIC)
    var center=view.model.to_local(view.body_center_world())
    for key in [[0.,0.,0.,0.,0.,0.],[.23,-.08,-.15,14.,9.,13.],[.45,-.18,-.23,22.,14.,18.],[.67,-.08,.22,-9.,70.,-19.],[.91,.10,.38,-10.,179.,-9.],[1.14,.16,.27,1.,288.,16.],[1.38,.05,.11,-7.,374.,-10.],[1.59,-.13,.14,-9.,356.,4.],[1.8,-.19,-.06,18.,342.,11.],[2.01,-.03,.07,-5.,359.,-7.],[2.18,0.,0.,0.,360.,0.]]:
        var q=Quaternion.from_euler(Vector3(key[3],key[4],key[5])*PI/180.)
        clip.rotation_track_insert_key(roll,key[0],q)
        clip.position_track_insert_key(body,key[0],center-q*center+Vector3(key[1],key[2],0)/view.PRESENTATION_SCALE)
    for i in 2:
        var wing=clip.add_track(Animation.TYPE_ROTATION_3D)
        clip.track_set_path(wing,view.model.get_path_to(view.wings[i]))
        for j in 132:
            var seconds=minf(j/60.,duration)
            var flap=.38+sin(seconds*31.+sin(seconds*4)*1.8)*(.32+.22*sin(PI*seconds/duration))
            clip.rotation_track_insert_key(wing,seconds,Quaternion(Vector3.BACK,flap*(-1 if i==0 else 1)))
    var lib=AnimationLibrary.new()
    lib.add_animation("Pollinate",clip)
    player.add_animation_library("",lib)

func begin(first_summon:bool=false)->bool:
    if not first_summon or active:return false
    serial+=1
    active=true
    elapsed=0
    player.play("Pollinate")
    player.pause()
    return present()

func present()->bool:
    if not active:return false
    view.rotation.y=actor.facing*.48
    view.position.y=view.NORMAL_HOVER
    player.seek(elapsed,true)
    return true

func clear(reason:String="cancel"):
    if not active:return
    active=false
    last_end=reason
    player.stop()
    view.sync_pose(true,Vector3.ZERO,false,actor.facing,0,false)
