extends SceneTree
var a
var failed:=false
func _initialize():root.size=Vector2i(640,360);call_deferred("run")
func frames(n:int):
 for i in n:
  await physics_frame;await process_frame
  if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
func key(code:int,down:bool):
 var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func check(ok:bool,label:String):
 if not ok:failed=true;print("FAIL: ",label)
func setup_match(recipient:String):
 if is_instance_valid(a):a.queue_free();await frames(5)
 a=load("res://scenes/main.tscn").instantiate();root.add_child(a);await process_frame
 var ids=load("res://scripts/match_config.gd").CHARACTERS
 for i in 2:
  a.setup.rows[i].character.select(ids.find("don_piedro" if i==0 else recipient));a.setup.rows[i].kind.select(0)
 a.setup.rows[2].kind.select(2);a.setup.rows[3].kind.select(2);a.setup._refresh();a.setup._start();a.setup.choose_stage(0);a.setup.launch_match()
 while a.preparing:await process_frame
 while a.ready_remaining>0 or a.go_remaining>0:await frames(1)
 await frames(15)
func run():
 for id in ['teknium', 'witcheer', 'don_piedro']:
  await setup_match(id)
  var d=a.fighters[0];var v=a.fighters[1];var k=d.don_selected_kit
  var modes:Array=['interrupt'] if id=='don_piedro' else ['rear_near','far','behind_attacker','wall','above','immune','interrupt']
  for mode in modes:
   k.cancel();v.set_physics_process(true);v.reset_fighter(Vector3(8,0,0),true);d.reset_fighter(Vector3(-3,0,0),true);await frames(5);v.reset_fighter(Vector3(2,0,0),true);await frames(20)
   if mode!="far":key(KEY_D,true);await frames(100);key(KEY_D,false);await frames(5)
   d.facing=1;v.facing=1;await frames(2)
   var wall
   if mode=="behind_attacker":v.global_position=Vector3(d.global_position.x-1.1,v.global_position.y,0)
   if mode=="above":v.global_position.y+=5;v.set_physics_process(false)
   if mode=="immune":v.grab_immunity=10
   if mode=="wall":
    wall=StaticBody3D.new();wall.collision_layer=1;var shape=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(.12,5,3);shape.shape=box;wall.add_child(shape);a.add_child(wall);wall.global_position=Vector3((d.global_position.x+v.global_position.x)*.5,2,0)
   await frames(3);var before:float=v.damage_percent
   key(KEY_D,true);key(KEY_F,true);await frames(1);key(KEY_F,false);key(KEY_D,false)
   var interrupted:=false
   for tick in 240:
    await frames(1)
    if mode=="interrupt" and is_instance_valid(k.caught) and not interrupted:k.cancel();interrupted=true
   var damage:float=v.damage_percent-before
   check(is_equal_approx(damage,8.0 if mode=="rear_near" else 0.0),id+" "+mode+" damage="+str(damage))
   if mode=="interrupt":check(interrupted,id+" interrupted an actual latch")
   check(not is_instance_valid(v.caught_by),id+" "+mode+" released")
   check(k.hull_exceptions.is_empty(),id+" "+mode+" exception cleanup")
   check(d.controls_enabled and v.controls_enabled,id+" "+mode+" controls")
   check(v._visual_root.visible,id+" "+mode+" receiver visible")
   print("RKO_CONTACT_CASE ",id," ",mode," damage=",damage," interrupt=",interrupted)
   v.set_physics_process(true)
   if is_instance_valid(wall):wall.queue_free();await frames(2)
 a.queue_free();await frames(10);print("DON_RKO_CONTACT_COMPLETE");quit(1 if failed else 0)
