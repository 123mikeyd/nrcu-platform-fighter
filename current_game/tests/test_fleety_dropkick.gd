extends SceneTree
var errors := 0
var a
var b
func key(k, down):
 var e := InputEventKey.new(); e.keycode=k;e.physical_keycode=k;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func ticks(n):
 for i in n: await physics_frame
func check(v, msg):
 print('PASS ' if v else 'FAIL ',msg);if not v: errors+=1
func _initialize():call_deferred('run')
func run():
 var m=load('res://scenes/main.tscn').instantiate();root.add_child(m);await process_frame
 var slots=load('res://scripts/match_config.gd').default_slots();slots[0].character='fleety'; slots[1].character='teknium';slots[1].kind='human';slots[2].kind='empty';slots[3].kind='empty';m.start_match(slots,false);m._cancel_ready();a=m.fighters[0];b=m.fighters[1];a.controls_enabled=true;b.controls_enabled=true
 for face in [1,-1]:
  var walk=KEY_D if face==1 else KEY_A
  for mode in ['kick-hit','kick-miss','dust','air']:
   a.reset_fighter(Vector3(-4*face,0,0),true);b.reset_fighter(Vector3(5*face,0,0),true);await ticks(24);a.facing=face;b.facing=-face
   key(walk,true);await ticks(15)
   var kick=mode.begins_with('kick');var attack=KEY_F if kick else KEY_G
   b.position.x=a.position.x+(2.45 if mode=='kick-hit' else 8.0)*face;b.velocity=Vector3.ZERO
   if mode=='air':key(KEY_SPACE,true);await ticks(6);key(KEY_SPACE,false)
   var base_y:float=a.position.y;var start_x:float=a.position.x;var pre:float=b.damage_percent
   key(attack,true);await ticks(2);key(attack,false);key(walk,false)
   var max_up:=0.0;var max_foot:=-10.0;var dust:=false;var capsule:=false
   for i in 44:
    await ticks(1);max_up=maxf(max_up,a.position.y-base_y)
    if a.move_name=='Late for Work' and a.move_clock>0.12 and a.move_clock<0.34:
     var hip=a.sk.to_global(a.sk.get_bone_global_pose(a.sk.find_bone('Hips')).origin);var forward:=10.0
     for side in ['Left','Right']:
      var ankle=a.sk.to_global(a.sk.get_bone_global_pose(a.sk.find_bone(side+'Foot')).origin);forward=minf(forward,(ankle.x-hip.x)*face)
     max_foot=maxf(max_foot,forward)
    var fx=a.get_node_or_null('TakeoffDust');dust=dust or (fx!=null and fx.visible);capsule=capsule or (a.ghost!=null and a.ghost.is_visible_in_tree() and a.ghost.mesh is CapsuleMesh)
    if i==8 and DisplayServer.get_name()!='headless' and face==1:
     await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(OS.get_environment('KICK_OUT')+'/'+mode+'.png')
   print('TRACE ',face,' ',mode,' ',a.last_move,' foot=',max_foot,' up=',max_up,' dx=',(a.position.x-start_x)*face,' damage=',b.damage_percent-pre,' dust=',dust,' capsule=',capsule)
   if kick:
    check(a.last_move=='Late for Work' and max_up>0.16 and max_foot>0.42,'running two-boot hop '+str(face)+' '+mode);check((b.damage_percent>pre)==(mode=='kick-hit'),'kick contact '+mode+' '+str(face))
   else:check(a.last_move=='Overdraft' and not capsule and dust==(mode=='dust'),'side B grounded-only takeoff dust '+mode+' '+str(face))
   await ticks(20)
 # Turning around must not leave F aimed the old way.
 for face in [1,-1]:
  var ahead=KEY_D if face==1 else KEY_A;var behind=KEY_A if face==1 else KEY_D
  for air in [false,true]:
   a.reset_fighter(Vector3(-face,0,0),true);b.reset_fighter(Vector3(8*face,0,0),true);await ticks(40);a.facing=face
   key(behind,true);await ticks(12);key(behind,false);key(ahead,true);await ticks(14)
   if air:key(KEY_SPACE,true);await ticks(8);key(KEY_SPACE,false)
   key(KEY_F,true);await ticks(3);key(KEY_F,false);key(ahead,false)
   check(a.last_move==('Bounced Cheque' if air else 'Late for Work') and a.facing==face,'attack after turnaround '+str(face)+(' air ' if air else ' ground ')+a.last_move);await ticks(70)
 # End the match and give the landing sound a moment to stop before quitting: the run is faster than real time,
 # and quitting while a sound is still playing leaves it alive at exit, which the release gate reads as a leak.
 m.queue_free();await ticks(3);OS.delay_msec(500);await ticks(2)
 print('KICK_DUST_DONE failures=',errors);quit(1 if errors else 0)
