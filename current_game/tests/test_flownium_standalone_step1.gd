extends SceneTree
const D="user://"
var game
var fails:=0
var passes:=0
func _initialize():call_deferred("run")
func check(ok,what):
 if ok:passes+=1;print("PASS ",what)
 else:fails+=1;print("FAIL ",what)
func pf(k):
 for i in k:await physics_frame
func shot(name):
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_jpg(D+"shots/"+name+".jpg",0.92)
func run():
 var U=load("res://scripts/unlocks.gd");U.path_override=D+"evidence/scratch_unlocks.json";U.bag_path_override=D+"evidence/scratch_bag.json"
 var Config=load("res://scripts/match_config.gd");var Roster=load("res://scripts/roster.gd");var Look=load("res://scripts/flownium_look.gd")
 check("bobo" in Roster.ids() and "flownium" in Roster.ids() and Roster.ids().size()==9,"roster has nine ids with bobo and flownium")
 check(Roster.display_name("bobo")=="Hermes Crab" and Roster.display_name("flownium")=="Flownium","display names")
 check(Config.costume_ids("bobo")==["01","02","03","04"],"Bobo has his four palettes back")
 check(Config.costume_ids("flownium")==["flownium","suit","jacket"] and Look.ids()==Config.costume_ids("flownium"),"Flownium has three looks")
 for c in Config.costume_ids("flownium"):check(ResourceLoader.exists(Config.costume_portrait("flownium",c)),"portrait "+c)
 game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
 for i in 90:await process_frame
 var slots=Config.default_slots()
 var pick=[["flownium","flownium"],["bobo","01"],["flownium","jacket"],["bobo","03"]]
 for i in 4:slots[i].kind="human" if i==0 else "bot";slots[i].character=pick[i][0];slots[i].costume=pick[i][1]
 check(Config.validate(slots,false)=="","slots validate: '"+Config.validate(slots,false)+"'")
 game.setup.level.select(1);check(game.start_match(slots.duplicate(true),false),"match starts");game._cancel_ready()
 await pf(30)
 for i in 4:
  var f=game.fighters[i];var isf=pick[i][0]=="flownium"
  var path:String=f.get_script().resource_path
  check(path.ends_with("flownium_player.gd")==isf and (isf or path.ends_with("bobo_player.gd")),"P%d script %s"%[i+1,path.get_file()])
  check(f.fighter_name==("FLOWNIUM" if isf else "HERMES CRAB"),"P%d name %s"%[i+1,f.fighter_name])
  check((f.look!=null)==isf,"P%d look model present=%s"%[i+1,f.look!=null])
  var v=f._visual_root.get_node("BoboVisual")
  check(v.costume_id==("01" if isf else pick[i][1]),"P%d base costume %s"%[i+1,v.costume_id])
  f.control_type="human";f.controls_enabled=true
 for c in game.find_children("*","CanvasLayer",true,false):c.hide()
 var cam=game.get_viewport().get_camera_3d();cam.set_process(false);cam.fov=30
 var xs=[-6.5,-2.2,2.2,6.5]
 for i in 4:game.fighters[i].global_position=Vector3(xs[i],0,0);game.fighters[i].facing=1.0
 await pf(60);cam.global_position=Vector3(0,2.2,19);cam.look_at(Vector3(0,2.2,0));await pf(2);await shot("lineup")
 # real key events for P1 (Flownium): jump, then jab
 var y0=game.fighters[0].global_position.y
 var e=InputEventKey.new();e.keycode=KEY_SPACE;e.physical_keycode=KEY_SPACE;e.pressed=true;Input.parse_input_event(e)
 await pf(12)
 var e2=InputEventKey.new();e2.keycode=KEY_SPACE;e2.physical_keycode=KEY_SPACE;e2.pressed=false;Input.parse_input_event(e2)
 check(game.fighters[0].global_position.y>y0+0.5,"P1 Flownium jumps on Space (y %.2f -> %.2f)"%[y0,game.fighters[0].global_position.y])
 var k=0
 while not game.fighters[0].is_grounded() and k<300:await physics_frame;k+=1
 await pf(30)
 var a=InputEventKey.new();a.keycode=KEY_F;a.physical_keycode=KEY_F;a.pressed=true;Input.parse_input_event(a)
 await pf(4)
 check(game.fighters[0].ground_attacks.active and game.fighters[0].ground_attacks.move=="jab","P1 Flownium jabs on F")
 var a2=InputEventKey.new();a2.keycode=KEY_F;a2.physical_keycode=KEY_F;a2.pressed=false;Input.parse_input_event(a2)
 await pf(60)
 print("RESULT pass=",passes," fail=",fails);quit(1 if fails>0 else 0)
