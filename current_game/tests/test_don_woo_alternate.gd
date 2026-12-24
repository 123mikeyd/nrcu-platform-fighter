extends SceneTree
# Don's neutral chop must alternate the two owned woo clips (A, B, A, B...)
# and never play the retired third-party don_woo.mp3.
var a
var failed:=false
const A:="res://assets/don_chop_audio/don_woo_a.mp3"
const B:="res://assets/don_chop_audio/don_woo_b.mp3"
const RETIRED:="res://assets/don_chop_audio/don_woo.mp3"
func _initialize():root.size=Vector2i(640,360);call_deferred("run")
func frames(n:int):
 for i in n:
  await physics_frame;await process_frame
func key(code:int,down:bool):
 var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down;Input.parse_input_event(e);Input.flush_buffered_events()
func check(ok:bool,label:String):
 print(("PASS: " if ok else "FAIL: "),label)
 if not ok:failed=true
func setup_match(recipient:String):
 a=load("res://scenes/main.tscn").instantiate();root.add_child(a);await process_frame
 var ids=load("res://scripts/match_config.gd").CHARACTERS
 for i in 2:
  a.setup.rows[i].character.select(ids.find("don_piedro" if i==0 else recipient));a.setup.rows[i].kind.select(0)
 a.setup.rows[2].kind.select(2);a.setup.rows[3].kind.select(2);a.setup._refresh();a.setup._start();a.setup.choose_stage(0);a.setup.launch_match()
 while a.preparing:await process_frame
 while a.ready_remaining>0 or a.go_remaining>0:await frames(1)
 await frames(15)
func run():
 check(ResourceLoader.exists(A),"woo A imported")
 check(ResourceLoader.exists(B),"woo B imported")
 check(not FileAccess.file_exists(RETIRED),"retired Flair woo file removed")
 await setup_match("teknium")
 var d=a.fighters[0];var v=a.fighters[1];var k=d.don_selected_kit
 var played:Array=[]
 var was_playing:=false
 var last_pos:=0.0
 for combo in 4:
  k.cancel();v.reset_fighter(Vector3(1.3,0,0),true);d.reset_fighter(Vector3(0,0,0),true);d.facing=1;await frames(20)
  for tick in 220:
   if tick<160 and tick%12==0:key(KEY_F,true)
   if tick%12==2:key(KEY_F,false)
   await frames(1)
   var wp=k.woo_player
   var now:bool=is_instance_valid(wp) and wp.playing
   var pos:float=wp.get_playback_position() if now else 0.0
   if now and (not was_playing or pos<last_pos-0.05):
    played.append({"path":wp.stream.resource_path})
   was_playing=now;last_pos=pos
  key(KEY_F,false)
 var paths:Array=[]
 for e in played:paths.append(e["path"].get_file())
 print("WOO_SEQUENCE ",paths)
 check(paths.size()>=3,"at least 3 woos fired by real chop hits (got "+str(paths.size())+")")
 var alternates:=paths.size()>=2
 for i in range(1,paths.size()):
  if paths[i]==paths[i-1]:alternates=false
 check(alternates,"consecutive woos alternate")
 check(not paths.has("don_woo.mp3"),"retired woo never played")
 check(paths.has("don_woo_a.mp3") and paths.has("don_woo_b.mp3"),"both A and B are heard")
 check(is_instance_valid(k.woo_player) and k.woo_player.bus=="SFX","woo routed to SFX bus (volume slider works)")
 a.queue_free();await frames(10);print("DON_WOO_ALTERNATE_COMPLETE");quit(1 if failed else 0)
