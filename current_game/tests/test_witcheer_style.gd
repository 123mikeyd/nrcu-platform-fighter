extends SceneTree
class HoldProbe extends Node:
 var phase="test_grab"
 func follow_caught(_delta):pass
 func cancel():pass
var failures=0
func _initialize():call_deferred('run')
func frames(n):
 for i in n:await physics_frame;await process_frame
func check(ok,msg):
 print(('PASS: ' if ok else 'FAIL: ')+msg)
 if not ok:failures+=1
func ready_match(a):
 var deadline=Time.get_ticks_msec()+65000
 while a.preparing and Time.get_ticks_msec()<deadline:await process_frame
 check(not a.preparing and a.fighters.size()==2,'preparation finished with two fighters')
 if a.preparing or a.fighters.size()!=2:quit(1);return false
 await frames(100)
 return true
func run():
 var u=load('res://scripts/unlocks.gd');u.path_override='user://fixture_unlocks.json';u._save({'unlocked':['witcheer']})
 var a=load('res://scenes/main.tscn').instantiate();root.add_child(a);await process_frame
 var ids=load('res://scripts/match_config.gd').CHARACTERS
 for i in 2:a.setup.rows[i].character.select(ids.find('witcheer'));a.setup.rows[i].kind.select(0)
 a.setup.rows[2].kind.select(2);a.setup.rows[3].kind.select(2);a.setup._refresh();a.setup._start();a.setup.choose_stage(0);a.setup.launch_match();if not await ready_match(a):return
 var f=a.fighters[0];var p=a.fighters[1];var v=f._visual_root.get_node('WitcheerVisual')
 f.reset_fighter(Vector3(-3,0,0),true);p.reset_fighter(Vector3(3,0,0),true);await frames(20)
 f.facing=1
 var shaft=load('res://scripts/witcheer_cane_contacts.gd')
 for clip in ['CaneNeutralV003','CaneUpV002','CaneDownPokeV002','HighKick','NeutralHook','TurnaroundKick']:
  var move=f.witcheer_moves[clip];print(clip,' ',move.active_start,' ',move.active_end,' ',move.duration)
  for i in range(-1,6):
   var time=lerpf(move.active_start,move.active_end,i/4.0)
   v.show_move(clip,time,1)
   if clip.begins_with('Cane'):
    var tr=shaft.shaft_transform(v)
    print(time,' ',(tr*shaft.A-f.global_position).snapped(Vector3.ONE*.01),' ',(tr*shaft.B-f.global_position).snapped(Vector3.ONE*.01))
 f.basic_attack(Vector2.ZERO,false)
 check(f.last_move=='CaneJab','neutral routes jab, got '+f.last_move)
 a.queue_free();await frames(2);quit(1 if failures else 0)
