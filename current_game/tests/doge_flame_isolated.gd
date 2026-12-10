extends SceneTree
var failures:=0
func _initialize():call_deferred("run")
func frames(n):
 for i in n:await physics_frame;await process_frame
func key(code,down):
 var e=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func check(ok,label):
 print(('PASS ' if ok else 'FAIL ')+label)
 if not ok:failures+=1
func run():
 var a=load('res://scenes/main.tscn').instantiate();root.add_child(a);await process_frame
 var slots=load('res://scripts/match_config.gd').default_slots()
 slots[0].character='doge_man';slots[1].character='teknium';slots[1].kind='human';slots[2].kind='empty';slots[3].kind='empty'
 a.start_match(slots,false);await frames(240)
 var f=a.fighters[0]
 check(f.get('doge_flame')!=null,'isolated uppercut owner exists')
 if f.get('doge_flame')==null:quit(1);return
 for face in [-1.0,1.0]:
  f.reset_fighter(Vector3(-face*4,0,0),true);f.facing=face;await frames(30)
  key(KEY_W,true);key(KEY_G,true);await frames(2);key(KEY_G,false);key(KEY_W,false)
  check(f.doge_flame.active and f.last_move=='DOGE UP SPECIAL: FLAME UPPERCUT','normal up special routes isolated flame')
  check(f.recovery_spent,'recovery budget spent')
  var highest=f.position.y
  for tick in 150:
   await frames(1);highest=maxf(highest,f.position.y)
  check(highest>1,'uppercut actually rises')
  check(not f.doge_flame.active,'uppercut finishes')
  check(f.doge_flame.base_view.visible and not f.doge_flame.view.visible,'normal visual restored')
  f.reset_fighter(Vector3(-face*4,0,0),true);await frames(30)
  f.doge_flame.begin_uppercut(Vector2(0,-1));await frames(6);f.receive_hit(1,Vector3(-face,1,0),1);await frames(2)
  check(not f.doge_flame.active,'hit interruption ends uppercut')
 a.queue_free();await frames(3)
 if failures==0:print('DOGE_FLAME_ISOLATED_COMPLETE')
 quit(1 if failures else 0)
