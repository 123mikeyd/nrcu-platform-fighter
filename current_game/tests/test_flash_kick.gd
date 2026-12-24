extends SceneTree
# Ordinary match, real Up+Basic keys: Doge's grounded flash kick.
var failed=false
func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failed=true
func key(code,down):
 var e=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func _initialize():call_deferred("run")
func run():
 var game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 var slots=load("res://scripts/match_config.gd").default_slots();slots[0].character="doge_man";slots[1].character="teknium";slots[1].kind="human";slots[2].kind="empty";slots[3].kind="empty"
 for face in [1,-1]:
  for row in [[1.2,15.0,true],[1.5,15.0,true],[1.9,15.0,true],[2.2,-1.0,true],[3.2,0.0,true],[-1.4,0.0,true],[0.4,12.0,false]]:
   game.start_match(slots.duplicate(true),false);game._cancel_ready()
   var dog=game.player_one;var foe=game.player_two;dog.controls_enabled=true;foe.controls_enabled=true
   var gap:float=row[0];dog.position=Vector3(-gap*.5*face,.05,0);foe.position=Vector3(gap*.5*face,.05,0);dog.facing=face;foe.facing=-face
   for i in 20:await physics_frame
   dog.facing=face
   if not row[2]:foe.set_physics_process(false);foe.global_position=dog.global_position+Vector3(face*gap,1.5,0)
   var x0=dog.global_position.x;var m=dog.doge_ground_basic;var peak=0.0;var air=false;var lowest=INF
   key(KEY_W,true);key(KEY_F,true);await physics_frame;await physics_frame;key(KEY_W,false);key(KEY_F,false)
   var label=dog.last_move
   for i in 90:
    await physics_frame
    peak=maxf(peak,foe.global_position.y);air=air or not dog.is_grounded()
    if m.clip==m.FLASH:lowest=minf(lowest,minf(m.point("LeftFoot").y,m.point("RightFoot").y)-dog.global_position.y)
   var hits=m.contacts.map(func(c):return [c.stage,c.zone,c.damage])
   print("FLASH face=",face," gap=",gap," air_target=",not row[2]," dealt=",foe.damage_percent," hits=",hits," advance=%.2f"%((dog.global_position.x-x0)*face)," foe_peak_y=%.2f"%peak," ended=",m.clip.is_empty()," lowest_ankle=%.2f"%lowest)
   check(label=="FLASH KICK","Up+Basic starts the flash kick")
   if row[1]>=0:check(is_equal_approx(foe.damage_percent,row[1]),"gap %s deals %s"%[gap,row[1]])
   check(m.clip.is_empty() and not air and dog.controls_enabled,"move finishes grounded and returns control")
   check(lowest>=.15,"feet never go through the floor")
   foe.set_physics_process(true)
 print("FLASH_KICK_","FAIL" if failed else "PASS");quit(1 if failed else 0)
