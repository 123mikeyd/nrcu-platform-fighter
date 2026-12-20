extends SceneTree
var game
var heard:Array=[]
var fail:=0
var listen:=false
func _initialize():call_deferred("run")
func frames(n):
 for i in n:await physics_frame
func observe(node):
 if listen and node is AudioStreamPlayer and node.stream and node.stream.resource_path.contains("/match_cues/"):
  var path=node.stream.resource_path.get_file().get_basename()
  verify_player.call_deferred(node,path)
func verify_player(node,path):
 if is_instance_valid(node) and node.playing and node.bus=="SFX":heard.append(path)
func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if not ok:fail+=1
func key(code,down):
 var e=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func trial(gap,guard):
 listen=false
 var slots=load("res://scripts/match_config.gd").default_slots();slots[0].character="witcheer";slots[1].character="doge_man";slots[1].kind="human";slots[2].kind="empty";slots[3].kind="empty"
 game.start_match(slots,false);game._cancel_ready();var w=game.player_one;var d=game.player_two;w.controls_enabled=true;d.controls_enabled=true
 await frames(40);w.position=Vector3(-gap*.5,.05,0);d.position=Vector3(gap*.5,.05,0);w.velocity=Vector3.ZERO;d.velocity=Vector3.ZERO;w.facing=1;d.facing=-1;await frames(5)
 heard.clear();listen=true
 if guard:
  d.doge_counter.start()
  await frames(12)
  check(d.doge_counter.active() and heard.is_empty(),"empty active counter stays silent")
  d.receive_hit_from(6.0,Vector3.RIGHT,3.0,w)
 else:
  key(KEY_G,true);await frames(2);key(KEY_G,false)
 await frames(125);listen=false
 print("TRIAL gap=",gap," guard=",guard," actual=",heard," dmg=",d.damage_percent," counters=",d.doge_counter.whoosh_count)
 if guard:
  check(d.damage_percent==0 and d.doge_counter.whoosh_count==1 and heard==["doge_counter"],"one recognition cue on intercepted test hit")
 else:
  check(heard.count("cane_throw")==1 and heard.count("cane_catch")==1,"one release and one catch")
  check(heard.count("doge_counter")==0,"no counter on unguarded throw")
  if gap>6:check(d.damage_percent==0 and heard.count("cane_hit")==0,"whiff has no impact")
  else:check(is_equal_approx(d.damage_percent,10) and heard.count("cane_hit")==2,"both damage events have one impact each")
func run():
 node_added.connect(observe);game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 await trial(3.0,false);await trial(8.0,false);await trial(3.0,true)
 print("MATCH_AUDIO_COMPLETE failures=",fail);quit(1 if fail else 0)
