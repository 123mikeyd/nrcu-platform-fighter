extends SceneTree

func _initialize(): call_deferred("run")

func key(code, down):
 var event=InputEventKey.new();event.keycode=code;event.physical_keycode=code;event.pressed=down
 Input.parse_input_event(event);Input.flush_buffered_events()

func run():
 var game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 var slots=load("res://scripts/match_config.gd").default_slots()
 slots[0].kind="human";slots[1].kind="human";slots[2].kind="empty";slots[3].kind="empty"
 slots[0].character="mephisto";slots[1].character="teknium"
 game.start_match(slots,false);game._cancel_ready()
 var a=game.player_one;var b=game.player_two;a.controls_enabled=true;b.controls_enabled=true
 var cam=Camera3D.new();root.add_child(cam);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=4.5;cam.position=Vector3(0,1.65,10);cam.current=true
 for layer in game.find_children("*","CanvasLayer",true,false):layer.visible=false
 for i in 90:await physics_frame
 var m=a.mephisto_moves;var v=m.view();var c=v.companion;var failures=0;var cases=0
 var mat=c.model.find_children("*","MeshInstance3D",true,false)[0].get_surface_override_material(0)
 for facing in [1,-1]:
  for gap in [1.3,4.0]:
   a.reset_fighter(Vector3.ZERO);b.reset_fighter(Vector3(gap*facing,.04,0))
   for i in 40:await physics_frame
   a.position.x=-gap*.5*facing;b.position.x=gap*.5*facing;a.velocity=Vector3.ZERO;b.velocity=Vector3.ZERO
   a.facing=facing;b.facing=-facing
   var ok=a.character_id=="mephisto" and b.character_id=="teknium" and a.controls_enabled and a.is_grounded()
   var hits=[];var damage=b.damage_percent;var cue=false;var impact=false;var hold=false;var free=-1;var last_tick=-1
   var folder=OS.get_environment("BACKHAND_FRAMES")
   for i in 54:
    if i==6 or i==8:key(KEY_D if facing==1 else KEY_A,i==6);key(KEY_F,i==6)
    await physics_frame
    var frame=roundi(m.elapsed*60);var palm=c.point("Middle.01.R");var strength=mat.get_shader_parameter("backhand_light")
    var lit=strength!=null and float(strength)>.3 and c.model.is_visible_in_tree()
    if i==6:ok=ok and m.move=="Guardian's Backhand"
    if frame in [4,5,6] and lit:cue=true
    if damage!=b.damage_percent:hits.append([i-6,b.damage_percent-damage]);damage=b.damage_percent;impact=lit
    if frame==20 and lit and (palm.x-a.position.x)*facing>1.18 and palm.z>0.0:hold=true
    if i>8 and free<0 and m.move=="" and a.attack_cooldown<=0:free=i-6
    cam.current=true
    if folder!="" and facing==1:
     await RenderingServer.frame_post_draw
     var tick=Engine.get_physics_frames();ok=ok and (last_tick==-1 or tick==last_tick+1);last_tick=tick
     if i%2==0:root.get_texture().get_image().save_jpg(folder+"/%d_%03d.jpg"%[int(gap),i/2],.96)
   var off=mat.get_shader_parameter("backhand_light")
   ok=ok and cue and free>0 and (off==null or float(off)==0.) and (hits.size()==1 and hits[0][1]==11 and impact if gap<2 else hits.is_empty() and hold)
   print("CASE ",[facing,gap,hits,free,cue,impact,hold,ok]);cases+=1
   if not ok:failures+=1
 print("BACKHAND_COMPLETE cases=",cases," failures=",failures);quit(1 if failures else 0)
