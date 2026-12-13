extends SceneTree

var failed=false
var shots:String=OS.get_environment("SHOTS")
var only:String=OS.get_environment("ONLY")
var cam:Camera3D
var shot_i:=0
var don;var foe
func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failed=true
func key(code,down):
 var e=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func _initialize():root.size=Vector2i(960,540);call_deferred("run")
func tick():
 await physics_frame
 if not shots.is_empty() and shot_i>=0:
  await process_frame
  if cam==null:
   cam=Camera3D.new();root.add_child(cam);cam.fov=40
  var c:Vector3=(don.global_position+foe.global_position)*.5;c.y=don.global_position.y+1.1
  cam.global_position=c+Vector3(0,.9,9);cam.look_at(c);cam.make_current()
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg("%s/%05d.jpg"%[shots,shot_i],.92);shot_i+=1
func run():
 var game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 var rows=[["doge_front",1.43,"doge_man",-1,"classic"],["doge_close",1.1,"doge_man",-1,"classic"],["doge_touch",0.8,"doge_man",-1,"classic"],["doge_wide",1.8,"doge_man",-1,"classic"],["doge_far",4.5,"doge_man",-1,"miss"],["doge_back",0.9,"doge_man",1,"old"],["tek_front",1.43,"teknium",-1,"old"],["doge_interrupt",1.43,"doge_man",-1,"interrupt"],["doge_twice",1.43,"doge_man",-1,"twice"]]
 for face in [1,-1]:
  for row in rows:
   if not only.is_empty() and row[0]!=only:continue
   var slots=load("res://scripts/match_config.gd").default_slots();slots[0].character="don_piedro";slots[1].character=row[2];slots[1].kind="human";slots[2].kind="empty";slots[3].kind="empty"
   game.start_match(slots.duplicate(true),false);game._cancel_ready()
   don=game.player_one;foe=game.player_two;don.controls_enabled=true;foe.controls_enabled=true
   var gap:float=row[1];don.position=Vector3(-gap*.5*face,.05,0);foe.position=Vector3(gap*.5*face,.05,0);don.facing=face;foe.facing=row[3]*face
   shot_i=-1
   for i in 30:await tick()
   don.facing=face;foe.facing=row[3]*face;await physics_frame
   var k=don.don_selected_kit;var side:int=KEY_D if face>0 else KEY_A
   var x0:float=don.global_position.x;var f0:float=foe.global_position.x;var peak:=0.0;var was_classic:=false;var got_up:=false;var hidden:=false;var maxgap_err:=0.0
   if not shots.is_empty():shot_i=0;DirAccess.make_dir_recursive_absolute(shots)
   for i in 20:await tick()
   var reps:int=2 if row[4]=="twice" else 1
   for rep in reps:
    key(side,true);key(KEY_F,true);await tick();await tick();key(KEY_F,false);key(side,false)
    was_classic=bool(k.get("classic")) if k.get("classic")!=null else false
    for i in 420:
     await tick()
     peak=maxf(peak,don.global_position.y);hidden=hidden or not foe._visual_root.visible
     if row[4]=="interrupt" and i==25:k.cancel()
     if not k.active and i>30:break
    if k.active and k.get("prone"):
     got_up=true;key(KEY_S,true);await tick();await tick();key(KEY_S,false)
     for i in 200:
      await tick()
      if not k.active:break
    for i in 40:await tick()
   var ev:Array=k.classic_events.map(func(e):return e.event) if k.get("classic_events")!=null else []
   print("RKO2K23 ",row[0]," face=",face," classic=",was_classic," dealt=",foe.damage_percent," don_dx=%.2f"%((don.global_position.x-x0)*face)," foe_dx=%.2f"%((foe.global_position.x-f0)*face)," peak=%.2f"%peak," events=",ev," move=",don.last_move," don_facing=",don.facing*face," end_gap=%.2f"%((foe.global_position.x-don.global_position.x)*face)," prone_getup=",got_up)
   var clean:bool=not k.active and don.controls_enabled and foe.controls_enabled and not is_instance_valid(foe.caught_by) and foe._visual_root.visible and k.hull_exceptions.is_empty() and not is_instance_valid(k.receiver) and don.is_grounded() and foe.is_grounded()
   check(clean,"%s f%d: ends clean (control, visuals, collision, grounded)"%[row[0],face])
   match row[4]:
    "classic":
     check(was_classic and "capture" in ev and "impact" in ev and "complete" in ev,"%s f%d: paired RKO plays to completion"%[row[0],face])
     check(is_equal_approx(foe.damage_percent,8.0),"%s f%d: 8 damage once"%[row[0],face])
     check(peak>1.0 and hidden,"%s f%d: Don leaves the ground (peak %.2f) and the paired body is shown"%[row[0],face,peak])
    "miss":check(not was_classic and foe.damage_percent==0.0,"%s f%d: out of range, no damage"%[row[0],face])
    "old":check(not was_classic and is_equal_approx(foe.damage_percent,8.0),"%s f%d: existing RKO still catches for 8"%[row[0],face])
    "interrupt":check(was_classic and "cancel" in ev and foe.damage_percent==0.0,"%s f%d: cancel before impact, no damage"%[row[0],face])
    "twice":check(is_equal_approx(foe.damage_percent,16.0),"%s f%d: two separate RKOs, 16 total (%.1f)"%[row[0],face,foe.damage_percent])
   if not shots.is_empty():shots=shots+"_L"
 print("RKO_2K23_","FAIL" if failed else "PASS");quit(1 if failed else 0)
