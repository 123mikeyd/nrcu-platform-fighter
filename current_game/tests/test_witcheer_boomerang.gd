extends SceneTree
var fails:=0
func check(ok:bool,label:String):
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:fails+=1
func key(code,down):
 var e=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func tap(code):
 key(code,true)
 for i in 3:await physics_frame
 key(code,false)
func _initialize():root.size=Vector2i(1280,720);call_deferred("run")
func run():
 var out:String=OS.get_environment("CAP_OUT")
 var game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 var shot:=0
 for facing in [1,-1]:
  for gap in [3.0,7.5]:
   var slots=load("res://scripts/match_config.gd").default_slots();slots[0].character="witcheer";slots[1].character="teknium";slots[1].kind="human";slots[2].kind="empty";slots[3].kind="empty"
   game.start_match(slots.duplicate(true),false);game._cancel_ready()
   var w=game.player_one;var foe=game.player_two;w.controls_enabled=true;foe.controls_enabled=true
   w.position=Vector3(-gap*.5*facing,.05,0);foe.position=Vector3(gap*.5*facing,.05,0)
   for i in 40:await physics_frame
   w.facing=facing;await physics_frame
   var tag:String="f%d_gap%.1f"%[facing,gap]
   var visual=w._visual_root.get_node("WitcheerVisual")
   check(visual.cane.visible and not w.witcheer_cane_out(),tag+" cane in hand before the throw")
   await tap(KEY_G)
   check(w.last_move=="CANE BOOMERANG",tag+" neutral G starts the boomerang")
   var seen_out:=false;var max_reach:=0.0;var hidden_while_out:=true;var events:=[];var caught_frame:=-1;var second_blocked:=true;var flight=null
   for i in 240:
    await physics_frame
    if w.witcheer_cane_out():
     if not seen_out:
      seen_out=true;flight=w.witcheer_boomerang
      print("THROW ",tag," frame=",i," at=",flight.global_position)
     events=flight.events
     max_reach=maxf(max_reach,(flight.global_position.x-w.global_position.x)*facing)
     if i%4==0:await RenderingServer.frame_post_draw
     if visual.cane.visible:hidden_while_out=false
     if i==40:
      await tap(KEY_G)
      if w.last_move!="CANE BOOMERANG" or w.witcheer_clip=="CaneBoomerang" and w.witcheer_elapsed<0.1:second_blocked=false
    elif seen_out and caught_frame<0:caught_frame=i
    if out!="" and gap==3.0 and i%2==0 and i<170:
     await RenderingServer.frame_post_draw
     root.get_texture().get_image().save_png(out+"/%s_%03d.png"%["r" if facing>0 else "l",i/2])
   print("RESULT ",tag," reach=",snappedf(max_reach,.01)," caught_frame=",caught_frame," foe_dmg=",foe.damage_percent," events=",JSON.stringify(events))
   check(seen_out,tag+" cane leaves the hand")
   check(caught_frame>0,tag+" cane comes back and is caught")
   check(hidden_while_out,tag+" hand cane hidden while it flies")
   check(not w.witcheer_cane_out() and not visual.cane_away,tag+" cane restored afterwards")
   if gap==3.0:check(is_equal_approx(foe.damage_percent,10.0),tag+" hits once out (6) and once back (4)")
   else:check(foe.damage_percent==0.0 and max_reach<gap,tag+" out of range: no damage")
   for i in 60:await physics_frame
   check(visual.cane.visible,tag+" cane visible in idle after catch")
 for aim in [[0,"neutral"],[KEY_W,"up"],[KEY_S,"down"]]:
  var slots2=load("res://scripts/match_config.gd").default_slots();slots2[0].character="witcheer";slots2[1].character="teknium";slots2[1].kind="human";slots2[2].kind="empty";slots2[3].kind="empty"
  game.start_match(slots2.duplicate(true),false);game._cancel_ready()
  var w2=game.player_one;w2.controls_enabled=true;game.player_two.controls_enabled=true
  w2.position=Vector3(-3,.05,0);game.player_two.position=Vector3(9,.05,0)
  for i in 40:await physics_frame
  w2.facing=1;await tap(KEY_G)
  var got:="";var was_out:=false
  for i in 120:
   await physics_frame
   if w2.witcheer_cane_out() and got=="" and w2.attack_cooldown<=0:
    was_out=true
    if aim[0]!=0:key(aim[0],true)
    for j in 2:await physics_frame
    key(KEY_F,true);await physics_frame;await physics_frame;key(KEY_F,false)
    if aim[0]!=0:key(aim[0],false)
    got=w2.witcheer_clip+("" if w2.witcheer_cane_out() else " (cane already back)")
  var expected="NeutralHook" if aim[0]==0 else "HighKick"
  check(was_out and got==expected,"cane out: %s F expected %s (got %s)"%[aim[1],expected,got])
  for i in 90:await physics_frame
  check(not w2.witcheer_cane_out() and w2._visual_root.get_node("WitcheerVisual").cane.visible,"cane back in hand after the kick (%s)"%aim[1])
 print("BOOMERANG_PASS" if fails==0 else "BOOMERANG_FAIL %d"%fails)
 quit(0 if fails==0 else 1)
