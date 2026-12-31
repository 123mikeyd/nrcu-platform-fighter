extends SceneTree
# Bobo's new ground kit through real keys in an ordinary versus match (P1 Bobo vs P2 Doge).
var failed=false
var shots:String=OS.get_environment("SHOTS")
var cam:Camera3D
var shot_i:=-1
var shot_dir:=""
var b;var foe;var game
func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failed=true
func key(code,down):
 var e=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func _initialize():root.size=Vector2i(960,540);call_deferred("run")
func tick(n:=1):
 for i in n:
  await physics_frame
  if shot_i>=0:
   await process_frame
   if cam==null:
    cam=Camera3D.new();root.add_child(cam);cam.fov=40
   var c:Vector3=Vector3(b.global_position.x+b.facing*.6,1.5,0)
   cam.global_position=c+Vector3(0,.5,8.5);cam.look_at(c);cam.make_current()
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg("%s/%05d.jpg"%[shot_dir,shot_i],.92);shot_i+=1
func record(name:String):
 if shots.is_empty():return
 shot_dir=shots+"/"+name;DirAccess.make_dir_recursive_absolute(shot_dir);shot_i=0
func stop_record():shot_i=-1
func fresh(gap:float,face:=1,foe_id:="doge_man"):
 stop_record()
 var slots=load("res://scripts/match_config.gd").default_slots();slots[0].character="bobo";slots[1].character=foe_id;slots[1].kind="human";slots[2].kind="empty";slots[3].kind="empty"
 game.start_match(slots.duplicate(true),false);game._cancel_ready()
 b=game.player_one;foe=game.player_two;b.controls_enabled=true;foe.controls_enabled=true
 b.position=Vector3(-gap*.5*face,.05,0);foe.position=Vector3(gap*.5*face,.05,0);b.facing=face;foe.facing=-face
 for i in 40:await physics_frame
 b.velocity=Vector3.ZERO;foe.velocity=Vector3.ZERO
 if gap>1.2:b.position.x=-gap*.5*face;foe.position.x=gap*.5*face
 foe.facing=-face;b.facing=face
 await tick(3)
 if b._visual_root:b._visual_root.scale.x=face
func tap(code):
 key(code,true);await tick(2);key(code,false)
func until_idle(limit:=120)->int:
 var n:=0
 while n<limit and (b.ground_attacks.active or b.attack_cooldown>0):
  await tick();n+=1
 return n
func run():
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 var G
 # 1 walk
 await fresh(8.0);G=b.ground_attacks
 key(KEY_D,true);await tick(30);var x0:float=b.global_position.x;await tick(60);key(KEY_D,false)
 check(absf(b.global_position.x-x0-4.2)<.1,"walk speed about 4.2 per second, Mike 12-18 (%.2f)"%(b.global_position.x-x0))
 await tick(30)
 # 2 single jab
 for face in [1,-1]:
  await fresh(1.8,face);G=b.ground_attacks;record("jab_backhand_f%d"%face)
  await tick(10)
  await tap(KEY_F)
  check(G.active and G.move=="jab","f%d: F starts the quick jab"%face)
  var n:int=await until_idle()
  check(absf(foe.damage_percent-3.36)<.01 and n<=38,"f%d: jab hits once for 3 x1.12; whole move %d ticks incl. hit pause (0.47 s on a miss)"%[face,n+2])
  await tick(30)
  check(not G.active and b.last_move=="QUICK JAB","f%d: no backhand without a second press"%face)
  # 3 jab then backhand on second press
  var d0:float=foe.damage_percent
  await tap(KEY_F);await tick(10)
  await tap(KEY_F)
  check(G.move=="jab" and G.queued,"f%d: second press during the jab queues the backhand"%face)
  var seen_back:=false
  for i in 60:
   await tick()
   if G.active and G.move=="backhand":seen_back=true
   if seen_back and not G.active:break
  check(seen_back and b.last_move=="BACKHAND SWIPE","f%d: backhand follows the jab"%face)
  check(absf(foe.damage_percent-d0-8.96)<.01,"f%d: jab 3 + backhand 5, x1.12 (%.1f)"%[face,foe.damage_percent-d0])
  await tick(20);stop_record()
 # 4 grace window and reset
 await fresh(1.8);G=b.ground_attacks
 await tap(KEY_F);await until_idle();await tick(4);await tap(KEY_F)
 check(G.active and G.move=="backhand","press just after the jab still gives the backhand")
 await until_idle();await tick(30);await tap(KEY_F)
 check(G.active and G.move=="jab","after a pause the string restarts with the jab")
 await until_idle()
 # Shorter shared rig: measure from settled placements; both legs still required.
 for face in [1,-1]:
  await fresh(1.9,face);G=b.ground_attacks
  var bx0:float=b.global_position.x
  await tap(KEY_F);await tick(10);await tap(KEY_F)
  var saw:=false
  for i in 90:
   await tick()
   if G.active and G.move=="backhand":saw=true
   if saw and not G.active:break
  check(saw and absf(foe.damage_percent-8.96)<.01,"f%d: tip-range jab then backhand both hit (%.1f)"%[face,foe.damage_percent])
  var moved:float=(b.global_position.x-bx0)*face
  check(moved>.5 and moved<1.0 and b.is_grounded(),"f%d: backhand steps forward a little (%.2f)"%[face,moved])
 # 5 chop on side input, both sides
 for face in [1,-1]:
  await fresh(2.0,face);G=b.ground_attacks;record("chop_f%d"%face);await tick(10)
  var side:int=KEY_D if face>0 else KEY_A
  key(side,true);key(KEY_F,true);await tick(2);key(KEY_F,false);key(side,false)
  check(G.active and G.move=="chop" and not b.thrust_active,"f%d: side + F is the overhead chop (old two-hit claws not used)"%face)
  var bx:float=b.global_position.x
  key(side,true);key(KEY_SPACE,true);await tick(6);key(KEY_SPACE,false);key(side,false)
  check(G.active and absf(b.global_position.x-bx)<.01 and b.is_grounded(),"f%d: no walking or jumping during the chop"%face)
  var n2:int=await until_idle()
  check(absf(foe.damage_percent-8.96)<.01,"f%d: chop hits once for 8 x1.12 (%.1f), total %d ticks"%[face,foe.damage_percent,n2+8])
  await tick(20);stop_record()
 # turn-around chop
 await fresh(2.0,1);G=b.ground_attacks
 foe.position.x=b.position.x-2.0;await tick(10)
 key(KEY_A,true);key(KEY_F,true);await tick(2);key(KEY_F,false);key(KEY_A,false)
 await until_idle()
 check(absf(foe.damage_percent-8.96)<.01 and b.facing<0,"side + F away from facing turns and chops")
 # 6 piston uppercut
 await fresh(0.3);G=b.ground_attacks;record("sky_poke");await tick(10)
 key(KEY_W,true);key(KEY_F,true);await tick(2);key(KEY_F,false);key(KEY_W,false)
 check(G.active and G.move=="sky_poke" and b.is_grounded(),"up + F is the piston uppercut and does not jump")
 var peak_vy:=0.0
 for i in 40:
  if foe.damage_percent==0:foe.global_position=Vector3(b.global_position.x+.2,1.95,0);foe.velocity=Vector3.ZERO
  await tick()
  peak_vy=maxf(peak_vy,foe.velocity.y)
  if not G.active:break
 check(absf(foe.damage_percent-6.72)<.01 and peak_vy>0,"piston uppercut hits a fighter overhead for 6 x1.12 and sends them up (%.1f, vy %.1f)"%[foe.damage_percent,peak_vy])
 await tick(20);stop_record()
 await fresh(1.6);G=b.ground_attacks
 key(KEY_W,true);key(KEY_F,true);await tick(2);key(KEY_F,false);key(KEY_W,false);await until_idle()
 check(foe.damage_percent==0.0,"piston uppercut misses a fighter standing in front")
 # 7 interruption
 await fresh(3.5);G=b.ground_attacks
 await tap(KEY_F);await tick(2);b.hitstun=.3;await tick(2)
 check(not G.active,"getting hit cancels the attack")
 for i in 40:await tick()
 await tap(KEY_F)
 check(G.active,"a fresh attack works after the interruption");await until_idle()
 # 8 rest of the kit still there
 await fresh(3.5);G=b.ground_attacks
 key(KEY_S,true);key(KEY_F,true);await tick(2);key(KEY_F,false);key(KEY_S,false)
 check(b.down_a_active and b.last_move=="HYDRAULIC SWEEP","down + F starts the hydraulic sweep");b.cancel_down_a();await tick(30)
 await tap(KEY_G)
 check(b.special_move!="","G special still starts (%s)"%b.special_move);b.cancel_bobo_special();await tick(20)
 key(KEY_SPACE,true);await tick(3);key(KEY_SPACE,false);await tick(8)
 check(not b.is_grounded(),"jump still works")
 key(KEY_S,true);key(KEY_F,true);await tick(2);key(KEY_F,false);key(KEY_S,false)
 check(b.down_air.active,"air down + F is still the hammer drop")
 print("BOBO_KIT_","FAIL" if failed else "PASS");quit(1 if failed else 0)
